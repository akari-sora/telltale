library;

import 'dart:convert';

import '../core/address_interval.dart';
import '../core/content_hash.dart';
import '../rom/image/rom_backup_manifest.dart';
import '../rom/image/rom_compare.dart';
import '../rom/image/rom_image.dart';
import '../rom/image/rom_readback.dart';
import 'programming_authorization.dart';
import 'programming_backend.dart';
import 'programming_journal.dart';
import 'programming_preflight.dart';
import 'programming_requirements.dart';
import 'programming_state.dart';
import 'simulation/simulated_backend.dart';

export 'programming_authorization.dart';

// The fail-closed programming workflow (GitLab #142, #144; the mock read
// path of #140).
//
// One session drives one job through the concrete simulated backend. It follows the
// rules of the existing state-changing policy (GitLab #10, #86) instead of
// defining a second one: a single-use authorization consumed at the first
// mutating dispatch, re-validation before every backend call, at most one
// dispatch per step, and no retry of anything whose outcome is uncertain.
//
// The file contains no wire protocol. Every physical step is a call on the
// backend interface, and the only backend that exists is simulated.

/// Permission for the first mutating dispatch of one session.
///
/// Only [ProgrammingSession.issueAuthorization] creates one. It deliberately
/// has no `toJson`, no `fromJson` and no public constructor: it lives in
/// memory, dies with the process and cannot be rebuilt from anything that
/// was stored.
final class ProgrammingAuthorization {
  ProgrammingAuthorization._({
    required this._owner,
    required this.binding,
    required this.issuedAt,
    required this.expiresAt,
  });

  final ProgrammingSession _owner;
  bool _consumed = false;
  bool _retired = false;
  final AuthorizationBinding binding;

  /// Monotonic clock reading at issue.
  final Duration issuedAt;

  /// Monotonic clock reading from which the authorization is expired. A
  /// reading equal to this is already expired.
  final Duration expiresAt;
}

/// Outcome of [ProgrammingSession.issueAuthorization]. Exactly one field is
/// set.
final class AuthorizationIssue {
  final ProgrammingAuthorization? authorization;
  final AuthorizationIssueRefusal? refusal;

  const AuthorizationIssue._granted(ProgrammingAuthorization this.authorization)
    : refusal = null;

  const AuthorizationIssue._refused(AuthorizationIssueRefusal this.refusal)
    : authorization = null;
}

/// Why a session stopped where it did, or was sent back.
enum SessionStopReason {
  preflightBlocked,
  consentDenied,
  cancelledByOperator,
  authorizationInvalid,
  connectionGenerationChanged,
  lifecycleEpochChanged,
  linkOwnershipLost,
  supplyStale,
  supplyOutOfRange,
  supplyNotMeasured,
  stationaryObservationStale,
  identityChanged,
  identityNotObserved,
  readFailed,
  backupMismatch,
  backupNotRepeatable,
  backupIncomplete,
  dispatchNotSent,
  dispatchUncertain,
  dispatchRefusedByEcu,
  verifyMismatch,
  verifyNotObserved,
  postObservationFailed,
  postIdentityMismatch,
  journalFailure,
  restoredFromJournal,
  observedAfterInterruption,
}

enum PreflightStatus { evaluated, cancelled, alreadyInFlight, notInPreflight }

final class PreflightOutcome {
  final PreflightStatus status;

  /// Set exactly when [status] is [PreflightStatus.evaluated].
  final PreflightReport? report;

  const PreflightOutcome._(this.status, this.report);
}

enum ConfirmStatus {
  accepted,
  alreadyInFlight,
  notAwaitingAuthorization,

  /// The connection or lifecycle changed since preflight. The session went
  /// back to preflight.
  preflightFactsChanged,
  authorizationRejected,
  stoppedByOperator,
  journalUnavailable,
}

final class ConfirmOutcome {
  final ConfirmStatus status;

  /// Set exactly when [status] is [ConfirmStatus.authorizationRejected].
  final AuthorizationVerdict? verdict;

  const ConfirmOutcome._(this.status, [this.verdict]);
}

enum StartStatus { ran, alreadyInFlight, notPrepared }

enum CancelResult {
  /// The session was idle and is now `refused`.
  stopped,

  /// A step is in flight; the session stops at its next safe point.
  stopRequested,

  /// From the first erase on there is no generic cancel. Nothing changed.
  cancelNotAvailableInDestructivePhase,
  nothingToCancel,
}

enum RecoveryGuidanceKind {
  /// The profile declares at least one recovery recipe demonstrated for
  /// this interruption class.
  validatedRecipeAvailable,

  /// Nothing was demonstrated. Refer to a qualified technician or the
  /// manufacturer (GitLab #144).
  externalServiceRequired,
}

final class RecoveryGuidance {
  final RecoveryGuidanceKind kind;

  /// Opaque ids of the recipes that apply. Empty for
  /// [RecoveryGuidanceKind.externalServiceRequired].
  final List<String> recipeIds;

  RecoveryGuidance._(Iterable<String> recipeIds)
    : recipeIds = List.unmodifiable(recipeIds),
      kind = recipeIds.isEmpty
          ? RecoveryGuidanceKind.externalServiceRequired
          : RecoveryGuidanceKind.validatedRecipeAvailable;
}

enum RecoveryStatus {
  observed,
  alreadyInFlight,
  notApplicable,

  /// The link is not exclusively held, so not even an observation is sent.
  linkNotOwned,
}

final class RecoveryReport {
  final RecoveryStatus status;
  final bool resolved;
  final BackendObservation? observation;
  final InterruptionClass? interruption;
  final RecoveryGuidance? guidance;
  final ProgrammingState stateAfter;
  final bool simulated;

  const RecoveryReport._({
    this.resolved = false,
    required this.status,
    required this.stateAfter,
    required this.simulated,
    this.observation,
    this.interruption,
    this.guidance,
  });
}

enum BackupCleanupStatus { notAttempted, outcomeUnknown, observedOutside }

/// Why a readback is less than a verified backup.
enum BackupReadIssue {
  readInterrupted,
  stoppedByOperator,
  secondPassIncomplete,
  secondPassDiffers,

  /// The profile declares regions that cannot be read, so the image has
  /// bytes that never came from the ECU.
  regionsNotReadable,
}

/// What the read path produced. Only a session creates one: every
/// constructor is private, so a caller cannot assert that a backup was read
/// twice. A [FlashJob] takes its backup in this form for that reason.
sealed class BackupReadOutcome {
  /// Always true today; see [isSimulatedBackend].
  final bool simulated;

  const BackupReadOutcome._(this.simulated);

  /// The manifest of the first complete pass, or of the partial one.
  RomBackupManifest get manifest;

  /// The bytes the manifest describes. For a partial read the gaps hold
  /// placeholders and are not a copy of anything.
  RomImage get image;
}

/// Every byte was read twice and both passes agree, compared by the session
/// itself.
///
/// For a simulated backend the manifest still says `unverified`: a
/// simulated pass is not a device acquisition, and the image module lets
/// only complete device acquisitions carry `read_twice_identical`. The
/// two-pass check is then recorded by this type alone.
final class VerifiedBackupRead extends BackupReadOutcome {
  final RomBackup backup;

  /// Set only after same-target cleanup and the durable terminal record.
  final bool sessionCompleted;

  const VerifiedBackupRead._(
    this.backup,
    bool simulated, {
    this.sessionCompleted = false,
  }) : super._(simulated);

  @override
  RomBackupManifest get manifest => backup.manifest;

  @override
  RomImage get image => backup.image;
}

/// Every byte was read once, and nothing confirms the read.
final class UnverifiedBackupRead extends BackupReadOutcome {
  final CompleteReadback readback;
  final BackupReadIssue issue;

  const UnverifiedBackupRead._(this.readback, this.issue, bool simulated)
    : super._(simulated);

  @override
  RomBackupManifest get manifest => readback.manifest;

  @override
  RomImage get image => readback.image;
}

/// Some bytes never arrived.
final class PartialBackupRead extends BackupReadOutcome {
  final PartialReadback readback;
  final BackupReadIssue issue;

  const PartialBackupRead._(this.readback, this.issue, bool simulated)
    : super._(simulated);

  @override
  RomBackupManifest get manifest => readback.manifest;

  @override
  RomImage get image => readback.image;
}

/// What a session is and believes right now. The session's belief is
/// separate from the simulator's own counters on purpose.
final class ProgrammingSessionSnapshot {
  final String sessionId;
  final ProgrammingState state;
  final BackendKind backendKind;

  /// True for every snapshot of a simulated backend.
  final bool simulated;
  final SessionStopReason? stopReason;
  final DispatchCertainty? lastDispatchCertainty;
  final AddressInterval? lastVerifiedRegion;
  final InterruptionClass? interruption;
  final bool journalHealthy;

  /// Mutating calls this session handed to the backend.
  final int mutatingDispatches;

  const ProgrammingSessionSnapshot._({
    required this.sessionId,
    required this.state,
    required this.backendKind,
    required this.simulated,
    required this.stopReason,
    required this.lastDispatchCertainty,
    required this.lastVerifiedRegion,
    required this.interruption,
    required this.journalHealthy,
    required this.mutatingDispatches,
  });
}

final class StartOutcome {
  final StartStatus status;

  /// Set exactly when [status] is [StartStatus.ran].
  final ProgrammingSessionSnapshot? snapshot;

  const StartOutcome._(this.status, [this.snapshot]);
}

enum ReentryStatus {
  nothingToRecover,
  reentered,
  registryBusy,

  /// The journal was written by another kind of backend than the one
  /// offered now.
  backendKindMismatch,
}

final class ReentryResult {
  final ReentryStatus status;
  final RestartAssessment assessment;

  /// Set exactly when [status] is [ReentryStatus.reentered].
  final ProgrammingSession? session;

  const ReentryResult._(this.status, this.assessment, [this.session]);
}

final class _ProfileStamp {
  final String id;
  final int revision;
  final String hash;

  const _ProfileStamp(this.id, this.revision, this.hash);
}

final class _ReadPass {
  final RomReadbackAccumulator accumulator;

  /// Null when every chunk arrived.
  final SessionStopReason? stopped;

  const _ReadPass(this.accumulator, this.stopped);
}

/// One lease per model transport, shared across all registry facades.
final class ProgrammingSessionRegistry {
  static final _holders = Expando<ProgrammingSession>();
  static final _journalOwners =
      Expando<Map<String, WeakReference<ProgrammingSession>>>();

  /// Compaction must preserve a pre-authorization record while the
  /// session that wrote it can still present consent and append again.
  static bool isActiveInStore(Object store, String sessionId) {
    final sessions = _journalOwners[store];
    if (sessions?[sessionId]?.target != null) return true;
    sessions?.remove(sessionId);
    return false;
  }

  // Keep the journal associated with a prepared or interrupted transport
  // even when its session detaches or releases the exclusive lease.
  static final _pendingStore = Expando<Object>();

  bool _needsRecovery(ProgrammingSession owner) =>
      _pendingStore[owner._backend.ecu] != null;

  bool _acceptsJournal(ProgrammingSession owner) =>
      !_needsRecovery(owner) ||
      identical(
        _pendingStore[owner._backend.ecu],
        owner._journal.storageIdentity,
      );

  void _rememberJournal(ProgrammingSession owner) {
    if (_owns(owner)) {
      _pendingStore[owner._backend.ecu] = owner._journal.storageIdentity;
    }
  }

  void _closeJournal(ProgrammingSession owner) {
    if (_owns(owner) && _acceptsJournal(owner)) {
      _pendingStore[owner._backend.ecu] = null;
    }
  }

  String? activeSessionFor(SimulatedBackend backend) =>
      _holders[backend.ecu]?.sessionId;
  bool _owns(ProgrammingSession owner) =>
      identical(_holders[owner._backend.ecu], owner);
  bool _acquire(ProgrammingSession owner) {
    final ecu = owner._backend.ecu;
    if (_owns(owner)) return true;
    final store = owner._journal.storageIdentity;
    if (_holders[ecu] != null || isActiveInStore(store, owner.sessionId)) {
      return false;
    }
    final sessions = _journalOwners[store] ??= {};
    sessions[owner.sessionId] = WeakReference(owner);
    _holders[ecu] = owner;
    return true;
  }

  void _release(ProgrammingSession owner) {
    if (_owns(owner)) {
      _holders[owner._backend.ecu] = null;
      _journalOwners[owner._journal.storageIdentity]?.remove(owner.sessionId);
    }
  }
}

/// One programming or backup attempt.
final class ProgrammingSession {
  ProgrammingSession._({
    required this.sessionId,
    required this._backend,
    required this._environment,
    required this._journal,
    required this._registry,
    required this._coverage,
    required this._job,
    required this._requirements,
    required this._trustedRequirements,
    required this._stamp,
    required this._imageSha256,
    required ProgrammingState initial,
    required this._sequence,
  }) : _state = initial {
    _coverage?.recordEntry(initial);
  }

  /// Creates a session in `preflight`. Nothing is sent and the journal is
  /// not touched until [runPreflight].
  ///
  /// Throws [ArgumentError] when [sessionId] is not a session id.
  factory ProgrammingSession.open({
    required String sessionId,
    required ProgrammingJob job,
    required SimulatedBackend backend,
    required ProgrammingEnvironment environment,
    required ProgrammingJournal journal,
    required ProgrammingSessionRegistry registry,
    Set<String> trustedRequirements = SimulatedBackend.trustedRequirements,
    ProgrammingCoverageRecorder? coverage,
  }) {
    if (!isProgrammingSessionId(sessionId)) {
      throw ArgumentError.value(sessionId, 'sessionId', 'Not a session id.');
    }
    final profile = profileOfMatch(job.match);
    return ProgrammingSession._(
      sessionId: sessionId,
      backend: backend,
      environment: environment,
      journal: journal,
      registry: registry,
      coverage: coverage,
      job: job,
      requirements: job.requirements,
      trustedRequirements: Set.unmodifiable(trustedRequirements),
      stamp: profile == null
          ? null
          : _ProfileStamp(
              profile.profileId,
              profile.revision,
              profile.canonicalHash,
            ),
      imageSha256: switch (job) {
        FlashJob(:final image) => image.sha256,
        BackupJob() => null,
      },
      initial: ProgrammingState.preflight,
      sequence: 0,
    );
  }

  /// Rebuilds what may be rebuilt after a process restart: at most a
  /// session in `outcomeUnknown` or `recoveryRequired` that can observe.
  ///
  /// It has no job, no image and no authorization, so nothing in it can
  /// continue the earlier work. [requirements] is used only to choose
  /// recovery guidance, and only when it is bound to the journal's profile.
  static Future<ReentryResult> reenter({
    required SimulatedBackend backend,
    required ProgrammingEnvironment environment,
    required ProgrammingJournal journal,
    required ProgrammingSessionRegistry registry,
    Set<String> trustedRequirements = SimulatedBackend.trustedRequirements,
    ProgrammingProfileRequirements? requirements,
    ProgrammingCoverageRecorder? coverage,
  }) async {
    final assessment = await journal.assessRestart();
    final derived = assessment.derivedState;
    final record = assessment.lastRecord;
    if (derived == null) {
      return ReentryResult._(ReentryStatus.nothingToRecover, assessment);
    }
    if (record != null && record.backendKind != backend.kind) {
      return ReentryResult._(ReentryStatus.backendKindMismatch, assessment);
    }
    // A journal that could not be read names no session; the rebuilt one
    // gets a fixed id that says so.
    final sessionId = record?.sessionId ?? 'unreadable-journal';
    final bound =
        requirements != null &&
        trustedRequirements.contains(requirements.digest) &&
        record != null &&
        requirements.profileId == record.profileId &&
        requirements.profileRevision == record.profileRevision &&
        requirements.profileCanonicalHash == record.profileHash &&
        requirements.digest == record.target?.requirements;
    final session =
        ProgrammingSession._(
            sessionId: sessionId,
            backend: backend,
            environment: environment,
            journal: journal,
            registry: registry,
            coverage: coverage,
            job: null,
            requirements: bound ? requirements : null,
            trustedRequirements: Set.unmodifiable(trustedRequirements),
            stamp: record == null
                ? null
                : _ProfileStamp(
                    record.profileId,
                    record.profileRevision,
                    record.profileHash,
                  ),
            imageSha256: record?.imageSha256,
            initial: derived,
            sequence: (record?.sequence ?? -1) + 1,
          )
          .._stopReason = SessionStopReason.restoredFromJournal
          .._target = record?.target
          .._interruption =
              record?.interruption ?? InterruptionClass.unknownOutcome
          .._lastCertainty = record?.lastDispatchCertainty
          .._lastVerifiedRegion = record?.lastVerifiedRegion;
    if (!registry._acceptsJournal(session) || !registry._acquire(session)) {
      return ReentryResult._(ReentryStatus.registryBusy, assessment);
    }
    final current = await journal.assessRestart();
    if (current.kind != assessment.kind ||
        current.journalReadable != assessment.journalReadable ||
        current.lastRecord?.encode() != record?.encode()) {
      registry._release(session);
      return ReentryResult._(
        current.derivedState == null
            ? ReentryStatus.nothingToRecover
            : ReentryStatus.registryBusy,
        current,
      );
    }
    registry._rememberJournal(session);
    return ReentryResult._(ReentryStatus.reentered, assessment, session);
  }

  JournalTarget? _target;
  bool _resolved = false;
  bool _observingRecovery = false;
  final String sessionId;
  final SimulatedBackend _backend;
  final ProgrammingEnvironment _environment;
  final ProgrammingJournal _journal;

  final ProgrammingSessionRegistry _registry;
  final ProgrammingCoverageRecorder? _coverage;
  final ProgrammingJob? _job;
  final ProgrammingProfileRequirements? _requirements;
  final Set<String> _trustedRequirements;
  final Object _resourceOwner = Object();
  final _ProfileStamp? _stamp;
  final String? _imageSha256;

  ProgrammingState _state;
  int _sequence;
  bool _busy = false;
  bool _detached = false;

  /// Drops this idle owner's process-local resources. Its durable history
  /// still governs every subsequent attempt on this journal.
  bool detach() {
    if (_busy) return false;
    _detached = true;
    _mutatingClosed = true;
    _issuedForAttempt?._retired = true;
    _registry._release(this);
    _environment.storageReservations.release(_resourceOwner);
    return true;
  }

  bool _cancelRequested = false;

  /// Set before the journal line that opens the destructive phase is
  /// written, so a cancel arriving during that write is already refused.
  bool _destructiveCommitted = false;

  /// Closes dispatch after an uncertain handoff or an ended attempt.
  bool _mutatingClosed = false;
  bool _entered = false;
  int _mutatingDispatches = 0;
  ProgrammingAuthorization? _authorization;
  bool _authorizationConsumed = false;
  int? _preflightGeneration;
  int? _preflightEpoch;
  SupplyMeasurement? _supply;
  BackendIdentityResult? _baseline;
  SessionStopReason? _stopReason;
  InterruptionClass? _interruption;
  DispatchCertainty? _lastCertainty;
  AddressInterval? _lastVerifiedRegion;
  BackupReadOutcome? _backupOutcome;

  ProgrammingState get state => _state;

  BackendKind get backendKind => _backend.kind;

  bool get simulated => isSimulatedBackend(_backend.kind);

  BackupCleanupStatus _backupCleanup = BackupCleanupStatus.notAttempted;
  BackupCleanupStatus get backupCleanup => _backupCleanup;

  /// The read path's result, once there is one.
  BackupReadOutcome? get backupOutcome => _backupOutcome;

  ProgrammingSessionSnapshot get snapshot => ProgrammingSessionSnapshot._(
    sessionId: sessionId,
    state: _state,
    backendKind: _backend.kind,
    simulated: simulated,
    stopReason: _stopReason,
    lastDispatchCertainty: _lastCertainty,
    lastVerifiedRegion: _lastVerifiedRegion,
    interruption: _interruption,
    journalHealthy: _journal.healthy,
    mutatingDispatches: _mutatingDispatches,
  );

  AuthorizationBinding? _preflightBinding;
  ProgrammingAuthorization? _issuedForAttempt;

  /// The immutable attempt shown to the operator after a clear preflight.
  AuthorizationBinding? get authorizationBinding => _preflightBinding;

  AuthorizationIssue issueAuthorization(OperatorConsent consent) {
    final binding = _preflightBinding;
    if (_detached ||
        _busy ||
        _state != ProgrammingState.awaitingAuthorization ||
        binding == null ||
        !_registry._owns(this) ||
        _contextChanged) {
      return const AuthorizationIssue._refused(
        AuthorizationIssueRefusal.notPreflighted,
      );
    }
    if (_issuedForAttempt != null) {
      return const AuthorizationIssue._refused(
        AuthorizationIssueRefusal.alreadyIssued,
      );
    }
    if (!identical(consent.binding, binding)) {
      return const AuthorizationIssue._refused(
        AuthorizationIssueRefusal.consentBindingMismatch,
      );
    }
    if (!consent.granted) {
      return const AuthorizationIssue._refused(
        AuthorizationIssueRefusal.consentDenied,
      );
    }
    final now = _environment.monotonicNow();
    final grant = ProgrammingAuthorization._(
      owner: this,
      binding: binding,
      issuedAt: now,
      expiresAt: now + _requirements!.authorizationValidity,
    );
    _issuedForAttempt = grant;
    return AuthorizationIssue._granted(grant);
  }

  bool get _contextChanged =>
      _environment.connectionGeneration != _preflightGeneration ||
      _environment.lifecycleEpoch != _preflightEpoch;

  AuthorizationBinding? _bindAttempt() {
    final job = _job;
    final stamp = _stamp;
    if (job == null || stamp == null) return null;
    return AuthorizationBinding(
      sessionId: sessionId,
      operation: job.operation,
      targetBinding: sha256Hex(
        utf8.encode(
          jsonEncode([
            _baseline!.ecuInstanceId,
            _baseline!.calibrationFingerprint,
            job is FlashJob
                ? job.expectedCalibrationFingerprint
                : _baseline!.calibrationFingerprint,
          ]),
        ),
      ),
      requirementsHash: _requirements!.digest,
      profileId: stamp.id,
      profileRevision: stamp.revision,
      profileHash: stamp.hash,
      imageSha256: _imageSha256,
      backupSha256: switch (job) {
        FlashJob(:final backup) => backup?.manifest.imageSha256,
        BackupJob() => null,
      },
      connectionGeneration: _environment.connectionGeneration,
      lifecycleEpoch: _environment.lifecycleEpoch,
    );
  }

  // -------------------------------------------------------------------------
  // Preflight

  /// Collects every blocker. Local facts are evaluated first and the
  /// backend is asked only when they are all clear.
  Future<PreflightOutcome> runPreflight() async {
    if (_busy) {
      return const PreflightOutcome._(PreflightStatus.alreadyInFlight, null);
    }
    final job = _job;
    if (_detached || _state != ProgrammingState.preflight || job == null) {
      return const PreflightOutcome._(PreflightStatus.notInPreflight, null);
    }
    _busy = true;
    try {
      _preflightGeneration = _environment.connectionGeneration;
      _preflightEpoch = _environment.lifecycleEpoch;
      final report = await _preflight(job);
      if (_cancelRequested) {
        if (!_state.isTerminal) {
          await _stop(
            ProgrammingState.refused,
            SessionStopReason.cancelledByOperator,
          );
        }
        return const PreflightOutcome._(PreflightStatus.cancelled, null);
      }
      if (report.clear && _contextChanged) {
        _baseline = null;
        _supply = null;
        await _stop(
          ProgrammingState.refused,
          SessionStopReason.preflightBlocked,
        );
        return PreflightOutcome._(
          PreflightStatus.evaluated,
          PreflightReport(
            blockers: const [PreflightBlocker.preflightContextChanged],
            backendCalls: report.backendCalls,
          ),
        );
      }
      return PreflightOutcome._(PreflightStatus.evaluated, report);
    } finally {
      _busy = false;
      _cancelRequested = false;
    }
  }

  Future<PreflightReport> _preflight(ProgrammingJob job) async {
    var blockers = evaluateLocalPreflight(
      job: job,
      backendKind: _backend.kind,
      environment: _environment,
      registrySlotHeld: _registry._acquire(this),
      trustedRequirements: _trustedRequirements,
    );
    // What the journal says about the session before this one. Reading it
    // is not a backend call. An unresolved predecessor blocks: observation
    // comes first, and it is done by re-entering that session.
    final policy = _requirements;
    if (blockers.isEmpty &&
        policy != null &&
        !_environment.storageReservations.reserve(
          _resourceOwner,
          policy.requiredFreeStorageBytes,
          _environment.freeStorageBytes,
        )) {
      blockers = [PreflightBlocker.storageInsufficient];
    }
    final prior = await _journal.assessRestart();
    if (_contextChanged) {
      blockers = [...blockers, PreflightBlocker.preflightContextChanged];
    }
    if (prior.needsObservation ||
        (_registry._needsRecovery(this) &&
            prior.kind != RestartKind.journalMissing)) {
      blockers = [...blockers, PreflightBlocker.priorSessionUnresolved];
    }
    // Only a verified first-use marker permits automatic provisioning.
    // A missing previously provisioned store requires explicit recovery.
    if (prior.kind == RestartKind.journalMissing) {
      blockers = [...blockers, PreflightBlocker.journalUnavailable];
    }
    var backendCalls = 0;
    final requirements = _requirements;
    if (blockers.isEmpty &&
        !await _journal.admitsSequence(sessionId, _sequence)) {
      blockers = const [PreflightBlocker.journalUnavailable];
    }
    if (_contextChanged &&
        !blockers.contains(PreflightBlocker.preflightContextChanged)) {
      blockers = [...blockers, PreflightBlocker.preflightContextChanged];
    }
    if (blockers.isEmpty && !_cancelRequested && requirements != null) {
      final found = <PreflightBlocker>[];
      final BackendIdentityResult identity;
      try {
        identity = await _backend.identify();
      } on Object {
        await _stop(
          ProgrammingState.refused,
          SessionStopReason.identityNotObserved,
        );
        return PreflightReport(
          blockers: const [PreflightBlocker.backendIdentityNotObserved],
          backendCalls: 1,
        );
      }
      backendCalls++;
      if (_contextChanged || _cancelRequested) {
        await _stop(
          ProgrammingState.refused,
          _cancelRequested
              ? SessionStopReason.cancelledByOperator
              : SessionStopReason.preflightBlocked,
        );
        return PreflightReport(
          blockers: const [PreflightBlocker.preflightContextChanged],
          backendCalls: backendCalls,
        );
      }
      if (identity.status != BackendQueryStatus.answered ||
          identity.calibrationFingerprint == null ||
          identity.ecuInstanceId == null ||
          identity.ecuInstanceId!.trim().isEmpty) {
        found.add(PreflightBlocker.backendIdentityNotObserved);
      } else if (!_selectedCalibration(job, identity.calibrationFingerprint!) ||
          (job is FlashJob &&
              identity.calibrationFingerprint !=
                  job.backup?.manifest.calibrationFingerprint)) {
        // The ECU on the link is not the one the backup was taken from.
        found.add(PreflightBlocker.backendIdentityMismatch);
      }
      final SupplyMeasurement supply;
      try {
        supply = await _backend.measureSupply();
      } on Object {
        await _stop(
          ProgrammingState.refused,
          SessionStopReason.supplyNotMeasured,
        );
        return PreflightReport(
          blockers: [...found, PreflightBlocker.supplyNotMeasured],
          backendCalls: 2,
        );
      }
      backendCalls++;
      found.addAll(
        evaluateSupply(
          measurement: supply,
          range: requirements.supplyRange,
          now: _environment.monotonicNow(),
          freshnessBudget: requirements.supplyFreshnessBudget,
        ),
      );
      if (_contextChanged) found.add(PreflightBlocker.preflightContextChanged);
      blockers = found;
      if (found.isEmpty) {
        _baseline = identity;
        _supply = supply;
        _target = _targetFor(
          job,
          identity.ecuInstanceId!,
          identity.calibrationFingerprint!,
        );
        _preflightBinding = _bindAttempt();
      }
    }

    if (blockers.isEmpty && _cancelRequested) {
      await _stop(
        ProgrammingState.refused,
        SessionStopReason.cancelledByOperator,
      );
      return PreflightReport(blockers: const [], backendCalls: backendCalls);
    }
    if (blockers.isEmpty) {
      final journalled = await _advance(
        ProgrammingState.awaitingAuthorization,
        requireJournal: true,
      );
      if (journalled && _contextChanged) {
        _baseline = null;
        _supply = null;
        await _stop(
          ProgrammingState.refused,
          SessionStopReason.preflightBlocked,
        );
        return PreflightReport(
          blockers: const [PreflightBlocker.preflightContextChanged],
          backendCalls: backendCalls,
        );
      }
      if (journalled) {
        return PreflightReport(blockers: const [], backendCalls: backendCalls);
      }
      // Without a working journal there would be no record of where an
      // interrupted run stopped, so the run does not begin.
      blockers = const [PreflightBlocker.journalUnavailable];
    }
    await _stop(
      blockers.any(unsupportedBlockers.contains)
          ? ProgrammingState.unsupported
          : ProgrammingState.refused,
      SessionStopReason.preflightBlocked,
    );
    return PreflightReport(blockers: blockers, backendCalls: backendCalls);
  }

  // -------------------------------------------------------------------------
  // Authorization

  JournalTarget _targetFor(ProgrammingJob job, String unit, String initial) {
    final requirements = job.requirements!;
    final finalCalibration = job is FlashJob
        ? job.expectedCalibrationFingerprint
        : initial;
    return JournalTarget(
      sha256Hex(utf8.encode(unit)),
      sha256Hex(utf8.encode(initial)),
      sha256Hex(utf8.encode(finalCalibration)),
      requirements.digest,
      verificationPlanDigest(requirements.programmableRegions),
    );
  }

  bool _selectedCalibration(ProgrammingJob job, String calibration) {
    final profile = profileOfMatch(job.match)!;
    return profile.calibrationIds.contains(calibration) &&
        job.identity!.responders.any(
          (r) =>
              r.sourceAddress?.value == profile.addressing.responseId &&
              r.calibrationIds.isOk &&
              r.calibrationIds.value!.any((id) => id.display == calibration),
        );
  }

  /// Records that the operator declined. The session ends `refused`.
  Future<ConfirmOutcome> declineAuthorization() async {
    if (_busy) return const ConfirmOutcome._(ConfirmStatus.alreadyInFlight);
    if (_detached || _state != ProgrammingState.awaitingAuthorization) {
      return const ConfirmOutcome._(ConfirmStatus.notAwaitingAuthorization);
    }
    _busy = true;
    try {
      await _stop(ProgrammingState.refused, SessionStopReason.consentDenied);
      return const ConfirmOutcome._(ConfirmStatus.stoppedByOperator);
    } finally {
      _busy = false;
    }
  }

  /// Presents [authorization]. It is checked now and consumed later, at the
  /// first mutating dispatch.
  Future<ConfirmOutcome> confirm(
    ProgrammingAuthorization? authorization,
  ) async {
    if (_busy) return const ConfirmOutcome._(ConfirmStatus.alreadyInFlight);
    final binding = authorizationBinding;
    if (_detached ||
        _state != ProgrammingState.awaitingAuthorization ||
        binding == null) {
      return const ConfirmOutcome._(ConfirmStatus.notAwaitingAuthorization);
    }
    _busy = true;
    try {
      if (_contextChanged) {
        // What preflight established belongs to another connection or
        // another foreground period.
        await _stop(
          ProgrammingState.preflight,
          _environment.connectionGeneration != _preflightGeneration
              ? SessionStopReason.connectionGenerationChanged
              : SessionStopReason.lifecycleEpochChanged,
        );
        return const ConfirmOutcome._(ConfirmStatus.preflightFactsChanged);
      }
      final verdict = _checkAuthorization(authorization, consumed: false);
      if (verdict != AuthorizationVerdict.valid) {
        return ConfirmOutcome._(ConfirmStatus.authorizationRejected, verdict);
      }
      final journalled = await _advance(
        ProgrammingState.prepared,
        requireJournal: true,
      );
      if (!journalled) {
        await _stop(ProgrammingState.refused, SessionStopReason.journalFailure);
        return const ConfirmOutcome._(ConfirmStatus.journalUnavailable);
      }
      _authorization = authorization;
      if (_cancelRequested) {
        await _stop(
          ProgrammingState.refused,
          SessionStopReason.cancelledByOperator,
        );
        return const ConfirmOutcome._(ConfirmStatus.stoppedByOperator);
      }
      return const ConfirmOutcome._(ConfirmStatus.accepted);
    } finally {
      _busy = false;
      _cancelRequested = false;
    }
  }

  // -------------------------------------------------------------------------
  // Cancel

  /// Asks the session to stop.
  ///
  /// Before the destructive phase this is a clean stop. From the first
  /// erase on it is refused and changes nothing: an ECU stopped between
  /// erase and verify is worse off than one left to finish (GitLab #22).
  Future<CancelResult> requestCancel() async {
    if (_detached) return CancelResult.nothingToCancel;
    if (_destructiveCommitted || _state.isDestructivePhase) {
      return CancelResult.cancelNotAvailableInDestructivePhase;
    }
    if (_state.isTerminal ||
        _state == ProgrammingState.interrupted ||
        _state == ProgrammingState.outcomeUnknown) {
      return CancelResult.nothingToCancel;
    }
    if (_busy) {
      _cancelRequested = true;
      return CancelResult.stopRequested;
    }
    _busy = true;
    try {
      await _stop(
        ProgrammingState.refused,
        SessionStopReason.cancelledByOperator,
      );
      return CancelResult.stopped;
    } finally {
      _busy = false;
    }
  }

  // -------------------------------------------------------------------------
  // Run

  /// Runs the job from `prepared` to wherever it ends. A second call while
  /// one is in flight is rejected and causes no dispatch.
  Future<StartOutcome> start() async {
    if (_busy) return const StartOutcome._(StartStatus.alreadyInFlight);
    final job = _job;
    final requirements = _requirements;
    if (_detached ||
        _state != ProgrammingState.prepared ||
        job == null ||
        requirements == null) {
      return const StartOutcome._(StartStatus.notPrepared);
    }
    _busy = true;
    try {
      await _run(job, requirements);
      return StartOutcome._(StartStatus.ran, snapshot);
    } on SimulatedProcessStop {
      // A simulated process exit cannot acknowledge another journal write.
      _mutatingClosed = true;
      _state = ProgrammingState.outcomeUnknown;
      _detached = true;
      _issuedForAttempt?._retired = true;
      _registry._release(this);
      _environment.storageReservations.release(_resourceOwner);
      rethrow;
    } on Object {
      _mutatingClosed = true;
      _lastCertainty = DispatchCertainty.partiallySentOrUnknown;
      await _stop(
        ProgrammingState.outcomeUnknown,
        SessionStopReason.dispatchUncertain,
        InterruptionClass.unknownOutcome,
      );
      return StartOutcome._(StartStatus.ran, snapshot);
    } finally {
      _busy = false;
      _cancelRequested = false;
    }
  }

  Future<void> _run(
    ProgrammingJob job,
    ProgrammingProfileRequirements requirements,
  ) async {
    if (_cancelRequested) {
      await _stop(
        ProgrammingState.refused,
        SessionStopReason.cancelledByOperator,
      );
      return;
    }
    // The write boundary. Nothing mutating has been sent, so a failed check
    // costs nothing but a fresh preflight and a fresh authorization.
    final refusal = _boundary() ?? _preconditionsStillFresh(requirements);
    if (refusal != null) {
      await _stop(ProgrammingState.preflight, refusal);
      return;
    }
    _authorization!._consumed = true;
    _authorizationConsumed = true;
    final entered = await _dispatch(_backend.enterProgramming);
    switch (entered.certainty) {
      case DispatchCertainty.sentAndAcknowledged:
        _entered = true;
      case DispatchCertainty.provenNotSent:
        await _stop(
          ProgrammingState.interrupted,
          SessionStopReason.dispatchNotSent,
          InterruptionClass.provenNotSent,
        );
        return;
      case DispatchCertainty.sentNoAnswer:
      case DispatchCertainty.partiallySentOrUnknown:
      case DispatchCertainty.refusedByEcu:
        await _stop(
          ProgrammingState.outcomeUnknown,
          _uncertainReason(entered),
          InterruptionClass.potentiallyAccepted,
        );
        return;
    }
    if (!await _advance(ProgrammingState.backingUp)) {
      await _cleanStop(SessionStopReason.journalFailure);
      return;
    }

    final readOk = switch (job) {
      BackupJob() => await _backUp(job, requirements),
      FlashJob() => await _compareWithBackup(job, requirements),
    };
    if (!readOk) return;
    if (!await _advance(ProgrammingState.backupVerified)) {
      await _cleanStop(SessionStopReason.journalFailure);
      return;
    }

    switch (job) {
      case BackupJob():
        await _leaveAfterBackup();
      case FlashJob():
        if (await _commitToDestructivePhase(requirements)) {
          await _program(job, requirements);
        }
    }
  }

  SessionStopReason _uncertainReason(BackendStepResult result) =>
      result.certainty == DispatchCertainty.refusedByEcu
      ? SessionStopReason.dispatchRefusedByEcu
      : SessionStopReason.dispatchUncertain;

  /// Re-validation before every backend call once a run has started: the
  /// authorization, the connection generation, the lifecycle epoch and
  /// link ownership. Returns the reason not to call, or null.
  SessionStopReason? _boundary() {
    if (_environment.connectionGeneration != _preflightGeneration) {
      return SessionStopReason.connectionGenerationChanged;
    }
    if (_environment.lifecycleEpoch != _preflightEpoch) {
      return SessionStopReason.lifecycleEpochChanged;
    }
    if (!_registry._owns(this) ||
        !_environment.exclusiveLinkOwnershipHeld ||
        _environment.competingDiagnosticActivity) {
      return SessionStopReason.linkOwnershipLost;
    }
    final binding = authorizationBinding;
    if (binding == null) return SessionStopReason.authorizationInvalid;
    final verdict = _checkAuthorization(
      _authorization,
      consumed: _authorizationConsumed,
    );
    return verdict == AuthorizationVerdict.valid
        ? null
        : SessionStopReason.authorizationInvalid;
  }

  AuthorizationVerdict _checkAuthorization(
    ProgrammingAuthorization? grant, {
    required bool consumed,
  }) {
    if (grant == null) return AuthorizationVerdict.missing;
    if (!identical(grant._owner, this)) {
      return AuthorizationVerdict.notIssuedHere;
    }
    if (grant._retired) return AuthorizationVerdict.retired;
    if (!identical(grant, _issuedForAttempt) ||
        !identical(grant.binding, _preflightBinding)) {
      return AuthorizationVerdict.bindingMismatch;
    }
    if (grant._consumed != consumed) {
      return consumed
          ? AuthorizationVerdict.notConsumed
          : AuthorizationVerdict.alreadyConsumed;
    }
    final now = _environment.monotonicNow();
    if (!consumed && (now < grant.issuedAt || now >= grant.expiresAt)) {
      return AuthorizationVerdict.expired;
    }
    return AuthorizationVerdict.valid;
  }

  SessionStopReason? _preconditionsStillFresh(
    ProgrammingProfileRequirements requirements,
  ) {
    // Read every observation before the clock, as the preflight does: an
    // environment may stamp an observation when it is read (the simulator
    // does), and one read after `now` would look newer than `now` and be
    // refused as stale on every start with a running clock.
    final stationary = _environment.stationaryObservation;
    final now = _environment.monotonicNow();
    final supply = _supply;
    if (supply == null) return SessionStopReason.supplyNotMeasured;
    final blockers = evaluateSupply(
      measurement: supply,
      range: requirements.supplyRange,
      now: now,
      freshnessBudget: requirements.supplyFreshnessBudget,
    );
    if (blockers.contains(PreflightBlocker.supplyNotMeasured)) {
      return SessionStopReason.supplyNotMeasured;
    }
    if (blockers.contains(PreflightBlocker.supplyOutOfRange)) {
      return SessionStopReason.supplyOutOfRange;
    }
    if (blockers.isNotEmpty) return SessionStopReason.supplyStale;
    if (stationary == null ||
        !stationary.stationary ||
        now - stationary.observedAt > requirements.stationaryFreshnessBudget ||
        (now - stationary.observedAt).isNegative) {
      return SessionStopReason.stationaryObservationStale;
    }
    return null;
  }

  /// The single place a mutating backend call is made from.
  Future<BackendStepResult> _dispatch(
    Future<BackendStepResult> Function() call,
  ) async {
    if (_mutatingClosed) {
      throw StateError('Mutating dispatch after an uncertain result.');
    }
    _mutatingDispatches++;
    final result = await call();
    _lastCertainty = result.certainty;
    if (result.certainty != DispatchCertainty.sentAndAcknowledged) {
      _mutatingClosed = true;
    }
    return result;
  }

  // -------------------------------------------------------------------------
  // Read path

  Iterable<AddressInterval> _blocks(
    List<AddressInterval> regions,
    int blockLength,
  ) sync* {
    for (final region in regions) {
      for (var at = region.start; at < region.end; at += blockLength) {
        final end = at + blockLength < region.end
            ? at + blockLength
            : region.end;
        yield AddressInterval.fromBounds(at, end);
      }
    }
  }

  Future<_ReadPass> _readPass(
    ProgrammingProfileRequirements requirements,
    int totalLength,
  ) async {
    final accumulator = RomReadbackAccumulator.simulated(totalLength);
    final blocks = _blocks(
      requirements.readableRegions,
      requirements.readBlockLength,
    );
    for (final block in blocks) {
      if (_cancelRequested) {
        return _ReadPass(accumulator, SessionStopReason.cancelledByOperator);
      }
      final refusal = _boundary();
      if (refusal != null) return _ReadPass(accumulator, refusal);
      final read = await _backend.readRegion(block);
      final bytes = read.bytes;
      if (read.status != BackendQueryStatus.answered || bytes == null) {
        return _ReadPass(accumulator, SessionStopReason.readFailed);
      }
      try {
        accumulator.addChunk(
          offset: block.start,
          requestedLength: block.length,
          bytes: bytes,
        );
      } on RomReadbackChunkRejected {
        return _ReadPass(accumulator, SessionStopReason.readFailed);
      }
    }
    return _ReadPass(accumulator, null);
  }

  /// Null when the manifest refuses the metadata it was given (for example
  /// a capture time without a zone, or coverage too fragmented to list).
  RomReadbackResult? _finishRead(RomReadbackAccumulator accumulator) {
    final job = _job!;
    final stamp = _stamp!;
    final adapter = _environment.adapter;
    try {
      return accumulator.finish(
        tool: job.tool,
        capturedAt: job.capturedAt,
        adapter: adapter == null
            ? null
            : RomAdapterInfo(model: adapter.model, firmware: adapter.firmware),
        profile: RomProfileRef(
          profileId: stamp.id,
          revision: stamp.revision,
          canonicalHash: stamp.hash,
        ),
        calibrationFingerprint: _baseline?.calibrationFingerprint,
      );
    } on RomManifestRejected {
      return null;
    }
  }

  /// Stops after a read pass that did not finish. An operator stop is a
  /// clean stop; anything else leaves the link suspect, so nothing more is
  /// sent.
  Future<void> _stopAfterRead(SessionStopReason reason) async {
    if (reason == SessionStopReason.cancelledByOperator) {
      await _cleanStop(reason);
    } else {
      await _stop(
        ProgrammingState.interrupted,
        reason,
        InterruptionClass.programmingInProgress,
      );
    }
  }

  /// The #140 read path: two passes, and a claim only when both agree.
  /// Returns whether the backup is verified.
  Future<bool> _backUp(
    BackupJob job,
    ProgrammingProfileRequirements requirements,
  ) async {
    final total = profileOfMatch(job.match)!.romGeometry.totalSize;
    final first = await _readPass(requirements, total);
    final firstResult = _finishRead(first.accumulator);
    final firstStop = first.stopped;
    if (firstStop != null || firstResult is! CompleteReadback) {
      // A partial pass is kept as what it is. It is never upgraded.
      if (firstResult is PartialReadback) {
        _backupOutcome = PartialBackupRead._(firstResult, switch (firstStop) {
          null => BackupReadIssue.regionsNotReadable,
          SessionStopReason.cancelledByOperator =>
            BackupReadIssue.stoppedByOperator,
          _ => BackupReadIssue.readInterrupted,
        }, simulated);
      }
      if (firstStop != null) {
        await _stopAfterRead(firstStop);
      } else {
        await _cleanStop(SessionStopReason.backupIncomplete);
      }
      return false;
    }
    final complete = firstResult;

    final second = await _readPass(requirements, total);
    final secondStop = second.stopped;
    if (secondStop != null) {
      _backupOutcome = UnverifiedBackupRead._(
        complete,
        secondStop == SessionStopReason.cancelledByOperator
            ? BackupReadIssue.stoppedByOperator
            : BackupReadIssue.secondPassIncomplete,
        simulated,
      );
      await _stopAfterRead(secondStop);
      return false;
    }
    final secondResult = _finishRead(second.accumulator);
    final identical =
        secondResult is CompleteReadback &&
        compareImages(complete.image, secondResult.image).verdict ==
            RomCompareVerdict.identical;
    if (!identical) {
      _backupOutcome = UnverifiedBackupRead._(
        complete,
        BackupReadIssue.secondPassDiffers,
        simulated,
      );
      await _cleanStop(SessionStopReason.backupNotRepeatable);
      return false;
    }
    // No default branch. A simulated pass is not a device acquisition, and
    // the image module refuses `read_twice_identical` for anything else
    // (RomBackupManifest.verifyReadTwice), so its manifest stays as read
    // and the claim is carried by the VerifiedBackupRead type. A device
    // backend added later must call verifyReadTwice here.
    final manifest = switch (_backend.kind) {
      BackendKind.simulated => complete.manifest,
    };
    _backupOutcome = VerifiedBackupRead._(
      RomBackup(manifest: manifest, image: complete.image),
      simulated,
    );
    return true;
  }

  /// Reads the ECU once and requires it to hold exactly what the supplied
  /// backup says, so the backup is known to describe this ECU now.
  Future<bool> _compareWithBackup(
    FlashJob job,
    ProgrammingProfileRequirements requirements,
  ) async {
    // Preflight let the run start only with a VerifiedBackupRead.
    final backup = job.backup!;
    final pass = await _readPass(requirements, backup.image.length);
    final stopped = pass.stopped;
    if (stopped != null) {
      await _stopAfterRead(stopped);
      return false;
    }
    final coverage = pass.accumulator.coveredIntervals;
    if (requirements.programmableRegions.any(
      (r) => AddressInterval.gaps(r, coverage).isNotEmpty,
    )) {
      await _cleanStop(SessionStopReason.backupIncomplete);
      return false;
    }
    final read = switch (_finishRead(pass.accumulator)) {
      CompleteReadback(:final image) => image,
      PartialReadback(:final image) => image,
      null => null,
    };
    if (read == null) {
      await _cleanStop(SessionStopReason.backupIncomplete);
      return false;
    }
    final comparison = compareImages(read, backup.image, restrictTo: coverage);
    if (comparison.verdict != RomCompareVerdict.identical) {
      await _cleanStop(SessionStopReason.backupMismatch);
      return false;
    }
    return true;
  }

  Future<void> _cleanStop(SessionStopReason reason) => _finishBackup(reason);

  Future<void> _leaveAfterBackup() => _finishBackup(
    _cancelRequested ? SessionStopReason.cancelledByOperator : null,
  );

  /// Read evidence survives a cleanup failure. Only observation establishes
  /// that the same model unit actually left programming mode.
  Future<void> _finishBackup(SessionStopReason? reason) async {
    if (!_entered) {
      await _stop(ProgrammingState.refused, reason!);
      return;
    }
    _backupCleanup = BackupCleanupStatus.outcomeUnknown;
    final refusal = _boundary();
    if (refusal != null) {
      await _stop(
        ProgrammingState.interrupted,
        refusal,
        InterruptionClass.programmingInProgress,
      );
      return;
    }
    final left = await _dispatch(_backend.leaveProgramming);
    if (left.certainty == DispatchCertainty.provenNotSent) {
      await _stop(
        ProgrammingState.interrupted,
        SessionStopReason.dispatchNotSent,
        InterruptionClass.programmingInProgress,
      );
      return;
    }
    if (left.certainty != DispatchCertainty.sentAndAcknowledged) {
      await _stop(
        ProgrammingState.outcomeUnknown,
        _uncertainReason(left),
        InterruptionClass.unknownOutcome,
      );
      return;
    }
    if (_boundary() == null) {
      final observation = await _backend.observe();
      if (_boundary() == null &&
          observation.status == BackendQueryStatus.answered &&
          observation.inProgrammingMode == false &&
          observation.ecuInstanceId == _baseline!.ecuInstanceId &&
          observation.calibrationFingerprint ==
              _baseline!.calibrationFingerprint) {
        _entered = false;
        _backupCleanup = BackupCleanupStatus.observedOutside;
        if (_cancelRequested || reason != null) {
          await _stop(
            ProgrammingState.refused,
            reason ?? SessionStopReason.cancelledByOperator,
          );
        } else {
          if (await _advance(_completionState())) {
            final data = _backupOutcome as VerifiedBackupRead;
            _backupOutcome = VerifiedBackupRead._(
              data.backup,
              simulated,
              sessionCompleted: true,
            );
          }
        }
        return;
      }
    }
    await _stop(
      ProgrammingState.outcomeUnknown,
      SessionStopReason.postObservationFailed,
      InterruptionClass.unknownOutcome,
    );
  }

  // -------------------------------------------------------------------------
  // Destructive phase

  /// The last safe point. Measures the supply and the identity once more,
  /// then writes the journal line that opens the destructive phase BEFORE
  /// the first erase is sent, so a process that dies during the erase
  /// cannot leave a journal saying nothing destructive happened.
  Future<bool> _commitToDestructivePhase(
    ProgrammingProfileRequirements requirements,
  ) async {
    if (_cancelRequested) {
      await _cleanStop(SessionStopReason.cancelledByOperator);
      return false;
    }
    final refusal = _boundary();
    if (refusal != null) {
      await _stop(
        ProgrammingState.interrupted,
        refusal,
        InterruptionClass.programmingInProgress,
      );
      return false;
    }
    final supply = await _backend.measureSupply();
    final supplyBlockers = evaluateSupply(
      measurement: supply,
      range: requirements.supplyRange,
      now: _environment.monotonicNow(),
      freshnessBudget: requirements.supplyFreshnessBudget,
    );
    if (supplyBlockers.contains(PreflightBlocker.supplyNotMeasured)) {
      await _stop(
        ProgrammingState.interrupted,
        SessionStopReason.supplyNotMeasured,
        InterruptionClass.programmingInProgress,
      );
      return false;
    }
    if (supplyBlockers.isNotEmpty) {
      await _cleanStop(
        supplyBlockers.contains(PreflightBlocker.supplyOutOfRange)
            ? SessionStopReason.supplyOutOfRange
            : SessionStopReason.supplyStale,
      );
      return false;
    }
    _supply = supply;
    final safety = _preconditionsStillFresh(requirements);
    if (safety != null) {
      await _cleanStop(safety);
      return false;
    }
    final beforeIdentify = _boundary();
    if (beforeIdentify != null) {
      await _stop(
        ProgrammingState.interrupted,
        beforeIdentify,
        InterruptionClass.programmingInProgress,
      );
      return false;
    }
    final identity = await _backend.identify();
    final baseline = _baseline;
    if (identity.status != BackendQueryStatus.answered) {
      await _stop(
        ProgrammingState.interrupted,
        SessionStopReason.identityNotObserved,
        InterruptionClass.programmingInProgress,
      );
      return false;
    }
    if (baseline == null ||
        identity.calibrationFingerprint != baseline.calibrationFingerprint ||
        identity.ecuInstanceId != baseline.ecuInstanceId) {
      // Whatever answers now is not what was authorized. Nothing further
      // is sent to it, not even a request to leave programming mode.
      await _stop(
        ProgrammingState.interrupted,
        SessionStopReason.identityChanged,
        InterruptionClass.programmingInProgress,
      );
      return false;
    }
    if (_cancelRequested) {
      await _cleanStop(SessionStopReason.cancelledByOperator);
      return false;
    }
    _destructiveCommitted = true;
    final journalled = await _advance(
      ProgrammingState.erasing,
      requireJournal: true,
    );
    if (!journalled) {
      _destructiveCommitted = false;
      await _cleanStop(SessionStopReason.journalFailure);
      return false;
    }
    return true;
  }

  /// Handles one mutating result in the destructive phase. Returns whether
  /// the run may go on.
  Future<bool> _afterDestructiveStep(
    BackendStepResult result,
    InterruptionClass uncertainClass,
  ) async {
    switch (result.certainty) {
      case DispatchCertainty.sentAndAcknowledged:
        return true;
      case DispatchCertainty.provenNotSent:
        // Known not to have been sent, and the ECU is part way through.
        // Sending it again would be a retry under a spent authorization.
        await _stop(
          ProgrammingState.recoveryRequired,
          SessionStopReason.dispatchNotSent,
          InterruptionClass.programmingInProgress,
        );
        return false;
      case DispatchCertainty.sentNoAnswer:
      case DispatchCertainty.partiallySentOrUnknown:
      case DispatchCertainty.refusedByEcu:
        await _stop(
          ProgrammingState.outcomeUnknown,
          _uncertainReason(result),
          uncertainClass,
        );
        return false;
    }
  }

  /// The final check and the actual handoff execute in one event-loop turn.
  Future<T?> _guardedCall<T>(
    InterruptionClass interruption,
    Future<T> Function() call, {
    bool destructiveEntry = false,
  }) async {
    final refusal =
        _boundary() ??
        (destructiveEntry ? _preconditionsStillFresh(_requirements!) : null);
    if (refusal == null) return call();
    await _stop(ProgrammingState.recoveryRequired, refusal, interruption);
    return null;
  }

  Future<bool> _journalOrUnknown(
    bool journalled,
    InterruptionClass kind,
  ) async {
    if (journalled) return true;
    // The journal no longer describes the session. No further mutating
    // dispatch is made on the strength of a record that cannot be kept.
    _mutatingClosed = true;
    await _stop(
      ProgrammingState.outcomeUnknown,
      SessionStopReason.journalFailure,
      kind,
    );
    return false;
  }

  Future<void> _program(
    FlashJob job,
    ProgrammingProfileRequirements requirements,
  ) async {
    const inProgress = InterruptionClass.programmingInProgress;
    const unknown = InterruptionClass.unknownOutcome;
    const unverified = InterruptionClass.completedNotVerified;
    final regions = requirements.programmableRegions;

    // The write-ahead journal may have taken time or yielded ownership.
    _supply = await _guardedCall(inProgress, _backend.measureSupply);
    if (_supply == null) return;
    for (final region in regions) {
      final erased = await _guardedCall(
        inProgress,
        () => _dispatch(() => _backend.eraseRegion(region)),
        destructiveEntry: identical(region, regions.first),
      );
      if (erased == null) return;
      if (!await _afterDestructiveStep(erased, unknown)) return;
    }
    if (!await _journalOrUnknown(
      await _advance(ProgrammingState.writing),
      inProgress,
    )) {
      return;
    }

    for (final block in _blocks(regions, requirements.writeBlockLength)) {
      final bytes = job.image.slice(block);
      final written = await _guardedCall(
        inProgress,
        () => _dispatch(() => _backend.writeBlock(block, bytes)),
      );
      if (written == null) return;
      if (!await _afterDestructiveStep(written, unknown)) return;
    }
    if (!await _journalOrUnknown(
      await _advance(ProgrammingState.verifying),
      unverified,
    )) {
      return;
    }

    // An acknowledged write is not a written block. Each region must be
    // confirmed by the backend against the image.
    for (final region in regions) {
      final verify = await _guardedCall(
        unverified,
        () => _backend.verifyRegion(region, sha256Hex(job.image.slice(region))),
      );
      if (verify == null) return;
      if (verify.status != BackendQueryStatus.answered ||
          verify.matches == null) {
        await _stop(
          ProgrammingState.outcomeUnknown,
          SessionStopReason.verifyNotObserved,
          unverified,
        );
        return;
      }
      if (verify.matches != true) {
        await _stop(
          ProgrammingState.recoveryRequired,
          SessionStopReason.verifyMismatch,
          unverified,
        );
        return;
      }
      _lastVerifiedRegion = region;
      if (!await _journalOrUnknown(await _appendRecord(_state), unverified)) {
        return;
      }
    }

    final left = await _guardedCall(
      inProgress,
      () => _dispatch(_backend.leaveProgramming),
    );
    if (left == null) return;
    if (!await _afterDestructiveStep(left, unknown)) return;
    _entered = false;

    // Completion also needs the ECU to come back as the calibration that
    // was written. A verified ECU that does not answer is not a success.
    const nonresponsive = InterruptionClass.verifiedNonresponsive;
    final observation = await _guardedCall(nonresponsive, _backend.observe);
    if (observation == null) return;
    if (observation.status != BackendQueryStatus.answered) {
      await _stop(
        ProgrammingState.outcomeUnknown,
        SessionStopReason.postObservationFailed,
        nonresponsive,
      );
      return;
    }
    if (_boundary() != null ||
        observation.ecuInstanceId != _baseline!.ecuInstanceId ||
        observation.inProgrammingMode != false ||
        observation.calibrationFingerprint !=
            job.expectedCalibrationFingerprint) {
      await _stop(
        ProgrammingState.recoveryRequired,
        SessionStopReason.postIdentityMismatch,
        nonresponsive,
      );
      return;
    }
    await _advance(_completionState());
  }

  /// Where a completed run ends. A simulated backend can only reach
  /// `completedSimulated`. There is no default branch and no path to
  /// `verified` for it: adding a backend kind stops compilation here.
  ProgrammingState _completionState() {
    switch (_backend.kind) {
      case BackendKind.simulated:
        return ProgrammingState.completedSimulated;
    }
  }

  // -------------------------------------------------------------------------
  // Recovery

  /// The only thing an interrupted or rebuilt session does: look.
  ///
  /// It calls `observe()` and nothing else. An interrupted session whose
  /// only mutating request was proven unsent, and whose ECU is seen
  /// answering normally, outside programming mode and with the identity it
  /// had, returns to `preflight`, where a fresh preflight and a fresh
  /// authorization are needed. Every other case ends in
  /// `recoveryRequired` with guidance chosen from what the profile declares
  /// as demonstrated; nothing is resent, erased or reset.
  Future<RecoveryReport> observeForRecovery() async {
    if (_busy) {
      return RecoveryReport._(
        status: RecoveryStatus.alreadyInFlight,
        stateAfter: _state,
        simulated: simulated,
      );
    }
    if (_detached ||
        (_state != ProgrammingState.interrupted &&
            _state != ProgrammingState.outcomeUnknown &&
            _state != ProgrammingState.recoveryRequired)) {
      return RecoveryReport._(
        status: RecoveryStatus.notApplicable,
        stateAfter: _state,
        simulated: simulated,
      );
    }
    if (!_environment.exclusiveLinkOwnershipHeld ||
        _environment.competingDiagnosticActivity ||
        !_registry._acceptsJournal(this) ||
        !_registry._acquire(this)) {
      return RecoveryReport._(
        status: RecoveryStatus.linkNotOwned,
        stateAfter: _state,
        simulated: simulated,
      );
    }
    _busy = true;
    final generation = _environment.connectionGeneration;
    final epoch = _environment.lifecycleEpoch;
    _observingRecovery = true;
    try {
      if (!_resolved && _stamp != null) {
        final current = await _journal.assessRestart();
        final record = current.lastRecord;
        if (!current.needsObservation ||
            (record != null &&
                (record.sessionId != sessionId ||
                    record.sequence + 1 != _sequence))) {
          _registry._release(this);
          return RecoveryReport._(
            status: RecoveryStatus.notApplicable,
            stateAfter: _state,
            simulated: simulated,
          );
        }
      }
      if (!_recoveryBoundary(generation, epoch)) {
        _registry._release(this);
        return RecoveryReport._(
          status: RecoveryStatus.linkNotOwned,
          stateAfter: _state,
          simulated: simulated,
        );
      }
      final observation = await _observe();
      final interruption = _interruption ?? InterruptionClass.unknownOutcome;
      final target = _target;
      final unit = observation.ecuInstanceId;
      final calibration = observation.calibrationFingerprint;
      final same =
          _recoveryBoundary(generation, epoch) &&
          observation.status == BackendQueryStatus.answered &&
          target != null &&
          unit != null &&
          sha256Hex(utf8.encode(unit)) == target.unit;
      final digest = calibration == null
          ? null
          : sha256Hex(utf8.encode(calibration));
      final clean =
          same &&
          observation.inProgrammingMode == false &&
          (digest == target.initialCalibration ||
              digest == target.finalCalibration);
      final recipes = same
          ? _requirements?.recipesFor(interruption) ?? const <String>[]
          : const <String>[];
      final untouched =
          _state == ProgrammingState.interrupted &&
          interruption == InterruptionClass.provenNotSent &&
          clean;
      if (untouched && _job != null) {
        if (await _advance(
          ProgrammingState.preflight,
          resolution: RecoveryResolution.observed,
          requireJournal: true,
        )) {
          _entered = false;
          _mutatingClosed = false;
          _stopReason = SessionStopReason.observedAfterInterruption;
          _interruption = null;
          return RecoveryReport._(
            status: RecoveryStatus.observed,
            stateAfter: _state,
            simulated: simulated,
            observation: observation,
            interruption: interruption,
            resolved: true,
          );
        }
      }
      if (_state != ProgrammingState.recoveryRequired) {
        await _stop(
          ProgrammingState.recoveryRequired,
          _stopReason ?? SessionStopReason.observedAfterInterruption,
          interruption,
        );
      }
      if (!_resolved &&
          clean &&
          recipes.isNotEmpty &&
          _recoveryBoundary(generation, epoch)) {
        _resolved = await _appendRecord(
          ProgrammingState.recoveryRequired,
          resolution: RecoveryResolution.observed,
        );
        if (_resolved) _registry._closeJournal(this);
      }
      return RecoveryReport._(
        status: RecoveryStatus.observed,
        stateAfter: _state,
        simulated: simulated,
        observation: observation,
        interruption: interruption,
        guidance: RecoveryGuidance._(recipes),
        resolved: _resolved,
      );
    } finally {
      _observingRecovery = false;
      if (_state == ProgrammingState.recoveryRequired ||
          _state == ProgrammingState.outcomeUnknown) {
        _registry._release(this);
      }
      _busy = false;
    }
  }

  Future<BackendObservation> _observe() async {
    try {
      return await _backend.observe();
    } on Object {
      return const BackendObservation.unanswered(
        status: BackendQueryStatus.noAnswer,
        linkState: BackendLinkState.unknown,
      );
    }
  }

  bool _recoveryBoundary(int generation, int epoch) =>
      _registry._owns(this) &&
      _environment.exclusiveLinkOwnershipHeld &&
      !_environment.competingDiagnosticActivity &&
      _environment.connectionGeneration == generation &&
      _environment.lifecycleEpoch == epoch;

  /// Explicit user action on a fresh backup job. The independent reference
  /// unit id comes from simulator configuration, never from the observation.
  Future<bool> recoverLostStore({required String expectedUnitId}) async {
    final job = _job;
    final policy = _requirements;
    if (_detached ||
        _busy ||
        _state != ProgrammingState.preflight ||
        job is! BackupJob ||
        policy == null ||
        policy.recipesFor(InterruptionClass.unknownOutcome).isEmpty ||
        !_registry._acceptsJournal(this) ||
        !_registry._acquire(this)) {
      return false;
    }
    _busy = true;
    final generation = _environment.connectionGeneration;
    final epoch = _environment.lifecycleEpoch;
    try {
      if (evaluateLocalPreflight(
        job: job,
        backendKind: _backend.kind,
        environment: _environment,
        registrySlotHeld: true,
        trustedRequirements: _trustedRequirements,
      ).isNotEmpty) {
        return false;
      }
      final content = await _journal.readForStoreRecovery();
      if (!_journal.canRecoverLoss(content) ||
          !_recoveryBoundary(generation, epoch)) {
        return false;
      }
      final observation = await _observe();
      final cal = observation.calibrationFingerprint;
      if (!_recoveryBoundary(generation, epoch) ||
          observation.status != BackendQueryStatus.answered ||
          observation.ecuInstanceId != expectedUnitId ||
          observation.inProgrammingMode != false ||
          cal == null ||
          !_selectedCalibration(job, cal)) {
        return false;
      }
      _target = _targetFor(job, expectedUnitId, cal);
      _interruption = InterruptionClass.unknownOutcome;
      final record = _makeRecord(
        ProgrammingState.recoveryRequired,
        RecoveryResolution.storeLoss,
      );
      if (record == null ||
          !await _journal.recordStoreRecovery(
            SessionRecoveryEvidence._(record),
            content,
          )) {
        return false;
      }
      _state = ProgrammingState.recoveryRequired;
      _mutatingClosed = true;
      _resolved = true;
      _registry._closeJournal(this);
      return true;
    } on Object {
      return false;
    } finally {
      _registry._release(this);
      _busy = false;
    }
  }

  // -------------------------------------------------------------------------
  // State and journal

  Future<void> _stop(
    ProgrammingState to,
    SessionStopReason reason, [
    InterruptionClass? interruption,
  ]) async {
    _stopReason = reason;
    _interruption = interruption;
    await _advance(to);
  }

  /// Makes one move from the table and records it. With [requireJournal]
  /// the move is not made unless the record was stored, and false is
  /// returned.
  Future<bool> _advance(
    ProgrammingState to, {
    bool requireJournal = false,
    RecoveryResolution? resolution,
  }) async {
    checkProgrammingTransition(_state, to);
    // A session stopped by its own preflight held no authorization and sent
    // nothing mutating, so it leaves no line. If it did, its `refused`
    // would become the journal's last line and hide an earlier session
    // that still has to be observed.
    final stoppedByPreflight =
        _state == ProgrammingState.preflight && to.isTerminal;
    final journalled =
        stoppedByPreflight || await _appendRecord(to, resolution: resolution);
    if (!journalled && requireJournal) return false;
    if (!journalled && to.isTerminal && _mutatingDispatches > 0) {
      to = ProgrammingState.outcomeUnknown;
      _stopReason = SessionStopReason.journalFailure;
      _interruption = InterruptionClass.unknownOutcome;
      _mutatingClosed = true;
    }
    if (journalled && !stoppedByPreflight) {
      if (to == ProgrammingState.prepared) {
        _registry._rememberJournal(this);
      } else if (to == ProgrammingState.preflight ||
          to == ProgrammingState.refused ||
          to == ProgrammingState.completedSimulated) {
        _registry._closeJournal(this);
      }
    }
    _coverage?.recordTransition(_state, to);
    _state = to;
    if (to == ProgrammingState.preflight || to.isTerminal) {
      // The authorization does not outlive the run it was presented for.
      final authorization = _issuedForAttempt;
      _issuedForAttempt = null;
      _preflightBinding = null;
      if (authorization != null) authorization._retired = true;
      _authorization = null;
      _authorizationConsumed = false;
    }
    if (to.isTerminal) {
      _mutatingClosed = true;
      // An in-flight recovery retains its lease through its resolution append.
      if (to != ProgrammingState.recoveryRequired || !_observingRecovery) {
        _registry._release(this);
      }
      _environment.storageReservations.release(_resourceOwner);
    }
    return journalled;
  }

  Future<bool> _appendRecord(
    ProgrammingState state, {
    RecoveryResolution? resolution,
  }) async {
    final record = _makeRecord(state, resolution);
    if (record == null) return false;
    final stored = await _journal.append(
      record,
      evidence: resolution == null ? null : SessionRecoveryEvidence._(record),
    );
    if (stored) _sequence++;
    return stored;
  }

  JournalRecord? _makeRecord(
    ProgrammingState state,
    RecoveryResolution? resolution,
  ) {
    final stamp = _stamp;
    // A session with no single profile has nothing a record could be bound
    // to. It can only end `unsupported`, having sent nothing.
    if (stamp == null) return null;
    final now = _environment.wallNow().toUtc();
    String two(int value) => value.toString().padLeft(2, '0');
    final wallTime =
        '${now.year.toString().padLeft(4, '0')}-${two(now.month)}-'
        '${two(now.day)}T${two(now.hour)}:${two(now.minute)}:'
        '${two(now.second)}Z';
    final JournalRecord record;
    try {
      record = JournalRecord(
        sequence: _sequence,
        target: _target,
        resolution: resolution,
        interruption: _interruption,
        sessionId: sessionId,
        backendKind: _backend.kind,
        state: state,
        monotonic: _environment.monotonicNow(),
        wallTime: wallTime,
        imageSha256: _imageSha256,
        profileId: stamp.id,
        profileRevision: stamp.revision,
        profileHash: stamp.hash,
        lastVerifiedRegion: _lastVerifiedRegion,
        lastDispatchCertainty: _lastCertainty,
      );
    } on JournalRecordRejected {
      return null;
    }
    return record;
  }
}

/// Created only after the session has checked a recovery observation.
final class SessionRecoveryEvidence {
  final JournalRecord record;
  const SessionRecoveryEvidence._(this.record);
}
