/// Screen copy for every engine verdict, rejection and reason the ROM
/// workspace shows.
///
/// Each switch is exhaustive and has no default branch, so a new engine value
/// stops the build here instead of falling through to a wrong sentence.
library;

import '../../../../diagnostics/service_recipes/active_test_profile.dart'
    show EvidenceQualificationTier;
import '../../../../ecu_studio/rom/definition/definition_xml.dart';
import '../../../../ecu_studio/rom/image/rom_backup_manifest.dart';
import '../../../../ecu_studio/rom/image/rom_checksum.dart';
import '../../../../ecu_studio/rom/image/rom_compare.dart';
import '../../../../ecu_studio/rom/image/rom_image.dart';
import '../../../../ecu_studio/rom/workspace/rom_workspace.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../../state/ecu_studio/rom_studio_seams.dart';
import '../../../../state/ecu_studio/rom_studio_workspace.dart';

String romImageRejectionText(AppLocalizations l10n, RomImageRejection reason) =>
    switch (reason) {
      RomImageRejection.empty => l10n.ecuStudioRomImageEmpty,
      RomImageRejection.oversize => l10n.ecuStudioRomImageOversize,
      RomImageRejection.nonByteValue => l10n.ecuStudioRomImageNonByte,
    };

String romFileFailureText(
  AppLocalizations l10n,
  RomStudioFileFailure failure,
) => switch (failure) {
  RomStudioFileFailure.pickerFailed => l10n.ecuStudioRomPickerFailed,
  RomStudioFileFailure.readFailed => l10n.ecuStudioRomReadFailed,
  RomStudioFileFailure.duplicateFileName => l10n.ecuStudioRomDuplicateFileName,
  RomStudioFileFailure.pickIncomplete => l10n.ecuStudioRomPickIncomplete,
  RomStudioFileFailure.lengthMismatch => l10n.ecuStudioRomLengthMismatch,
};

/// Several reasons share a sentence; the screen shows the reason code and
/// the field next to it, so the exact reason is never lost.
String romManifestRejectionText(
  AppLocalizations l10n,
  RomManifestRejection reason,
) => switch (reason) {
  RomManifestRejection.inputTooLarge => l10n.ecuStudioRomManifestTooLarge,
  RomManifestRejection.notJson ||
  RomManifestRejection.notAnObject => l10n.ecuStudioRomManifestNotJson,
  RomManifestRejection.unknownKey => l10n.ecuStudioRomManifestUnknownKey,
  RomManifestRejection.missingKey => l10n.ecuStudioRomManifestMissingKey,
  RomManifestRejection.wrongType => l10n.ecuStudioRomManifestWrongType,
  RomManifestRejection.unsupportedSchemaVersion =>
    l10n.ecuStudioRomManifestSchemaVersion,
  RomManifestRejection.unknownEnumValue =>
    l10n.ecuStudioRomManifestUnknownValue,
  RomManifestRejection.invalidSha256 ||
  RomManifestRejection.invalidLength ||
  RomManifestRejection.invalidText ||
  RomManifestRejection.invalidTimestamp ||
  RomManifestRejection.invalidInterval ||
  RomManifestRejection.invalidRevision ||
  RomManifestRejection.invalidFillByte => l10n.ecuStudioRomManifestInvalidValue,
  RomManifestRejection.coverageEmpty ||
  RomManifestRejection.coverageTooManySegments ||
  RomManifestRejection.coverageGap ||
  RomManifestRejection.coverageOverlap ||
  RomManifestRejection.coveragePastEnd => l10n.ecuStudioRomManifestCoverage,
  RomManifestRejection.baselineRequired ||
  RomManifestRejection.baselineNotAllowed ||
  RomManifestRejection.parentRequired ||
  RomManifestRejection.parentNotAllowed ||
  RomManifestRejection.verificationWithUnreadBytes ||
  RomManifestRejection.originNotAllowedForReadback ||
  // The verification claim of a read-twice or baseline comparison does not
  // hold: the two reads are one pass, unproven, or disagree.
  RomManifestRejection.sameAcquisition ||
  RomManifestRejection.comparisonUnproven ||
  RomManifestRejection.comparisonMismatch =>
    l10n.ecuStudioRomManifestContradiction,
};

String romManifestCompatibilityText(
  AppLocalizations l10n,
  ManifestCompatibility verdict,
) => switch (verdict) {
  ManifestCompatibility.noManifest => l10n.ecuStudioRomManifestNone,
  ManifestCompatibility.validated => l10n.ecuStudioRomManifestValidated,
  ManifestCompatibility.lengthMismatch =>
    l10n.ecuStudioRomManifestLengthMismatch,
  ManifestCompatibility.shaMismatch => l10n.ecuStudioRomManifestShaMismatch,
  ManifestCompatibility.fillByteMismatch =>
    l10n.ecuStudioRomManifestFillMismatch,
};

String romImageOriginText(AppLocalizations l10n, RomImageOrigin origin) =>
    switch (origin) {
      RomImageOrigin.desktopToolImport => l10n.ecuStudioRomOriginDesktopImport,
      RomImageOrigin.ecuReadback => l10n.ecuStudioRomOriginEcuReadback,
      RomImageOrigin.syntheticFixture => l10n.ecuStudioRomOriginSynthetic,
      RomImageOrigin.editedExport => l10n.ecuStudioRomOriginEditedExport,
    };

String romProfileCompatibilityText(
  AppLocalizations l10n,
  ProfileCompatibility verdict,
) => switch (verdict) {
  ProfileCompatibility.noProfile => l10n.ecuStudioRomProfileCompatNone,
  ProfileCompatibility.lengthMatchesGeometry =>
    l10n.ecuStudioRomProfileCompatMatch,
  ProfileCompatibility.lengthMismatch => l10n.ecuStudioRomProfileCompatMismatch,
  // Two documents agree with each other; neither is a reading of the ECU, so
  // the sentence says so instead of calling the file a match for the ECU.
  ProfileCompatibility.referenceMatches =>
    l10n.ecuStudioRomProfileCompatReferenceMatch,
  ProfileCompatibility.referenceMismatch =>
    l10n.ecuStudioRomProfileCompatReferenceMismatch,
};

String romEvidenceTierText(
  AppLocalizations l10n,
  EvidenceQualificationTier tier,
) => switch (tier) {
  EvidenceQualificationTier.syntheticFixture => l10n.ecuStudioRomTierSynthetic,
  EvidenceQualificationTier.needsSource => l10n.ecuStudioRomTierNeedsSource,
  EvidenceQualificationTier.needsBench => l10n.ecuStudioRomTierNeedsBench,
  EvidenceQualificationTier.benchQualified => l10n.ecuStudioRomTierBench,
  EvidenceQualificationTier.vehicleQualified => l10n.ecuStudioRomTierVehicle,
};

String romEditBlockText(
  AppLocalizations l10n,
  RomStudioEditBlock block,
) => switch (block) {
  RomStudioEditBlock.profileRevoked => l10n.ecuStudioRomEditBlockRevoked,
  RomStudioEditBlock.profileNotCurrent => l10n.ecuStudioRomEditBlockNotCurrent,
  RomStudioEditBlock.profileDoesNotGrantOfflineEdit =>
    l10n.ecuStudioRomEditBlockNotGranted,
  RomStudioEditBlock.otherEligibilityBlocker => l10n.ecuStudioRomEditBlockOther,
};

const int _mebibyte = 1024 * 1024;

/// Several reasons share a sentence; the screen shows the reason code, the
/// file and the subject next to it. The limits are read from the engine.
String romDefinitionFailureText(
  AppLocalizations l10n,
  DefinitionFailure reason,
) => switch (reason) {
  DefinitionFailure.emptySet => l10n.ecuStudioRomDefFailEmptySet,
  DefinitionFailure.tooManyFiles => l10n.ecuStudioRomDefFailTooManyFiles(
    maxDefinitionFiles,
  ),
  DefinitionFailure.setTooLarge => l10n.ecuStudioRomDefFailSetTooLarge(
    maxDefinitionSetBytes ~/ _mebibyte,
  ),
  DefinitionFailure.invalidFileName => l10n.ecuStudioRomDefFailFileName,
  DefinitionFailure.fileTooLarge => l10n.ecuStudioRomDefFailFileTooLarge(
    maxDefinitionFileBytes ~/ _mebibyte,
  ),
  DefinitionFailure.fileEmpty => l10n.ecuStudioRomDefFailFileEmpty,
  DefinitionFailure.malformedEncoding ||
  DefinitionFailure.unsupportedEncoding => l10n.ecuStudioRomDefFailEncoding,
  DefinitionFailure.doctypeForbidden => l10n.ecuStudioRomDefFailDoctype,
  DefinitionFailure.entityDeclarationForbidden ||
  DefinitionFailure.entityReferenceForbidden => l10n.ecuStudioRomDefFailEntity,
  DefinitionFailure.malformedXml ||
  DefinitionFailure.duplicateAttribute => l10n.ecuStudioRomDefFailMalformedXml,
  DefinitionFailure.tooManyElements ||
  DefinitionFailure.tooDeep ||
  DefinitionFailure.attributeTooLong ||
  DefinitionFailure.tooManyAttributes ||
  DefinitionFailure.textTooLong ||
  DefinitionFailure.tooManyTables => l10n.ecuStudioRomDefFailXmlLimit,
  DefinitionFailure.unexpectedRoot => l10n.ecuStudioRomDefFailUnexpectedRoot,
  DefinitionFailure.mixedFormat => l10n.ecuStudioRomDefFailMixedFormat,
  DefinitionFailure.missingXmlId => l10n.ecuStudioRomDefFailMissingId,
  DefinitionFailure.duplicateXmlId => l10n.ecuStudioRomDefFailDuplicateId,
  DefinitionFailure.invalidNumber ||
  DefinitionFailure.unknownEndian => l10n.ecuStudioRomDefFailBadValue,
  DefinitionFailure.duplicateScalingName ||
  DefinitionFailure.duplicateBaseReference =>
    l10n.ecuStudioRomDefFailDuplicateName,
  DefinitionFailure.pathLikeReference => l10n.ecuStudioRomDefFailPathReference,
  DefinitionFailure.missingBase => l10n.ecuStudioRomDefFailMissingBase,
  DefinitionFailure.inheritanceCycle => l10n.ecuStudioRomDefFailCycle,
  DefinitionFailure.inheritanceTooDeep => l10n.ecuStudioRomDefFailTooDeep,
  DefinitionFailure.unknownDefinition =>
    l10n.ecuStudioRomDefFailUnknownDefinition,
};

String romDefinitionCompatibilityText(
  AppLocalizations l10n,
  DefinitionCompatibility verdict,
) => switch (verdict) {
  DefinitionCompatibility.noDefinition => l10n.ecuStudioRomDefCompatNone,
  DefinitionCompatibility.match => l10n.ecuStudioRomDefCompatMatch,
  DefinitionCompatibility.sizeMismatch => l10n.ecuStudioRomDefCompatSize,
  DefinitionCompatibility.idMismatch => l10n.ecuStudioRomDefCompatId,
  DefinitionCompatibility.notCheckable =>
    l10n.ecuStudioRomDefCompatNotCheckable,
};

String romTableTierText(AppLocalizations l10n, TableAccessTier tier) =>
    switch (tier) {
      TableAccessTier.editable => l10n.ecuStudioRomTierEditable,
      TableAccessTier.viewOnly => l10n.ecuStudioRomTierViewOnly,
      TableAccessTier.unavailable => l10n.ecuStudioRomTierUnavailable,
    };

String romTableAccessReasonText(
  AppLocalizations l10n,
  TableAccessReason reason,
) => switch (reason) {
  TableAccessReason.definitionUnresolved => l10n.ecuStudioRomWhyUnresolved,
  TableAccessReason.definitionUnsupported => l10n.ecuStudioRomWhyUnsupported,
  TableAccessReason.definitionInvalid => l10n.ecuStudioRomWhyInvalid,
  TableAccessReason.footprintOutsideImage => l10n.ecuStudioRomWhyOutsideImage,
  TableAccessReason.definitionSizeMismatch => l10n.ecuStudioRomWhyDefSize,
  TableAccessReason.definitionIdMismatch => l10n.ecuStudioRomWhyDefId,
  TableAccessReason.definitionNotCheckable =>
    l10n.ecuStudioRomWhyDefNotCheckable,
  TableAccessReason.scalingHasNoInverse => l10n.ecuStudioRomWhyNoInverse,
  TableAccessReason.scalingInverseInvalid => l10n.ecuStudioRomWhyInverseInvalid,
  TableAccessReason.scalingInverseInconsistent =>
    l10n.ecuStudioRomWhyInverseInconsistent,
  TableAccessReason.nothingToEdit => l10n.ecuStudioRomWhyNothingToEdit,
  TableAccessReason.noProfile => l10n.ecuStudioRomWhyNoProfile,
  TableAccessReason.profileGeometryMismatch =>
    l10n.ecuStudioRomWhyProfileGeometry,
  TableAccessReason.profileReferenceMismatch =>
    l10n.ecuStudioRomWhyProfileReference,
  TableAccessReason.offlineEditDenied => l10n.ecuStudioRomWhyOfflineEditDenied,
  TableAccessReason.overlapsProtectedRegion => l10n.ecuStudioRomWhyProtected,
  TableAccessReason.overlapsUnreadableRegion => l10n.ecuStudioRomWhyUnreadable,
  TableAccessReason.overlapsChecksumRegion =>
    l10n.ecuStudioRomWhyChecksumRegion,
  TableAccessReason.overlapsChecksumTable => l10n.ecuStudioRomWhyChecksumTable,
  TableAccessReason.overlapsInternalId => l10n.ecuStudioRomWhyInternalId,
  TableAccessReason.manifestDoesNotMatchImage =>
    l10n.ecuStudioRomWhyManifestMismatch,
  TableAccessReason.coverageSyntheticFill => l10n.ecuStudioRomWhyCoverageFill,
  TableAccessReason.coverageNotRead => l10n.ecuStudioRomWhyCoverageNotRead,
};

String romTableViewStatusText(AppLocalizations l10n, TableViewStatus status) =>
    switch (status) {
      TableViewStatus.ok => l10n.ecuStudioRomViewStatusOk,
      TableViewStatus.unknownTable => l10n.ecuStudioRomViewStatusUnknown,
      TableViewStatus.unavailable => l10n.ecuStudioRomViewStatusUnavailable,
    };

String romCellEditRejectionText(
  AppLocalizations l10n,
  CellEditRejection reason,
) => switch (reason) {
  CellEditRejection.unknownTable => l10n.ecuStudioRomViewStatusUnknown,
  CellEditRejection.tableNotEditable => l10n.ecuStudioRomEditRejectNotEditable,
  CellEditRejection.overlapsNonEditableTable =>
    l10n.ecuStudioRomEditRejectSharedBytes,
  CellEditRejection.cellOutOfRange => l10n.ecuStudioRomEditRejectCellRange,
  CellEditRejection.nonFinite => l10n.ecuStudioRomEditRejectNonFinite,
  CellEditRejection.outOfDeclaredRange =>
    l10n.ecuStudioRomEditRejectDeclaredRange,
  CellEditRejection.outOfStorageRange =>
    l10n.ecuStudioRomEditRejectStorageRange,
  CellEditRejection.inverseFailed => l10n.ecuStudioRomEditRejectInverse,
  CellEditRejection.noChange => l10n.ecuStudioRomEditRejectNoChange,
  CellEditRejection.internalInconsistency =>
    l10n.ecuStudioRomEditRejectInconsistent,
};

String romHistoryOutcomeText(
  AppLocalizations l10n,
  HistoryStepOutcome outcome,
) => switch (outcome) {
  HistoryStepOutcome.applied => l10n.ecuStudioRomHistoryApplied,
  HistoryStepOutcome.nothingToStep => l10n.ecuStudioRomHistoryNothing,
  HistoryStepOutcome.internalInconsistency =>
    l10n.ecuStudioRomHistoryInconsistent,
};

String romChecksumStateText(
  AppLocalizations l10n,
  WorkspaceChecksumState state,
) => switch (state) {
  WorkspaceChecksumState.unknownLayout =>
    l10n.ecuStudioRomChecksumUnknownLayout,
  WorkspaceChecksumState.tableOutOfBounds =>
    l10n.ecuStudioRomChecksumOutOfBounds,
  WorkspaceChecksumState.layoutUnconfirmed =>
    l10n.ecuStudioRomChecksumLayoutUnconfirmed,
  WorkspaceChecksumState.destinationConflict =>
    l10n.ecuStudioRomChecksumDestinationConflict,
  WorkspaceChecksumState.reported => l10n.ecuStudioRomChecksumReported,
};

String romChecksumVerdictText(
  AppLocalizations l10n,
  ChecksumTableVerdict verdict,
) => switch (verdict) {
  ChecksumTableVerdict.allActiveEntriesOk => l10n.ecuStudioRomChecksumVerdictOk,
  ChecksumTableVerdict.allDisabled => l10n.ecuStudioRomChecksumVerdictDisabled,
  ChecksumTableVerdict.hasMismatch => l10n.ecuStudioRomChecksumVerdictMismatch,
  ChecksumTableVerdict.hasUncomputableEntry =>
    l10n.ecuStudioRomChecksumVerdictUncomputable,
};

String romFlashReviewVerdictText(
  AppLocalizations l10n,
  FlashReviewVerdict verdict,
) => switch (verdict) {
  FlashReviewVerdict.eligibleForReview => l10n.ecuStudioRomReviewEligible,
  FlashReviewVerdict.notEligible => l10n.ecuStudioRomReviewNotEligible,
};

String romFlashReviewBlockerText(
  AppLocalizations l10n,
  FlashReviewBlocker blocker,
) => switch (blocker) {
  FlashReviewBlocker.noProfile => l10n.ecuStudioRomBlockerNoProfile,
  FlashReviewBlocker.profileGeometryMismatch =>
    l10n.ecuStudioRomBlockerProfileGeometry,
  FlashReviewBlocker.profileReferenceMismatch =>
    l10n.ecuStudioRomWhyProfileReference,
  FlashReviewBlocker.profileReferenceMissing =>
    l10n.ecuStudioRomBlockerReferenceMissing,
  FlashReviewBlocker.offlineEditDenied => l10n.ecuStudioRomWhyOfflineEditDenied,
  FlashReviewBlocker.syntheticProfile =>
    l10n.ecuStudioRomBlockerSyntheticProfile,
  FlashReviewBlocker.noDefinition => l10n.ecuStudioRomBlockerNoDefinition,
  FlashReviewBlocker.definitionSizeMismatch => l10n.ecuStudioRomWhyDefSize,
  FlashReviewBlocker.definitionIdMismatch => l10n.ecuStudioRomWhyDefId,
  FlashReviewBlocker.definitionNotCheckable =>
    l10n.ecuStudioRomWhyDefNotCheckable,
  FlashReviewBlocker.noManifest => l10n.ecuStudioRomBlockerNoManifest,
  FlashReviewBlocker.manifestNotValidated =>
    l10n.ecuStudioRomBlockerManifestNotValidated,
  // Raised for every validated manifest, because this app has no ECU
  // readback of its own: the sentence must not claim that bytes are missing
  // (a manifest may state that every byte was read), nor suggest a readback.
  FlashReviewBlocker.provenanceNotDeviceReadback =>
    l10n.ecuStudioRomBlockerNotReadHere,
  FlashReviewBlocker.editAncestryUnverified => l10n.ecuStudioRomBlockerAncestry,
  FlashReviewBlocker.noChecksumLayout =>
    l10n.ecuStudioRomBlockerNoChecksumLayout,
  FlashReviewBlocker.checksumEntriesNotAllOk =>
    l10n.ecuStudioRomBlockerChecksumEntries,
  FlashReviewBlocker.unattributedBytes => l10n.ecuStudioRomBlockerUnattributed,
  FlashReviewBlocker.changedTableNotEditable =>
    l10n.ecuStudioRomBlockerChangedNotEditable,
};

String romExportRefusalText(AppLocalizations l10n, RomExportRefusal reason) =>
    switch (reason) {
      RomExportRefusal.unattributedChanges =>
        l10n.ecuStudioRomRefusedUnattributed,
      RomExportRefusal.checksumLayoutUnconfirmed =>
        l10n.ecuStudioRomRefusedLayoutUnconfirmed,
      RomExportRefusal.checksumDestinationConflict =>
        l10n.ecuStudioRomRefusedDestination,
      RomExportRefusal.exportIdentificationMismatch =>
        l10n.ecuStudioRomRefusedIdentification,
      RomExportRefusal.checksumTableOutOfBounds =>
        l10n.ecuStudioRomRefusedChecksumBounds,
      RomExportRefusal.checksumEntryNotComputable =>
        l10n.ecuStudioRomRefusedChecksumEntry,
      RomExportRefusal.manifestRejected => l10n.ecuStudioRomRefusedManifest,
      RomExportRefusal.coverageContradicted => l10n.ecuStudioRomRefusedCoverage,
    };

String romSaveFailureText(
  AppLocalizations l10n,
  RomStudioSaveFailure failure,
) => switch (failure) {
  RomStudioSaveFailure.targetIsSource =>
    l10n.ecuStudioRomSaveFailedTargetIsSource,
  RomStudioSaveFailure.artifactBusy => l10n.ecuStudioRomSaveFailedBusy,
  RomStudioSaveFailure.storageFailure => l10n.ecuStudioRomSaveFailedStorage,
  RomStudioSaveFailure.stale => l10n.ecuStudioRomSaveFailedStale,
  RomStudioSaveFailure.accessWithdrawn => l10n.ecuStudioRomSaveFailedWithdrawn,
};

/// The changed-cells summary. The engine stops listing changed cells at a
/// cap; past it ([cellsCut]) [cells] is how many were listed, so the
/// sentence gives a lower bound instead of a count it cannot know.
String romChangesSummaryText(
  AppLocalizations l10n, {
  required int cells,
  required bool cellsCut,
  required int tables,
  required int bytes,
}) => cellsCut
    ? l10n.ecuStudioRomChangesSummaryAtLeast(cells, tables, bytes)
    : l10n.ecuStudioRomChangesSummary(cells, tables, bytes);

/// What an export changed, as [romChangesSummaryText] states it.
String romExportChangedText(
  AppLocalizations l10n, {
  required int cells,
  required bool cellsCut,
  required int bytes,
}) => cellsCut
    ? l10n.ecuStudioRomExportChangedAtLeast(cells, bytes)
    : l10n.ecuStudioRomExportChanged(cells, bytes);

String romCompareVerdictText(
  AppLocalizations l10n,
  RomCompareVerdict verdict,
) => switch (verdict) {
  RomCompareVerdict.identical => l10n.ecuStudioRomCompareIdentical,
  RomCompareVerdict.different => l10n.ecuStudioRomCompareDifferent,
  RomCompareVerdict.notComparable => l10n.ecuStudioRomCompareNotComparable,
};

String romNotComparableReasonText(
  AppLocalizations l10n,
  RomNotComparableReason reason,
) => switch (reason) {
  RomNotComparableReason.lengthMismatch => l10n.ecuStudioRomCompareReasonLength,
  RomNotComparableReason.nothingToCompare =>
    l10n.ecuStudioRomCompareReasonNothing,
};
