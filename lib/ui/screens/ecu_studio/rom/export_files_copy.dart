/// Sentences for what became of a copy or a deletion of an exported file.
/// Shared by the ROM workspace and the logger, which list their exports
/// through the same panel.
library;

import '../../../../l10n/generated/app_localizations.dart';
import '../../../../state/ecu_studio/rom_studio_exports.dart';

/// [name] is the file the outcome is about.
String ecuStudioExportFileOutcomeText(
  AppLocalizations l10n,
  EcuStudioExportFileOutcome outcome,
  String name,
) => switch (outcome) {
  // Handed to the system dialog only; nothing was read back.
  EcuStudioExportFileOutcome.copySaved => l10n.ecuStudioExportCopyHandedOver(
    name,
  ),
  EcuStudioExportFileOutcome.copyReadBack => l10n.ecuStudioExportCopyReadBack(
    name,
  ),
  EcuStudioExportFileOutcome.copyLeftBehind =>
    l10n.ecuStudioExportCopyLeftBehind(name),
  EcuStudioExportFileOutcome.copyCancelled => l10n.ecuStudioExportCopyCancelled(
    name,
  ),
  EcuStudioExportFileOutcome.copyFailed => l10n.ecuStudioExportCopyFailed(name),
  EcuStudioExportFileOutcome.copyRefused => l10n.ecuStudioExportCopyRefused(
    name,
  ),
  EcuStudioExportFileOutcome.copyExists => l10n.ecuStudioExportCopyExists(name),
  EcuStudioExportFileOutcome.unreadable => l10n.ecuStudioExportUnreadable(name),
  EcuStudioExportFileOutcome.deleted => l10n.ecuStudioExportDeleted(name),
  EcuStudioExportFileOutcome.pairDeleted => l10n.ecuStudioExportPairDeleted(
    name,
  ),
  EcuStudioExportFileOutcome.damaged => l10n.ecuStudioExportDamaged(name),
  EcuStudioExportFileOutcome.deleteFailed => l10n.ecuStudioExportDeleteFailed(
    name,
  ),
  EcuStudioExportFileOutcome.busy => l10n.ecuStudioExportBusy,
  EcuStudioExportFileOutcome.missing => l10n.ecuStudioExportMissing(name),
};
