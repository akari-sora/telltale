/// The editing workspace over the opened image: table tiers, cell edits,
/// undo and redo, the diff and the export.
///
/// The mutable [RomWorkspace] never leaves this notifier. The state is an
/// immutable snapshot with a revision counter the screens rebuild on.
library;

import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ecu_studio/identity/ecu_profile.dart';
import '../../ecu_studio/identity/ecu_profile_registry.dart';
import '../../ecu_studio/identity/operation_eligibility.dart';
import '../../ecu_studio/rom/workspace/rom_workspace.dart';
import 'ecu_studio_access.dart';
import 'rom_studio_definition.dart';
import 'rom_studio_image.dart';
import 'rom_studio_seams.dart';

/// Why the chosen profile does not let this screen edit at all.
enum RomStudioEditBlock {
  profileRevoked,

  /// The profile is not a current revision of the registry it was chosen
  /// from (superseded, or not loaded by that registry).
  profileNotCurrent,
  profileDoesNotGrantOfflineEdit,

  /// A blocker the offline-edit rule is not expected to raise.
  otherEligibilityBlocker,
}

/// The blocks the identity module's offline-edit rule raises for [profile]
/// judged against [registry], the registry it was chosen from.
///
/// The operator's choice is a statement about a file on the phone, not a
/// match read from a vehicle, so the rule for a profile chosen without a
/// vehicle is used. A profile with no registry is judged against an empty
/// one, which fails closed.
List<RomStudioEditBlock> romStudioEditBlocks(
  EcuProfile? profile,
  EcuProfileRegistry? registry,
) {
  if (profile == null) return const [];
  final eligibility = evaluateOfflineEdit(
    registry: registry ?? EcuProfileRegistry.fromJsonStrings(const []),
    profile: profile,
  );
  final blocks = <RomStudioEditBlock>{};
  for (final blocker in eligibility.blockers) {
    // Not exhaustive on purpose: the identity module adds vehicle-side
    // blockers over time, and any blocker this screen does not name must
    // still turn editing off. Copy for these values lives in
    // rom_studio_copy.dart, which is exhaustive over RomStudioEditBlock.
    blocks.add(switch (blocker) {
      EligibilityBlocker.profileRevoked => RomStudioEditBlock.profileRevoked,
      EligibilityBlocker.profileNotCurrent =>
        RomStudioEditBlock.profileNotCurrent,
      EligibilityBlocker.operationNotGranted =>
        RomStudioEditBlock.profileDoesNotGrantOfflineEdit,
      _ => RomStudioEditBlock.otherEligibilityBlocker,
    });
  }
  return List.unmodifiable([
    for (final block in RomStudioEditBlock.values)
      if (blocks.contains(block)) block,
  ]);
}

/// What the last edit, undo or redo did.
final class RomStudioEditFeedback {
  const RomStudioEditFeedback.edit(CellEditResult this.edit)
    : history = null,
      blocks = const [];
  const RomStudioEditFeedback.history(HistoryStepResult this.history)
    : edit = null,
      blocks = const [];
  const RomStudioEditFeedback.blocked(this.blocks)
    : edit = null,
      history = null;

  final CellEditResult? edit;
  final HistoryStepResult? history;
  final List<RomStudioEditBlock> blocks;
}

final class RomStudioWorkspaceState {
  const RomStudioWorkspaceState({
    required this.revision,
    this.compatibility,
    this.groups = const [],
    this.tableCount = 0,
    this.tierCounts = const {},
    this.editBlocks = const [],
    this.canUndo = false,
    this.canRedo = false,
    this.diff,
    this.feedback,
    this.saving = false,
    this.lastSave,
    this.savedExport,
  });

  /// Grows on every change of the working copy.
  final int revision;

  /// Null when no image is open.
  final WorkspaceCompatibility? compatibility;
  final List<TableCategoryGroup> groups;
  final int tableCount;
  final Map<TableAccessTier, int> tierCounts;
  final List<RomStudioEditBlock> editBlocks;
  final bool canUndo;
  final bool canRedo;

  /// Working copy against the opened file. Null when no image is open.
  final RomWorkspaceDiff? diff;
  final RomStudioEditFeedback? feedback;
  final bool saving;
  final RomStudioSaveResult? lastSave;

  /// The export [lastSave] wrote, kept in memory so the operator can continue
  /// from it with the record the engine issued. Set only beside a
  /// [RomStudioSaved]; the next edit, undo or redo (even a refused one) and
  /// every reopen drop it, so it never stands for a different working copy.
  final RomExported? savedExport;

  bool get isOpen => compatibility != null;
  bool get hasChanges => !(diff?.isEmpty ?? true);

  /// Cells of [table] that differ from the opened file, as (row, column).
  Set<(int, int)> changedCellsOf(String table) => {
    for (final change in diff?.cellChanges ?? const <CellDelta>[])
      if (change.table == table) (change.row, change.column),
  };
}

/// File name stem for an export: the source stem reduced to plain characters
/// plus the first eight hex digits of the exported image's hash.
String romStudioExportBaseName(String? sourceName, String exportSha256) {
  var stem = sourceName ?? '';
  final dot = stem.lastIndexOf('.');
  if (dot > 0) stem = stem.substring(0, dot);
  stem = stem.replaceAll(RegExp('[^A-Za-z0-9_-]'), '_');
  if (stem.length > 40) stem = stem.substring(0, 40);
  if (stem.isEmpty) stem = 'rom';
  return '$stem-edited-${exportSha256.substring(0, 8)}';
}

/// `captured_at` text for [time]: UTC, whole seconds, `Z` zone.
String romStudioCapturedAt(DateTime time) {
  final utc = time.toUtc();
  String two(int value) => value.toString().padLeft(2, '0');
  return '${utc.year.toString().padLeft(4, '0')}-${two(utc.month)}-'
      '${two(utc.day)}T${two(utc.hour)}:${two(utc.minute)}:'
      '${two(utc.second)}Z';
}

final class RomStudioWorkspaceController
    extends Notifier<RomStudioWorkspaceState> {
  RomWorkspace? _workspace;
  int _revision = 0;
  String? _fileName;
  String? _sourceId;
  EcuProfileRegistry? _registry;

  /// The revision each export [prepareExport] built was built on. A summary
  /// shows one export and the operator confirms it later; only an export of
  /// the current revision is still what the summary showed.
  final Expando<int> _preparedAt = Expando('preparedAt');

  @override
  RomStudioWorkspaceState build() {
    // Identity of the five inputs: a change of any of them reopens the
    // workspace and drops the edits made on the previous one.
    final inputs = ref.watch(
      romStudioImageProvider.select(
        (state) => (
          state.image,
          state.manifest,
          state.profile,
          state.profileRegistry,
          state.sourceExport,
        ),
      ),
    );
    final definition = ref.watch(
      romStudioDefinitionProvider.select((state) => state.resolved),
    );
    final imageState = ref.read(romStudioImageProvider);
    _fileName = imageState.fileName;
    _sourceId = imageState.sourceId;
    _registry = inputs.$4;
    _revision++;
    final image = inputs.$1;
    if (image == null) {
      _workspace = null;
      return RomStudioWorkspaceState(revision: _revision);
    }
    // No checksum layout is requested: the engine binds one only from a
    // matched definition's declaration and the active profile, and this
    // screen does not guess one.
    _workspace = RomWorkspace.open(
      original: image,
      manifest: inputs.$2,
      profile: inputs.$3,
      // The registry the profile was chosen from. The engine judges the
      // offline-edit grant and the checksum layout against it; without it
      // a chosen profile is not current and nothing is editable.
      registry: inputs.$4,
      definition: definition,
      // Only the record this session issued keeps an edit's ancestry; a
      // manifest read from a file never stands in for it.
      sourceExport: inputs.$5,
    );
    return _snapshot();
  }

  RomStudioWorkspaceState _snapshot({
    RomStudioEditFeedback? feedback,
    bool saving = false,
    RomStudioSaveResult? lastSave,
    RomExported? savedExport,
  }) {
    final workspace = _workspace!;
    final counts = <TableAccessTier, int>{
      for (final tier in TableAccessTier.values) tier: 0,
    };
    for (final table in workspace.tables) {
      counts[table.access.tier] = counts[table.access.tier]! + 1;
    }
    return RomStudioWorkspaceState(
      revision: _revision,
      compatibility: workspace.compatibility,
      groups: workspace.tablesByCategory(),
      tableCount: workspace.tables.length,
      tierCounts: Map.unmodifiable(counts),
      editBlocks: romStudioEditBlocks(workspace.profile, _registry),
      canUndo: workspace.canUndo,
      canRedo: workspace.canRedo,
      diff: workspace.diff(),
      feedback: feedback,
      saving: saving,
      lastSave: lastSave,
      savedExport: lastSave is RomStudioSaved ? savedExport : null,
    );
  }

  /// The table as the working copy holds it. Null when no image is open.
  TableView? viewTable(String name) => _workspace?.viewTable(name);

  /// Access tier and reasons of [name]. Null when unknown.
  WorkspaceTable? table(String name) => _workspace?.table(name);

  WorkspaceChecksumStatus? checksumStatus() => _workspace?.checksumStatus();

  /// Bytes of the OPENED file at [offset]; never of the working copy.
  Uint8List? originalBytes(int offset, int length) {
    final image = _workspace?.original;
    if (image == null || offset < 0 || offset + length > image.length) {
      return null;
    }
    return Uint8List.sublistView(image.bytes, offset, offset + length);
  }

  /// ECU Studio switched off in Settings withdraws the workspace: an edit,
  /// undo, redo or export that arrives afterwards (a dialog answered late,
  /// a callback still queued) does nothing.
  bool get _withdrawn => !ref.read(ecuStudioAccessProvider);

  /// Writes one cell. [row] is the Y index and [column] the X index.
  void editCell({
    required String table,
    required int row,
    required int column,
    required double value,
  }) {
    final workspace = _workspace;
    if (workspace == null || state.saving || _withdrawn) return;
    final blocks = state.editBlocks;
    if (blocks.isNotEmpty) {
      state = _snapshot(feedback: RomStudioEditFeedback.blocked(blocks));
      return;
    }
    final result = workspace.editCell(
      table: table,
      row: row,
      column: column,
      value: value,
    );
    if (result is CellEditApplied) _revision++;
    state = _snapshot(feedback: RomStudioEditFeedback.edit(result));
  }

  void undo() => _step((workspace) => workspace.undo());

  void redo() => _step((workspace) => workspace.redo());

  void _step(HistoryStepResult Function(RomWorkspace workspace) step) {
    final workspace = _workspace;
    if (workspace == null || state.saving || _withdrawn) return;
    final result = step(workspace);
    if (result.outcome == HistoryStepOutcome.applied) _revision++;
    state = _snapshot(feedback: RomStudioEditFeedback.history(result));
  }

  /// Builds the export once. The screen shows its summary and passes the
  /// same object to [save], so what is written is what was shown.
  RomExportResult? prepareExport() {
    final workspace = _workspace;
    if (workspace == null || _withdrawn) return null;
    final result = workspace.export(
      capturedAt: romStudioCapturedAt(ref.read(romStudioClockProvider)()),
      tool: ref.read(romStudioToolInfoProvider),
    );
    if (result is RomExported) _preparedAt[result] = _revision;
    return result;
  }

  /// Writes [exported] as new files. The opened file is never a target.
  ///
  /// [exported] must come from [prepareExport] on the current revision: an
  /// edit, undo, redo or reopen since then makes it stale, and a stale
  /// export is refused before anything is written.
  Future<void> save(RomExported exported) async {
    if (_workspace == null || state.saving) return;
    // ECU Studio switched off in Settings withdraws the workspace; nothing
    // is written after that, whatever is still on screen. Switched off while
    // the export is written, the sink stops at its next step.
    final hold = EcuStudioAccessHold.take(ref);
    if (hold == null) return;
    final revision = _revision;
    if (_preparedAt[exported] != revision) {
      hold.release();
      state = _snapshot(
        feedback: state.feedback,
        lastSave: const RomStudioSaveFailed(RomStudioSaveFailure.stale),
      );
      return;
    }
    state = _snapshot(feedback: state.feedback, saving: true);
    RomStudioSaveResult result;
    try {
      result = await ref
          .read(romStudioExportSinkProvider)
          .save(
            baseName: romStudioExportBaseName(
              _fileName,
              exported.report.exportSha256,
            ),
            imageBytes: exported.image.toBytes(),
            manifestJson: exported.manifest.encode(),
            sourceId: _sourceId,
            allowed: hold.live,
          );
    } on Object {
      result = const RomStudioSaveFailed(RomStudioSaveFailure.storageFailure);
    } finally {
      hold.release();
    }
    if (!ref.mounted || _workspace == null || revision != _revision) return;
    state = _snapshot(
      feedback: state.feedback,
      lastSave: result,
      savedExport: exported,
    );
  }

  /// Reopens the workspace on the export the last save wrote, carrying the
  /// record the engine issued for it, so the next export stays tied to this
  /// edit. Opening the saved files instead would not: the engine accepts
  /// only the record it issued, never one rebuilt from files.
  void continueFromSavedExport() {
    final exported = state.savedExport;
    final saved = state.lastSave;
    if (_workspace == null ||
        state.saving ||
        exported == null ||
        saved is! RomStudioSaved) {
      return;
    }
    ref
        .read(romStudioImageProvider.notifier)
        .continueFromExport(
          exported,
          fileName: saved.imageLocation,
          manifestFileName: saved.manifestLocation,
        );
  }
}

final romStudioWorkspaceProvider =
    NotifierProvider.autoDispose<
      RomStudioWorkspaceController,
      RomStudioWorkspaceState
    >(RomStudioWorkspaceController.new);
