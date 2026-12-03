library;

import '../../../../ecu_studio/ssm/logger_definition.dart';
import '../../../../ecu_studio/ssm/ssm_logger.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../../state/ecu_studio/logger_export_controller.dart';
import '../../../../state/ecu_studio/logger_run_controller.dart';

/// Why a logger definition file was refused.
String loggerDefinitionFailureText(
  AppLocalizations l10n,
  SsmDefinitionFailure reason,
) => switch (reason) {
  SsmDefinitionFailure.tooLarge => l10n.ecuStudioLoggerRejectTooLarge,
  SsmDefinitionFailure.emptyFile => l10n.ecuStudioLoggerRejectEmpty,
  SsmDefinitionFailure.malformedEncoding =>
    l10n.ecuStudioLoggerRejectMalformedEncoding,
  SsmDefinitionFailure.unsupportedEncoding =>
    l10n.ecuStudioLoggerRejectUnsupportedEncoding,
  SsmDefinitionFailure.doctypeForbidden => l10n.ecuStudioLoggerRejectDoctype,
  SsmDefinitionFailure.entityDeclarationForbidden =>
    l10n.ecuStudioLoggerRejectEntity,
  SsmDefinitionFailure.xmlSyntax => l10n.ecuStudioLoggerRejectXmlSyntax,
  SsmDefinitionFailure.tooManyElements =>
    l10n.ecuStudioLoggerRejectStructureLimit,
  SsmDefinitionFailure.tooDeep => l10n.ecuStudioLoggerRejectStructureLimit,
  SsmDefinitionFailure.attributeTooLong =>
    l10n.ecuStudioLoggerRejectStructureLimit,
  SsmDefinitionFailure.tooManyAttributes =>
    l10n.ecuStudioLoggerRejectStructureLimit,
  SsmDefinitionFailure.duplicateAttribute =>
    l10n.ecuStudioLoggerRejectDuplicateAttribute,
  SsmDefinitionFailure.textTooLong => l10n.ecuStudioLoggerRejectStructureLimit,
  SsmDefinitionFailure.wrongRootElement => l10n.ecuStudioLoggerRejectWrongRoot,
  SsmDefinitionFailure.noSsmProtocol => l10n.ecuStudioLoggerRejectNoSsm,
  SsmDefinitionFailure.duplicateSsmProtocol =>
    l10n.ecuStudioLoggerRejectDuplicateSsm,
  SsmDefinitionFailure.tooManyEntries =>
    l10n.ecuStudioLoggerRejectTooManyEntries,
  SsmDefinitionFailure.invalidEntryId =>
    l10n.ecuStudioLoggerRejectInvalidEntryId,
  SsmDefinitionFailure.duplicateEntryId =>
    l10n.ecuStudioLoggerRejectDuplicateEntryId,
};

/// Why an entry of the definition cannot be logged on the connected ECU.
String loggerUnavailableReasonText(
  AppLocalizations l10n,
  SsmUnavailableReason reason,
) => switch (reason) {
  SsmUnavailableReason.unknownId =>
    l10n.ecuStudioLoggerUnavailableSelectionError,
  SsmUnavailableReason.duplicateSelection =>
    l10n.ecuStudioLoggerUnavailableSelectionError,
  SsmUnavailableReason.unsupportedDerived =>
    l10n.ecuStudioLoggerUnavailableDerived,
  SsmUnavailableReason.definitionDefect =>
    l10n.ecuStudioLoggerUnavailableDefinitionDefect,
  SsmUnavailableReason.noCapabilityGate =>
    l10n.ecuStudioLoggerUnavailableNoGate,
  SsmUnavailableReason.capabilityUnknown =>
    l10n.ecuStudioLoggerUnavailableGateUnknown,
  SsmUnavailableReason.capabilityBitClear =>
    l10n.ecuStudioLoggerUnavailableBitClear,
  SsmUnavailableReason.ecuIdNotListed =>
    l10n.ecuStudioLoggerUnavailableEcuIdNotListed,
  SsmUnavailableReason.ecuIdAmbiguousOrDefective =>
    l10n.ecuStudioLoggerUnavailableEcuIdAmbiguous,
  SsmUnavailableReason.noConversion =>
    l10n.ecuStudioLoggerUnavailableNoConversion,
  SsmUnavailableReason.conversionIndexOutOfRange =>
    l10n.ecuStudioLoggerUnavailableSelectionError,
  SsmUnavailableReason.conversionUnsupported =>
    l10n.ecuStudioLoggerUnavailableConversionUnsupported,
  SsmUnavailableReason.storageWidthMismatch =>
    l10n.ecuStudioLoggerUnavailableWidthMismatch,
};

/// Why the ECU init or the start of a run did not succeed.
String loggerStartFailureText(AppLocalizations l10n, SsmStartFailure reason) =>
    switch (reason) {
      SsmStartFailure.alreadyActive => l10n.ecuStudioLoggerStartAlreadyActive,
      SsmStartFailure.capabilityMissing =>
        l10n.ecuStudioLoggerStartCapabilityMissing,
      SsmStartFailure.noSelection => l10n.ecuStudioLoggerStartNoSelection,
      SsmStartFailure.linkBusy => l10n.ecuStudioLoggerStartLinkBusy,
      SsmStartFailure.retired => l10n.ecuStudioLoggerStartRetired,
      SsmStartFailure.stoppedDuringStart => l10n.ecuStudioLoggerStartStopped,
      SsmStartFailure.initNoAnswer => l10n.ecuStudioLoggerStartInitNoAnswer,
      SsmStartFailure.initMalformed => l10n.ecuStudioLoggerStartInitMalformed,
      SsmStartFailure.initNegative => l10n.ecuStudioLoggerStartInitNegative,
      SsmStartFailure.linkFailure => l10n.ecuStudioLoggerStartLinkFailure,
      SsmStartFailure.nothingAvailable =>
        l10n.ecuStudioLoggerStartNothingAvailable,
      SsmStartFailure.parameterExceedsRequestCap =>
        l10n.ecuStudioLoggerStartExceedsCap,
    };

/// Why a run ended.
String loggerStopCauseText(AppLocalizations l10n, LoggerStopCause cause) =>
    switch (cause) {
      LoggerStopCause.requested => l10n.ecuStudioLoggerStopRequested,
      LoggerStopCause.adapterClosed => l10n.ecuStudioLoggerStopAdapterClosed,
      LoggerStopCause.generationChanged =>
        l10n.ecuStudioLoggerStopGenerationChanged,
      LoggerStopCause.tooManyFailures =>
        l10n.ecuStudioLoggerStopTooManyFailures,
      LoggerStopCause.consumerFailed => l10n.ecuStudioLoggerStopConsumerFailed,
      LoggerStopCause.screenLeft => l10n.ecuStudioLoggerStopScreenLeft,
      LoggerStopCause.appBackgrounded => l10n.ecuStudioLoggerStopBackgrounded,
      LoggerStopCause.ecuChanged => l10n.ecuStudioLoggerStopEcuChanged,
      LoggerStopCause.ecuNeedsProbe => l10n.ecuStudioLoggerSelectionNeedsEcu,
      LoggerStopCause.addressGateRefused => l10n.ecuStudioLoggerStopGateRefused,
      LoggerStopCause.ecuChangedDuringRun =>
        l10n.ecuStudioLoggerStopEcuChangedDuringRun,
    };

/// Status of one value in the live table.
String loggerValueStatusText(AppLocalizations l10n, SsmValueStatus status) =>
    switch (status) {
      SsmValueStatus.ok => l10n.ecuStudioLoggerValueOk,
      SsmValueStatus.stale => l10n.ecuStudioLoggerValueStale,
      SsmValueStatus.malformed => l10n.ecuStudioLoggerValueMalformed,
      SsmValueStatus.noAnswer => l10n.ecuStudioLoggerValueNoAnswer,
      SsmValueStatus.negative => l10n.ecuStudioLoggerValueNegative,
    };

/// Why an export wrote nothing.
String loggerExportFailureText(
  AppLocalizations l10n,
  LoggerExportFailure failure,
) => switch (failure) {
  LoggerExportFailure.noSamples => l10n.ecuStudioLoggerExportFailedNoSamples,
  LoggerExportFailure.busy => l10n.ecuStudioLoggerExportFailedBusy,
  LoggerExportFailure.storageFailure => l10n.ecuStudioLoggerExportFailedStorage,
};
