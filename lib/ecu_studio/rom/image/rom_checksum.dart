library;

// Subaru/Denso 32-bit checksum table: verify, and recompute after an edit.
//
// Shared model: the table is a run of 12-byte entries `{start, end, value}`,
// each a big-endian u32. For an entry, big-endian 32-bit words of its range
// are added modulo 2^32 and `value` must equal `0x5AA5A55A - sum` modulo
// 2^32.
//
// Three upstream tools implement this and they do NOT read a table the same
// way: they differ in which words a range selects, in whether and how an
// address offset applies, and in what counts as a disabled slot. One image
// can verify under one reading and fail under another, so the reading is
// never chosen here. The caller declares it as a [ChecksumConvention] and
// every result is computed under that convention only.
//
// Logic re-implemented (not copied) from, with the lines each rule rests on
// cited at the convention classes below:
//  * RomRaider/RomRaider@9ee89f863c653105c673c694216128b8a426c352,
//    `src/main/java/com/romraider/maps/RomChecksum.java` (GPL-2.0-or-later).
//  * miikasyvanen/FastECU@7361fafc6583ed0772b2c8e5b3a10bcbad09d590,
//    `modules/checksum/checksum_ecu_subaru_denso_sh7xxx.cpp` (GPL-3.0).
//  * firefighter-19/tuneforge@2c384000883c9ec84e8834e1973208faa2616b30,
//    `crates/tuneforge-rom/src/checksum/subaru_classic.rs`
//    (GPL-2.0-or-later).
//
// Refused under every convention, because no upstream defines a result for
// it: a summed word outside the image (the upstreams read out of bounds or
// raise an error) and a summed range that includes bytes of the table itself
// (the upstreams then disagree with their own recompute order).

import 'dart:typed_data';

import '../../core/address_interval.dart';
import '../../identity/ecu_profile.dart';
import '../../identity/ecu_profile_registry.dart';
import '../../identity/operation_eligibility.dart';
import '../definition/rom_definition.dart';
import 'rom_backup_manifest.dart';
import 'rom_image.dart';

/// The total every summed range plus its stored value must reach.
const int checksumTarget = 0x5AA5A55A;

/// Size of one `{start, end, value}` entry.
const int checksumEntryLength = 12;

const int _mask32 = 0xFFFFFFFF;
const int _two32 = 0x100000000;

/// How one upstream tool reads a checksum table.
///
/// Declared by the caller from an ECU profile that has established which
/// tool's reading the ROM family follows. It is never inferred from the
/// image: a table that happens to verify under a reading is not evidence
/// that the reading is the right one.
sealed class ChecksumConvention {
  const ChecksumConvention();
}

/// The reading of RomRaider's `RomChecksum.java`.
///
///  * Range words: `for (i = startAddr; i < endAddr; i += 4)` sums a full
///    word at every `i` (:103, :112). An `end` that is not a whole number of
///    words past `start` still takes the word that straddles it. A range with
///    `end <= start` sums nothing and requires the constant.
///  * Offset: [ramOffset] is subtracted from both entry fields (:60-61,
///    :80-81), except for a slot whose fields are both zero (:54-58,
///    :75-79, decided per slot). RomRaider also subtracts it from the table's
///    own address (:50, :67). Supply the definition's storage address;
///    [ChecksumTableLayout.interval] returns its translated file interval.
///  * Disabled: when the first slot is `{0, 0, 0x5AA5A55A}` after
///    translation, validation stops and reports every checksum disabled
///    (:82-87). Later zero slots are ordinary empty ranges that require the
///    constant.
final class RomRaiderChecksumConvention extends ChecksumConvention {
  /// The definition's RAM offset. Zero when the family has none.
  final int ramOffset;

  const RomRaiderChecksumConvention({required this.ramOffset});

  @override
  bool operator ==(Object other) =>
      other is RomRaiderChecksumConvention && ramOffset == other.ramOffset;

  @override
  int get hashCode => Object.hash(RomRaiderChecksumConvention, ramOffset);

  @override
  String toString() => 'RomRaiderChecksumConvention(ramOffset: $ramOffset)';
}

/// The reading of FastECU's `checksum_ecu_subaru_denso_sh7xxx.cpp`.
///
///  * Range words: `for (j = lo; j < hi; j += 4)` sums a full word at every
///    `j` (:62), as RomRaider does.
///  * Offset: [offset] is added to both entry fields modulo 2^32 (:47-48)
///    and not to the table address (:29). The first slot whose fields are
///    both zero sets the offset to zero for itself and for every slot after
///    it (:43-46).
///  * Disabled: a first slot that is `{0, 0, 0x5AA5A55A}` after translation
///    ends the whole run with no change (:49-54).
///  * Skip rule: a range is summed only when both translated addresses are
///    non-zero and the stored value is not the constant (:60). Otherwise the
///    slot requires the constant, so a slot already storing the constant
///    verifies whatever its range holds.
final class FastEcuChecksumConvention extends ChecksumConvention {
  /// The signed amount FastECU adds to entry fields. Zero when the flash
  /// method passes none.
  final int offset;

  const FastEcuChecksumConvention({required this.offset});

  @override
  bool operator ==(Object other) =>
      other is FastEcuChecksumConvention && offset == other.offset;

  @override
  int get hashCode => Object.hash(FastEcuChecksumConvention, offset);

  @override
  String toString() => 'FastEcuChecksumConvention(offset: $offset)';
}

/// The reading of tuneforge's `subaru_classic.rs`.
///
///  * Range words: `end` is the address of the last byte; the loop is
///    `while i + 4 <= e + 1` (:103), so bytes after the last whole word are
///    ignored.
///  * Offset: none.
///  * Errors: `end` at or past the image length, or `start > end` (:95).
///  * Disabled: every slot whose fields are both zero, whatever its value,
///    and only that slot (:45, :63).
final class TuneforgeChecksumConvention extends ChecksumConvention {
  const TuneforgeChecksumConvention();

  @override
  bool operator ==(Object other) => other is TuneforgeChecksumConvention;

  @override
  int get hashCode => (TuneforgeChecksumConvention).hashCode;

  @override
  String toString() => 'TuneforgeChecksumConvention()';
}

/// Why a checksum operation was refused outright.
enum RomChecksumRefusalReason {
  /// The matched documents do not establish this layout for this baseline.
  layoutUnconfirmed,
  destinationConflict,
  coverageContradicted,

  /// The layout itself is not usable (negative address, entry count outside
  /// `1..ChecksumTableLayout.maxEntryCount`, offset outside 32 bits).
  invalidLayout,

  /// The table does not lie inside the image.
  tableOutOfBounds,

  /// An entry is malformed or overlaps the table under the declared
  /// convention, so no value can be stated for it.
  entryNotComputable,

  /// Recompute only: the pre-edit and edited images differ in length.
  baselineLengthMismatch,

  /// Recompute only: the edit changed bytes of the checksum table itself.
  /// The table is then no longer the one that was shown to be consistent.
  tableChangedByEdit,

  /// Recompute only: the pre-edit table does not verify under the declared
  /// convention but does under another upstream reading. The declaration is
  /// wrong for this image; rewriting would damage a valid table.
  conventionMismatch,

  /// Recompute only: the pre-edit table does not verify under the declared
  /// convention, nor under any other reading tried. Which entries the edit
  /// invalidated cannot be told apart from ones that were already wrong.
  baselineNotConsistent,
}

/// A checksum operation that was not carried out.
final class RomChecksumRefusal implements Exception {
  final RomChecksumRefusalReason reason;

  /// The first entry at fault, when one entry is.
  final ChecksumEntryReport? entry;

  const RomChecksumRefusal(this.reason, [this.entry]);

  @override
  String toString() =>
      'RomChecksumRefusal($reason'
      '${entry == null ? '' : ', entry ${entry!.index}: ${entry!.status}'})';
}

/// Where the checksum table is, how many entries it has and how to read it.
///
/// A caller-specified layout supports inspection. Recompute requires a layout
/// issued by [ChecksumTableLayout.allFromMatchedDefinition] or its
/// single-table factory for the same baseline.
final class ChecksumTableLayout {
  /// Bounds the entry loop.
  static const int maxEntryCount = 64;

  /// Definition storage address for RomRaider; file offset for FastECU and tuneforge.
  final int tableAddress;
  final int entryCount;
  final ChecksumConvention convention;
  final ({
    String sha256,
    ResolvedRomDefinition definition,
    List<AddressInterval> tables,
  })?
  _binding;

  static const _unconfirmed = RomChecksumRefusal(
    RomChecksumRefusalReason.layoutUnconfirmed,
  );

  /// Throws [RomChecksumRefusal] with
  /// [RomChecksumRefusalReason.invalidLayout].
  ChecksumTableLayout({
    required int tableAddress,
    required int entryCount,
    required ChecksumConvention convention,
  }) : this._(
         tableAddress: tableAddress,
         entryCount: entryCount,
         convention: convention,
       );

  ChecksumTableLayout._({
    this._binding,
    required this.tableAddress,
    required this.entryCount,
    required this.convention,
  }) {
    final offset = switch (convention) {
      RomRaiderChecksumConvention(:final ramOffset) => ramOffset,
      FastEcuChecksumConvention(:final offset) => offset,
      TuneforgeChecksumConvention() => 0,
    };
    final physical = _fileAddress;
    if (tableAddress < 0 ||
        entryCount < 1 ||
        entryCount > maxEntryCount ||
        tableAddress > _mask32 ||
        physical < 0 ||
        physical % 4 != 0 ||
        physical + entryCount * checksumEntryLength >
            AddressInterval.maxAddress + 1 ||
        offset < -0x80000000 ||
        offset > 0x7fffffff) {
      throw const RomChecksumRefusal(RomChecksumRefusalReason.invalidLayout);
    }
  }

  /// Binds a definition with exactly one checksum table.
  factory ChecksumTableLayout.fromMatchedDefinition({
    required RomImage baseline,
    required ResolvedRomDefinition definition,
    required EcuProfile profile,
    required EcuProfileRegistry registry,
    RomBackupManifest? manifest,
    ChecksumTableLayout? requested,
  }) {
    return allFromMatchedDefinition(
          baseline: baseline,
          definition: definition,
          profile: profile,
          registry: registry,
          manifest: manifest,
          requested: requested,
        ).singleOrNull ??
        (throw _unconfirmed);
  }

  /// Binds every declaration together, in definition order. A supplied
  /// single-table layout must describe the entire set. Profile reservations
  /// constrain the destinations but cannot supply a missing table or count.
  static List<ChecksumTableLayout> allFromMatchedDefinition({
    required RomImage baseline,
    required ResolvedRomDefinition definition,
    required EcuProfile profile,
    required EcuProfileRegistry registry,
    RomBackupManifest? manifest,
    ChecksumTableLayout? requested,
  }) {
    if (definition.format != DefinitionFormat.romRaider ||
        definition.matchesImage(baseline.bytes) != ImageMatchVerdict.match ||
        definition.identity.ramOffsetFor(baseline.length) != 0 ||
        profile.romGeometry.totalSize != baseline.length ||
        !evaluateOfflineEdit(profile: profile, registry: registry).allowed) {
      throw _unconfirmed;
    }
    try {
      manifest?.validateAgainst(baseline);
    } on RomManifestImageMismatch {
      throw _unconfirmed;
    }
    final ref = manifest?.profile;
    if (ref != null &&
        (ref.profileId != profile.profileId ||
            ref.revision != profile.revision ||
            ref.canonicalHash != profile.canonicalHash)) {
      throw _unconfirmed;
    }
    final extents = <TableDefinition, AddressInterval>{};
    final names = <String>{};
    for (final table in definition.tables.where(isDeclaration)) {
      if (!names.add(table.name.toLowerCase())) throw _unconfirmed;
      extents[table] = _declaredExtent(table);
    }
    // A leaf that names no checksum cannot authorize writes from its base.
    if (!extents.keys.any((table) => table.lastDefinitionId == definition.id)) {
      throw _unconfirmed;
    }
    final intervals = extents.values.toList()..sort();
    for (var i = 1; i < intervals.length; i++) {
      if (intervals[i - 1].overlaps(intervals[i])) throw _unconfirmed;
    }
    final binding = (
      sha256: baseline.sha256,
      definition: definition,
      tables: List<AddressInterval>.unmodifiable(intervals),
    );
    final layouts = [
      for (final bytes in extents.values)
        ChecksumTableLayout._(
          tableAddress: bytes.start,
          entryCount: bytes.length ~/ checksumEntryLength,
          convention: const RomRaiderChecksumConvention(ramOffset: 0),
          binding: binding,
        ),
    ];
    for (final layout in layouts) {
      _checkTableInside(baseline, layout);
    }
    if (requested != null) {
      _checkTableInside(baseline, requested);
      final layout = layouts.singleOrNull;
      if (layout == null ||
          requested.tableAddress != layout.tableAddress ||
          requested.entryCount != layout.entryCount ||
          requested.convention != layout.convention) {
        throw _unconfirmed;
      }
    }
    final regions = profile.romGeometry.regions;
    _checkReservations(intervals, regions, boundProfile: ref != null);
    final destinations = [
      for (final bytes in intervals)
        for (
          var slot = bytes.start;
          slot < bytes.end;
          slot += checksumEntryLength
        )
          AddressInterval(start: slot + 8, length: 4),
    ];
    bool touches(AddressInterval region) =>
        _overlapsSorted(destinations, region);
    if (touches(definition.identity.internalIdInterval!) ||
        regions.any(
          (r) =>
              (r.kind == RomRegionKind.protected ||
                  r.kind == RomRegionKind.unreadableOverObd) &&
              touches(r.interval),
        ) ||
        definition.tables.any(
          (t) => !extents.containsKey(t) && t.footprint.any(touches),
        )) {
      throw const RomChecksumRefusal(
        RomChecksumRefusalReason.destinationConflict,
      );
    }
    // A collision with another axis can also be in the header of a slot.
    // Its declaration still cannot authorize a write.
    if (extents.keys.any(
      (t) => t.issues.any(
        (issue) => issue.code == TableIssueCode.dataOverlapsAxis,
      ),
    )) {
      throw _unconfirmed;
    }
    if (manifest != null &&
        manifest.coverage.any(
          (s) =>
              (s.kind == RomCoverageKind.notRead ||
                  s.kind == RomCoverageKind.syntheticFill) &&
              touches(s.interval),
        )) {
      throw const RomChecksumRefusal(
        RomChecksumRefusalReason.coverageContradicted,
      );
    }
    return List.unmodifiable(layouts);
  }

  static AddressInterval _declaredExtent(TableDefinition table) {
    final bytes = table.dataFootprint;
    final isSwitch = table.kind == TableKind.switchTable;
    if (table.storageType != StorageType.uint8 ||
        (!isSwitch && table.name.toLowerCase() != 'checksum fix') ||
        table.issues.any(
          (issue) =>
              issue.code != TableIssueCode.dataOverlapsAxis &&
              !(isSwitch && issue.code == TableIssueCode.unsupportedKind),
        ) ||
        table.kind?.isAxis != false ||
        table.xAxis != null ||
        table.yAxis != null ||
        bytes == null ||
        bytes.start % 4 != 0 ||
        bytes.length % checksumEntryLength != 0 ||
        bytes.length ~/ checksumEntryLength > maxEntryCount) {
      throw _unconfirmed;
    }
    return bytes;
  }

  static void _checkReservations(
    List<AddressInterval> tables,
    List<RomRegion> regions, {
    required bool boundProfile,
  }) {
    final reservations = regions.where(
      (r) => r.kind == RomRegionKind.checksumTable,
    );
    if (reservations.isEmpty) return;
    var next = 0;
    for (final region in reservations) {
      final reserved = region.interval;
      var covered = 0;
      while (next < tables.length && reserved.containsInterval(tables[next])) {
        covered += tables[next++].length;
      }
      if (covered == 0 ||
          (boundProfile &&
              reserved.length % checksumEntryLength == 0 &&
              covered != reserved.length)) {
        throw _unconfirmed;
      }
    }
    if (next != tables.length) throw _unconfirmed;
  }

  static bool isDeclaration(TableDefinition table) =>
      isRomRaiderChecksumName(table.name);

  int get _fileAddress => switch (convention) {
    RomRaiderChecksumConvention(:final ramOffset) =>
      (tableAddress - ramOffset).toSigned(32),
    _ => tableAddress,
  };

  /// The bytes the table occupies.
  AddressInterval get interval => AddressInterval(
    start: _fileAddress,
    length: entryCount * checksumEntryLength,
  );
}

/// Both the bound tables and their value slots are sorted and disjoint.
bool _overlapsSorted(List<AddressInterval> ranges, AddressInterval query) {
  var low = 0;
  var high = ranges.length;
  while (low < high) {
    final mid = (low + high) ~/ 2;
    if (ranges[mid].end <= query.start) {
      low = mid + 1;
    } else {
      high = mid;
    }
  }
  return low < ranges.length && ranges[low].start < query.end;
}

/// Signed amount a convention adds to an entry field to get a file offset.
int _shiftOf(ChecksumConvention convention) => switch (convention) {
  RomRaiderChecksumConvention(:final ramOffset) => -ramOffset,
  FastEcuChecksumConvention(:final offset) => offset,
  TuneforgeChecksumConvention() => 0,
};

/// State of one table entry under the declared convention.
enum ChecksumEntryStatus {
  /// The stored value is the one the convention requires.
  ok,

  /// The convention requires a different value.
  mismatch,

  /// The convention treats the slot as switched off.
  disabled,

  /// The convention summed no words in this active slot.
  skipped,

  /// The range cannot be summed; see [ChecksumEntryReport.rangeDefect].
  malformedRange,

  /// The range includes bytes of the checksum table itself.
  overlapsTable,

  /// The convention stops at a disabled first slot and never looks at this
  /// one. Nothing is known about it.
  notEvaluated,
}

/// Meaning of an end field under the declared checksum convention.
enum ChecksumEndForm { onePastLastByte, lastByte }

/// What is wrong with a malformed range.
enum ChecksumRangeDefect {
  /// `start > end` under [TuneforgeChecksumConvention], which raises an
  /// error there. The other conventions define such a range as empty.
  emptyOrInverted,

  startNotWordAligned,

  /// Kept for readers of historical reports. Explicit conventions define the tail.
  endNotOnWordBoundary,

  /// A summed word, or an address the convention requires to be inside the
  /// image, lies outside it.
  outOfBounds,
}

/// Verification detail for one entry.
final class ChecksumEntryReport {
  final int index;

  /// File offset of the entry; its value field is 8 bytes further.
  final int entryAddress;

  /// The `start` field as stored, before any offset.
  final int start;

  /// The `end` field as stored, before any offset.
  final int end;
  final int storedValue;
  final ChecksumEntryStatus status;

  /// Set exactly for [ChecksumEntryStatus.malformedRange].
  final ChecksumRangeDefect? rangeDefect;
  final ChecksumEndForm? endForm;

  /// The file bytes the convention sums. Null when it sums none: disabled,
  /// not evaluated, malformed, an empty range, or FastECU's skip rule.
  final AddressInterval? summedInterval;

  /// The value the convention requires. Set for [ChecksumEntryStatus.ok] and
  /// [ChecksumEntryStatus.mismatch] only.
  final int? expectedValue;

  const ChecksumEntryReport._({
    required this.index,
    required this.entryAddress,
    required this.start,
    required this.end,
    required this.storedValue,
    required this.status,
    this.rangeDefect,
    this.endForm,
    this.summedInterval,
    this.expectedValue,
  });

  int get valueAddress => entryAddress + 8;
}

/// Summary of a whole table.
enum ChecksumTableVerdict {
  /// At least one entry is active and every active entry verifies.
  ///
  /// This means the image agrees with its own checksum table under the
  /// declared convention and nothing more. It is not evidence that the image
  /// is safe, authentic or stock: anyone who edits a ROM can recompute the
  /// table.
  allActiveEntriesOk,

  /// No entry was checked: every slot is disabled, or the convention stops
  /// at a disabled first slot. Not the same as "valid".
  allDisabled,

  /// No entry is refused and at least one does not match.
  hasMismatch,

  /// An active slot was skipped, was malformed, or overlapped the table.
  hasUncomputableEntry,
}

/// Result of [verifyChecksumTable].
final class ChecksumTableReport {
  final ChecksumTableLayout layout;
  final List<ChecksumEntryReport> entries;

  const ChecksumTableReport._(this.layout, this.entries);

  ChecksumTableVerdict get verdict => _verdictOf(entries);

  /// Whether the first entry is disabled under the declared convention.
  bool get firstEntryDisabled =>
      entries.first.status == ChecksumEntryStatus.disabled;
}

ChecksumTableVerdict _verdictOf(List<ChecksumEntryReport> entries) {
  int count(ChecksumEntryStatus status) =>
      entries.where((entry) => entry.status == status).length;
  if (entries.any(
        (e) =>
            e.status == ChecksumEntryStatus.skipped ||
            (e.status == ChecksumEntryStatus.ok && e.summedInterval == null),
      ) ||
      count(ChecksumEntryStatus.malformedRange) > 0 ||
      count(ChecksumEntryStatus.overlapsTable) > 0) {
    return ChecksumTableVerdict.hasUncomputableEntry;
  }
  if (count(ChecksumEntryStatus.mismatch) > 0) {
    return ChecksumTableVerdict.hasMismatch;
  }
  return count(ChecksumEntryStatus.ok) > 0
      ? ChecksumTableVerdict.allActiveEntriesOk
      : ChecksumTableVerdict.allDisabled;
}

/// One value [recomputeChecksumTable] rewrote.
final class ChecksumEntryChange {
  final int index;
  final int valueAddress;
  final int oldValue;
  final int newValue;

  const ChecksumEntryChange._({
    required this.index,
    required this.valueAddress,
    required this.oldValue,
    required this.newValue,
  });
}

/// Result of [recomputeChecksumTable].
final class ChecksumRecomputeResult {
  /// The edited image with corrected values. The edited image itself when
  /// nothing needed changing.
  final RomImage image;

  /// Entries whose value was rewritten, in table order.
  final List<ChecksumEntryChange> changed;

  const ChecksumRecomputeResult._(this.image, this.changed);
}

void _checkTableInside(RomImage image, ChecksumTableLayout layout) {
  if (layout.interval.end > image.length) {
    throw const RomChecksumRefusal(RomChecksumRefusalReason.tableOutOfBounds);
  }
}

/// Evaluates every slot of the table at [layout]'s address under
/// [convention], which may differ from the declared one when recompute asks
/// whether another reading explains the table.
List<ChecksumEntryReport> _evaluate(
  RomImage image,
  ChecksumTableLayout layout,
  ChecksumConvention convention,
) {
  final table = layout.interval;
  final entries = <ChecksumEntryReport>[];
  // FastECU's offset is cleared for good by the first all-zero slot
  // (cpp:43-46), so it is carried across the loop.
  var fastEcuOffset = convention is FastEcuChecksumConvention
      ? convention.offset
      : 0;
  var restNotEvaluated = false;

  for (var index = 0; index < layout.entryCount; index++) {
    final entryAddress = table.start + index * checksumEntryLength;
    final start = image.readU32(entryAddress, Endian.big);
    final end = image.readU32(entryAddress + 4, Endian.big);
    final stored = image.readU32(entryAddress + 8, Endian.big);

    ChecksumEntryReport report(
      ChecksumEntryStatus status, {
      ChecksumRangeDefect? defect,
      AddressInterval? summed,
      int? expected,
    }) => ChecksumEntryReport._(
      index: index,
      entryAddress: entryAddress,
      start: start,
      end: end,
      storedValue: stored,
      status: status,
      rangeDefect: defect,
      endForm: summed == null
          ? null
          : convention is TuneforgeChecksumConvention
          ? ChecksumEndForm.lastByte
          : ChecksumEndForm.onePastLastByte,
      summedInterval: summed,
      expectedValue: expected,
    );

    if (restNotEvaluated) {
      entries.add(report(ChecksumEntryStatus.notEvaluated));
      continue;
    }

    final zeroPair = start == 0 && end == 0;
    // First file offset summed, and how many whole words from there. Null
    // word count means the convention sums nothing for this slot.
    int low;
    int? words;
    switch (convention) {
      case RomRaiderChecksumConvention(:final ramOffset):
        final shift = zeroPair ? 0 : ramOffset;
        low = (start - shift).toSigned(32);
        final high = (end - shift).toSigned(32);
        if (low == 0 && high == 0 && stored == checksumTarget) {
          entries.add(report(ChecksumEntryStatus.disabled));
          // Java:82-87: only the first slot ends validation.
          if (index == 0) restNotEvaluated = true;
          continue;
        }
        words = high > low ? (high - low + 3) ~/ 4 : null;
      case FastEcuChecksumConvention():
        if (zeroPair) fastEcuOffset = 0;
        low = (start + fastEcuOffset) & _mask32;
        final high = (end + fastEcuOffset) & _mask32;
        if (low == 0 && high == 0 && stored == checksumTarget) {
          entries.add(report(ChecksumEntryStatus.disabled));
          // cpp:49-54: only the first slot returns early.
          if (index == 0) restNotEvaluated = true;
          continue;
        }
        final summed = low != 0 && high != 0 && stored != checksumTarget;
        words = summed && high > low ? (high - low + 3) ~/ 4 : null;
      case TuneforgeChecksumConvention():
        if (zeroPair) {
          entries.add(report(ChecksumEntryStatus.disabled));
          continue;
        }
        if (end >= image.length) {
          entries.add(
            report(
              ChecksumEntryStatus.malformedRange,
              defect: ChecksumRangeDefect.outOfBounds,
            ),
          );
          continue;
        }
        if (start > end) {
          entries.add(
            report(
              ChecksumEntryStatus.malformedRange,
              defect: ChecksumRangeDefect.emptyOrInverted,
            ),
          );
          continue;
        }
        low = start;
        final whole = (end + 1 - start) ~/ 4;
        words = whole > 0 ? whole : null;
    }

    if (words == null) {
      entries.add(report(ChecksumEntryStatus.skipped));
      continue;
    }
    var sum = 0;
    if (low < 0 || low + words * 4 > image.length) {
      entries.add(
        report(
          ChecksumEntryStatus.malformedRange,
          defect: ChecksumRangeDefect.outOfBounds,
        ),
      );
      continue;
    }
    if (low % 4 != 0) {
      entries.add(
        report(
          ChecksumEntryStatus.malformedRange,
          defect: ChecksumRangeDefect.startNotWordAligned,
        ),
      );
      continue;
    }
    final summed = AddressInterval(start: low, length: words * 4);
    // A range that covers the table depends on the values being written,
    // and the upstream tools then disagree with each other (RomRaider
    // rewrites in place slot by slot, FastECU and tuneforge compute
    // everything first).
    final boundTables = layout._binding?.tables;
    if (boundTables == null
        ? summed.overlaps(table)
        : _overlapsSorted(boundTables, summed)) {
      entries.add(report(ChecksumEntryStatus.overlapsTable, summed: summed));
      continue;
    }
    for (var address = low; address < summed.end; address += 4) {
      sum = (sum + image.readU32(address, Endian.big)) & _mask32;
    }
    // `sum` is below 2^32 here; the branch is the modular subtraction.
    final expected = sum <= checksumTarget
        ? checksumTarget - sum
        : checksumTarget + _two32 - sum;
    entries.add(
      report(
        expected == stored
            ? ChecksumEntryStatus.ok
            : ChecksumEntryStatus.mismatch,
        summed: summed,
        expected: expected,
      ),
    );
  }
  return List.unmodifiable(entries);
}

/// Checks every entry of the checksum table at [layout], under
/// [ChecksumTableLayout.convention] and no other.
///
/// A clean result means the image is internally consistent with its own
/// checksum table as that convention reads it. It does not mean the image is
/// safe to run, authentic, unmodified or stock, since
/// [recomputeChecksumTable] makes an edited image pass. It is also not the
/// Calibration Verification Number (CVN): that is a different value,
/// computed by the ECU by a different method and reported over OBD, and
/// nothing here predicts it.
///
/// Throws [RomChecksumRefusal] when the table does not fit in [image].
ChecksumTableReport verifyChecksumTable(
  RomImage image,
  ChecksumTableLayout layout,
) {
  _checkTableInside(image, layout);
  return ChecksumTableReport._(
    layout,
    _evaluate(image, layout, layout.convention),
  );
}

ChecksumEntryReport? _firstWithStatus(
  List<ChecksumEntryReport> entries,
  Set<ChecksumEntryStatus> statuses,
) {
  for (final entry in entries) {
    if (statuses.contains(entry.status)) return entry;
  }
  return null;
}

const _uncomputable = {
  ChecksumEntryStatus.malformedRange,
  ChecksumEntryStatus.overlapsTable,
};

/// The other upstream readings, each with the declared address shift and
/// with none. A fixed list: offsets are never searched for.
List<ChecksumConvention> _otherReadings(ChecksumConvention declared) {
  final shifts = {_shiftOf(declared), 0};
  return [
    for (final shift in shifts) ...[
      RomRaiderChecksumConvention(ramOffset: -shift),
      FastEcuChecksumConvention(offset: shift),
    ],
    const TuneforgeChecksumConvention(),
  ].where((reading) => reading != declared).toList();
}

/// Returns [edited] with the checksum values that the edit invalidated
/// brought back in line, under [ChecksumTableLayout.convention].
///
/// [baseline] is the image before the edit. An entry is rewritten only when
/// it verified in [baseline] and no longer does in [edited]: that is the
/// only case in which the stale value is known to be the edit's doing. An
/// entry that was disabled, not evaluated or already wrong before the edit
/// is never written, so an image that already verifies under the declared
/// convention comes back unchanged. Only value fields are written.
///
/// A free-standing layout or one bound to different baseline bytes throws
/// [RomChecksumRefusalReason.layoutUnconfirmed]. Every active baseline slot
/// must have summed a nonempty interval. A first-slot stop leaves the
/// remaining slots unevaluated and prevents recomputation.
///
/// The result passes [verifyChecksumTable] for the rewritten entries by
/// construction, which is why a passing table proves nothing about where an
/// image came from.
///
/// Throws [RomChecksumRefusal], changing nothing, when:
///  * the images differ in length or the table does not fit;
///  * the edit changed bytes of the table itself;
///  * an entry is malformed or overlaps any bound checksum table;
///  * the baseline table does not verify under the declared convention
///    ([RomChecksumRefusalReason.conventionMismatch] when another upstream
///    reading explains it, otherwise
///    [RomChecksumRefusalReason.baselineNotConsistent]).
ChecksumRecomputeResult recomputeChecksumTable(
  RomImage edited,
  ChecksumTableLayout layout, {
  required RomImage baseline,
}) {
  if (baseline.length != edited.length) {
    throw const RomChecksumRefusal(
      RomChecksumRefusalReason.baselineLengthMismatch,
    );
  }
  final binding = layout._binding;
  if (binding == null ||
      binding.sha256 != baseline.sha256 ||
      binding.definition.matchesImage(edited.bytes) !=
          ImageMatchVerdict.match) {
    throw const RomChecksumRefusal(RomChecksumRefusalReason.layoutUnconfirmed);
  }
  _checkTableInside(edited, layout);
  final table = layout.interval;
  final before = baseline.bytes;
  final after = edited.bytes;
  for (var i = table.start; i < table.end; i++) {
    if (before[i] != after[i]) {
      throw const RomChecksumRefusal(
        RomChecksumRefusalReason.tableChangedByEdit,
      );
    }
  }

  final was = _evaluate(baseline, layout, layout.convention);

  /// A different upstream can explain a slot by computing its value or
  /// by explicitly ignoring it (including a first-slot disable).
  void refuseOtherConvention(
    RomImage image,
    List<ChecksumEntryReport> entries,
  ) {
    final failed = entries
        .where(
          (e) =>
              e.status == ChecksumEntryStatus.mismatch ||
              _uncomputable.contains(e.status),
        )
        .toList();
    if (failed.isEmpty) return;
    for (final reading in _otherReadings(layout.convention)) {
      final other = _evaluate(image, layout, reading);
      for (final entry in failed) {
        final status = other[entry.index].status;
        if (status == ChecksumEntryStatus.ok ||
            status == ChecksumEntryStatus.disabled ||
            status == ChecksumEntryStatus.notEvaluated) {
          throw RomChecksumRefusal(
            RomChecksumRefusalReason.conventionMismatch,
            entry,
          );
        }
      }
    }
  }

  final skipped = _firstWithStatus(was, const {
    ChecksumEntryStatus.skipped,
    ChecksumEntryStatus.notEvaluated,
  });
  if (skipped != null) {
    throw RomChecksumRefusal(
      RomChecksumRefusalReason.entryNotComputable,
      skipped,
    );
  }
  refuseOtherConvention(baseline, was);
  final uncomputable = _firstWithStatus(was, _uncomputable);
  if (uncomputable != null) {
    throw RomChecksumRefusal(
      RomChecksumRefusalReason.entryNotComputable,
      uncomputable,
    );
  }
  final wrongBefore = _firstWithStatus(was, const {
    ChecksumEntryStatus.mismatch,
  });
  if (wrongBefore != null) {
    throw RomChecksumRefusal(
      RomChecksumRefusalReason.baselineNotConsistent,
      wrongBefore,
    );
  }

  if (_verdictOf(was) != ChecksumTableVerdict.allActiveEntriesOk) {
    throw const RomChecksumRefusal(
      RomChecksumRefusalReason.baselineNotConsistent,
    );
  }

  final now = identical(edited, baseline)
      ? was
      : _evaluate(edited, layout, layout.convention);
  final invalid = _firstWithStatus(now, {
    ..._uncomputable,
    ChecksumEntryStatus.skipped,
    ChecksumEntryStatus.notEvaluated,
  });
  if (invalid != null) {
    throw RomChecksumRefusal(
      RomChecksumRefusalReason.entryNotComputable,
      invalid,
    );
  }
  refuseOtherConvention(edited, now);
  final changed = <ChecksumEntryChange>[];
  Uint8List? bytes;
  for (var index = 0; index < now.length; index++) {
    final entry = now[index];
    final expected = entry.expectedValue;
    if (was[index].status != ChecksumEntryStatus.ok ||
        entry.status != ChecksumEntryStatus.mismatch ||
        expected == null) {
      continue;
    }
    bytes ??= edited.toBytes();
    ByteData.sublistView(bytes).setUint32(entry.valueAddress, expected);
    changed.add(
      ChecksumEntryChange._(
        index: index,
        valueAddress: entry.valueAddress,
        oldValue: entry.storedValue,
        newValue: expected,
      ),
    );
  }
  return ChecksumRecomputeResult._(
    bytes == null ? edited : RomImage.fromBytes(bytes),
    List.unmodifiable(changed),
  );
}
