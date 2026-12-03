library;

import '../../../../ecu_studio/flash/programming_backend.dart';
import '../../../../ecu_studio/flash/programming_preflight.dart';
import '../../../../ecu_studio/flash/programming_requirements.dart';
import '../../../../ecu_studio/flash/programming_session.dart';
import '../../../../ecu_studio/flash/programming_state.dart';
import '../../../../ecu_studio/flash/simulation/simulated_backend.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../../state/ecu_studio/simulator_controller.dart' show SimulatorJournalProblem;
import '../../../../state/ecu_studio/simulator_world.dart';

// Engine enums and simulator reason codes in words. Every switch is
// exhaustive with no default branch, so a new engine value stops
// compilation here until it has a sentence.

/// How one preflight check is shown. A check is "passed" only when the
/// whole preflight is clear: once one check blocks, others may not have
/// been evaluated, and an unevaluated check is not a passed one.
enum SimulatorCheckStatus { passed, blocked, notConfirmed }

String simulatorStateText(AppLocalizations l10n, ProgrammingState state) =>
    switch (state) {
      ProgrammingState.unsupported => l10n.ecuStudioSimStateUnsupported,
      ProgrammingState.preflight => l10n.ecuStudioSimStatePreflight,
      ProgrammingState.awaitingAuthorization =>
        l10n.ecuStudioSimStateAwaitingAuthorization,
      ProgrammingState.prepared => l10n.ecuStudioSimStatePrepared,
      ProgrammingState.backingUp => l10n.ecuStudioSimStateBackingUp,
      ProgrammingState.backupVerified => l10n.ecuStudioSimStateBackupVerified,
      ProgrammingState.erasing => l10n.ecuStudioSimStateErasing,
      ProgrammingState.writing => l10n.ecuStudioSimStateWriting,
      ProgrammingState.verifying => l10n.ecuStudioSimStateVerifying,
      ProgrammingState.verified => l10n.ecuStudioSimStateVerified,
      ProgrammingState.refused => l10n.ecuStudioSimStateRefused,
      ProgrammingState.interrupted => l10n.ecuStudioSimStateInterrupted,
      ProgrammingState.outcomeUnknown => l10n.ecuStudioSimStateOutcomeUnknown,
      ProgrammingState.recoveryRequired =>
        l10n.ecuStudioSimStateRecoveryRequired,
      ProgrammingState.completedSimulated =>
        l10n.ecuStudioSimStateCompletedSimulated,
    };

String simulatorStopReasonText(
  AppLocalizations l10n,
  SessionStopReason reason,
) => switch (reason) {
  SessionStopReason.preflightBlocked =>
    l10n.ecuStudioSimStopReasonPreflightBlocked,
  SessionStopReason.consentDenied => l10n.ecuStudioSimStopReasonConsentDenied,
  SessionStopReason.cancelledByOperator =>
    l10n.ecuStudioSimStopReasonCancelledByOperator,
  SessionStopReason.authorizationInvalid =>
    l10n.ecuStudioSimStopReasonAuthorizationInvalid,
  SessionStopReason.connectionGenerationChanged =>
    l10n.ecuStudioSimStopReasonConnectionGenerationChanged,
  SessionStopReason.lifecycleEpochChanged =>
    l10n.ecuStudioSimStopReasonLifecycleEpochChanged,
  SessionStopReason.linkOwnershipLost =>
    l10n.ecuStudioSimStopReasonLinkOwnershipLost,
  SessionStopReason.supplyStale => l10n.ecuStudioSimStopReasonSupplyStale,
  SessionStopReason.supplyOutOfRange =>
    l10n.ecuStudioSimStopReasonSupplyOutOfRange,
  SessionStopReason.supplyNotMeasured =>
    l10n.ecuStudioSimStopReasonSupplyNotMeasured,
  SessionStopReason.stationaryObservationStale =>
    l10n.ecuStudioSimVehicleStationarityUnconfirmed,
  SessionStopReason.identityChanged =>
    l10n.ecuStudioSimStopReasonIdentityChanged,
  SessionStopReason.identityNotObserved =>
    l10n.ecuStudioSimStopReasonIdentityNotObserved,
  SessionStopReason.readFailed => l10n.ecuStudioSimStopReasonReadFailed,
  SessionStopReason.backupMismatch => l10n.ecuStudioSimStopReasonBackupMismatch,
  SessionStopReason.backupNotRepeatable =>
    l10n.ecuStudioSimStopReasonBackupNotRepeatable,
  SessionStopReason.backupIncomplete =>
    l10n.ecuStudioSimStopReasonBackupIncomplete,
  SessionStopReason.dispatchNotSent =>
    l10n.ecuStudioSimStopReasonDispatchNotSent,
  SessionStopReason.dispatchUncertain =>
    l10n.ecuStudioSimStopReasonDispatchUncertain,
  SessionStopReason.dispatchRefusedByEcu =>
    l10n.ecuStudioSimStopReasonDispatchRefusedByEcu,
  SessionStopReason.verifyMismatch => l10n.ecuStudioSimStopReasonVerifyMismatch,
  SessionStopReason.verifyNotObserved =>
    l10n.ecuStudioSimStopReasonVerifyNotObserved,
  SessionStopReason.postObservationFailed =>
    l10n.ecuStudioSimStopReasonPostObservationFailed,
  SessionStopReason.postIdentityMismatch =>
    l10n.ecuStudioSimStopReasonPostIdentityMismatch,
  SessionStopReason.journalFailure => l10n.ecuStudioSimStopReasonJournalFailure,
  SessionStopReason.restoredFromJournal =>
    l10n.ecuStudioSimStopReasonRestoredFromJournal,
  SessionStopReason.observedAfterInterruption =>
    l10n.ecuStudioSimStopReasonObservedAfterInterruption,
};

/// The dispatch certainty the engine reported; null when no request of the
/// step was made yet.
String simulatorCertaintyText(
  AppLocalizations l10n,
  DispatchCertainty? certainty,
) => switch (certainty) {
  null => l10n.ecuStudioSimCertaintyNone,
  DispatchCertainty.provenNotSent => l10n.ecuStudioSimCertaintyNotSent,
  DispatchCertainty.sentAndAcknowledged =>
    l10n.ecuStudioSimCertaintyAcknowledged,
  DispatchCertainty.sentNoAnswer => l10n.ecuStudioSimCertaintyNoAnswer,
  DispatchCertainty.partiallySentOrUnknown => l10n.ecuStudioSimCertaintyPartial,
  DispatchCertainty.refusedByEcu => l10n.ecuStudioSimCertaintyRefused,
};

String simulatorStepText(AppLocalizations l10n, BackendStep step) =>
    switch (step) {
      BackendStep.identify => l10n.ecuStudioSimStepIdentify,
      BackendStep.measureSupply => l10n.ecuStudioSimStepMeasureSupply,
      BackendStep.enterProgramming => l10n.ecuStudioSimStepEnterProgramming,
      BackendStep.readRegion => l10n.ecuStudioSimStepRead,
      BackendStep.eraseRegion => l10n.ecuStudioSimStepErase,
      BackendStep.writeBlock => l10n.ecuStudioSimStepWrite,
      BackendStep.verifyRegion => l10n.ecuStudioSimStepVerify,
      BackendStep.leaveProgramming => l10n.ecuStudioSimStepLeaveProgramming,
      BackendStep.observe => l10n.ecuStudioSimStepObserve,
    };

/// The name of a fault; null is "no fault".
String simulatorFaultText(
  AppLocalizations l10n,
  FaultKind? kind,
) => switch (kind) {
  null => l10n.ecuStudioSimFaultNone,
  FaultKind.linkLossBeforeBytes => l10n.ecuStudioSimFaultLinkLossBeforeBytes,
  FaultKind.linkLossAfterPartialBytes =>
    l10n.ecuStudioSimFaultLinkLossAfterPartialBytes,
  FaultKind.linkLossAfterAcceptanceBeforeReply =>
    l10n.ecuStudioSimFaultLinkLossAfterAcceptance,
  FaultKind.negativeResponse => l10n.ecuStudioSimFaultNegativeResponse,
  FaultKind.missingResponse => l10n.ecuStudioSimFaultMissingResponse,
  FaultKind.timeout => l10n.ecuStudioSimFaultTimeout,
  FaultKind.watchdogExpiry => l10n.ecuStudioSimFaultWatchdogExpiry,
  FaultKind.busError => l10n.ecuStudioSimFaultBusError,
  FaultKind.identityChanged => l10n.ecuStudioSimFaultIdentityChanged,
  FaultKind.competingRequest => l10n.ecuStudioSimFaultCompetingRequest,
  FaultKind.supplyDrop => l10n.ecuStudioSimFaultSupplyDrop,
  FaultKind.corruptedImageBlock => l10n.ecuStudioSimFaultCorruptedImageBlock,
  FaultKind.verificationMismatch => l10n.ecuStudioSimFaultVerificationMismatch,
  FaultKind.corruptedReadBlock => l10n.ecuStudioSimFaultCorruptedReadBlock,
  FaultKind.acknowledgedWithoutEffect =>
    l10n.ecuStudioSimFaultAcknowledgedWithoutEffect,
  FaultKind.journalStorageFailure =>
    l10n.ecuStudioSimFaultJournalStorageFailure,
  FaultKind.processDeath => l10n.ecuStudioSimFaultProcessDeath,
  FaultKind.duplicateConfirmTap => l10n.ecuStudioSimFaultDuplicateTaps,
};

String simulatorInputText(AppLocalizations l10n, SimulatorInput input) =>
    switch (input) {
      SimulatorInput.supplyStale => l10n.ecuStudioSimInputSupplyStale,
      SimulatorInput.supplyOutOfRange => l10n.ecuStudioSimInputSupplyOutOfRange,
      SimulatorInput.storageLow => l10n.ecuStudioSimInputStorageLow,
      SimulatorInput.vehicleMoving => l10n.ecuStudioSimInputVehicleMoving,
      SimulatorInput.linkNotOwned => l10n.ecuStudioSimInputLinkNotOwned,
      SimulatorInput.adapterNotAllowed =>
        l10n.ecuStudioSimInputAdapterNotAllowed,
      SimulatorInput.backupMissing => l10n.ecuStudioSimInputBackupMissing,
      SimulatorInput.checksumMismatch => l10n.ecuStudioSimInputChecksumMismatch,
      SimulatorInput.imageNotReviewed => l10n.ecuStudioSimInputImageNotReviewed,
    };

/// One preflight check, named for what must hold.
String simulatorCheckText(
  AppLocalizations l10n,
  PreflightBlocker blocker,
) => switch (blocker) {
  PreflightBlocker.eligibilityNotAllowed => l10n.ecuStudioSimBlockerEligibility,
  PreflightBlocker.identityNotFromThisConnection =>
    l10n.ecuStudioSimBlockerIdentityConnection,
  PreflightBlocker.operationNotSupported => l10n.ecuStudioSimBlockerOperation,
  PreflightBlocker.requirementsNotTrusted =>
    l10n.ecuStudioSimRequirementsTrusted,
  PreflightBlocker.preflightContextChanged => l10n.ecuStudioSimStableContext,
  PreflightBlocker.requirementsAbsent =>
    l10n.ecuStudioSimBlockerRequirementsAbsent,
  PreflightBlocker.requirementsNotBoundToProfile =>
    l10n.ecuStudioSimBlockerRequirementsBinding,
  PreflightBlocker.readableRegionsNotDeclared =>
    l10n.ecuStudioSimBlockerReadableRegions,
  PreflightBlocker.programmableRegionsNotPermitted =>
    l10n.ecuStudioSimBlockerProgrammableRegions,
  PreflightBlocker.noValidatedRecovery => l10n.ecuStudioSimBlockerRecovery,
  PreflightBlocker.imageHashMismatch => l10n.ecuStudioSimBlockerImageHash,
  PreflightBlocker.imageLengthMismatch => l10n.ecuStudioSimBlockerImageLength,
  PreflightBlocker.checksumLayoutNotDeclared =>
    l10n.ecuStudioSimBlockerChecksumLayout,
  PreflightBlocker.checksumNotOk => l10n.ecuStudioSimBlockerChecksum,
  PreflightBlocker.editOutsidePermittedRegions =>
    l10n.ecuStudioSimBlockerEditOutside,
  PreflightBlocker.backupAbsent => l10n.ecuStudioSimBlockerBackupAbsent,
  PreflightBlocker.backupManifestInvalid =>
    l10n.ecuStudioSimBlockerBackupInvalid,
  PreflightBlocker.backupNotVerified =>
    l10n.ecuStudioSimBlockerBackupNotVerified,
  PreflightBlocker.supplyRangeNotDeclared =>
    l10n.ecuStudioSimBlockerSupplyRange,
  PreflightBlocker.supplyNotMeasured => l10n.ecuStudioSimBlockerSupplyMeasured,
  PreflightBlocker.supplyStale => l10n.ecuStudioSimBlockerSupplyFresh,
  PreflightBlocker.supplyOutOfRange => l10n.ecuStudioSimBlockerSupplyInRange,
  PreflightBlocker.storageInsufficient => l10n.ecuStudioSimBlockerStorage,
  PreflightBlocker.vehicleStationaryNotConfirmed =>
    l10n.ecuStudioSimBlockerStationary,
  PreflightBlocker.linkOwnershipNotHeld =>
    l10n.ecuStudioSimBlockerLinkOwnership,
  PreflightBlocker.competingSession => l10n.ecuStudioSimBlockerCompetingSession,
  PreflightBlocker.competingDiagnosticActivity =>
    l10n.ecuStudioSimBlockerCompetingActivity,
  PreflightBlocker.adapterNotAllowed => l10n.ecuStudioSimBlockerAdapter,
  PreflightBlocker.backendIdentityNotObserved =>
    l10n.ecuStudioSimBlockerBackendIdentityObserved,
  PreflightBlocker.backendIdentityMismatch =>
    l10n.ecuStudioSimBlockerBackendIdentityMatch,
  PreflightBlocker.priorSessionUnresolved =>
    l10n.ecuStudioSimBlockerPriorSession,
  PreflightBlocker.journalUnavailable => l10n.ecuStudioSimBlockerJournal,
};

String simulatorCheckStatusText(
  AppLocalizations l10n,
  SimulatorCheckStatus status,
) => switch (status) {
  SimulatorCheckStatus.passed => l10n.ecuStudioSimCheckPassed,
  SimulatorCheckStatus.blocked => l10n.ecuStudioSimCheckBlocked,
  SimulatorCheckStatus.notConfirmed => l10n.ecuStudioSimCheckNotConfirmed,
};

String simulatorInterruptionText(
  AppLocalizations l10n,
  InterruptionClass interruption,
) => switch (interruption) {
  InterruptionClass.provenNotSent => l10n.ecuStudioSimInterruptionNotSent,
  InterruptionClass.potentiallyAccepted =>
    l10n.ecuStudioSimInterruptionAccepted,
  InterruptionClass.programmingInProgress =>
    l10n.ecuStudioSimInterruptionInProgress,
  InterruptionClass.unknownOutcome => l10n.ecuStudioSimInterruptionUnknown,
  InterruptionClass.completedNotVerified =>
    l10n.ecuStudioSimInterruptionNotVerified,
  InterruptionClass.verifiedNonresponsive =>
    l10n.ecuStudioSimInterruptionNonresponsive,
};

/// The guidance the engine chose. Recipe ids are opaque names of reviewed
/// documents and are shown as they are.
String simulatorGuidanceText(
  AppLocalizations l10n,
  RecoveryGuidance guidance,
) => switch (guidance.kind) {
  RecoveryGuidanceKind.validatedRecipeAvailable =>
    l10n.ecuStudioSimGuidanceRecipe(guidance.recipeIds.join(', ')),
  RecoveryGuidanceKind.externalServiceRequired =>
    l10n.ecuStudioSimGuidanceExternal,
};

String simulatorCancelText(AppLocalizations l10n, CancelResult result) =>
    switch (result) {
      CancelResult.stopped => l10n.ecuStudioSimCancelStopped,
      CancelResult.stopRequested => l10n.ecuStudioSimCancelRequested,
      CancelResult.cancelNotAvailableInDestructivePhase =>
        l10n.ecuStudioSimCancelRefusedDestructive,
      CancelResult.nothingToCancel => l10n.ecuStudioSimCancelNothing,
    };

String simulatorJournalProblemText(AppLocalizations l10n, SimulatorJournalProblem problem) =>
    switch (problem) {
      SimulatorJournalProblem.directoryMissing => l10n.ecuStudioSimJournalFolderMissing,
      SimulatorJournalProblem.fileMissing => l10n.ecuStudioSimJournalFileMissing,
      SimulatorJournalProblem.unreadable => l10n.ecuStudioSimJournalReadFailed,
    };

String simulatorReentryText(AppLocalizations l10n, ReentryStatus status) =>
    switch (status) {
      ReentryStatus.nothingToRecover => l10n.ecuStudioSimReentryNothing,
      ReentryStatus.reentered => l10n.ecuStudioSimReentryRebuilt,
      ReentryStatus.registryBusy => l10n.ecuStudioSimReentryBusy,
      ReentryStatus.backendKindMismatch => l10n.ecuStudioSimReentryOtherBackend,
    };
