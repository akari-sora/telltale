library;

import 'dart:async';
import 'dart:collection';
import 'dart:math';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../ecu_studio/core/address_interval.dart';
import '../../ecu_studio/core/ecu_operation.dart';
import '../../ecu_studio/flash/programming_backend.dart';
import '../../ecu_studio/flash/programming_journal.dart';
import '../../ecu_studio/flash/programming_preflight.dart';
import '../../ecu_studio/flash/programming_requirements.dart';
import '../../ecu_studio/flash/programming_session.dart';
import '../../ecu_studio/flash/programming_state.dart';
import '../../ecu_studio/flash/simulation/file_journal_store.dart';
import '../../ecu_studio/flash/simulation/model_checkpoint.dart';
import '../../ecu_studio/flash/simulation/simulated_backend.dart';
import '../../ecu_studio/flash/simulation/simulated_ecu.dart';
import '../../ecu_studio/flash/simulation/simulated_history_archive.dart';
import 'simulator_world.dart';

// Drives the programming workflow against the SIMULATED ECU only. Every
// step is a call on the engine in lib/ecu_studio/flash; this file adds no
// wire operation. The audit and synthetic model contents outlive the screen.

final simulatorJournalStoreProvider = Provider<Future<SimulatorJournalStore> Function()>(
  (ref) =>
      () async => FileJournalStore(await getApplicationSupportDirectory()),
);

/// Where the synthetic reference profile document is read from.
const String simulatorProfileAsset =
    'assets/ecu_studio/profiles/synthetic_reference_ecu.json';

/// Loads the synthetic reference profile document. Tests read the file.
final simulatorProfileSourceProvider = Provider<Future<String> Function()>(
  (ref) =>
      () => rootBundle.loadString(simulatorProfileAsset),
);

/// The monotonic clock the simulated session, backend and authorizations
/// share.
final simulatorMonotonicClockProvider = Provider<Duration Function()>((ref) {
  final clock = Stopwatch()..start();
  ref.onDispose(clock.stop);
  return () => clock.elapsed;
});

/// UTC wall clock, used only to stamp journal lines.
final simulatorWallClockProvider = Provider<DateTime Function()>(
  (ref) =>
      () => DateTime.now().toUtc(),
);

/// Awaited after every journal line of a run, so each phase is on screen
/// before the next begins and the UI stays responsive. Tests replace it
/// with one that returns at once.
final simulatorPacerProvider = Provider<Future<void> Function()>(
  (ref) =>
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
);

/// Whether the synthetic profile could be loaded.
enum SimulatorLoad { loading, ready, failed }

enum SimulatorJournalProblem { directoryMissing, fileMissing, unreadable }

/// One line of the journal as a restart would read it. [record] is null
/// for a damaged line.
final class SimulatorJournalEntry {
  final int index;
  final JournalRecord? record;

  const SimulatorJournalEntry(this.index, this.record);
}

/// What the backend was asked for one step, and the dispatch certainty the
/// engine reported for the last mutating call of that step.
final class SimulatorStepRow {
  final BackendStep step;
  final int requests;
  final DispatchCertainty? lastCertainty;

  const SimulatorStepRow(this.step, this.requests, this.lastCertainty);
}

/// What the model ECU physically experienced, next to what the session
/// believes. Kept apart on purpose: an acknowledgement is not an effect.
final class SimulatorOracle {
  final SimulatedEcuCounters counters;
  final bool inProgrammingMode;
  final String flashSha256;
  final String originalSha256;
  final String imageSha256;
  final int backendCalls;
  final int backendMutatingCalls;

  const SimulatorOracle({
    required this.counters,
    required this.inProgrammingMode,
    required this.flashSha256,
    required this.originalSha256,
    required this.imageSha256,
    required this.backendCalls,
    required this.backendMutatingCalls,
  });

  bool get flashHoldsImage => flashSha256 == imageSha256;
  bool get flashHoldsOriginal => flashSha256 == originalSha256;
}

/// The screen's view of the simulation. Immutable; every change is a new
/// value.
final class SimulatorState {
  SimulatorState({
    this.load = SimulatorLoad.loading,
    this.profileId,
    this.imageSha256,
    Set<SimulatorInput> inputs = const {},
    this.faultKind,
    this.faultStep,
    this.runKind,
    this.sessionId,
    this.snapshot,
    this.displayState,
    this.preflight,
    this.running = false,
    this.processStopped = false,
    this.backup,
    this.consentRefusal,
    List<ConfirmStatus> confirmStatuses = const [],
    List<StartStatus> startStatuses = const [],
    this.cancelResult,
    this.recovery,
    this.reentry,
    this.journalProblem,
    List<SimulatorJournalEntry> journal = const [],
    List<SimulatorStepRow> steps = const [],
    this.oracle,
    this.modelAvailable = true,
    this.canApplyRecipe = false,
    this.recipeApplied = false,
    this.recipeFailed = false,
    this.archiveBoundary,
    this.archiveFailed = false,
    this.destructiveBegan = false,
    List<AddressInterval> programmableRegions = const [],
  }) : programmableRegions = List.unmodifiable(programmableRegions),
       inputs = UnmodifiableSetView(inputs),
       confirmStatuses = List.unmodifiable(confirmStatuses),
       startStatuses = List.unmodifiable(startStatuses),
       journal = List.unmodifiable(journal),
       steps = List.unmodifiable(steps);

  final SimulatorLoad load;
  final String? profileId;

  /// Digest of the image the simulated programming run writes.
  final String? imageSha256;
  final Set<SimulatorInput> inputs;
  final FaultKind? faultKind;
  final BackendStep? faultStep;

  final SimulatorRunKind? runKind;
  final String? sessionId;
  final ProgrammingSessionSnapshot? snapshot;

  /// The state to show: while a run is in flight, the phase its last
  /// journal line opened; otherwise the session's own state.
  final ProgrammingState? displayState;
  final PreflightReport? preflight;
  final bool running;

  /// The simulated process was stopped; the session object is gone and
  /// only a restart from the journal can go on.
  final bool processStopped;

  /// What the last simulated backup run produced.
  final BackupReadOutcome? backup;
  final AuthorizationIssueRefusal? consentRefusal;

  /// Every answer to the confirmations of the last consent, in order.
  final List<ConfirmStatus> confirmStatuses;

  /// Every answer to the starts of the last run, in order.
  final List<StartStatus> startStatuses;
  final CancelResult? cancelResult;
  final RecoveryReport? recovery;
  final ReentryResult? reentry;
  final SimulatorJournalProblem? journalProblem;
  final List<SimulatorJournalEntry> journal;
  final List<SimulatorStepRow> steps;
  final SimulatorOracle? oracle;
  final bool modelAvailable;
  final bool canApplyRecipe;
  final bool recipeApplied;
  final bool recipeFailed;
  final JournalRecord? archiveBoundary;
  final bool archiveFailed;

  /// What a simulated programming run erases and writes, for the consent
  /// dialog.
  final List<AddressInterval> programmableRegions;

  /// The current session wrote the line that opens the destructive phase.
  /// From then on there is no generic cancel.
  final bool destructiveBegan;

  ProgrammingState? get sessionState => snapshot?.state;

  bool get isReady => load == SimulatorLoad.ready;

  /// The setup (inputs, fault) may only change between runs.
  bool get canEditSetup =>
      isReady &&
      !running &&
      !processStopped &&
      !archiveFailed &&
      journalProblem == null &&
      modelAvailable &&
      !(reentry?.assessment.needsObservation ?? false) &&
      !canRecoverJournal &&
      reentry?.status != ReentryStatus.registryBusy &&
      (sessionState == null || _closedOrIdle(sessionState!));

  bool get canRunPreflight => canEditSetup;

  bool get canConsent =>
      modelAvailable && journalProblem == null && !running && preflight?.clear == true &&
      sessionState == ProgrammingState.awaitingAuthorization;

  bool get canStart => modelAvailable && journalProblem == null && !running && preflight?.clear == true &&
      sessionState == ProgrammingState.prepared;

  bool get canCancel {
    final current = displayState;
    if (current == null || destructiveBegan || processStopped) return false;
    return const {
      ProgrammingState.preflight,
      ProgrammingState.awaitingAuthorization,
      ProgrammingState.prepared,
      ProgrammingState.backingUp,
      ProgrammingState.backupVerified,
    }.contains(current);
  }

  bool get canObserve =>
      journalProblem == null &&
      !running &&
      modelAvailable &&
      const {
        ProgrammingState.interrupted,
        ProgrammingState.outcomeUnknown,
        ProgrammingState.recoveryRequired,
      }.contains(sessionState);

  bool get canRecoverJournal {
    final prior = reentry?.assessment;
    return !running &&
        modelAvailable &&
        journalProblem != SimulatorJournalProblem.directoryMissing &&
        journalProblem != SimulatorJournalProblem.unreadable &&
        prior != null &&
        (prior.kind == RestartKind.journalMissing ||
            (prior.needsObservation && prior.lastRecord?.target == null));
  }

  bool get canRestart =>
      isReady &&
      !running &&
      (journalProblem != null ||
          archiveFailed ||
          snapshot != null ||
          processStopped ||
          reentry?.status == ReentryStatus.registryBusy);

  bool get canReset =>
      isReady &&
      !archiveFailed &&
      journalProblem == null &&
      modelAvailable &&
      !running &&
      !processStopped &&
      !canRecoverJournal &&
      !(reentry?.assessment.needsObservation ?? false);

  static bool _closedOrIdle(ProgrammingState state) => switch (state) {
    ProgrammingState.unsupported ||
    ProgrammingState.refused ||
    ProgrammingState.completedSimulated ||
    ProgrammingState.recoveryRequired ||
    ProgrammingState.verified ||
    ProgrammingState.preflight ||
    ProgrammingState.awaitingAuthorization ||
    ProgrammingState.prepared => true,
    ProgrammingState.backingUp ||
    ProgrammingState.backupVerified ||
    ProgrammingState.erasing ||
    ProgrammingState.writing ||
    ProgrammingState.verifying ||
    ProgrammingState.interrupted ||
    ProgrammingState.outcomeUnknown => false,
  };
}

final class _SimulatedEnvironment implements ProgrammingEnvironment {
  _SimulatedEnvironment(this._clock, this._wall);

  final Duration Function() _clock;
  final DateTime Function() _wall;

  @override
  int connectionGeneration = 1;

  @override
  int lifecycleEpoch = 1;

  @override
  bool exclusiveLinkOwnershipHeld = true;

  @override
  bool competingDiagnosticActivity = false;

  @override
  int? freeStorageBytes = SimulatorWorld.simulatedFreeStorageBytes;

  @override
  AdapterDescriptor? adapter = SimulatorWorld.simulatedAdapter;

  bool moving = false;

  /// A simulated speed reading, taken whenever it is asked for.
  @override
  final storageReservations = ProgrammingStorageReservations();

  @override
  StationaryObservation? get stationaryObservation =>
      StationaryObservation(stationary: !moving, observedAt: _clock());

  @override
  Duration monotonicNow() => _clock();

  @override
  DateTime wallNow() => _wall();
}

/// Paces a run and fails a scripted line. Wraps the world's one store, so
/// the journal outlives every session of the screen.
final class _SessionStore implements JournalStore {
  _SessionStore(this._inner, this._afterLine, {this.failAt, required this.storeLine});

  final JournalStore _inner;
  final Future<void> Function() _afterLine;
  final Future<int> Function(String) storeLine;

  /// The append of this session that fails, counted from 0.
  final int? failAt;
  int _appends = 0;

  @override
  Object get storageIdentity => _inner.storageIdentity;

  @override
  Future<int> append(String line) async {
    final index = _appends++;
    if (index == failAt) throw StateError('simulated journal failure');
    final stored = await storeLine(line);
    await _afterLine();
    return stored;
  }

  @override
  Future<JournalStoreContent> readAll() => _inner.readAll();
  @override
  Future<bool> replace(JournalStoreContent expected, List<String> lines) =>
      _inner.replace(expected, lines);
}

class SimulatorController extends Notifier<SimulatorState> {
  SimulatorWorld? _world;
  late SimulatedEcu _ecu;
  late SimulatorJournalStore _store;
  String? _modelRaw;
  String? _modelSession;
  bool _modelAvailable = true;
  bool _recipeApplied = false;
  bool _recipeFailed = false;
  bool _archiveFailed = false;
  List<String> _lines = const [];
  SimulatorJournalProblem? _journalProblem;
  late _SimulatedEnvironment _environment;

  late ProgrammingSessionRegistry _registry;
  SimulatedBackend? _backend;
  ProgrammingSession? _session;
  SimulatorRunKind? _runKind;
  final _random = Random.secure();
  String _sessionId(String kind) =>
      'sim-$kind-${List.generate(16, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0')).join()}';

  Set<SimulatorInput> _inputs = {};
  FaultKind? _faultKind;
  BackendStep? _faultStep;

  PreflightReport? _preflight;
  bool _running = false;
  bool _processStopped = false;
  BackupReadOutcome? _backup;
  AuthorizationIssueRefusal? _consentRefusal;
  List<ConfirmStatus> _confirmStatuses = const [];
  List<StartStatus> _startStatuses = const [];
  CancelResult? _cancelResult;
  RecoveryReport? _recovery;
  ReentryResult? _reentry;
  BackendStep? _lastMutatingStep;
  Map<BackendStep, DispatchCertainty> _certainties = {};
  ({BackendStep step, int occurrence})? _dieAt;

  Duration Function() get _clock => ref.read(simulatorMonotonicClockProvider);

  @override
  SimulatorState build() {
    ref.onDispose(() {
      final session = _session;
      if (session != null) {
        _environment.lifecycleEpoch++;
        _environment.exclusiveLinkOwnershipHeld = false;
        session.detach();
      }
    });
    unawaited(_load());
    return SimulatorState();
  }

  Future<void> _load() async {
    try {
      final json = await ref.read(simulatorProfileSourceProvider)();
      if (!ref.mounted) return;
      _world = SimulatorWorld.fromProfileJson(json);
      _store = await ref.read(simulatorJournalStoreProvider)();
      if (!ref.mounted) return;
      _newWorldState();
      final lifecycle = AppLifecycleListener(onHide: _onBackground, onPause: _onBackground);
      ref.onDispose(lifecycle.dispose);
      await _restore();
      if (!ref.mounted) return;
      await _loadModel();
      if (!ref.mounted) return;
      await _refreshJournal();
      _publish();
    } on Object {
      if (!ref.mounted) return;
      state = SimulatorState(load: SimulatorLoad.failed);
    }
  }

  void _onBackground() => _environment.lifecycleEpoch++;

  void _newWorldState() {
    final world = _world!;
    _ecu = world.newEcu();
    _modelSession = null;
    _modelRaw = null;
    _modelAvailable = true;
    _recipeApplied = false;
    _recipeFailed = false;
    _journalProblem = null;
    _environment = _SimulatedEnvironment(
      _clock,
      ref.read(simulatorWallClockProvider),
    );

    _registry = ProgrammingSessionRegistry();
    _backend = null;
    _session = null;
    _runKind = null;
    _backup = null;
    _processStopped = false;
    _clearRunViews();
  }

  void _clearRunViews() {
    _preflight = null;
    _consentRefusal = null;
    _archiveFailed = false;
    _confirmStatuses = const [];
    _startStatuses = const [];
    _cancelResult = null;
    _recovery = null;
    _reentry = null;
    _lastMutatingStep = null;
    _certainties = {};
  }

  // -------------------------------------------------------------------------
  // Setup

  void setInput(SimulatorInput input, {required bool failing}) {
    if (!state.canEditSetup || _inputs.contains(input) == failing) return;
    _inputs = {..._inputs};
    failing ? _inputs.add(input) : _inputs.remove(input);
    _setupChanged();
  }

  /// Chooses the fault for the next programming run, with its first step.
  void selectFault(FaultKind? kind) {
    if (!state.canEditSetup) return;
    final steps = kind == null
        ? const <BackendStep>[]
        : simulatorFaultSteps[kind]!;
    final step = steps.isEmpty ? null : steps.first;
    if (_faultKind == kind && _faultStep == step) return;
    _faultKind = kind;
    _faultStep = step;
    _setupChanged();
  }

  void selectFaultStep(BackendStep step) {
    final kind = _faultKind;
    if (!state.canEditSetup || kind == null) return;
    if (_faultStep == step || !simulatorFaultSteps[kind]!.contains(step)) return;
    _faultStep = step;
    _setupChanged();
  }

  void _setupChanged() {
    final session = _session;
    _preflight = null;
    _confirmStatuses = const [];
    _consentRefusal = null;
    if (session != null && (session.state == ProgrammingState.awaitingAuthorization ||
        session.state == ProgrammingState.prepared)) {
      // Close the old journaled attempt before permitting another preflight.
      unawaited(_guarded(() async {
        await session.requestCancel();
      }));
    } else {
      _publish();
    }
  }

  FaultPlan _faultPlan() {
    final kind = _faultKind;
    final step = _faultStep;
    if (kind == null || step == null || !kind.isBackendFault) {
      return FaultPlan.none();
    }
    final world = _world!;
    return FaultPlan([
      FaultInjection(
        kind: kind,
        step: step,
        occurrence: simulatorFaultOccurrence(step),
        partialBytes: kind == FaultKind.linkLossAfterPartialBytes ? 100 : null,
        millivolts: kind == FaultKind.supplyDrop
            ? (step == BackendStep.measureSupply
                  ? SimulatorWorld.lowSupplyMillivolts
                  : SimulatorWorld.collapsedSupplyMillivolts)
            : null,
        replacementInstanceId: kind == FaultKind.identityChanged
            ? 'simulated-unit-b'
            : null,
        replacementFlash: kind == FaultKind.identityChanged
            ? world.otherUnitImage()
            : null,
      ),
    ]);
  }

  bool get _duplicateTaps =>
      _runKind == SimulatorRunKind.programming &&
      _faultKind == FaultKind.duplicateConfirmTap;

  // -------------------------------------------------------------------------
  // Runs

  /// Opens a new simulated session of [kind] and runs its preflight.
  Future<void> runPreflight(SimulatorRunKind kind) async {
    final world = _world;
    if (world == null || !state.canRunPreflight) return;
    await _guarded(() => _runPreflight(world, kind));
  }

  Future<void> _runPreflight(SimulatorWorld world, SimulatorRunKind kind) async {
    // An idle earlier session gives its slot back first, as the engine
    // requires: one active session at a time.
    final previous = _session;
    if (previous != null && !previous.state.isTerminal) {
      await previous.requestCancel();
      if (!ref.mounted) return;
    }
    _clearRunViews();
    _runKind = kind;
    final programming = kind == SimulatorRunKind.programming;

    _ecu.supplyMillivolts = _inputs.contains(SimulatorInput.supplyOutOfRange)
        ? SimulatorWorld.lowSupplyMillivolts
        : SimulatorWorld.modelSupplyMillivolts;
    _environment
      ..freeStorageBytes = _inputs.contains(SimulatorInput.storageLow)
          ? world.requirements.requiredFreeStorageBytes - 1
          : SimulatorWorld.simulatedFreeStorageBytes
      ..moving = _inputs.contains(SimulatorInput.vehicleMoving)
      ..exclusiveLinkOwnershipHeld = !_inputs.contains(
        SimulatorInput.linkNotOwned,
      )
      ..adapter = _inputs.contains(SimulatorInput.adapterNotAllowed)
          ? SimulatorWorld.unlistedAdapter
          : SimulatorWorld.simulatedAdapter;
    _dieAt = programming && _faultKind == FaultKind.processDeath
        ? (step: _faultStep!, occurrence: simulatorFaultOccurrence(_faultStep!))
        : null;
    final sessionId = _sessionId('session');
    _backend = _newBackend(
      plan: programming ? _faultPlan() : FaultPlan.none(),
      staleSupply: _inputs.contains(SimulatorInput.supplyStale),
      sessionId: sessionId,
    );

    final demo = world.demoIdentity(
      calibrationText: _ecu.calibrationFingerprint ?? '',
      connectionGeneration: _environment.connectionGeneration,
      capturedAt: _clock(),
    );
    final capturedAt = _timestamp(_environment.wallNow());
    final ProgrammingJob job;
    if (programming) {
      final image = world.editedRomImage(
        checksumMismatch: _inputs.contains(SimulatorInput.checksumMismatch),
      );
      job = FlashJob(
        operation: EcuStudioOperation.simulatedProgram,
        match: demo.match,
        identity: demo.identity,
        registry: world.registry,
        requirements: world.requirements,
        tool: SimulatorWorld.tool(),
        capturedAt: capturedAt,
        image: image,
        expectedImageSha256: _inputs.contains(SimulatorInput.imageNotReviewed)
            ? SimulatorWorld.digest(world.originalImage())
            : image.sha256,
        backup: _inputs.contains(SimulatorInput.backupMissing) ? null : _backup,
        expectedCalibrationFingerprint: SimulatorWorld.editedFingerprint,
      );
    } else {
      job = BackupJob(
        match: demo.match,
        identity: demo.identity,
        registry: world.registry,
        requirements: world.requirements,
        tool: SimulatorWorld.tool(),
        capturedAt: capturedAt,
      );
    }
    _session = ProgrammingSession.open(
      sessionId: sessionId,
      job: job,
      backend: _backend!,
      environment: _environment,
      journal: ProgrammingJournal(
        _SessionStore(
          _store,
          _lineHook(),
          storeLine: (line) async {
            // Bind the starting model before the first durable session phase.
            if (_modelSession != sessionId) {
              await _saveModel(sessionId, applied: false);
            }
            return _store.append(line);
          },
          failAt: programming && _faultKind == FaultKind.journalStorageFailure
              ? simulatorJournalFailureOffset(_faultStep!)
              : null,
        ),
      ),
      registry: _registry,
    );
    _preflight = (await _session!.runPreflight()).report;
  }

  /// Answers the consent dialog for the current session.
  AuthorizationBinding? get consentBinding =>
      _preflight?.clear == true ? _session?.authorizationBinding : null;

  Future<void> giveConsent({
    required bool granted,
    required AuthorizationBinding? shownBinding,
  }) async {
    final session = _session;
    final world = _world;
    if (session == null || world == null || !state.canConsent) return;
    if (shownBinding == null ||
        !identical(shownBinding, session.authorizationBinding)) {
      return;
    }
    if (!granted) {
      await _guarded(() async {
        _confirmStatuses = [(await session.declineAuthorization()).status];
      });
      return;
    }
    final issue = session.issueAuthorization(
      OperatorConsent(binding: shownBinding, granted: true),
    );
    _consentRefusal = issue.refusal;
    final authorization = issue.authorization;
    if (authorization == null) {
      _publish();
      return;
    }
    await _guarded(() async {
      if (_duplicateTaps) {
        // The second tap arrives while the first is still being recorded.
        final first = session.confirm(authorization);
        final second = session.confirm(authorization);
        final secondStatus = (await second).status;
        _confirmStatuses = [(await first).status, secondStatus];
      } else {
        _confirmStatuses = [(await session.confirm(authorization)).status];
      }
    });
  }

  /// Runs the prepared session to wherever the engine stops it.
  Future<void> start() async {
    final session = _session;
    if (session == null || !state.canStart) return;
    await _guarded(() async {
      if (_duplicateTaps) {
        final first = session.start();
        final second = session.start();
        final secondStatus = (await second).status;
        _startStatuses = [(await first).status, secondStatus];
      } else {
        _startStatuses = [(await session.start()).status];
      }
      if (_runKind == SimulatorRunKind.backup) {
        _backup = session.backupOutcome;
      }
    });
  }

  /// Asks the engine to cancel. Called even when the screen shows the
  /// button disabled, so the engine's own refusal is what is reported.
  Future<void> cancel() async {
    final session = _session;
    if (session == null) return;
    _cancelResult = await session.requestCancel();
    _publish();
  }

  /// The only recovery step the engine offers: look at the model ECU.
  Future<void> observe() async {
    final session = _session;
    if (session == null || !state.canObserve) return;
    await _guarded(() async {
      _recovery = await session.observeForRecovery();
      if (_recovery!.resolved) _reentry = null;
    });
  }

  /// Drops the current session and grant. Recovery uses the same model ECU
  /// and journal and must acquire the transport lease again.
  Future<void> restartFromJournal() async {
    final world = _world;
    if (world == null || !state.canRestart) return;
    _session?.detach();
    _session = null;
    // A backup the session read is evidence held in memory: it dies with
    // the process like the session that made it.
    _backup = null;
    final recheckStorage = _journalProblem != null || _archiveFailed;
    _clearRunViews();
    _processStopped = false;

    _registry = ProgrammingSessionRegistry();
    _dieAt = null;
    await _guarded(() async {
      if (recheckStorage) _newWorldState();
      await _restore();
      if (ref.mounted && (recheckStorage || !_modelAvailable)) await _loadModel();
    });
  }

  Future<void> _restore() async {
    _backend = _newBackend(plan: FaultPlan.none(), staleSupply: false);
    final result = await ProgrammingSession.reenter(
      backend: _backend!,
      environment: _environment,
      journal: ProgrammingJournal(
        _SessionStore(_store, _lineHook(), storeLine: _appendRecoveryLine),
      ),
      registry: _registry,
      requirements: _world!.requirements,
    );
    if (!ref.mounted) {
      result.session?.detach();
      return;
    }
    _reentry = result.assessment.kind == RestartKind.noPriorSession
        ? null
        : result;
    _session = result.session;
    _runKind = null;
  }

  Future<int> _appendRecoveryLine(String line) {
    final record = JournalRecord.parse(line);
    if (record.resolution != RecoveryResolution.observed) return _store.append(line);
    if (!_modelAvailable || !_recipeApplied || _modelSession != record.sessionId) {
      throw StateError('simulated recipe required before resolution');
    }
    return _store.appendObserved(line, _modelRaw!);
  }

  Future<void> _loadModel() async {
    final prior = _reentry?.assessment;
    try {
      _modelRaw = await _store.readModel();
    } on Object {
      _modelAvailable = false;
      return;
    }
    if (prior == null) return; // Empty history includes a committed reset.
    final model = ModelCheckpoint.parse(
      _modelRaw,
      _world!.profile.romGeometry.totalSize,
    );
    final boundSession = prior.lastRecord?.sessionId;
    if (model == null ||
        (prior.needsObservation && boundSession != null && boundSession != model.sessionId)) {
      _modelAvailable = !prior.needsObservation && prior.kind != RestartKind.journalMissing;
      return;
    }
    _ecu.restoreContents(
      instanceId: model.unit,
      flash: model.flash,
      programming: model.programming,
    );
    _ecu.supplyMillivolts = model.supply;
    _modelSession = model.sessionId;
    _recipeApplied = model.recipeApplied;
    _modelAvailable = true;
  }

  Future<void> _saveModel(String sessionId, {required bool applied}) async {
    final next = ModelCheckpoint.capture(sessionId, _ecu, recipeApplied: applied);
    try {
      await _store.saveModel(_modelRaw, next);
    } on Object {
      _modelAvailable = false;
      rethrow;
    }
    _modelRaw = next;
    _modelSession = sessionId;
    _modelAvailable = true;
    _recipeApplied = applied;
  }

  bool get _canApplyRecipe {
    final session = _session;
    if (_running || _journalProblem != null || _recipeApplied || session == null ||
        _recovery?.resolved == true || _lines.isEmpty) {
      return false;
    }
    final record = _reentry?.assessment.lastRecord;
    if (!_modelAvailable) {
      return record != null && record.sessionId == session.sessionId &&
          _world!.canRestoreReference(record);
    }
    return _ecu.instanceId == SimulatorWorld.referenceUnitId &&
        _recovery?.guidance?.recipeIds.contains(SimulatorWorld.simulatedRecipeId) == true;
  }

  /// An operator-requested change to the synthetic fixture. Only a later
  /// same-unit observation by the engine can close the interrupted session.
  Future<void> applySimulatedRecipe() async {
    if (!_canApplyRecipe) return;
    final session = _session!;
    final world = _world!;
    final displayedHistory = _lines;
    await _guarded(() async {
      _recipeFailed = false;
      try {
        final prior = await ProgrammingJournal(_store).assessRestart();
        final record = prior.lastRecord;
        if (!prior.needsObservation ||
            record == null ||
            record.sessionId != session.sessionId ||
            !world.canRestoreReference(record)) {
          throw StateError('simulated recipe target changed');
        }
        final restored = world.newEcu();
        final next = ModelCheckpoint.capture(
          session.sessionId,
          restored,
          recipeApplied: true,
        );
        await _store.saveModel(
          _modelRaw,
          next,
          recipe: SimulatedRecipeRequest(
            record, displayedHistory, SimulatorWorld.simulatedRecipeId,
          ),
        );
        _ecu.restoreContents(
          instanceId: restored.instanceId,
          flash: restored.snapshotFlash(),
          programming: false,
        );
        _ecu.supplyMillivolts = restored.supplyMillivolts;
        _modelRaw = next;
        _modelSession = session.sessionId;
        _modelAvailable = true;
        _recipeApplied = true;
        _recovery = null;
        session.detach();
        if (ref.mounted) await _restore();
      } on Object {
        _recipeFailed = true;
      }
    });
  }

  bool _canArchive(JournalRecord? record) {
    final session = _session;
    if (_running || _archiveFailed || _journalProblem != null || session == null ||
        record == null || !record.simulated ||
        record.resolution != null || record.sessionId != session.sessionId ||
        _recovery?.resolved == true) {
      return false;
    }
    final reentered = _reentry?.status == ReentryStatus.reentered &&
        _reentry!.assessment.needsObservation;
    final observed = _recovery?.status == RecoveryStatus.observed &&
        _recovery?.guidance?.kind == RecoveryGuidanceKind.externalServiceRequired;
    // An in-process observation can still return an untouched session to
    // preflight. Re-entry can close one only through the bound model recipe.
    if (!reentered && !observed) return false;
    if (record.target == null) {
      // A targetless legacy session may instead use ordinary store recovery
      // when its saved model can still answer with the listed calibration.
      return !_modelAvailable || _ecu.instanceId != SimulatorWorld.referenceUnitId ||
          _ecu.inProgrammingMode || !_world!.profile.calibrationIds.contains(_ecu.calibrationFingerprint);
    }
    // A persisted supply drop can leave even a matching target unable to answer.
    return (reentered && observed && !_canApplyRecipe) ||
        !_world!.canRestoreReference(record) ||
        (_modelAvailable && _ecu.instanceId != SimulatorWorld.referenceUnitId);
  }

  /// The dialog confirms this exact view. Recheck the engine's assessment
  /// and compare both durable files under the store lock before sealing it.
  Future<void> archiveSimulatedHistory(SimulatorState shown) async {
    final boundary = shown.archiveBoundary;
    if (!identical(shown, state) || boundary == null || !_canArchive(boundary)) return;
    final history = _lines;
    final model = _modelRaw;
    final receipt = SimulatedHistoryArchive(
      boundary.sessionId, boundary.sequence, _environment.wallNow(),
    );
    await _guarded(() async {
      var archived = false;
      try {
        final prior = await ProgrammingJournal(_store).assessRestart();
        if (prior.needsObservation && prior.lastRecord?.encode() == boundary.encode()) {
          archived = await _store.archiveSimulator(history, model, receipt);
        }
      } on Object {
        // A durable operator receipt lets a later open finish an interrupted move.
      }
      if (!ref.mounted) return;
      if (archived) {
        _startOver();
      } else {
        // Keep the model and session until the store confirms a fresh journal.
        _archiveFailed = true;
      }
    });
  }

  void _startOver() {
    _session?.detach();
    _inputs = {};
    _faultKind = null;
    _faultStep = null;
    _newWorldState();
  }

  /// Only an explicit operator action may establish a journal after loss.
  Future<void> recoverJournal() async {
    final world = _world;
    if (world == null || !_modelAvailable || !state.canRecoverJournal) return;
    _session?.detach();
    final demo = world.demoIdentity(
      calibrationText: world.profile.calibrationIds.single,
      connectionGeneration: _environment.connectionGeneration,
      capturedAt: _clock(),
    );
    final session = ProgrammingSession.open(
      sessionId: _sessionId('recovery'),
      job: BackupJob(
        match: demo.match,
        identity: demo.identity,
        registry: world.registry,
        requirements: world.requirements,
        tool: SimulatorWorld.tool(),
        capturedAt: _timestamp(_environment.wallNow()),
      ),
      backend: _backend!,
      environment: _environment,
      journal: ProgrammingJournal(_store),
      registry: _registry,
    );
    await _guarded(() async {
      if (await session.recoverLostStore(
        expectedUnitId: SimulatorWorld.referenceUnitId,
      )) {
        _session = session;
        _reentry = null;
        _journalProblem = null;
      }
    });
  }

  /// A deliberate reset may clear a closed rehearsal. Unresolved or lost
  /// evidence still requires the engine's observation and recovery path.
  Future<void> reset() async {
    if (_world == null || !state.canReset) return;
    await _guarded(() async {
      _session?.detach();
      var cleared = false;
      try {
        final expected = await _store.readAll();
        final prior = await ProgrammingJournal(_store).assessRestart();
        cleared =
            expected.exists &&
            !prior.needsObservation &&
            await _store.resetSimulator(expected, _modelRaw);
      } on Object {
        // Re-assess the original history, including a failed rename.
      }
      if (!ref.mounted) return;
      if (cleared) {
        _startOver();
      } else if (ref.mounted) {
        await _restore();
      }
    });
  }

  // -------------------------------------------------------------------------
  // Plumbing

  SimulatedBackend _newBackend({
    required FaultPlan plan,
    required bool staleSupply,
    String? sessionId,
  }) => SimulatedBackend(
    ecu: _ecu,
    monotonicClock: _clock,
    ticksPerCall: 1,
    plan: plan,
    supplyReadingAge: staleSupply
        ? _world!.requirements.supplyFreshnessBudget +
              const Duration(seconds: 1)
        : Duration.zero,
    onCall: _onCall,
    persistModel: () async {
      final owner = _modelSession;
      if (owner != null && (sessionId == null || sessionId == owner)) {
        await _saveModel(owner, applied: _recipeApplied);
      }
    },
  );

  void _onCall(BackendCall call) {
    if (call.step.isMutating) _lastMutatingStep = call.step;
    final dieAt = _dieAt;
    if (dieAt != null &&
        call.step == dieAt.step &&
        call.occurrence == dieAt.occurrence) {
      throw const SimulatedProcessStop();
    }
  }

  /// What a session's store calls after each line: show the phase, then
  /// wait for the pacer. The pacer is read once, when the session is made,
  /// so a run that outlives the screen never reads a disposed provider.
  Future<void> Function() _lineHook() {
    final pace = ref.read(simulatorPacerProvider);
    return () async {
      await _refreshJournal();
      _publish();
      await pace();
    };
  }

  Future<void> _refreshJournal() async {
    try {
      final snapshot = await _store.readSnapshot();
      final content = snapshot.content;
      _lines = content.lines;
      if (_archiveFailed && content.exists && _lines.isEmpty && ref.mounted) {
        // The read finished a previously confirmed, interrupted archive.
        _startOver();
      }
      if (snapshot.directoryMissing) {
        _journalProblem = SimulatorJournalProblem.directoryMissing;
      } else if (!content.exists || _reentry?.assessment.kind == RestartKind.journalMissing) {
        _journalProblem = SimulatorJournalProblem.fileMissing;
      } else if (_lines.isEmpty && _reentry?.assessment.journalReadable == false) {
        _journalProblem = SimulatorJournalProblem.unreadable;
      }
      // A successful display refresh cannot clear an earlier storage failure.
      // Only an explicit restart or verified store recovery can do so.
    } on Object {
      _lines = const [];
      _journalProblem = SimulatorJournalProblem.unreadable;
    }
  }

  Future<void> _guarded(Future<void> Function() body) async {
    _running = true;
    _publish();
    try {
      await body();
    } on SimulatedProcessStop {
      // The session object dies with the process. What is left is the
      // model ECU and the journal.
      _processStopped = true;
      _session = null;
    } finally {
      await _refreshJournal();
      _running = false;
      _publish();
    }
  }

  static String _timestamp(DateTime time) {
    final utc = time.toUtc();
    String two(int value) => value.toString().padLeft(2, '0');
    return '${utc.year.toString().padLeft(4, '0')}-${two(utc.month)}-'
        '${two(utc.day)}T${two(utc.hour)}:${two(utc.minute)}:'
        '${two(utc.second)}Z';
  }

  void _publish() {
    if (!ref.mounted) return;
    final world = _world;
    if (world == null) return;
    final session = _session;
    final snapshot = session?.snapshot;

    final journal = <SimulatorJournalEntry>[];
    final lines = _lines;
    for (var i = 0; i < lines.length; i++) {
      JournalRecord? record;
      try {
        record = JournalRecord.parse(lines[i]);
      } on JournalRecordRejected {
        record = null;
      }
      journal.add(SimulatorJournalEntry(i, record));
    }
    final archiveRecord = journal.lastOrNull?.record ?? _reentry?.assessment.lastRecord;
    final sessionLines = [
      for (final entry in journal)
        if (entry.record != null &&
            entry.record!.sessionId == session?.sessionId)
          entry.record!,
    ];

    // The certainty a line or the snapshot reports belongs to the last
    // mutating step the backend received.
    final lastStep = _lastMutatingStep;
    final reported = _running && sessionLines.isNotEmpty
        ? sessionLines.last.lastDispatchCertainty
        : snapshot?.lastDispatchCertainty;
    if (lastStep != null && reported != null) _certainties[lastStep] = reported;

    final backend = _backend;
    final steps = [
      for (final step in BackendStep.values)
        SimulatorStepRow(
          step,
          backend == null
              ? 0
              : backend.calls.where((call) => call.step == step).length,
          step.isMutating ? _certainties[step] : null,
        ),
    ];

    final image = world.editedImage(
      checksumMismatch: _inputs.contains(SimulatorInput.checksumMismatch),
    );
    state = SimulatorState(
      load: SimulatorLoad.ready,
      profileId: world.profile.profileId,
      imageSha256: SimulatorWorld.digest(image),
      inputs: _inputs,
      faultKind: _faultKind,
      faultStep: _faultStep,
      runKind: _runKind,
      sessionId: session?.sessionId,
      snapshot: snapshot,
      displayState:
          _running &&
              sessionLines.isNotEmpty &&
              !sessionLines.last.state.isTerminal
          ? sessionLines.last.state
          : snapshot?.state,
      preflight: _preflight,
      running: _running,
      processStopped: _processStopped,
      backup: _backup,
      consentRefusal: _consentRefusal,
      confirmStatuses: _confirmStatuses,
      startStatuses: _startStatuses,
      cancelResult: _cancelResult,
      recovery: _recovery,
      reentry: _reentry,
      journalProblem: _journalProblem,
      journal: journal,
      steps: steps,
      modelAvailable: _modelAvailable,
      canApplyRecipe: _canApplyRecipe,
      recipeApplied: _recipeApplied,
      recipeFailed: _recipeFailed,
      archiveBoundary: _canArchive(archiveRecord) ? archiveRecord : null,
      archiveFailed: _archiveFailed,
      oracle: !_modelAvailable ? null : SimulatorOracle(
        counters: _ecu.counters,
        inProgrammingMode: _ecu.inProgrammingMode,
        flashSha256: SimulatorWorld.digest(_ecu.snapshotFlash()),
        originalSha256: SimulatorWorld.digest(world.originalImage()),
        imageSha256: SimulatorWorld.digest(image),
        backendCalls: backend?.totalCalls ?? 0,
        backendMutatingCalls: backend?.mutatingCalls ?? 0,
      ),
      programmableRegions: world.requirements.programmableRegions,
      destructiveBegan:
          sessionLines.any((r) => r.state == ProgrammingState.erasing) ||
          (snapshot?.state.isDestructivePhase ?? false),
    );
  }
}

final simulatorProvider =
    NotifierProvider.autoDispose<SimulatorController, SimulatorState>(
      SimulatorController.new,
    );

/// The interval of a verified region, for display.
String simulatorIntervalText(AddressInterval interval) =>
    '0x${interval.start.toRadixString(16).toUpperCase()}'
    '..0x${interval.end.toRadixString(16).toUpperCase()}';
