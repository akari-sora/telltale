library;

// Offline calibration workspace (#141): view, edit, undo/redo, diff, export.
//
// Checksum declaration lookup follows RomRaider/RomRaider@9ee89f863c653105c673c694216128b8a426c352,
// maps/Rom.java:210,443-449,474-486 and maps/RomChecksum.java:29-37,49-64.
//
// Pure Dart. Nothing here opens a file, a USB device or a diagnostic link,
// and nothing here can change the image the workspace was opened on. Every
// change enters as one table cell edit against a private working copy, and
// the only way out is [RomWorkspace.export], which produces a new image with
// a new manifest.
//
// Footprints. Three different byte sets are used on purpose:
//  * A table is `unavailable` when its data or either axis runs outside the
//    image, because decoding reads all three.
//  * The edit policy (profile regions, checksum table, manifest coverage,
//    internal id) is evaluated over data plus axes as well: a table whose
//    axis is filler or protected is shown against values nobody read, so it
//    is not a table to edit blind.
//  * A cell write must fit its own data and avoid every noneditable owner's
//    data and axes. The diff names all owners of the bytes actually changed.
//
// Only top-level tables of the resolved definition are addressable, and only
// by name. A caller therefore cannot hand in a table definition of its own
// making that points at arbitrary bytes. Axes are shown but not edited here.

import 'dart:math' as math;
import 'dart:typed_data';

import '../../core/address_interval.dart';
import '../../identity/ecu_profile.dart';
import '../../identity/ecu_profile_registry.dart';
import '../../identity/operation_eligibility.dart';
import '../definition/rom_definition.dart';
import '../definition/rom_table.dart';
import '../image/rom_backup_manifest.dart';
import '../image/rom_checksum.dart';
import '../image/rom_compare.dart';
import '../image/rom_image.dart';

/// Most edits [RomWorkspace.undo] can step back through. Older edits stay
/// applied and stay visible in [RomWorkspace.diff]; they just cannot be
/// undone any more.
const int maxUndoDepth = 256;

/// Most per-cell changes one [RomWorkspaceDiff] lists.
const int maxReportedCellChanges = 16384;

/// Most intervals [bytesChangedOutside] returns. Callers only need to know
/// whether there are any, and where the first few are.
const int maxStrayIntervals = 64;

/// Whether the definition is the one for this image.
enum DefinitionCompatibility {
  noDefinition,

  /// The definition's internal id is present in the image at the stated
  /// address, and the stated file size agrees.
  match,
  sizeMismatch,
  idMismatch,

  /// The definition states no identity to compare. Not a match.
  notCheckable,
}

/// Geometry and, when available, the profile reference in the validated manifest.
enum ProfileCompatibility {
  noProfile,
  lengthMatchesGeometry,
  lengthMismatch,
  referenceMatches,
  referenceMismatch,
}

/// Whether the manifest describes this image.
enum ManifestCompatibility {
  noManifest,
  validated,
  lengthMismatch,
  shaMismatch,
  fillByteMismatch,
}

/// The three pairings a workspace checks once, when it is opened.
///
/// Computed from the bytes and the supplied documents only. A file name, a
/// calibration id typed by the user or an equal file size is not evidence.
final class WorkspaceCompatibility {
  final DefinitionCompatibility definition;
  final ProfileCompatibility profile;
  final ManifestCompatibility manifest;

  /// The identity evaluator's decision for the selected profile and registry.
  final OperationEligibility? offlineEdit;

  /// First offending offset for [ManifestCompatibility.fillByteMismatch].
  final int? manifestMismatchOffset;

  const WorkspaceCompatibility._({
    required this.definition,
    required this.profile,
    required this.manifest,
    required this.manifestMismatchOffset,
    required this.offlineEdit,
  });
}

/// What may be done with one table.
enum TableAccessTier { editable, viewOnly, unavailable }

/// Why a table is not editable. Each reason belongs to exactly one tier.
enum TableAccessReason {
  /// The definition lacks an address, storage type, byte order or size.
  definitionUnresolved(TableAccessTier.unavailable),

  /// The definition uses a feature the reader does not model.
  definitionUnsupported(TableAccessTier.unavailable),

  /// The definition is contradictory or broken.
  definitionInvalid(TableAccessTier.unavailable),

  /// The table's data or one of its axes runs past the end of the image.
  footprintOutsideImage(TableAccessTier.unavailable),

  definitionSizeMismatch(TableAccessTier.viewOnly),
  definitionIdMismatch(TableAccessTier.viewOnly),
  definitionNotCheckable(TableAccessTier.viewOnly),
  scalingHasNoInverse(TableAccessTier.viewOnly),
  scalingInverseInvalid(TableAccessTier.viewOnly),
  scalingInverseInconsistent(TableAccessTier.viewOnly),

  /// Viewable, but holds no cell that can be written (a static axis).
  nothingToEdit(TableAccessTier.viewOnly),

  /// No ECU profile: which bytes are protected is unknown.
  noProfile(TableAccessTier.viewOnly),

  /// The profile's geometry is for an image of another size, so its regions
  /// say nothing about this file.
  profileGeometryMismatch(TableAccessTier.viewOnly),
  profileReferenceMismatch(TableAccessTier.viewOnly),
  offlineEditDenied(TableAccessTier.viewOnly),
  overlapsProtectedRegion(TableAccessTier.viewOnly),
  overlapsUnreadableRegion(TableAccessTier.viewOnly),

  /// Overlaps a profile region of kind `checksum_table`.
  overlapsChecksumRegion(TableAccessTier.viewOnly),

  /// Overlaps the checksum table identified by the matched documents.
  overlapsChecksumTable(TableAccessTier.viewOnly),

  /// Overlaps the bytes the definition identifies the image by. Editing them
  /// would export a file its own definition no longer matches.
  overlapsInternalId(TableAccessTier.viewOnly),

  /// The supplied manifest contradicts the image (other length, other hash,
  /// or a fill claim the bytes break). Unlike a missing manifest this is
  /// evidence of a mix-up, so nothing is editable until the caller opens the
  /// image with the right manifest or with none.
  manifestDoesNotMatchImage(TableAccessTier.viewOnly),
  coverageSyntheticFill(TableAccessTier.viewOnly),
  coverageNotRead(TableAccessTier.viewOnly);

  const TableAccessReason(this.tier);

  /// The tier this reason puts a table in.
  final TableAccessTier tier;
}

/// The access tier of one table and every reason behind it.
///
/// There is no override: the only way to make a table editable is to supply
/// the documents that establish it (a matching definition, a profile, a
/// manifest that does not contradict the image).
final class TableAccess {
  final TableAccessTier tier;

  /// In declaration order of [TableAccessReason]. Empty exactly when [tier]
  /// is [TableAccessTier.editable]. For an unavailable table only the
  /// reasons that make it unavailable are listed.
  final List<TableAccessReason> reasons;

  TableAccess._(this.tier, List<TableAccessReason> reasons)
    : reasons = List.unmodifiable(reasons);

  bool get isEditable => tier == TableAccessTier.editable;
}

/// One top-level table of the workspace's definition.
final class WorkspaceTable {
  final TableDefinition definition;
  final TableAccess access;

  const WorkspaceTable._(this.definition, this.access);

  String get name => definition.name;
}

/// Tables that share a definition category, in definition order.
final class TableCategoryGroup {
  /// Null for tables whose definition names no category.
  final String? category;
  final List<WorkspaceTable> tables;

  TableCategoryGroup._(this.category, List<WorkspaceTable> tables)
    : tables = List.unmodifiable(tables);
}

enum TableViewStatus { ok, unknownTable, unavailable }

/// A decoded table, or the reason there is none.
final class TableView {
  final TableViewStatus status;

  /// Set exactly for [TableViewStatus.ok].
  final DecodedTable? table;

  /// Null only for [TableViewStatus.unknownTable].
  final TableAccess? access;

  const TableView._(this.status, this.table, this.access);
}

enum CellEditRejection {
  /// No top-level table of this workspace's definition has that name.
  unknownTable,
  tableNotEditable,
  overlapsNonEditableTable,
  cellOutOfRange,
  nonFinite,
  outOfDeclaredRange,
  outOfStorageRange,

  /// The definition's inverse expression has no value here.
  inverseFailed,

  /// The cell already holds exactly these bytes.
  noChange,

  /// The edit would have changed a byte outside the table's own data. It was
  /// not applied. This means a defect in the patch builder, not bad input.
  internalInconsistency,
}

sealed class CellEditResult {
  const CellEditResult();
}

/// An edit that is now part of the working copy.
final class CellEditApplied extends CellEditResult {
  final String table;
  final int row;
  final int column;

  /// The engineering value the caller asked for.
  final double requestedValue;
  final num rawBefore;
  final double? valueBefore;

  /// The raw number actually stored.
  final num rawStored;

  /// What the stored number decodes back to. Differs from [requestedValue]
  /// whenever the storage type cannot hold it exactly.
  final double? valueStored;

  /// The bytes of the cell.
  final AddressInterval bytes;

  const CellEditApplied._({
    required this.table,
    required this.row,
    required this.column,
    required this.requestedValue,
    required this.rawBefore,
    required this.valueBefore,
    required this.rawStored,
    required this.valueStored,
    required this.bytes,
  });
}

final class CellEditRejected extends CellEditResult {
  final CellEditRejection reason;

  /// The table's access, for [CellEditRejection.tableNotEditable].
  final TableAccess? access;

  const CellEditRejected._(this.reason, [this.access]);
}

enum HistoryStepOutcome {
  applied,

  /// Nothing to undo, or nothing to redo.
  nothingToStep,

  /// Restoring the saved bytes would have touched a byte outside the table.
  /// Nothing was changed and the history is as it was.
  internalInconsistency,
}

/// What one [RomWorkspace.undo] or [RomWorkspace.redo] did.
final class HistoryStepResult {
  final HistoryStepOutcome outcome;

  /// Set exactly for [HistoryStepOutcome.applied].
  final String? table;
  final int? row;
  final int? column;
  final AddressInterval? bytes;

  /// The cell before and after this step.
  final num? rawBefore;
  final double? valueBefore;
  final num? rawNow;
  final double? valueNow;

  const HistoryStepResult._({
    required this.outcome,
    this.table,
    this.row,
    this.column,
    this.bytes,
    this.rawBefore,
    this.valueBefore,
    this.rawNow,
    this.valueNow,
  });
}

/// One run of differing bytes and all its data and axis owners.
final class AttributedInterval {
  final AddressInterval interval;

  /// Includes unavailable owners with known footprints, in definition order.
  final List<String> tables;

  AttributedInterval._(this.interval, List<String> tables)
    : tables = List.unmodifiable(tables);
}

/// One cell whose bytes differ between the original and the working copy.
final class CellDelta {
  final String table;
  final int row;
  final int column;
  final num rawBefore;
  final double? valueBefore;
  final num rawAfter;
  final double? valueAfter;

  const CellDelta._({
    required this.table,
    required this.row,
    required this.column,
    required this.rawBefore,
    required this.valueBefore,
    required this.rawAfter,
    required this.valueAfter,
  });
}

/// Byte-level difference between the original and the working copy.
final class RomWorkspaceDiff {
  /// Differing runs, ascending. Holds at most [defaultMaxDifferingIntervals].
  final List<AttributedInterval> intervals;
  final bool intervalsTruncated;

  /// Exact, whatever [intervalsTruncated] says.
  final int differingByteCount;

  /// Differing bytes outside writable data, including protected aliases. Empty for
  /// changes made through [RomWorkspace.editCell]; anything else means the
  /// working copy was changed by something that is not a table edit, and
  /// [RomWorkspace.export] refuses.
  final List<AddressInterval> unattributed;

  /// Exact. Zero exactly when [unattributed] is empty.
  final int unattributedByteCount;

  /// Changed cells, table by table in definition order. Holds at most
  /// [maxReportedCellChanges].
  final List<CellDelta> cellChanges;
  final bool cellChangesTruncated;

  /// All data and axis owners of changed bytes, even beyond the interval cap.
  final List<String> changedTables;

  RomWorkspaceDiff._({
    required List<AttributedInterval> intervals,
    required this.intervalsTruncated,
    required this.differingByteCount,
    required List<AddressInterval> unattributed,
    required this.unattributedByteCount,
    required List<CellDelta> cellChanges,
    required this.cellChangesTruncated,
    required List<String> changedTables,
  }) : intervals = List.unmodifiable(intervals),
       unattributed = List.unmodifiable(unattributed),
       cellChanges = List.unmodifiable(cellChanges),
       changedTables = List.unmodifiable(changedTables);

  bool get isEmpty => differingByteCount == 0;
}

enum WorkspaceChecksumState {
  /// No matched declaration establishes a layout and its convention.
  unknownLayout,

  /// The supplied layout does not fit in the image.
  tableOutOfBounds,
  layoutUnconfirmed,
  destinationConflict,

  /// [WorkspaceChecksumStatus.reports] holds the per-table results.
  reported,
}

/// Checksum state of the working copy.
final class WorkspaceChecksumStatus {
  final WorkspaceChecksumState state;

  /// One report per declared table, in definition order.
  final List<ChecksumTableReport> reports;

  /// The table with the most severe verdict, for single-verdict consumers.
  /// A mismatch in a later table must also be visible in the review screen.
  ChecksumTableReport? get report => reports.isEmpty
      ? null
      : reports.reduce((a, b) => a.verdict.index >= b.verdict.index ? a : b);

  const WorkspaceChecksumStatus._(this.state, [this.reports = const []]);
}

/// What stands between an exported image and a programming review.
enum FlashReviewBlocker {
  noProfile,
  profileGeometryMismatch,
  profileReferenceMismatch,
  profileReferenceMissing,
  offlineEditDenied,
  syntheticProfile,
  noDefinition,
  definitionSizeMismatch,
  definitionIdMismatch,
  definitionNotCheckable,
  noManifest,
  manifestNotValidated,

  /// The source lacks a complete device acquisition verified in this process.
  provenanceNotDeviceReadback,

  /// An edited source lacks the workspace-issued evidence for this export.
  editAncestryUnverified,
  noChecksumLayout,

  /// After the recompute, some entry is not `ok`. A disabled slot counts:
  /// it means part of the image is covered by no checksum.
  checksumEntriesNotAllOk,
  unattributedBytes,
  changedTableNotEditable,
}

/// The blockers for the given facts, in declaration order.
///
/// The simulator-only branch always reports a provenance or manifest blocker.
/// [RomWorkspace.export] uses these reasons to construct its review verdict.
List<FlashReviewBlocker> flashReviewBlockers({
  required ProfileCompatibility profile,
  required DefinitionCompatibility definition,
  required ManifestCompatibility manifest,
  required bool offlineEditDenied,
  required bool syntheticProfile,
  required bool editAncestryUnverified,
  required bool checksumLayoutSupplied,
  required bool allChecksumEntriesOk,
  required int unattributedByteCount,
  required bool everyChangedTableEditable,
}) => List.unmodifiable([
  ...switch (profile) {
    ProfileCompatibility.noProfile => const [FlashReviewBlocker.noProfile],
    ProfileCompatibility.lengthMismatch => const [
      FlashReviewBlocker.profileGeometryMismatch,
    ],
    ProfileCompatibility.referenceMismatch => const [
      FlashReviewBlocker.profileReferenceMismatch,
    ],
    ProfileCompatibility.lengthMatchesGeometry
        when manifest == ManifestCompatibility.validated =>
      const [FlashReviewBlocker.profileReferenceMissing],
    ProfileCompatibility.lengthMatchesGeometry ||
    ProfileCompatibility.referenceMatches => const <FlashReviewBlocker>[],
  },
  if (offlineEditDenied) FlashReviewBlocker.offlineEditDenied,
  if (syntheticProfile) FlashReviewBlocker.syntheticProfile,
  ...switch (definition) {
    DefinitionCompatibility.noDefinition => const [
      FlashReviewBlocker.noDefinition,
    ],
    DefinitionCompatibility.sizeMismatch => const [
      FlashReviewBlocker.definitionSizeMismatch,
    ],
    DefinitionCompatibility.idMismatch => const [
      FlashReviewBlocker.definitionIdMismatch,
    ],
    DefinitionCompatibility.notCheckable => const [
      FlashReviewBlocker.definitionNotCheckable,
    ],
    DefinitionCompatibility.match => const <FlashReviewBlocker>[],
  },
  ...switch (manifest) {
    ManifestCompatibility.noManifest => const [FlashReviewBlocker.noManifest],
    ManifestCompatibility.lengthMismatch ||
    ManifestCompatibility.shaMismatch ||
    ManifestCompatibility.fillByteMismatch => const [
      FlashReviewBlocker.manifestNotValidated,
    ],
    ManifestCompatibility.validated =>
      // ADR §2.5: only the future #143 wire backend can supply device proof.
      const [FlashReviewBlocker.provenanceNotDeviceReadback],
  },
  if (editAncestryUnverified) FlashReviewBlocker.editAncestryUnverified,
  if (!checksumLayoutSupplied)
    FlashReviewBlocker.noChecksumLayout
  else if (!allChecksumEntriesOk)
    FlashReviewBlocker.checksumEntriesNotAllOk,
  if (unattributedByteCount != 0) FlashReviewBlocker.unattributedBytes,
  if (!everyChangedTableEditable) FlashReviewBlocker.changedTableNotEditable,
]);

enum FlashReviewVerdict { eligibleForReview, notEligible }

/// Whether an exported image may be put forward to the programming
/// preflight.
///
/// This is NOT permission to flash and says nothing about whether the
/// calibration is safe for an engine. It is one input to the separate
/// programming preflight, which has its own gates (exact ECU profile match,
/// qualification tier, live identity, operator confirmation). An image that
/// is [FlashReviewVerdict.eligibleForReview] has only been shown to be an
/// accountable edit: every changed byte is a table cell of a matched
/// definition or a recomputed checksum value.
final class FlashReviewEligibility {
  /// Empty exactly when the verdict is
  /// [FlashReviewVerdict.eligibleForReview].
  final List<FlashReviewBlocker> blockers;

  FlashReviewEligibility._(List<FlashReviewBlocker> blockers)
    : blockers = List.unmodifiable(blockers);

  FlashReviewVerdict get verdict => blockers.isEmpty
      ? FlashReviewVerdict.eligibleForReview
      : FlashReviewVerdict.notEligible;
}

/// Everything an export changed, with table edits and checksum values kept
/// apart.
final class RomEditReport {
  /// Cells that differ from the original.
  final List<CellDelta> tableChanges;
  final bool tableChangesTruncated;

  /// Checksum values the recompute rewrote. Empty without a layout.
  final List<ChecksumEntryChange> checksumEntriesChanged;

  /// Every differing run between the original and the exported image.
  final List<AddressInterval> changedIntervals;
  final bool changedIntervalsTruncated;

  /// Exact, whatever [changedIntervalsTruncated] says.
  final int changedByteCount;
  final String originalSha256;
  final String exportSha256;

  RomEditReport._({
    required List<CellDelta> tableChanges,
    required this.tableChangesTruncated,
    required List<ChecksumEntryChange> checksumEntriesChanged,
    required List<AddressInterval> changedIntervals,
    required this.changedIntervalsTruncated,
    required this.changedByteCount,
    required this.originalSha256,
    required this.exportSha256,
  }) : tableChanges = List.unmodifiable(tableChanges),
       checksumEntriesChanged = List.unmodifiable(checksumEntriesChanged),
       changedIntervals = List.unmodifiable(changedIntervals);
}

enum RomExportRefusal {
  /// A byte differs that is neither an editable table cell nor a recomputed
  /// checksum value.
  unattributedChanges,

  /// Location, count or convention could not be bound to the matched documents.
  checksumLayoutUnconfirmed,
  checksumDestinationConflict,
  exportIdentificationMismatch,

  /// The declared checksum layout does not fit in the image.
  checksumTableOutOfBounds,

  /// An entry of the checksum table is malformed or sums over the table, so
  /// no value can be written for it. The file is not exported with stale
  /// checksums instead.
  checksumEntryNotComputable,

  /// The manifest for the export could not be built, for example because
  /// `capturedAt` is not a zoned ISO-8601 instant.
  manifestRejected,

  /// A value slot touches a declared fill or unread byte, or the exported
  /// image contradicts the parent manifest's fill claim.
  coverageContradicted,
}

sealed class RomExportResult {
  const RomExportResult();
}

final class RomExportRefused extends RomExportResult {
  final RomExportRefusal reason;

  /// The entry at fault for [RomExportRefusal.checksumEntryNotComputable].
  final ChecksumEntryReport? checksumEntry;

  /// The detail for [RomExportRefusal.manifestRejected].
  final RomManifestRejection? manifestRejection;

  const RomExportRefused._(
    this.reason, {
    this.checksumEntry,
    this.manifestRejection,
  });
}

final class RomExported extends RomExportResult {
  /// A new image. The original image object itself when not one byte
  /// differs.
  final RomImage image;

  /// Origin `edited_export`, parent = the original image's hash, unverified.
  final RomBackupManifest manifest;
  final RomEditReport report;

  /// Validated against the parent image when this edit record was issued.
  final RomBackupManifest? parentManifest;

  /// No established layout and convention were available for this export.
  final bool checksumsNotUpdated;

  /// See [FlashReviewEligibility]: an input to the programming preflight,
  /// never permission to flash.
  final FlashReviewEligibility flashEligibility;

  const RomExported._({
    required this.image,
    required this.manifest,
    required this.report,
    required this.parentManifest,
    required this.checksumsNotUpdated,
    required this.flashEligibility,
  });
}

/// The runs where [after] differs from [before] outside [allowed].
///
/// This is the check behind every change to a working copy: a cell edit may
/// only alter bytes of its own table, and if anything else moved the change
/// is discarded. It compares the whole buffers, so it does not depend on
/// where the patch claimed to write. Buffers of different length are
/// reported as differing everywhere, since no offset can be trusted then.
/// Returns at most [maxStrayIntervals] runs.
List<AddressInterval> bytesChangedOutside(
  Uint8List before,
  Uint8List after,
  AddressInterval allowed,
) {
  if (before.length != after.length) {
    final longest = before.length > after.length ? before.length : after.length;
    return List.unmodifiable([AddressInterval(start: 0, length: longest)]);
  }
  final stray = <AddressInterval>[];
  var runStart = -1;
  for (var i = 0; i <= before.length; i++) {
    final differs =
        i < before.length && before[i] != after[i] && !allowed.contains(i);
    if (differs) {
      if (runStart < 0) runStart = i;
    } else if (runStart >= 0) {
      stray.add(AddressInterval.fromBounds(runStart, i));
      runStart = -1;
      if (stray.length >= maxStrayIntervals) break;
    }
  }
  return List.unmodifiable(stray);
}

// Only a matched definition supplies the checksum convention and byte extent.
final class _WorkspaceChecksum {
  final List<ChecksumTableLayout> layouts;
  final List<AddressInterval> footprints;
  final RomExportRefusal? refusal;

  const _WorkspaceChecksum({
    this.layouts = const [],
    this.footprints = const [],
    this.refusal,
  });

  static _WorkspaceChecksum resolve({
    required ChecksumTableLayout? supplied,
    required ResolvedRomDefinition? definition,
    required EcuProfile? profile,
    required EcuProfileRegistry? registry,
    required RomBackupManifest? manifest,
    required WorkspaceCompatibility compatibility,
    required RomImage original,
  }) {
    final declarations = [
      if (compatibility.definition == DefinitionCompatibility.match &&
          definition?.format == DefinitionFormat.romRaider)
        ...definition!.tables.where(ChecksumTableLayout.isDeclaration),
    ];
    if (declarations.isEmpty && supplied == null) {
      return const _WorkspaceChecksum();
    }
    final footprints = [for (final table in declarations) ?table.dataFootprint];
    if (definition == null || profile == null || registry == null) {
      return _WorkspaceChecksum(
        footprints: footprints,
        refusal: RomExportRefusal.checksumLayoutUnconfirmed,
      );
    }
    try {
      final layouts = ChecksumTableLayout.allFromMatchedDefinition(
        baseline: original,
        definition: definition,
        profile: profile,
        registry: registry,
        manifest: manifest,
        requested: supplied,
      );
      return _WorkspaceChecksum(layouts: layouts, footprints: footprints);
    } on RomChecksumRefusal catch (error) {
      return _WorkspaceChecksum(
        footprints: footprints,
        refusal: _checksumRefusal(error.reason),
      );
    }
  }
}

RomExportRefusal _checksumRefusal(RomChecksumRefusalReason reason) =>
    switch (reason) {
      RomChecksumRefusalReason.layoutUnconfirmed =>
        RomExportRefusal.checksumLayoutUnconfirmed,
      RomChecksumRefusalReason.destinationConflict =>
        RomExportRefusal.checksumDestinationConflict,
      RomChecksumRefusalReason.coverageContradicted =>
        RomExportRefusal.coverageContradicted,
      RomChecksumRefusalReason.invalidLayout ||
      RomChecksumRefusalReason.tableOutOfBounds =>
        RomExportRefusal.checksumTableOutOfBounds,
      RomChecksumRefusalReason.entryNotComputable ||
      RomChecksumRefusalReason.baselineLengthMismatch ||
      RomChecksumRefusalReason.tableChangedByEdit ||
      RomChecksumRefusalReason.conventionMismatch ||
      RomChecksumRefusalReason.baselineNotConsistent =>
        RomExportRefusal.checksumEntryNotComputable,
    };

// Intervals are disjoint and sorted. A touching endpoint owns no byte.
int _firstEndingAfter(List<AddressInterval> intervals, int address) {
  var low = 0;
  var high = intervals.length;
  while (low < high) {
    final mid = (low + high) ~/ 2;
    if (intervals[mid].end <= address) {
      low = mid + 1;
    } else {
      high = mid;
    }
  }
  return low;
}

final class _HistoryEntry {
  final String table;
  final int row;
  final int column;
  final int address;
  final Uint8List before;
  final Uint8List after;

  const _HistoryEntry({
    required this.table,
    required this.row,
    required this.column,
    required this.address,
    required this.before,
    required this.after,
  });
}

/// An offline editing session over one ROM image.
///
/// The image it was opened on is never modified: [original] is the same
/// immutable object for the life of the workspace, and edits go to a private
/// copy that no member hands out. There is no member that takes an address
/// and bytes; the three mutators are [editCell], [undo] and [redo]. There are
/// no live controls: a workspace has no link to a vehicle.
///
/// The edit history lives in this object only. It is not persisted, and a
/// new workspace opened on the same image starts empty.
final class RomWorkspace {
  /// The image the workspace was opened on. Never changes.
  final RomImage original;
  final RomBackupManifest? manifest;
  final ResolvedRomDefinition? definition;
  final EcuProfile? profile;

  /// A single layout only when it describes the entire declaration.
  ChecksumTableLayout? get checksumLayout => checksumLayouts.singleOrNull;
  List<ChecksumTableLayout> get checksumLayouts => _checksum.layouts;
  final _WorkspaceChecksum _checksum;
  final List<FlashReviewBlocker> _inheritedBlockers;
  final bool _editAncestryUnverified;

  /// Computed once for the original image and the supplied registry snapshot.
  final WorkspaceCompatibility compatibility;

  final Map<String, WorkspaceTable> _tables;
  // Removing every noneditable owner's footprint also protects a byte shared
  // by an otherwise editable table. Both lists are normalized and clipped.
  late final List<AddressInterval> _writableData = AddressInterval.gaps(
    original.extent,
    [
      ...AddressInterval.gaps(original.extent, [
        for (final entry in _tables.values)
          if (entry.access.isEditable) ?entry.definition.dataFootprint,
      ]),
      for (final entry in _tables.values)
        if (!entry.access.isEditable) ...entry.definition.footprint,
    ],
  );
  Uint8List _working;
  final List<_HistoryEntry> _undo = [];
  final List<_HistoryEntry> _redo = [];

  RomWorkspace._(
    this._tables, {
    required this.original,
    required this.manifest,
    required this.definition,
    required this.profile,
    required this._checksum,
    required this._inheritedBlockers,
    required this._editAncestryUnverified,
    required this.compatibility,
  }) : _working = original.toBytes();

  /// Opens a workspace. Never throws for a mismatched document: a mismatch
  /// is recorded in [compatibility] and lowers the access tier of every
  /// table it leaves unestablished.
  ///
  /// [registry] must be the active registry that owns [profile]. For a saved
  /// image, [sourceExport] supplies the issued manifest, edit record and
  /// cumulative review blockers. A serialized manifest alone has no receipt.
  factory RomWorkspace.open({
    required RomImage original,
    RomBackupManifest? manifest,
    ResolvedRomDefinition? definition,
    EcuProfile? profile,
    EcuProfileRegistry? registry,
    ChecksumTableLayout? checksumLayout,
    RomExported? sourceExport,
  }) {
    manifest ??= sourceExport?.manifest;
    final definitionVerdict = definition == null
        ? DefinitionCompatibility.noDefinition
        : switch (definition.matchesImage(original.bytes)) {
            ImageMatchVerdict.match
                when definition.identity.ramOffsetFor(original.length) != 0 =>
              DefinitionCompatibility.sizeMismatch,
            ImageMatchVerdict.match => DefinitionCompatibility.match,
            ImageMatchVerdict.sizeMismatch =>
              DefinitionCompatibility.sizeMismatch,
            ImageMatchVerdict.idMismatch => DefinitionCompatibility.idMismatch,
            ImageMatchVerdict.notCheckable =>
              DefinitionCompatibility.notCheckable,
          };
    var manifestVerdict = ManifestCompatibility.noManifest;
    int? mismatchOffset;
    if (manifest != null) {
      try {
        manifest.validateAgainst(original);
        manifestVerdict = ManifestCompatibility.validated;
      } on RomManifestImageMismatch catch (mismatch) {
        mismatchOffset = mismatch.offset;
        manifestVerdict = switch (mismatch.reason) {
          RomManifestImageMismatchReason.lengthMismatch =>
            ManifestCompatibility.lengthMismatch,
          RomManifestImageMismatchReason.shaMismatch =>
            ManifestCompatibility.shaMismatch,
          RomManifestImageMismatchReason.fillByteMismatch =>
            ManifestCompatibility.fillByteMismatch,
        };
      }
    }
    final validated = manifestVerdict == ManifestCompatibility.validated;
    final reference = validated ? manifest?.profile : null;
    final profileVerdict = switch (profile) {
      null => ProfileCompatibility.noProfile,
      _ when profile.romGeometry.totalSize != original.length =>
        ProfileCompatibility.lengthMismatch,
      _ when reference == null => ProfileCompatibility.lengthMatchesGeometry,
      _
          when reference.profileId == profile.profileId &&
              reference.revision == profile.revision &&
              reference.canonicalHash == profile.canonicalHash =>
        ProfileCompatibility.referenceMatches,
      _ => ProfileCompatibility.referenceMismatch,
    };
    final offlineEdit = profile == null
        ? null
        : evaluateOfflineEdit(
            registry: registry ?? EcuProfileRegistry.fromJsonStrings(const []),
            profile: profile,
          );
    final compatibility = WorkspaceCompatibility._(
      definition: definitionVerdict,
      profile: profileVerdict,
      manifest: manifestVerdict,
      manifestMismatchOffset: mismatchOffset,
      offlineEdit: offlineEdit,
    );
    final internalId = definitionVerdict == DefinitionCompatibility.match
        ? definition!.identity.internalIdInterval
        : null;
    final checksum = _WorkspaceChecksum.resolve(
      supplied: checksumLayout,
      definition: definition,
      profile: profile,
      registry: registry,
      manifest: manifest,
      compatibility: compatibility,
      original: original,
    );
    final tables = <String, WorkspaceTable>{};
    if (definition != null) {
      for (final table in definition.tables) {
        // A name is the only handle a caller has, so a second table of the
        // same name could never be told apart from the first.
        tables.putIfAbsent(
          table.name,
          () => WorkspaceTable._(
            table,
            _accessFor(
              table,
              imageLength: original.length,
              compatibility: compatibility,
              profile: profile,
              manifest: manifest,
              checksumFootprints: checksum.footprints,
              checksumDeclaration:
                  definition.format == DefinitionFormat.romRaider &&
                  ChecksumTableLayout.isDeclaration(table),
              internalId: internalId,
            ),
          ),
        );
      }
    }
    // Two exports can have identical file hashes and serialized metadata
    // while their edit permissions differ. Only the issued manifest binds
    // these bytes to this particular immutable edit record and verdict.
    final issued =
        sourceExport != null &&
        validated &&
        identical(manifest, sourceExport.manifest) &&
        manifest!.origin == RomImageOrigin.editedExport &&
        sourceExport.report.exportSha256 == original.sha256 &&
        sourceExport.report.originalSha256 == manifest.parentImageSha256;
    final linked =
        issued &&
        !sourceExport.report.tableChangesTruncated &&
        !sourceExport.report.changedIntervalsTruncated &&
        sourceExport.parentManifest != null &&
        sourceExport.parentManifest!.imageSha256 ==
            sourceExport.report.originalSha256;
    final isEdited = manifest?.origin == RomImageOrigin.editedExport;
    return RomWorkspace._(
      tables,
      original: original,
      manifest: manifest,
      definition: definition,
      profile: profile,
      checksum: checksum,
      inheritedBlockers: issued
          ? sourceExport.flashEligibility.blockers
          : const [],
      editAncestryUnverified: (isEdited || sourceExport != null) && !linked,
      compatibility: compatibility,
    );
  }

  static TableAccess _accessFor(
    TableDefinition table, {
    required int imageLength,
    required WorkspaceCompatibility compatibility,
    required EcuProfile? profile,
    required RomBackupManifest? manifest,
    required List<AddressInterval> checksumFootprints,
    required bool checksumDeclaration,
    required AddressInterval? internalId,
  }) {
    final footprint = table.footprint;
    final unavailable = <TableAccessReason>{
      ...switch (table.resolution) {
        TableResolution.resolved => const <TableAccessReason>[],
        TableResolution.unresolved => const [
          TableAccessReason.definitionUnresolved,
        ],
        TableResolution.unsupported => const [
          TableAccessReason.definitionUnsupported,
        ],
        TableResolution.invalid => const [TableAccessReason.definitionInvalid],
      },
      if (footprint.any((interval) => interval.end > imageLength))
        TableAccessReason.footprintOutsideImage,
    };
    if (unavailable.isNotEmpty) {
      return TableAccess._(TableAccessTier.unavailable, _ordered(unavailable));
    }

    final mismatch = switch (compatibility.definition) {
      DefinitionCompatibility.match => null,
      DefinitionCompatibility.sizeMismatch =>
        TableAccessReason.definitionSizeMismatch,
      DefinitionCompatibility.idMismatch =>
        TableAccessReason.definitionIdMismatch,
      DefinitionCompatibility.notCheckable ||
      DefinitionCompatibility.noDefinition =>
        TableAccessReason.definitionNotCheckable,
    };
    if (mismatch != null) {
      return TableAccess._(TableAccessTier.unavailable, [mismatch]);
    }

    bool touches(AddressInterval region) =>
        footprint.any((interval) => interval.overlaps(region));
    final reasons = <TableAccessReason>{
      ...switch (table.writability) {
        TableWritability.writable => const <TableAccessReason>[],
        TableWritability.readOnlyNoInverse => const [
          TableAccessReason.scalingHasNoInverse,
        ],
        TableWritability.readOnlyInverseInvalid => const [
          TableAccessReason.scalingInverseInvalid,
        ],
        TableWritability.inverseInconsistent => const [
          TableAccessReason.scalingInverseInconsistent,
        ],
        TableWritability.notEditable => const [TableAccessReason.nothingToEdit],
      },
    };

    switch (compatibility.profile) {
      case ProfileCompatibility.noProfile:
        reasons.add(TableAccessReason.noProfile);
      case ProfileCompatibility.lengthMismatch:
        reasons.add(TableAccessReason.profileGeometryMismatch);
      case ProfileCompatibility.referenceMismatch:
        reasons.add(TableAccessReason.profileReferenceMismatch);
      case ProfileCompatibility.lengthMatchesGeometry ||
          ProfileCompatibility.referenceMatches:
        for (final region in profile!.romGeometry.regions) {
          if (!touches(region.interval)) continue;
          switch (region.kind) {
            case RomRegionKind.calibrationAndCode:
              break;
            case RomRegionKind.protected:
              reasons.add(TableAccessReason.overlapsProtectedRegion);
            case RomRegionKind.unreadableOverObd:
              reasons.add(TableAccessReason.overlapsUnreadableRegion);
            case RomRegionKind.checksumTable:
              reasons.add(TableAccessReason.overlapsChecksumRegion);
          }
        }
    }
    if (compatibility.offlineEdit?.allowed == false) {
      reasons.add(TableAccessReason.offlineEditDenied);
    }
    if (checksumDeclaration || checksumFootprints.any(touches)) {
      reasons.add(TableAccessReason.overlapsChecksumTable);
    }
    if (internalId != null && touches(internalId)) {
      reasons.add(TableAccessReason.overlapsInternalId);
    }
    switch (compatibility.manifest) {
      case ManifestCompatibility.noManifest:
        // No statement at all is the same as a statement of unknown
        // provenance, and that does not stop an offline edit: see below.
        break;
      case ManifestCompatibility.lengthMismatch ||
          ManifestCompatibility.shaMismatch ||
          ManifestCompatibility.fillByteMismatch:
        reasons.add(TableAccessReason.manifestDoesNotMatchImage);
      case ManifestCompatibility.validated:
        for (final segment in manifest!.coverage) {
          if (!touches(segment.interval)) continue;
          switch (segment.kind) {
            // Where real-looking bytes came from decides whether an export
            // may go to programming review (see
            // [FlashReviewBlocker.provenanceNotDeviceReadback]), not whether
            // a table of a matched definition may be edited on the phone.
            case RomCoverageKind.readFromEcu ||
                RomCoverageKind.unknownProvenance:
              break;
            case RomCoverageKind.syntheticFill:
              reasons.add(TableAccessReason.coverageSyntheticFill);
            case RomCoverageKind.notRead:
              reasons.add(TableAccessReason.coverageNotRead);
          }
        }
    }
    return reasons.isEmpty
        ? TableAccess._(TableAccessTier.editable, const [])
        : TableAccess._(TableAccessTier.viewOnly, _ordered(reasons));
  }

  static List<TableAccessReason> _ordered(Set<TableAccessReason> reasons) =>
      reasons.toList()..sort((a, b) => a.index - b.index);

  /// Every top-level table, in definition order.
  List<WorkspaceTable> get tables => List.unmodifiable(_tables.values);

  /// The table called [name], or null.
  WorkspaceTable? table(String name) => _tables[name];

  /// Tables grouped by definition category, groups in order of first
  /// appearance.
  List<TableCategoryGroup> tablesByCategory() {
    final groups = <String?, List<WorkspaceTable>>{};
    for (final table in _tables.values) {
      groups.putIfAbsent(table.definition.category, () => []).add(table);
    }
    return List.unmodifiable([
      for (final entry in groups.entries)
        TableCategoryGroup._(entry.key, entry.value),
    ]);
  }

  bool get canUndo => _undo.isNotEmpty;

  bool get canRedo => _redo.isNotEmpty;

  /// Edits that can still be undone. Never above [maxUndoDepth].
  int get undoDepth => _undo.length;

  int get redoDepth => _redo.length;

  /// [name] decoded from the working copy.
  TableView viewTable(String name) => _view(name, _working);

  /// [name] decoded from the original image, for before/after display.
  TableView viewOriginalTable(String name) => _view(name, original.bytes);

  TableView _view(String name, Uint8List bytes) {
    final entry = _tables[name];
    if (entry == null) {
      return const TableView._(TableViewStatus.unknownTable, null, null);
    }
    final decoded = _decode(entry, bytes);
    return decoded == null
        ? TableView._(TableViewStatus.unavailable, null, entry.access)
        : TableView._(TableViewStatus.ok, decoded, entry.access);
  }

  static DecodedTable? _decode(WorkspaceTable entry, Uint8List bytes) {
    if (entry.access.tier == TableAccessTier.unavailable) return null;
    try {
      return decodeTable(entry.definition, ByteData.sublistView(bytes));
    } on TableDecodeException {
      return null;
    }
  }

  /// Sets one cell of [table] to the engineering [value].
  ///
  /// [row] counts along the Y axis and [column] along the X axis. The value
  /// goes through the definition's own inverse expression; nothing is
  /// clamped. The result reports the raw number actually stored and what it
  /// decodes back to.
  CellEditResult editCell({
    required String table,
    required int row,
    required int column,
    required double value,
  }) {
    final entry = _tables[table];
    if (entry == null) {
      return const CellEditRejected._(CellEditRejection.unknownTable);
    }
    if (!entry.access.isEditable) {
      return CellEditRejected._(
        CellEditRejection.tableNotEditable,
        entry.access,
      );
    }
    final definition = entry.definition;
    final TableEdit edit;
    try {
      edit = TableEdit.build(definition, [
        CellChange(x: column, y: row, value: value),
      ], image: _working);
    } on TableEncodeException catch (refusal) {
      return CellEditRejected._(switch (refusal.reason) {
        TableEncodeFailure.cellOutOfRange => CellEditRejection.cellOutOfRange,
        TableEncodeFailure.nonFiniteInput => CellEditRejection.nonFinite,
        TableEncodeFailure.outsideDeclaredRange =>
          CellEditRejection.outOfDeclaredRange,
        TableEncodeFailure.outsideStorageRange =>
          CellEditRejection.outOfStorageRange,
        TableEncodeFailure.inverseFailed => CellEditRejection.inverseFailed,
        // The access tier already excludes these; if the definition module
        // still refuses, the table is not one to write to.
        TableEncodeFailure.imageMismatch ||
        TableEncodeFailure.notViewable ||
        TableEncodeFailure.readOnly => CellEditRejection.tableNotEditable,
        // One change was requested, so a duplicate is a builder defect.
        TableEncodeFailure.duplicateCell =>
          CellEditRejection.internalInconsistency,
      });
    }
    final footprint = definition.dataFootprint;
    if (footprint == null || edit.patches.length != 1) {
      return const CellEditRejected._(CellEditRejection.internalInconsistency);
    }
    final patch = edit.patches.single;
    final before = _cellBytes(patch.address, patch.bytes.length);
    if (before == null) {
      return const CellEditRejected._(CellEditRejection.internalInconsistency);
    }
    final write = AddressInterval(
      start: patch.address,
      length: patch.bytes.length,
    );
    if (!_canWrite(write)) {
      return const CellEditRejected._(
        CellEditRejection.overlapsNonEditableTable,
      );
    }
    if (_sameBytes(before, patch.bytes)) {
      return const CellEditRejected._(CellEditRejection.noChange);
    }
    final decodedBefore = _decode(entry, _working);
    if (!_commit(patch.address, patch.bytes, footprint)) {
      return const CellEditRejected._(CellEditRejection.internalInconsistency);
    }
    _undo.add(
      _HistoryEntry(
        table: table,
        row: row,
        column: column,
        address: patch.address,
        before: before,
        after: Uint8List.fromList(patch.bytes),
      ),
    );
    if (_undo.length > maxUndoDepth) _undo.removeAt(0);
    _redo.clear();
    final cellBefore = decodedBefore?.cellAt(column, row);
    final cellAfter = _decode(entry, _working)?.cellAt(column, row);
    return CellEditApplied._(
      table: table,
      row: row,
      column: column,
      requestedValue: value,
      rawBefore: cellBefore?.raw ?? double.nan,
      valueBefore: cellBefore?.value,
      rawStored: cellAfter?.raw ?? double.nan,
      valueStored: cellAfter?.value,
      bytes: write,
    );
  }

  /// Takes back the most recent edit that is still in the history.
  HistoryStepResult undo() => _step(_undo, _redo, restoreBefore: true);

  /// Applies again the edit most recently undone. A new [editCell] discards
  /// everything that could have been redone.
  HistoryStepResult redo() => _step(_redo, _undo, restoreBefore: false);

  HistoryStepResult _step(
    List<_HistoryEntry> from,
    List<_HistoryEntry> to, {
    required bool restoreBefore,
  }) {
    if (from.isEmpty) {
      return const HistoryStepResult._(
        outcome: HistoryStepOutcome.nothingToStep,
      );
    }
    final step = from.last;
    final entry = _tables[step.table];
    final footprint = entry?.definition.dataFootprint;
    if (entry == null || footprint == null) {
      return const HistoryStepResult._(
        outcome: HistoryStepOutcome.internalInconsistency,
      );
    }
    final cellBefore = _decode(entry, _working)?.cellAt(step.column, step.row);
    final bytes = restoreBefore ? step.before : step.after;
    if (!_commit(step.address, bytes, footprint)) {
      return const HistoryStepResult._(
        outcome: HistoryStepOutcome.internalInconsistency,
      );
    }
    from.removeLast();
    to.add(step);
    final cellNow = _decode(entry, _working)?.cellAt(step.column, step.row);
    return HistoryStepResult._(
      outcome: HistoryStepOutcome.applied,
      table: step.table,
      row: step.row,
      column: step.column,
      bytes: AddressInterval(start: step.address, length: bytes.length),
      rawBefore: cellBefore?.raw,
      valueBefore: cellBefore?.value,
      rawNow: cellNow?.raw,
      valueNow: cellNow?.value,
    );
  }

  Uint8List? _cellBytes(int address, int length) {
    if (address < 0 || length <= 0 || address + length > _working.length) {
      return null;
    }
    return Uint8List.fromList(
      Uint8List.sublistView(_working, address, address + length),
    );
  }

  static bool _sameBytes(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// Writes [bytes] at [address] unless that would change a byte outside
  /// [allowed]. The write goes to a candidate copy, which replaces the
  /// working copy only after the whole-image check: a refused write leaves
  /// nothing to roll back.
  bool _commit(int address, List<int> bytes, AddressInterval allowed) {
    if (address < 0 ||
        bytes.isEmpty ||
        address > _working.length - bytes.length) {
      return false;
    }
    final write = AddressInterval(start: address, length: bytes.length);
    if (!allowed.containsInterval(write) || !_canWrite(write)) return false;
    final candidate = Uint8List.fromList(_working)
      ..setRange(address, address + bytes.length, bytes);
    if (bytesChangedOutside(_working, candidate, allowed).isNotEmpty) {
      return false;
    }
    _working = candidate;
    return true;
  }

  bool _canWrite(AddressInterval write) {
    final index = _firstEndingAfter(_writableData, write.start);
    return index < _writableData.length &&
        _writableData[index].containsInterval(write);
  }

  /// Differing bytes between [original] and [other] outside [allowed].
  ({List<AddressInterval> intervals, int byteCount}) _outside(
    RomImage other,
    List<AddressInterval> allowed,
  ) {
    final rest = AddressInterval.gaps(original.extent, allowed);
    if (rest.isEmpty) return (intervals: const [], byteCount: 0);
    final comparison = compareImages(original, other, restrictTo: rest);
    return (
      intervals: comparison.differingIntervals,
      byteCount: comparison.differingByteCount,
    );
  }

  /// Compares the working copy with the original and attributes every
  /// differing byte to the tables it belongs to.
  RomWorkspaceDiff diff() => diffAgainst(RomImage.fromBytes(_working));

  /// Reviews another image against the original under the same ownership
  /// map. This read-only comparison can also describe bytes no edit may write.
  RomWorkspaceDiff diffAgainst(RomImage other) {
    if (other.length != original.length) {
      throw RomRangeError(
        offset: 0,
        width: math.max(original.length, other.length),
        imageLength: math.min(original.length, other.length),
      );
    }
    final comparison = compareImages(original, other);
    final runs = comparison.differingIntervals;
    final owners = [for (final _ in runs) <String>[]];
    final stray = _outside(other, _writableData);
    final cellChanges = <CellDelta>[];
    final changedTables = <String>[];
    var cellChangesTruncated = false;
    final before = original.bytes;
    final after = other.bytes;

    if (comparison.differingByteCount > 0 &&
        compatibility.definition == DefinitionCompatibility.match) {
      for (final entry in _tables.values) {
        var changed = false;
        var dataChanged = false;
        final data = entry.definition.dataFootprint;
        for (final footprint in entry.definition.footprint) {
          var touched = false;
          for (
            var i = _firstEndingAfter(runs, footprint.start);
            i < runs.length && runs[i].start < footprint.end;
            i++
          ) {
            if (owners[i].lastOrNull != entry.name) owners[i].add(entry.name);
            touched = true;
          }
          // Diagnostics cap the displayed runs. Keep ownership exact beyond
          // that cap, including the in-image part of an unavailable table.
          if (!touched && comparison.differingIntervalsTruncated) {
            final start = footprint.start.clamp(runs.last.end, before.length);
            final end = footprint.end.clamp(0, before.length);
            for (var i = start; i < end; i++) {
              if (before[i] != after[i]) {
                touched = true;
                break;
              }
            }
          }
          if (touched) {
            changed = true;
            if (footprint == data) dataChanged = true;
          }
        }
        if (changed) changedTables.add(entry.name);
        if (!dataChanged ||
            data == null ||
            entry.access.tier == TableAccessTier.unavailable) {
          continue;
        }
        final size = entry.definition.storageType!.byteSize;
        final sizeX = entry.definition.sizeX!;
        DecodedTable? decodedBefore;
        DecodedTable? decodedAfter;
        for (var cell = 0; cell * size < data.length; cell++) {
          final offset = data.start + cell * size;
          var differs = false;
          for (var i = offset; i < offset + size; i++) {
            if (before[i] != after[i]) differs = true;
          }
          if (!differs) continue;
          if (cellChanges.length >= maxReportedCellChanges) {
            cellChangesTruncated = true;
            break;
          }
          decodedBefore ??= _decode(entry, before);
          decodedAfter ??= _decode(entry, after);
          if (decodedBefore == null || decodedAfter == null) break;
          final cellBefore = decodedBefore.cells[cell];
          final cellAfter = decodedAfter.cells[cell];
          cellChanges.add(
            CellDelta._(
              table: entry.name,
              row: cell ~/ sizeX,
              column: cell % sizeX,
              rawBefore: cellBefore.raw,
              valueBefore: cellBefore.value,
              rawAfter: cellAfter.raw,
              valueAfter: cellAfter.value,
            ),
          );
        }
      }
    }
    return RomWorkspaceDiff._(
      intervals: [
        for (var i = 0; i < runs.length; i++)
          AttributedInterval._(runs[i], owners[i]),
      ],
      intervalsTruncated: comparison.differingIntervalsTruncated,
      differingByteCount: comparison.differingByteCount,
      unattributed: stray.intervals,
      unattributedByteCount: stray.byteCount,
      cellChanges: cellChanges,
      cellChangesTruncated: cellChangesTruncated,
      changedTables: changedTables,
    );
  }

  /// Verifies every declared checksum table of the working copy.
  ///
  /// Without a layout the answer is
  /// [WorkspaceChecksumState.unknownLayout]: the table is never located by
  /// scanning, because a recompute against a guessed table writes into
  /// calibration bytes.
  WorkspaceChecksumStatus checksumStatus() {
    final refusal = _checksum.refusal;
    if (refusal != null) {
      return WorkspaceChecksumStatus._(switch (refusal) {
        RomExportRefusal.checksumTableOutOfBounds =>
          WorkspaceChecksumState.tableOutOfBounds,
        RomExportRefusal.checksumDestinationConflict ||
        RomExportRefusal.coverageContradicted =>
          WorkspaceChecksumState.destinationConflict,
        _ => WorkspaceChecksumState.layoutUnconfirmed,
      });
    }
    if (checksumLayouts.isEmpty) {
      return const WorkspaceChecksumStatus._(
        WorkspaceChecksumState.unknownLayout,
      );
    }
    try {
      final image = RomImage.fromBytes(_working);
      return WorkspaceChecksumStatus._(
        WorkspaceChecksumState.reported,
        List.unmodifiable([
          for (final layout in checksumLayouts)
            verifyChecksumTable(image, layout),
        ]),
      );
    } on RomChecksumRefusal {
      return const WorkspaceChecksumStatus._(
        WorkspaceChecksumState.tableOutOfBounds,
      );
    }
  }

  /// Produces a new image and manifest from the working copy.
  ///
  /// The workspace is not changed by exporting and can go on being edited.
  /// [capturedAt] is a zoned ISO-8601 instant supplied by the caller; engine
  /// code has no clock.
  RomExportResult export({
    required String capturedAt,
    required RomToolInfo tool,
  }) {
    final refusal = _checksum.refusal;
    if (refusal != null) return RomExportRefused._(refusal);
    final working = RomImage.fromBytes(_working);
    final changes = diffAgainst(working);
    if (changes.unattributedByteCount != 0) {
      return const RomExportRefused._(RomExportRefusal.unattributedChanges);
    }
    // Not one differing byte: hand back the original object, so "unchanged"
    // is identity and not merely an equal hash.
    var image = changes.isEmpty ? original : working;
    final checksumChanges = <ChecksumEntryChange>[];
    var allEntriesOk = checksumLayouts.isNotEmpty;
    try {
      for (final layout in checksumLayouts) {
        final recomputed = recomputeChecksumTable(
          image,
          layout,
          baseline: original,
        );
        image = recomputed.image;
        checksumChanges.addAll(recomputed.changed);
      }
      // Verify all reports on the exact bytes being exported.
      for (final layout in checksumLayouts) {
        final entries = verifyChecksumTable(image, layout).entries;
        if (entries.length != layout.entryCount) {
          return const RomExportRefused._(
            RomExportRefusal.checksumEntryNotComputable,
          );
        }
        for (final entry in entries) {
          switch (entry.status) {
            case ChecksumEntryStatus.ok:
              if (entry.summedInterval == null) allEntriesOk = false;
            case ChecksumEntryStatus.disabled:
              allEntriesOk = false;
            case ChecksumEntryStatus.skipped ||
                ChecksumEntryStatus.notEvaluated ||
                ChecksumEntryStatus.mismatch ||
                ChecksumEntryStatus.malformedRange ||
                ChecksumEntryStatus.overlapsTable:
              return RomExportRefused._(
                RomExportRefusal.checksumEntryNotComputable,
                checksumEntry: entry,
              );
          }
        }
      }
    } on RomChecksumRefusal catch (refusal) {
      return RomExportRefused._(
        _checksumRefusal(refusal.reason),
        checksumEntry: refusal.entry,
      );
    }
    if (compatibility.definition == DefinitionCompatibility.match &&
        definition!.matchesImage(image.bytes) != ImageMatchVerdict.match) {
      return const RomExportRefused._(
        RomExportRefusal.exportIdentificationMismatch,
      );
    }
    // Checked again on the bytes that actually leave: table data plus the
    // value fields the recompute reported, and nothing else.
    final stray = _outside(image, [
      ..._writableData,
      for (final change in checksumChanges)
        AddressInterval(start: change.valueAddress, length: 4),
    ]);
    if (stray.byteCount != 0) {
      return const RomExportRefused._(RomExportRefusal.unattributedChanges);
    }

    final source = manifest;
    final validated = compatibility.manifest == ManifestCompatibility.validated;
    final RomBackupManifest exportManifest;
    try {
      exportManifest = RomBackupManifest.forEditedExport(
        image: image,
        parent: original,
        parentManifest: validated ? source : null,
        tool: tool,
        capturedAt: capturedAt,
      );
    } on RomManifestRejected catch (rejection) {
      return RomExportRefused._(
        RomExportRefusal.manifestRejected,
        manifestRejection: rejection.reason,
      );
    } on RomManifestImageMismatch {
      return const RomExportRefused._(RomExportRefusal.coverageContradicted);
    }

    final total = compareImages(original, image);
    final everyChangedTableEditable = changes.changedTables.every(
      (name) => _tables[name]?.access.isEditable ?? false,
    );
    return RomExported._(
      image: image,
      manifest: exportManifest,
      parentManifest: validated ? source : null,
      report: RomEditReport._(
        tableChanges: changes.cellChanges,
        tableChangesTruncated: changes.cellChangesTruncated,
        checksumEntriesChanged: checksumChanges,
        changedIntervals: total.differingIntervals,
        changedIntervalsTruncated: total.differingIntervalsTruncated,
        changedByteCount: total.differingByteCount,
        originalSha256: original.sha256,
        exportSha256: image.sha256,
      ),
      checksumsNotUpdated: checksumLayouts.isEmpty,
      flashEligibility: FlashReviewEligibility._(
        {
          ..._inheritedBlockers,
          ...flashReviewBlockers(
            profile: compatibility.profile,
            definition: compatibility.definition,
            manifest: compatibility.manifest,
            editAncestryUnverified: _editAncestryUnverified,
            offlineEditDenied: compatibility.offlineEdit?.allowed == false,
            syntheticProfile: profile?.isSynthetic ?? false,
            checksumLayoutSupplied: checksumLayouts.isNotEmpty,
            allChecksumEntriesOk: allEntriesOk,
            unattributedByteCount: stray.byteCount,
            everyChangedTableEditable: everyChangedTableEditable,
          ),
        }.toList()..sort((a, b) => a.index.compareTo(b.index)),
      ),
    );
  }
}
