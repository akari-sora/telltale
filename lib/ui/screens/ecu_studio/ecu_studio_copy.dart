import '../../../ecu_studio/core/ecu_operation.dart';
import '../../../ecu_studio/identity/ecu_identity_reader.dart';
import '../../../ecu_studio/identity/ecu_profile_registry.dart';
import '../../../ecu_studio/identity/mode09_codec.dart';
import '../../../ecu_studio/identity/operation_eligibility.dart';
import '../../../ecu_studio/openport/openport_adapter.dart';
import '../../../ecu_studio/platform/openport_usb_platform.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../state/ecu_studio/ecu_studio_identity.dart';
import '../../../state/ecu_studio/ecu_studio_session.dart';

String studioStageText(AppLocalizations l, StudioSessionStage stage) =>
    switch (stage) {
      StudioSessionStage.unavailable => l.ecuStudioHubNoHost,
      StudioSessionStage.idle => l.ecuStudioHubIdle,
      StudioSessionStage.listing => l.ecuStudioHubListing,
      StudioSessionStage.candidates => l.ecuStudioHubCandidates,
      StudioSessionStage.requestingPermission => l.ecuStudioHubRequesting,
      StudioSessionStage.permissionDenied => l.ecuStudioHubDenied,
      StudioSessionStage.opening => l.ecuStudioHubOpening,
      StudioSessionStage.adapterIdentified => l.ecuStudioHubIdentified,
      StudioSessionStage.openingChannel => l.ecuStudioHubOpeningChannel,
      StudioSessionStage.channelOpen => l.ecuStudioHubChannelOpen,
      StudioSessionStage.closed => l.ecuStudioHubClosed,
    };

String studioUsbText(
  AppLocalizations l,
  UsbRefusalReason reason,
) => switch (reason) {
  UsbRefusalReason.usbHostUnavailable => l.ecuStudioHubNoHost,
  UsbRefusalReason.deviceNotFound ||
  UsbRefusalReason.detached => l.ecuStudioHubDetached,
  UsbRefusalReason.identityMismatch ||
  UsbRefusalReason.deviceChanged => l.ecuStudioHubChanged,
  UsbRefusalReason.notOpenPort => l.ecuStudioHubWrongDevice,
  UsbRefusalReason.bootloaderMode => l.ecuStudioHubBootloader,
  UsbRefusalReason.storageModeRemoveSdCard => l.ecuStudioHubStorage,
  UsbRefusalReason.dataInterfaceMissing => l.ecuStudioHubInterface,
  UsbRefusalReason.endpointsUnexpected => l.ecuStudioHubEndpoints,
  UsbRefusalReason.permissionDenied => l.ecuStudioHubDenied,
  UsbRefusalReason.permissionNotGranted => l.ecuStudioHubGrant,
  UsbRefusalReason.permissionRequestFailed => l.ecuStudioHubPermissionFailed,
  UsbRefusalReason.permissionRevoked => l.ecuStudioHubRevoked,
  UsbRefusalReason.permissionRequestPending => l.ecuStudioHubPermissionPrompt,
  UsbRefusalReason.alreadyOpen => l.ecuStudioHubAlreadyOpen,
  UsbRefusalReason.releaseInProgress => l.ecuStudioHubReleasing,
  UsbRefusalReason.permissionTimedOut ||
  UsbRefusalReason.timedOut => l.ecuStudioHubTimeout,
  UsbRefusalReason.eventStreamNotListening => l.ecuStudioHubEvents,
  UsbRefusalReason.openFailed => l.ecuStudioHubOpenFailed,
  UsbRefusalReason.claimFailed => l.ecuStudioHubClaimFailed,
  UsbRefusalReason.openCancelled => l.ecuStudioHubCancelled,
  UsbRefusalReason.platformError => l.ecuStudioHubPlatform,
  UsbRefusalReason.malformedReply => l.ecuStudioHubUsbReply,
};

String studioCloseText(AppLocalizations l, StudioCloseCause cause) =>
    switch (cause) {
      StudioCloseCause.owner => l.ecuStudioHubOwner,
      StudioCloseCause.detached => l.ecuStudioHubDetached,
      StudioCloseCause.permissionRevoked => l.ecuStudioHubRevoked,
      StudioCloseCause.ioFailure ||
      StudioCloseCause.usbRefused => l.ecuStudioHubIo,
      StudioCloseCause.adapterError => l.ecuStudioHubAdapterFault,
      StudioCloseCause.writeOutcomeUnknown => l.ecuStudioHubUnknownWrite,
      StudioCloseCause.elmConnected => l.ecuStudioHubElm,
    };

String studioAdapterText(AppLocalizations l, OpenPortFailureKind kind) =>
    switch (kind) {
      OpenPortFailureKind.pipeClosed => l.ecuStudioHubIo,
      OpenPortFailureKind.writeRefused => l.ecuStudioHubNotSent,
      OpenPortFailureKind.writeOutcomeUnknown => l.ecuStudioHubUnknownWrite,
      OpenPortFailureKind.adapterDidNotIdentify => l.ecuStudioHubIdentifyFailed,
      OpenPortFailureKind.adapterRejected => l.ecuStudioHubRejected,
      OpenPortFailureKind.unexpectedReply => l.ecuStudioHubAdapterReply,
      OpenPortFailureKind.invalidState => l.ecuStudioHubStageChanged,
      OpenPortFailureKind.syncLost => l.ecuStudioHubSyncLost,
      OpenPortFailureKind.noReply => l.ecuStudioHubTimeout,
      OpenPortFailureKind.busy => l.ecuStudioHubBusy,
    };

String studioFieldText(AppLocalizations l, IdentityFieldStatus field) =>
    switch (field) {
      IdentityFieldStatus.ok => l.ecuStudioHubOk,
      IdentityFieldStatus.absent => l.ecuStudioHubAbsent,
      IdentityFieldStatus.unsupported => l.ecuStudioHubUnsupported,
      IdentityFieldStatus.malformed => l.ecuStudioHubMalformed,
      IdentityFieldStatus.negative => l.ecuStudioHubNegative,
    };

String studioVinText(AppLocalizations l, VinVerdict verdict) =>
    switch (verdict) {
      VinVerdict.singleVin => l.ecuStudioHubSingle,
      VinVerdict.noVin => l.ecuStudioHubNone,
      VinVerdict.conflictingVins => l.ecuStudioHubConflict,
    };

String? studioOriginText(AppLocalizations l, IdentityOrigin origin) =>
    switch (origin) {
      IdentityOrigin.liveVehicle => null,
      IdentityOrigin.rigNetwork => l.ecuStudioRigAdapter,
      IdentityOrigin.demo => l.ecuStudioHubDemo,
      IdentityOrigin.replay => l.ecuStudioHubReplay,
      IdentityOrigin.imported => l.ecuStudioHubImported,
    };

String studioIdentityFailureText(
  AppLocalizations l,
  StudioIdentityFailure reason,
) => switch (reason) {
  StudioIdentityFailure.readFailed => l.ecuStudioHubInterrupted,
  StudioIdentityFailure.profilesUnavailable => l.ecuStudioHubProfilesFailed,
};

String studioProfileText(AppLocalizations l, ProfileMatch match) =>
    switch (match) {
      ProfileUnknown() => l.ecuStudioHubProfileUnknown,
      ProfileCandidate() => l.ecuStudioHubCandidate,
      ProfileAmbiguous() => l.ecuStudioHubAmbiguous,
      ProfileExact() => l.ecuStudioHubExact,
    };

String studioFactText(AppLocalizations l, ProfileFactKind fact) =>
    switch (fact) {
      ProfileFactKind.hardwarePartNumber => l.ecuStudioHubHardware,
      ProfileFactKind.market => l.ecuStudioHubMarket,
      ProfileFactKind.modelYear => l.ecuStudioHubYear,
      ProfileFactKind.transmission => l.ecuStudioHubTransmission,
    };

String studioOperationText(AppLocalizations l, EcuStudioOperation op) =>
    switch (op) {
      EcuStudioOperation.simulatedBackup => l.ecuStudioSimOperationBackup,
      EcuStudioOperation.simulatedProgram => l.ecuStudioSimOperationProgram,
      EcuStudioOperation.genericObdRead => l.ecuStudioHubGenericRead,
      EcuStudioOperation.enhancedLogging => l.ecuStudioHubEnhanced,
      EcuStudioOperation.romBackup => l.ecuStudioHubBackup,
      EcuStudioOperation.offlineEdit => l.ecuStudioHubEdit,
      EcuStudioOperation.benchProgram => l.ecuStudioHubBench,
      EcuStudioOperation.liveProgram => l.ecuStudioHubLive,
    };

String studioBlockerText(AppLocalizations l, EligibilityBlocker blocker) =>
    switch (blocker) {
      EligibilityBlocker.noLiveIdentity => l.ecuStudioHubNeedIdentity,
      EligibilityBlocker.identityNotFromLiveVehicle => l.ecuStudioHubNotLive,
      EligibilityBlocker.vinConflict => l.ecuStudioHubConflict,
      EligibilityBlocker.identityReadInterrupted => l.ecuStudioHubInterrupted,
      EligibilityBlocker.profileNotTrusted => l.ecuStudioHubProfileNotTrusted,
      EligibilityBlocker.vinNotRead => l.ecuStudioHubNone,
      EligibilityBlocker.matchNotForThisIdentity => l.ecuStudioHubOtherIdentity,
      EligibilityBlocker.profileNotCurrent => l.ecuStudioHubOldProfile,
      EligibilityBlocker.calibrationIdNotObserved => l.ecuStudioHubMissingCal,
      EligibilityBlocker.profileUnknown => l.ecuStudioHubNeedProfile,
      EligibilityBlocker.profileAmbiguous => l.ecuStudioHubAmbiguous,
      EligibilityBlocker.profileCandidateOnly => l.ecuStudioHubNeedExact,
      EligibilityBlocker.profileRevoked => l.ecuStudioHubRevokedProfile,
      EligibilityBlocker.operationNotGranted => l.ecuStudioHubNotGranted,
      EligibilityBlocker.qualificationBelowRequired => l.ecuStudioHubLowTier,
      EligibilityBlocker.syntheticProfile => l.ecuStudioHubFixtureOnly,
    };

String studioOperationBlockerText(
  AppLocalizations l,
  EcuStudioOperation operation,
  EligibilityBlocker blocker,
) {
  if ((operation == EcuStudioOperation.enhancedLogging ||
          operation == EcuStudioOperation.genericObdRead) &&
      blocker == EligibilityBlocker.noLiveIdentity) {
    return l.ecuStudioReadCurrentIdentity;
  }
  if (operation == EcuStudioOperation.enhancedLogging &&
      blocker == EligibilityBlocker.profileUnknown) {
    return l.ecuStudioHubProfilesFailed;
  }
  return studioBlockerText(l, blocker);
}
