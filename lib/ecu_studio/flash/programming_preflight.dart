library;

import '../core/address_interval.dart';
import '../core/ecu_operation.dart';
import '../identity/ecu_identity_reader.dart';
import '../identity/ecu_profile.dart';
import '../identity/ecu_profile_registry.dart';
import '../identity/operation_eligibility.dart';
import '../rom/image/rom_backup_manifest.dart';
import '../rom/image/rom_checksum.dart';
import '../rom/image/rom_compare.dart';
import '../rom/image/rom_image.dart';
import 'programming_backend.dart';
import 'programming_journal.dart';
import 'programming_requirements.dart';
// The backup types live with the session because only the session may
// construct them; this import is what makes a caller-made backup
// impossible.
import 'programming_session.dart'
    show BackupReadOutcome, PartialBackupRead, VerifiedBackupRead;

// Preflight: every reason a programming session may not start, collected
// as typed blockers. All must be clear. There is no override, force or
// acknowledgement input anywhere in this file (GitLab #22: "Missing
// evidence means disabled, not a warning-checkbox override").

/// One reason a session may not proceed. Closed: UI text maps from these.
enum PreflightBlocker {
  /// `evaluateOperation` did not allow the exact operation.
  eligibilityNotAllowed,

  /// The identity snapshot was read on another connection than the one
  /// that would be programmed.
  identityNotFromThisConnection,

  /// The job's operation is not one this job type performs.
  operationNotSupported,
  requirementsAbsent,
  requirementsNotBoundToProfile,
  requirementsNotTrusted,
  preflightContextChanged,
  readableRegionsNotDeclared,
  programmableRegionsNotPermitted,
  noValidatedRecovery,
  imageHashMismatch,
  imageLengthMismatch,
  checksumLayoutNotDeclared,
  checksumNotOk,
  editOutsidePermittedRegions,
  backupAbsent,
  backupManifestInvalid,
  backupNotVerified,
  supplyRangeNotDeclared,
  supplyNotMeasured,
  supplyStale,
  supplyOutOfRange,
  storageInsufficient,
  vehicleStationaryNotConfirmed,
  linkOwnershipNotHeld,
  competingSession,
  competingDiagnosticActivity,
  adapterNotAllowed,
  backendIdentityNotObserved,
  backendIdentityMismatch,

  /// The journal's last session held an authorization and was never
  /// observed afterwards, or the journal's last line is damaged. It must be
  /// re-entered and observed before anything new starts.
  priorSessionUnresolved,

  /// The journal cannot be written, or its store is missing.
  journalUnavailable,
}

/// Blockers that mean the tuple cannot be programmed at all, as opposed to
/// a condition that is not met right now.
const Set<PreflightBlocker> unsupportedBlockers = {
  PreflightBlocker.eligibilityNotAllowed,
  PreflightBlocker.operationNotSupported,
  PreflightBlocker.requirementsAbsent,
  PreflightBlocker.requirementsNotBoundToProfile,
  PreflightBlocker.requirementsNotTrusted,
};

/// An observation that the vehicle is not moving, from a measured source.
/// An operator's statement is not one (GitLab #86: "A parked
/// acknowledgement is not measured zero speed").
final class StationaryObservation {
  final bool stationary;

  /// Monotonic clock reading when it was observed.
  final Duration observedAt;

  const StationaryObservation({
    required this.stationary,
    required this.observedAt,
  });
}

/// Everything the session reads from its surroundings. Injected so tests
/// control every clock and every fact; the session never reads a system
/// clock itself.
abstract interface class ProgrammingEnvironment {
  Duration monotonicNow();

  /// UTC wall clock, used only to stamp records.
  DateTime wallNow();

  /// Changes on every reconnect of the adapter.
  int get connectionGeneration;

  /// Changes whenever the app is paused and resumed.
  int get lifecycleEpoch;

  /// Whether this session exclusively owns the diagnostic link.
  bool get exclusiveLinkOwnershipHeld;

  /// Whether polling, logging or another requester is still active on the
  /// link.
  bool get competingDiagnosticActivity;

  /// Null when unknown.
  int? get freeStorageBytes;

  ProgrammingStorageReservations get storageReservations;

  /// Null when nothing was observed.
  StationaryObservation? get stationaryObservation;

  /// Null when the adapter could not be identified.
  AdapterDescriptor? get adapter;
}

/// Accounting shared by jobs using one simulated storage volume.
final class ProgrammingStorageReservations {
  final Map<Object, int> _held = Map.identity();

  bool reserve(Object owner, int bytes, int? capacity) {
    if (bytes <= 0 || capacity == null) return false;
    final used = _held.values.fold(0, (sum, n) => sum + n);
    if (capacity - used + (_held[owner] ?? 0) < bytes) return false;
    _held[owner] = bytes;
    return true;
  }

  void release(Object owner) => _held.remove(owner);
}

/// What a session is asked to do.
sealed class ProgrammingJob {
  final EcuStudioOperation operation;
  final ProfileMatch match;
  final VehicleIdentitySnapshot? identity;

  /// The registry that is active now. Eligibility honours [match] only
  /// when this same registry computed it from [identity].
  final EcuProfileRegistry registry;

  /// Null means the caller has none for this profile. That blocks.
  final ProgrammingProfileRequirements? requirements;

  /// Written into the readback manifest.
  final RomToolInfo tool;

  /// ISO-8601 instant for the readback manifest, with a zone.
  final String capturedAt;

  const ProgrammingJob._({
    required this.operation,
    required this.match,
    required this.identity,
    required this.registry,
    required this.requirements,
    required this.tool,
    required this.capturedAt,
  });
}

/// Read the ECU twice and keep the result as a backup (GitLab #140).
final class BackupJob extends ProgrammingJob {
  const BackupJob({
    super.operation = EcuStudioOperation.simulatedBackup,
    required super.match,
    required super.identity,
    required super.registry,
    required super.requirements,
    required super.tool,
    required super.capturedAt,
  }) : super._();
}

/// Erase, write and verify [image].
final class FlashJob extends ProgrammingJob {
  final RomImage image;

  /// The digest of the image the operator reviewed. A different file under
  /// the same name is refused.
  final String expectedImageSha256;

  /// The ECU's current content as a session read it. Only a session creates
  /// a [BackupReadOutcome], so a backup cannot be asserted by a caller, and
  /// only a [VerifiedBackupRead] clears preflight. Null blocks.
  final BackupReadOutcome? backup;

  /// What the ECU must report as its calibration after the write.
  final String expectedCalibrationFingerprint;

  const FlashJob({
    required super.operation,
    required super.match,
    required super.identity,
    required super.registry,
    required super.requirements,
    required super.tool,
    required super.capturedAt,
    required this.image,
    required this.expectedImageSha256,
    required this.backup,
    required this.expectedCalibrationFingerprint,
  }) : super._();
}

/// The profile a match names, when it names exactly one.
EcuProfile? profileOfMatch(ProfileMatch match) => switch (match) {
  ProfileExact(:final profile) => profile,
  ProfileCandidate(:final profile) => profile,
  ProfileUnknown() || ProfileAmbiguous() => null,
};

/// The readback origin a backend of [kind] produces. No default branch:
/// a second backend kind stops compilation here.
RomImageOrigin readbackOriginFor(BackendKind kind) {
  switch (kind) {
    case BackendKind.simulated:
      return RomImageOrigin.syntheticFixture;
  }
}

/// The coverage kind bytes delivered by a backend of [kind] get in a
/// readback manifest: rom_readback.dart records delivered fixture bytes as
/// of unknown device provenance, never as read from an ECU.
RomCoverageKind readbackCoverageFor(BackendKind kind) {
  switch (kind) {
    case BackendKind.simulated:
      return RomCoverageKind.unknownProvenance;
  }
}

/// Whether [backup] counts as verified for a run on a backend of [kind].
/// A simulated read cannot carry a verification in its manifest, so the
/// session-made [VerifiedBackupRead] is the whole of the evidence.
bool _backupVerifiedFor(BackendKind kind, BackupReadOutcome backup) {
  switch (kind) {
    case BackendKind.simulated:
      return backup is VerifiedBackupRead &&
          backup.simulated &&
          backup.sessionCompleted;
  }
}

/// Evaluates the job before any simulated backend call.
List<PreflightBlocker> evaluateLocalPreflight({
  required ProgrammingJob job,
  required BackendKind backendKind,
  required ProgrammingEnvironment environment,
  required bool registrySlotHeld,
  required Set<String> trustedRequirements,
}) {
  final found = <PreflightBlocker>{};

  final eligible = evaluateOperation(
    operation: job.operation,
    match: job.match,
    identity: job.identity,
    registry: job.registry,
  ).allowed;
  if (!eligible) found.add(PreflightBlocker.eligibilityNotAllowed);

  // An identity read before a reconnect says nothing about what is on the
  // link now.
  final identity = job.identity;
  if (identity != null &&
      identity.connectionGeneration != environment.connectionGeneration) {
    found.add(PreflightBlocker.identityNotFromThisConnection);
  }

  final operationFits = switch (job) {
    BackupJob() => job.operation == EcuStudioOperation.simulatedBackup,
    FlashJob() => job.operation == EcuStudioOperation.simulatedProgram,
  };
  if (!operationFits) found.add(PreflightBlocker.operationNotSupported);

  final profile = profileOfMatch(job.match);
  final requirements = job.requirements;
  if (requirements == null) {
    found.add(PreflightBlocker.requirementsAbsent);
  } else if (profile == null || !requirements.bindsTo(profile)) {
    found.add(PreflightBlocker.requirementsNotBoundToProfile);
  } else if (!trustedRequirements.contains(requirements.digest)) {
    found.add(PreflightBlocker.requirementsNotTrusted);
  }

  if (!environment.exclusiveLinkOwnershipHeld) {
    found.add(PreflightBlocker.linkOwnershipNotHeld);
  }
  if (environment.competingDiagnosticActivity) {
    found.add(PreflightBlocker.competingDiagnosticActivity);
  }
  if (!registrySlotHeld) found.add(PreflightBlocker.competingSession);

  // Everything below needs the declared requirements and the profile they
  // are bound to. Without them those checks cannot be evaluated, and the
  // blockers above already stop the session.
  if (requirements != null &&
      profile != null &&
      requirements.bindsTo(profile)) {
    _evaluateDeclared(
      found,
      job: job,
      backendKind: backendKind,
      environment: environment,
      requirements: requirements,
      profile: profile,
    );
  }

  return List.unmodifiable([
    for (final blocker in PreflightBlocker.values)
      if (found.contains(blocker)) blocker,
  ]);
}

void _evaluateDeclared(
  Set<PreflightBlocker> found, {
  required ProgrammingJob job,
  required BackendKind backendKind,
  required ProgrammingEnvironment environment,
  required ProgrammingProfileRequirements requirements,
  required EcuProfile profile,
}) {
  final total = profile.romGeometry.totalSize;
  final extent = AddressInterval(start: 0, length: total);

  if (requirements.supplyRange == null) {
    found.add(PreflightBlocker.supplyRangeNotDeclared);
  }

  final free = environment.freeStorageBytes;
  if (free == null || free < requirements.requiredFreeStorageBytes) {
    found.add(PreflightBlocker.storageInsufficient);
  }

  final stationary = environment.stationaryObservation;
  if (stationary == null ||
      !stationary.stationary ||
      !_fresh(
        stationary.observedAt,
        environment.monotonicNow(),
        requirements.stationaryFreshnessBudget,
      )) {
    found.add(PreflightBlocker.vehicleStationaryNotConfirmed);
  }

  final adapter = environment.adapter;
  if (adapter == null ||
      !adapter.identified ||
      !requirements.allowedAdapters.contains(adapter)) {
    found.add(PreflightBlocker.adapterNotAllowed);
  }

  final readable = requirements.readableRegions;
  if (readable.isEmpty || readable.any((r) => !extent.containsInterval(r))) {
    found.add(PreflightBlocker.readableRegionsNotDeclared);
  }

  if (job is! FlashJob) return;

  final programmable = requirements.programmableRegions;
  final programmableOk =
      programmable.isNotEmpty &&
      programmable.every(
        (region) => profile.romGeometry.regions.any(
          (declared) =>
              declared.interval.containsInterval(region) &&
              (declared.kind == RomRegionKind.calibrationAndCode ||
                  declared.kind == RomRegionKind.checksumTable),
        ),
      ) &&
      !_anyOverlap(programmable);
  if (!programmableOk) {
    found.add(PreflightBlocker.programmableRegionsNotPermitted);
  }

  // GitLab #144: with no demonstrated recovery, direct live flashing is
  // blocked. A bench run is where recovery gets demonstrated, so it is not
  // blocked by the absence.
  if (job.operation == EcuStudioOperation.liveProgram &&
      requirements.validatedRecoveryRecipes.isEmpty) {
    found.add(PreflightBlocker.noValidatedRecovery);
  }

  final image = job.image;
  if (image.sha256 != job.expectedImageSha256) {
    found.add(PreflightBlocker.imageHashMismatch);
  }
  final lengthOk = image.length == total;
  if (!lengthOk) found.add(PreflightBlocker.imageLengthMismatch);

  final layout = requirements.checksumLayout;
  if (layout == null) {
    found.add(PreflightBlocker.checksumLayoutNotDeclared);
  } else if (lengthOk) {
    try {
      final report = verifyChecksumTable(image, layout);
      // Every declared entry must have been summed and found correct. "All
      // active entries ok" also passes a slot the convention disables or
      // skips (FastECU sums nothing for a slot that already stores the
      // constant), and such a slot says nothing about the bytes it names.
      final everyEntryChecked =
          report.verdict == ChecksumTableVerdict.allActiveEntriesOk &&
          report.entries.every(
            (entry) =>
                entry.status == ChecksumEntryStatus.ok &&
                entry.summedInterval != null,
          );
      if (!everyEntryChecked) found.add(PreflightBlocker.checksumNotOk);
    } on RomChecksumRefusal {
      found.add(PreflightBlocker.checksumNotOk);
    }
  }

  final backup = job.backup;
  if (backup == null) {
    found.add(PreflightBlocker.backupAbsent);
    return;
  }
  final manifest = backup.manifest;
  // A partial read is never a backup, whatever else it says.
  var manifestValid =
      backup is! PartialBackupRead && backup.image.length == total;
  try {
    manifest.validateAgainst(backup.image);
  } on RomManifestImageMismatch {
    manifestValid = false;
  }
  final ref = manifest.profile;
  if (ref == null ||
      ref.profileId != profile.profileId ||
      ref.revision != profile.revision ||
      ref.canonicalHash != profile.canonicalHash) {
    manifestValid = false;
  }
  // A backup read through another kind of backend says nothing about the
  // ECU this one would program.
  if (backup.simulated != isSimulatedBackend(backendKind) ||
      manifest.origin != readbackOriginFor(backendKind)) {
    manifestValid = false;
  }
  if (manifest.calibrationFingerprint == null) manifestValid = false;
  // Every byte that will be erased must have been delivered by the read.
  // Filled or unread bytes are not a copy of anything.
  final delivered = manifest.intervalsOfKind(readbackCoverageFor(backendKind));
  if (programmableOk &&
      programmable.any(
        (region) => !delivered.any((read) => read.containsInterval(region)),
      )) {
    manifestValid = false;
  }
  if (!manifestValid) found.add(PreflightBlocker.backupManifestInvalid);
  if (!_backupVerifiedFor(backendKind, backup)) {
    found.add(PreflightBlocker.backupNotVerified);
  }

  if (lengthOk && manifestValid && programmableOk) {
    final comparison = compareImages(image, backup.image);
    final outside =
        comparison.verdict == RomCompareVerdict.notComparable ||
        comparison.differingIntervalsTruncated ||
        comparison.differingIntervals.any(
          (changed) =>
              !programmable.any((region) => region.containsInterval(changed)),
        );
    if (outside) found.add(PreflightBlocker.editOutsidePermittedRegions);
  }
}

bool _anyOverlap(List<AddressInterval> regions) {
  for (var i = 0; i < regions.length; i++) {
    for (var j = i + 1; j < regions.length; j++) {
      if (regions[i].overlaps(regions[j])) return true;
    }
  }
  return false;
}

bool _fresh(Duration takenAt, Duration now, Duration budget) {
  final age = now - takenAt;
  // A reading from the future means the clocks disagree; it is not fresh.
  return !age.isNegative && age <= budget;
}

/// The blockers a supply reading raises against [range].
List<PreflightBlocker> evaluateSupply({
  required SupplyMeasurement measurement,
  required SupplyVoltageRange? range,
  required Duration now,
  required Duration freshnessBudget,
}) {
  if (range == null) return const [PreflightBlocker.supplyRangeNotDeclared];
  final millivolts = measurement.millivolts;
  final measuredAt = measurement.measuredAt;
  if (measurement.status != BackendQueryStatus.answered ||
      millivolts == null ||
      measuredAt == null) {
    return const [PreflightBlocker.supplyNotMeasured];
  }
  return [
    if (!_fresh(measuredAt, now, freshnessBudget)) PreflightBlocker.supplyStale,
    if (!range.contains(millivolts)) PreflightBlocker.supplyOutOfRange,
  ];
}

/// Result of a preflight.
final class PreflightReport {
  /// Empty exactly when the session may ask for authorization.
  final List<PreflightBlocker> blockers;

  /// How many backend calls the preflight made. Zero whenever a local
  /// blocker was found.
  final int backendCalls;

  PreflightReport({
    required Iterable<PreflightBlocker> blockers,
    required this.backendCalls,
  }) : blockers = List.unmodifiable(blockers);

  /// Derived, so a clear report with a blocker in it cannot exist.
  bool get clear => blockers.isEmpty;

  /// Only a clear path establishes positive evidence. The backup path ends
  /// after the readable-region check, before inspecting an image or backup.
  bool confirms(PreflightBlocker check, EcuStudioOperation operation) =>
      clear && switch (check) {
        PreflightBlocker.noValidatedRecovery => operation == EcuStudioOperation.liveProgram,
        PreflightBlocker.programmableRegionsNotPermitted ||
        PreflightBlocker.imageHashMismatch ||
        PreflightBlocker.imageLengthMismatch ||
        PreflightBlocker.checksumLayoutNotDeclared ||
        PreflightBlocker.checksumNotOk ||
        PreflightBlocker.editOutsidePermittedRegions ||
        PreflightBlocker.backupAbsent ||
        PreflightBlocker.backupManifestInvalid ||
        PreflightBlocker.backupNotVerified => operation == EcuStudioOperation.simulatedProgram,
        PreflightBlocker.eligibilityNotAllowed ||
        PreflightBlocker.identityNotFromThisConnection ||
        PreflightBlocker.operationNotSupported ||
        PreflightBlocker.requirementsAbsent ||
        PreflightBlocker.requirementsNotBoundToProfile ||
        PreflightBlocker.requirementsNotTrusted ||
        PreflightBlocker.preflightContextChanged ||
        PreflightBlocker.readableRegionsNotDeclared ||
        PreflightBlocker.supplyRangeNotDeclared ||
        PreflightBlocker.supplyNotMeasured ||
        PreflightBlocker.supplyStale ||
        PreflightBlocker.supplyOutOfRange ||
        PreflightBlocker.storageInsufficient ||
        PreflightBlocker.vehicleStationaryNotConfirmed ||
        PreflightBlocker.linkOwnershipNotHeld ||
        PreflightBlocker.competingSession ||
        PreflightBlocker.competingDiagnosticActivity ||
        PreflightBlocker.adapterNotAllowed ||
        PreflightBlocker.backendIdentityNotObserved ||
        PreflightBlocker.backendIdentityMismatch ||
        PreflightBlocker.priorSessionUnresolved ||
        PreflightBlocker.journalUnavailable => true,
      };
}
