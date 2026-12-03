/// The logs this screen exported, each with a copy out through the system
/// "save as" dialog and a way to delete it.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../../../state/ecu_studio/logger_export_controller.dart';
import '../rom/rom_export_files_panel.dart';

/// Shown with or without an adapter session: a log exported on another day
/// is reachable only from here.
class LoggerExportFilesSection extends ConsumerWidget {
  const LoggerExportFilesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final hasRigLogs = ref.watch(ecuStudioLoggerExportFilesProvider).value?.files
        .any((file) => file.name.startsWith(loggerRigFilePrefix)) ?? false;
    return EcuStudioExportFilesPanel(
      files: ecuStudioLoggerExportFilesProvider,
      heading: l10n.ecuStudioLoggerExportFilesHeading,
      notice: hasRigLogs
          ? '${l10n.ecuStudioLoggerExportFilesNotice}\n${l10n.ecuStudioLoggerRigFiles}'
          : l10n.ecuStudioLoggerExportFilesNotice,
    );
  }
}

/// Whether the result line of the last export may still name [path]: not
/// once the file was deleted from the exported logs panel. A listing still
/// being read (it is read again after every export) proves nothing.
bool loggerExportStillListed(WidgetRef ref, String path) {
  final files = ref.watch(ecuStudioLoggerExportFilesProvider);
  final listing = files.isLoading ? null : files.value;
  if (listing == null || listing.listFailed) return true;
  return listing.contains(path.substring(path.lastIndexOf('/') + 1));
}
