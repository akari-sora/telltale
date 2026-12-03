/// Review of the working copy against the opened file, the checksum status,
/// and the export of the working copy to new files.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../ecu_studio/rom/workspace/rom_workspace.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../../state/ecu_studio/ecu_studio_access.dart';
import '../../../../state/ecu_studio/rom_studio_exports.dart';
import '../../../../state/ecu_studio/rom_studio_seams.dart';
import '../../../../state/ecu_studio/rom_studio_workspace.dart';
import '../../../adaptive/adaptive_modal.dart';
import '../../../widgets/panel.dart';
import 'rom_export_files_panel.dart';
import 'rom_studio_copy.dart';
import 'rom_studio_widgets.dart';

Key _k(String name) => Key('ecu_studio_rom_$name');

/// How many changed cells and byte ranges the review lists.
const int romReviewListedEntries = 200;

class RomReviewPage extends ConsumerStatefulWidget {
  const RomReviewPage({super.key});

  @override
  ConsumerState<RomReviewPage> createState() => _RomReviewPageState();
}

class _RomReviewPageState extends ConsumerState<RomReviewPage> {
  RomExportRefused? _refused;

  Future<void> _export() async {
    final controller = ref.read(romStudioWorkspaceProvider.notifier);
    final prepared = controller.prepareExport();
    if (prepared == null) return;
    switch (prepared) {
      case RomExportRefused():
        setState(() => _refused = prepared);
      case RomExported():
        setState(() => _refused = null);
        final confirmed = await showAdaptiveModal<bool>(
          context: context,
          isScrollControlled: true,
          builder: (_) => RomExportSummary(exported: prepared),
        );
        // ECU Studio may have been switched off while the summary was open.
        if (confirmed != true ||
            !mounted ||
            !ref.read(ecuStudioAccessProvider)) {
          return;
        }
        await controller.save(prepared);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Pushed above the route's own Settings switch, so it keeps one too.
    if (!ref.watch(ecuStudioAccessProvider)) return const RomStudioLockedPage();
    final workspace = ref.watch(romStudioWorkspaceProvider);
    final checksum = ref
        .read(romStudioWorkspaceProvider.notifier)
        .checksumStatus();
    final diff = workspace.diff;
    final refused = _refused;
    final lastSave = workspace.lastSave;

    final children = <Widget>[];
    if (diff == null || diff.isEmpty) {
      children.add(RomNotice(l10n.ecuStudioRomNoChanges));
    } else {
      children
        ..add(
          RomNotice(
            key: _k('review_summary'),
            romChangesSummaryText(
              l10n,
              cells: diff.cellChanges.length,
              cellsCut: diff.cellChangesTruncated,
              tables: diff.changedTables.length,
              bytes: diff.differingByteCount,
            ),
          ),
        )
        ..add(_Heading(l10n.ecuStudioRomChangedCellsHeading));
      final cells = diff.cellChanges.take(romReviewListedEntries).toList();
      if (cells.length < diff.cellChanges.length) {
        children.add(
          RomNotice(
            l10n.ecuStudioRomListFirstOf(cells.length, diff.cellChanges.length),
          ),
        );
      }
      if (diff.cellChangesTruncated) {
        children.add(RomNotice(l10n.ecuStudioRomListCut));
      }
      String? lastTable;
      for (final (index, change) in cells.indexed) {
        if (change.table != lastTable) {
          lastTable = change.table;
          children.add(
            Padding(
              padding: const EdgeInsets.only(top: Spacing.md),
              child: Text(change.table, style: context.texts.titleSmall),
            ),
          );
        }
        children.add(
          RomNotice(
            key: _k('review_cell_$index'),
            l10n.ecuStudioRomCellChange(
              change.row + 1,
              change.column + 1,
              _value(change.valueBefore, change.rawBefore),
              _value(change.valueAfter, change.rawAfter),
            ),
          ),
        );
      }
      children.add(_Heading(l10n.ecuStudioRomChangedRangesHeading));
      final ranges = diff.intervals.take(romReviewListedEntries).toList();
      if (ranges.length < diff.intervals.length) {
        children.add(
          RomNotice(
            l10n.ecuStudioRomListFirstOf(ranges.length, diff.intervals.length),
          ),
        );
      }
      if (diff.intervalsTruncated) {
        children.add(RomNotice(l10n.ecuStudioRomListCut));
      }
      for (final (index, range) in ranges.indexed) {
        children.add(
          RomNotice(
            key: _k('review_range_$index'),
            l10n.ecuStudioRomByteRange(
              romHex(range.interval.start),
              romHex(range.interval.end),
              range.interval.length,
            ),
          ),
        );
      }
    }

    children.add(_Heading(l10n.ecuStudioRomChecksumHeading));
    if (checksum != null) {
      children.add(
        RomNotice(
          key: _k('checksum_state'),
          romChecksumStateText(l10n, checksum.state),
          tone: checksum.state == WorkspaceChecksumState.reported
              ? RomNoticeTone.info
              : RomNoticeTone.warn,
        ),
      );
      if (checksum.report case final report?) {
        children.add(
          RomNotice(
            key: _k('checksum_verdict'),
            romChecksumVerdictText(l10n, report.verdict),
          ),
        );
      }
    }

    if (refused != null) {
      children.add(
        RomNotice(
          key: _k('export_refused'),
          romExportRefusalText(l10n, refused.reason),
          tone: RomNoticeTone.bad,
        ),
      );
    }
    if (workspace.saving) children.add(RomBusy(l10n.ecuStudioRomSaving));
    if (lastSave != null) {
      final saved = lastSave is RomStudioSaved
          ? {
              romStudioBaseName(lastSave.imageLocation),
              romStudioBaseName(lastSave.manifestLocation),
            }
          : const <String>{};
      // Either file may since have been deleted from the exported files
      // panel; the result then stops saying both are there. A listing still
      // being read (it is read again after every save) proves nothing.
      final files = ref.watch(romStudioExportFilesProvider);
      final listing = files.isLoading ? null : files.value;
      final stillThere =
          listing == null ||
          listing.listFailed ||
          saved.every(listing.contains);
      if (stillThere) {
        children.add(
          RomNotice(
            key: _k('save_result'),
            switch (lastSave) {
              RomStudioSaved() => l10n.ecuStudioRomSaved(
                lastSave.imageLocation,
                lastSave.manifestLocation,
              ),
              RomStudioSaveFailed() => romSaveFailureText(
                l10n,
                lastSave.failure,
              ),
            },
            tone: lastSave is RomStudioSaved
                ? RomNoticeTone.good
                : RomNoticeTone.bad,
          ),
        );
      }
      // The way out of the app's storage, offered right after the export:
      // a copy of each file through the system dialog, or deletion.
      if (saved.isNotEmpty) {
        children.add(
          Padding(
            padding: const EdgeInsets.only(top: Spacing.md),
            child: EcuStudioExportFilesPanel(
              key: _k('saved_files'),
              files: romStudioExportFilesProvider,
              heading: l10n.ecuStudioRomExportFilesHeading,
              notice: l10n.ecuStudioRomExportFilesNotice,
              only: saved,
            ),
          ),
        );
      }
    }
    // Shown only while the working copy is exactly what was saved, so moving
    // on to the export drops nothing that is not in the saved files.
    if (workspace.savedExport != null) {
      children.add(
        RomActionButton(
          key: _k('continue_export'),
          label: l10n.ecuStudioRomContinueExport,
          icon: Icons.edit_note,
          onPressed: workspace.saving
              ? null
              : () {
                  ref
                      .read(romStudioWorkspaceProvider.notifier)
                      .continueFromSavedExport();
                  unawaited(Navigator.of(context).maybePop());
                },
        ),
      );
    }
    children.add(
      RomActionButton(
        key: _k('export'),
        label: l10n.ecuStudioRomExport,
        icon: Icons.save_alt,
        primary: true,
        onPressed: workspace.saving || !workspace.isOpen
            ? null
            : () => unawaited(_export()),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.ecuStudioRomChangesTitle)),
      body: SafeArea(
        bottom: false,
        child: ListView(
          key: _k('review_view'),
          padding: const EdgeInsets.fromLTRB(
            Spacing.lg,
            Spacing.md,
            Spacing.lg,
            Spacing.xxl,
          ),
          children: children,
        ),
      ),
    );
  }

  static String _value(double? value, num raw) =>
      value == null ? romFormatRaw(raw) : romFormatValue(value, null);
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Spacing.xl),
    child: SectionHeading(text),
  );
}

/// What an export will write, shown before anything is written. Pops true
/// when the operator confirms.
class RomExportSummary extends StatelessWidget {
  const RomExportSummary({required this.exported, super.key});

  final RomExported exported;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final report = exported.report;
    final eligibility = exported.flashEligibility;
    final notEligible = eligibility.verdict == FlashReviewVerdict.notEligible;
    final style = ButtonStyle(
      minimumSize: WidgetStateProperty.all(const Size(48, 48)),
    );
    return ListView(
      key: _k('export_summary'),
      shrinkWrap: true,
      padding: const EdgeInsets.all(Spacing.lg),
      children: [
        Text(l10n.ecuStudioRomExportTitle, style: context.texts.titleMedium),
        RomNotice(
          key: _k('export_changed'),
          // A cut list of changes gives a lower bound, never a count.
          romExportChangedText(
            l10n,
            cells: report.tableChanges.length,
            cellsCut: report.tableChangesTruncated,
            bytes: report.changedByteCount,
          ),
        ),
        RomNotice(
          key: _k('export_checksums'),
          exported.checksumsNotUpdated
              ? l10n.ecuStudioRomExportChecksumsNotUpdated
              : l10n.ecuStudioRomExportChecksumsUpdated(
                  report.checksumEntriesChanged.length,
                ),
          tone: exported.checksumsNotUpdated
              ? RomNoticeTone.warn
              : RomNoticeTone.info,
        ),
        RomNotice(
          l10n.ecuStudioRomExportHashOriginal(
            romShortHash(report.originalSha256),
          ),
        ),
        RomNotice(
          l10n.ecuStudioRomExportHashNew(romShortHash(report.exportSha256)),
        ),
        // A fact about the file, not a fault: stated in the neutral tone.
        RomNotice(
          key: _k('export_verdict'),
          romFlashReviewVerdictText(l10n, eligibility.verdict),
        ),
        if (notEligible) ...[
          Padding(
            padding: const EdgeInsets.only(top: Spacing.sm),
            child: Text(
              l10n.ecuStudioRomReviewReasonsHeading,
              style: context.texts.titleSmall,
            ),
          ),
          for (final (index, blocker) in eligibility.blockers.indexed)
            RomNotice(
              key: _k('export_blocker_$index'),
              romFlashReviewBlockerText(l10n, blocker),
            ),
        ],
        RomNotice(l10n.ecuStudioRomExportNewFileNote),
        const SizedBox(height: Spacing.md),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: Spacing.sm,
          runSpacing: Spacing.sm,
          children: [
            OutlinedButton(
              key: _k('export_cancel'),
              style: style,
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.ecuStudioRomCancel),
            ),
            FilledButton(
              key: _k('export_confirm'),
              style: style,
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.ecuStudioRomExportConfirm),
            ),
          ],
        ),
      ],
    );
  }
}
