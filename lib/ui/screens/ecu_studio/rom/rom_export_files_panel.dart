/// The files a screen exported into the app's private storage, each with a
/// way to hand one copy to the system "save as" dialog and a way to delete
/// it. The ROM workspace and the logger each show their own folder here.
///
/// The panel lists what is on storage, not what this visit exported, so a
/// file exported on another day can still be taken out or deleted.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../../state/ecu_studio/rom_studio_exports.dart';
import '../../../../state/ecu_studio/rom_studio_seams.dart';
import '../../../widgets/panel.dart';
import 'export_files_copy.dart';
import 'rom_studio_widgets.dart';

Key _k(String name) => Key('ecu_studio_export_$name');

class EcuStudioExportFilesPanel extends ConsumerWidget {
  const EcuStudioExportFilesPanel({
    required this.files,
    required this.heading,
    required this.notice,
    this.only,
    super.key,
  });

  final AsyncNotifierProvider<
    EcuStudioExportFilesController,
    EcuStudioExportFiles
  >
  files;
  final String heading;

  /// Where the files stay and what a copy hands over.
  final String notice;

  /// When set, only these file names are listed: the files one export just
  /// wrote, shown next to its result.
  final Set<String>? only;

  static RomNoticeTone _tone(EcuStudioExportFileOutcome outcome) =>
      switch (outcome) {
        EcuStudioExportFileOutcome.copyReadBack ||
        EcuStudioExportFileOutcome.deleted ||
        EcuStudioExportFileOutcome.pairDeleted => RomNoticeTone.good,
        // Handed over, not checked: said as it is, without the good tone.
        EcuStudioExportFileOutcome.copySaved ||
        EcuStudioExportFileOutcome.copyCancelled => RomNoticeTone.info,
        EcuStudioExportFileOutcome.copyFailed ||
        EcuStudioExportFileOutcome.copyRefused ||
        EcuStudioExportFileOutcome.copyExists ||
        EcuStudioExportFileOutcome.copyLeftBehind ||
        EcuStudioExportFileOutcome.damaged ||
        EcuStudioExportFileOutcome.unreadable ||
        EcuStudioExportFileOutcome.deleteFailed ||
        EcuStudioExportFileOutcome.busy ||
        EcuStudioExportFileOutcome.missing => RomNoticeTone.bad,
      };

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    EcuStudioExportedFile file,
  ) async {
    final l10n = AppLocalizations.of(context);
    final name = file.name;
    final partner = file.partner;
    final style = TextButton.styleFrom(minimumSize: const Size(48, 48));
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        key: _k('delete_dialog'),
        title: Text(l10n.ecuStudioExportDeleteTitle),
        content: SingleChildScrollView(
          child: Text(
            partner == null
                ? l10n.ecuStudioExportDeleteBody(name)
                : l10n.ecuStudioExportDeletePairBody(name, partner),
          ),
        ),
        actions: [
          TextButton(
            key: _k('delete_cancel'),
            style: style,
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.ecuStudioExportDeleteCancel),
          ),
          TextButton(
            key: _k('delete_confirm'),
            style: style,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.ecuStudioExportDeleteConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await ref.read(files.notifier).delete(name);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final state = ref.watch(files).value;
    final availability = ref.watch(ecuStudioSaveCopyAvailabilityProvider);
    final canSaveCopy = availability == EcuStudioSaveCopyAvailability.offered;
    final wanted = only;
    final listed = [
      for (final file in state?.files ?? const <EcuStudioExportedFile>[])
        if (wanted == null || wanted.contains(file.name)) file,
    ];
    final idle = state != null && !state.working;
    final outcome = state?.outcome;
    final subject = state?.subject ?? '';
    final showOutcome =
        outcome != null && (wanted == null || wanted.contains(subject));
    return Panel(
      key: _k('files'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeading(heading),
          // The notice describes the phone: private app storage and a Save a
          // copy dialog. On a computer the notices below say where the files
          // really are, so this one would be false there.
          if (canSaveCopy)
            Text(
              notice,
              key: _k('notice'),
              style: context.texts.bodySmall?.copyWith(
                color: palette.textSecondary,
              ),
            ),
          if (availability == EcuStudioSaveCopyAvailability.readOnlyBuild)
            RomNotice(
              key: _k('save_unavailable'),
              l10n.ecuStudioExportSaveCopyUnavailable,
            ),
          if (availability == EcuStudioSaveCopyAvailability.exportsInDocuments)
            RomNotice(
              key: _k('save_in_documents'),
              l10n.ecuStudioExportSaveCopyInDocuments,
            ),
          if (state == null)
            RomNotice(key: _k('loading'), l10n.ecuStudioExportFilesLoading)
          else if (state.listFailed)
            RomNotice(
              key: _k('list_failed'),
              l10n.ecuStudioExportFilesListFailed,
              tone: RomNoticeTone.bad,
            )
          else if (listed.isEmpty && wanted == null)
            RomNotice(key: _k('empty'), l10n.ecuStudioExportFilesEmpty),
          for (final (index, file) in listed.indexed)
            _ExportedFileRow(
              key: _k('file_$index'),
              index: index,
              file: file,
              canSave: canSaveCopy,
              onSave: idle
                  ? () =>
                        unawaited(ref.read(files.notifier).saveCopy(file.name))
                  : null,
              onDelete: idle
                  ? () => unawaited(_delete(context, ref, file))
                  : null,
            ),
          if (wanted == null &&
              state != null &&
              state.total > state.files.length)
            RomNotice(
              key: _k('more'),
              l10n.ecuStudioExportFilesMore(state.files.length, state.total),
            ),
          if (wanted == null && state != null && state.withheld > 0)
            RomNotice(key: _k('withheld'), l10n.ecuStudioExportFilesWithheld),
          if (showOutcome)
            RomNotice(
              key: _k('outcome'),
              ecuStudioExportFileOutcomeText(l10n, outcome, subject),
              tone: _tone(outcome),
            ),
        ],
      ),
    );
  }
}

class _ExportedFileRow extends StatelessWidget {
  const _ExportedFileRow({
    required this.index,
    required this.file,
    required this.canSave,
    required this.onSave,
    required this.onDelete,
    super.key,
  });

  final int index;
  final EcuStudioExportedFile file;

  /// Whether "Save a copy" is offered at all on this platform and build.
  final bool canSave;
  final VoidCallback? onSave;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final style = ButtonStyle(
      minimumSize: WidgetStateProperty.all(const Size(48, 48)),
    );
    return Padding(
      padding: const EdgeInsets.only(top: Spacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            file.name,
            style: context.texts.bodyMedium?.copyWith(
              color: palette.textPrimary,
              fontFamily: AppTypography.mono,
            ),
          ),
          Text(
            l10n.ecuStudioExportFileSize(file.length),
            style: context.texts.bodySmall?.copyWith(
              color: palette.textSecondary,
            ),
          ),
          const SizedBox(height: Spacing.xs),
          Wrap(
            spacing: Spacing.sm,
            runSpacing: Spacing.xs,
            children: [
              if (canSave)
                OutlinedButton.icon(
                  key: _k('save_$index'),
                  style: style,
                  onPressed: onSave,
                  icon: const Icon(Icons.save_alt, size: 18),
                  // The file name makes each row's button its own for a
                  // screen reader; on screen the row already shows it.
                  label: Text(
                    l10n.ecuStudioExportFileSaveCopy,
                    semanticsLabel: l10n.ecuStudioExportFileSaveCopyOf(
                      file.name,
                    ),
                  ),
                ),
              TextButton.icon(
                key: _k('delete_$index'),
                style: style,
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline, size: 18),
                label: Text(
                  l10n.ecuStudioExportFileDelete,
                  semanticsLabel: l10n.ecuStudioExportFileDeleteOf(file.name),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
