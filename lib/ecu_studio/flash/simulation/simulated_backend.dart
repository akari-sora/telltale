library;

import 'dart:typed_data';

import '../../core/address_interval.dart';
import '../programming_backend.dart';
import 'simulated_ecu.dart';

// The only ProgrammingBackend in the repository. It drives a SimulatedEcu
// and can be told, by a FaultPlan, to misbehave at a named step.
//
// It keeps its own log of every call it received. Together with the
// model's counters this is the independent oracle: tests assert on what
// the backend was asked and on what the model physically did, separately
// from what the session believes.

/// A simulation-only interruption of the process holding the journal.
final class SimulatedProcessStop implements Exception {
  const SimulatedProcessStop();
}

/// The faults the simulation can produce (GitLab #142 fault oracle list).
enum FaultKind {
  linkLossBeforeBytes(true),
  linkLossAfterPartialBytes(true),
  linkLossAfterAcceptanceBeforeReply(true),
  negativeResponse(true),
  missingResponse(true),
  timeout(true),
  watchdogExpiry(true),
  busError(true),
  identityChanged(true),
  competingRequest(true),
  supplyDrop(true),
  corruptedImageBlock(true),
  verificationMismatch(true),

  /// One bit of a read block is flipped on the way back.
  corruptedReadBlock(true),

  /// The model acknowledges and does nothing.
  acknowledgedWithoutEffect(true),

  /// Produced by the journal store, not by this backend.
  journalStorageFailure(false),

  /// Produced by the test dropping the session object.
  processDeath(false),

  /// Produced by the test calling confirm or start twice.
  duplicateConfirmTap(false);

  const FaultKind(this.isBackendFault);

  /// Whether a [FaultInjection] of this kind is something the backend
  /// itself acts on.
  final bool isBackendFault;
}

/// One fault at one call.
final class FaultInjection {
  final FaultKind kind;
  final BackendStep step;

  /// Which call of [step] is hit, counted from 0.
  final int occurrence;

  /// For [FaultKind.linkLossAfterPartialBytes] on a write: how many bytes
  /// of the block reached the flash.
  final int? partialBytes;

  /// For [FaultKind.supplyDrop]: the voltage the supply falls to.
  final int? millivolts;

  /// For [FaultKind.identityChanged]: the unit that is there instead.
  final String? replacementInstanceId;
  final List<int>? replacementFlash;

  FaultInjection({
    required this.kind,
    required this.step,
    required this.occurrence,
    this.partialBytes,
    this.millivolts,
    this.replacementInstanceId,
    this.replacementFlash,
  }) {
    if (!kind.isBackendFault) {
      throw ArgumentError.value(kind, 'kind', 'Not a backend fault.');
    }
    if (occurrence < 0) {
      throw ArgumentError.value(occurrence, 'occurrence', 'Negative.');
    }
    if (kind == FaultKind.supplyDrop && millivolts == null) {
      throw ArgumentError.value(kind, 'millivolts', 'Required.');
    }
    if (kind == FaultKind.identityChanged &&
        (replacementInstanceId == null || replacementFlash == null)) {
      throw ArgumentError.value(kind, 'replacement', 'Required.');
    }
  }
}

/// The faults of one run.
final class FaultPlan {
  /// Bounds a plan.
  static const int maxInjections = 64;

  final List<FaultInjection> injections;

  FaultPlan(Iterable<FaultInjection> injections)
    : injections = List.unmodifiable(injections) {
    if (this.injections.length > maxInjections) {
      throw ArgumentError.value(
        this.injections.length,
        'injections',
        'Too many.',
      );
    }
  }

  FaultPlan.none() : injections = const [];

  FaultInjection? _match(BackendStep step, int occurrence) {
    for (final injection in injections) {
      if (injection.step == step && injection.occurrence == occurrence) {
        return injection;
      }
    }
    return null;
  }
}

/// One call the backend received.
final class BackendCall {
  final BackendStep step;
  final AddressInterval? interval;

  /// How many calls of this step came before it.
  final int occurrence;

  const BackendCall(this.step, this.interval, this.occurrence);

  @override
  String toString() =>
      'BackendCall(${step.name}#$occurrence'
      '${interval == null ? '' : ' $interval'})';
}

/// The steps the programming workflow can ask for.
///
/// Implementations report what happened and never retry on their own: one
/// call is at most one dispatch. The only implementation in this repository
/// is the simulated one under `simulation/`.
abstract interface class _ProgrammingBackend {
  BackendKind get kind;

  Future<BackendIdentityResult> identify();

  Future<SupplyMeasurement> measureSupply();

  Future<BackendStepResult> enterProgramming();

  Future<BackendReadResult> readRegion(AddressInterval interval);

  Future<BackendStepResult> eraseRegion(AddressInterval interval);

  Future<BackendStepResult> writeBlock(
    AddressInterval interval,
    Uint8List bytes,
  );

  Future<BackendVerifyResult> verifyRegion(
    AddressInterval interval,
    String expectedSha256,
  );

  Future<BackendStepResult> leaveProgramming();

  /// Non-mutating: what does the ECU report now.
  Future<BackendObservation> observe();
}

/// Drives a [SimulatedEcu].
final class SimulatedBackend implements _ProgrammingBackend {
  /// Independently reviewed policy for the in-memory reference ECU.
  static const Set<String> trustedRequirements = {
    '34e59bf43ac02cc9fbdeb7e60461fded406ec677a195c5589fe190e7750e13e3',
  };

  /// Bounds the call log. Calls beyond it are still counted.
  static const int maxLoggedCalls = 65536;

  final SimulatedEcu ecu;
  final FaultPlan plan;

  /// Model ticks that pass with each call.
  final int ticksPerCall;

  /// Age of the supply reading the backend hands out, to model a cached
  /// reading.
  final Duration supplyReadingAge;

  /// Called at the start of every call, before the model sees it. Tests use
  /// it to act at an exact point of a run (tap again, cancel, reconnect).
  final void Function(BackendCall call)? onCall;
  final Future<void> Function()? persistModel;

  final Duration Function() _clock;
  final List<BackendCall> _calls = [];
  final Map<BackendStep, int> _occurrences = {};
  int _mutatingCalls = 0;
  int _totalCalls = 0;
  bool _linkLost = false;

  SimulatedBackend({
    required this.ecu,
    required Duration Function() monotonicClock,
    required this.ticksPerCall,
    FaultPlan? plan,
    this.supplyReadingAge = Duration.zero,
    this.onCall,
    this.persistModel,
  }) : _clock = monotonicClock,
       plan = plan ?? FaultPlan.none() {
    if (ticksPerCall < 0) {
      throw ArgumentError.value(ticksPerCall, 'ticksPerCall', 'Negative.');
    }
  }

  @override
  BackendKind get kind => BackendKind.simulated;

  /// Every call received, in order, up to [maxLoggedCalls].
  List<BackendCall> get calls => List.unmodifiable(_calls);

  int get totalCalls => _totalCalls;

  /// How many mutating calls were received, whether or not they reached
  /// the model.
  int get mutatingCalls => _mutatingCalls;

  /// The mutating calls received, in order.
  List<BackendStep> get mutatingSteps => List.unmodifiable([
    for (final call in _calls)
      if (call.step.isMutating) call.step,
  ]);

  bool get linkLost => _linkLost;

  /// Models the cable being plugged back in. It restores the link and
  /// nothing else; the backend never resends anything.
  void restoreLink() => _linkLost = false;

  FaultInjection? _begin(BackendStep step, [AddressInterval? interval]) {
    final occurrence = _occurrences[step] ?? 0;
    _occurrences[step] = occurrence + 1;
    final call = BackendCall(step, interval, occurrence);
    _totalCalls++;
    if (step.isMutating) _mutatingCalls++;
    if (_calls.length < maxLoggedCalls) _calls.add(call);
    onCall?.call(call);
    ecu.advance(ticksPerCall);
    return plan._match(step, occurrence);
  }

  /// Applies the part of a fault that changes the model before it answers.
  void _applyPreconditions(FaultInjection? fault) {
    if (fault == null) return;
    switch (fault.kind) {
      case FaultKind.watchdogExpiry:
        ecu.advance(ecu.watchdogBudgetTicks + 1);
      case FaultKind.identityChanged:
        ecu.replaceUnit(
          instanceId: fault.replacementInstanceId!,
          flash: fault.replacementFlash!,
        );
      case FaultKind.supplyDrop:
        ecu.supplyMillivolts = fault.millivolts!;
      case FaultKind.linkLossBeforeBytes:
      case FaultKind.linkLossAfterPartialBytes:
      case FaultKind.linkLossAfterAcceptanceBeforeReply:
      case FaultKind.negativeResponse:
      case FaultKind.missingResponse:
      case FaultKind.timeout:
      case FaultKind.busError:
      case FaultKind.competingRequest:
      case FaultKind.corruptedImageBlock:
      case FaultKind.verificationMismatch:
      case FaultKind.corruptedReadBlock:
      case FaultKind.acknowledgedWithoutEffect:
      case FaultKind.journalStorageFailure:
      case FaultKind.processDeath:
      case FaultKind.duplicateConfirmTap:
        break;
    }
  }

  BackendStepResult _fromAnswer(SimAnswer answer) => switch (answer.kind) {
    SimAnswerKind.accepted => const BackendStepResult.sentAndAcknowledged(),
    SimAnswerKind.refused => BackendStepResult.refusedByEcu(
      answer.refusal!.code,
    ),
    SimAnswerKind.silent => const BackendStepResult.sentNoAnswer(
      linkState: BackendLinkState.up,
    ),
  };

  // Queries can also trip a watchdog or inject a replacement unit or supply.
  // A call that changed the physical model cannot return before it is durable.
  (int, bool, int) get _physicalState =>
      (ecu.flashRevision, ecu.inProgrammingMode, ecu.supplyMillivolts);

  Future<T> _withCheckpoint<T>(T Function() step) async {
    final persist = persistModel;
    if (persist == null) return step();
    final before = _physicalState;
    final result = step();
    if (_physicalState != before) await persist();
    return result;
  }

  Future<BackendStepResult> _mutate(
    BackendStep step,
    AddressInterval? interval,
    SimAnswer Function() effect, {
    void Function(int bytes)? partialEffect,
  }) => _withCheckpoint(() {
    final fault = _begin(step, interval);
    if (_linkLost) {
      return const BackendStepResult.provenNotSent(
        linkState: BackendLinkState.lost,
      );
    }
    _applyPreconditions(fault);
    switch (fault?.kind) {
      case FaultKind.linkLossBeforeBytes:
        _linkLost = true;
        return const BackendStepResult.provenNotSent(
          linkState: BackendLinkState.lost,
        );
      case FaultKind.linkLossAfterPartialBytes:
        partialEffect?.call(fault!.partialBytes ?? 0);
        _linkLost = true;
        return const BackendStepResult.partiallySentOrUnknown(
          linkState: BackendLinkState.lost,
        );
      case FaultKind.linkLossAfterAcceptanceBeforeReply:
        effect();
        _linkLost = true;
        return const BackendStepResult.sentNoAnswer(
          linkState: BackendLinkState.lost,
        );
      case FaultKind.negativeResponse:
        return BackendStepResult.refusedByEcu(SimRefusal.injected.code);
      case FaultKind.missingResponse:
        // The request never reached the model, and the client cannot know.
        return const BackendStepResult.sentNoAnswer(
          linkState: BackendLinkState.up,
        );
      case FaultKind.timeout:
        // The model did the work; its answer came too late to be seen.
        effect();
        return const BackendStepResult.sentNoAnswer(
          linkState: BackendLinkState.unknown,
        );
      case FaultKind.busError:
        return const BackendStepResult.partiallySentOrUnknown(
          linkState: BackendLinkState.unknown,
        );
      case FaultKind.competingRequest:
        return const BackendStepResult.provenNotSent(
          linkState: BackendLinkState.up,
        );
      case FaultKind.acknowledgedWithoutEffect:
        return const BackendStepResult.sentAndAcknowledged();
      case null:
      case FaultKind.watchdogExpiry:
      case FaultKind.identityChanged:
      case FaultKind.supplyDrop:
      case FaultKind.corruptedImageBlock:
      case FaultKind.verificationMismatch:
      case FaultKind.corruptedReadBlock:
      case FaultKind.journalStorageFailure:
      case FaultKind.processDeath:
      case FaultKind.duplicateConfirmTap:
        return _fromAnswer(effect());
    }
  });

  /// Decides whether a query gets an answer. Returns the status and link
  /// state when it does not, or null when the model should be asked.
  (BackendQueryStatus, BackendLinkState)? _queryFault(FaultInjection? fault) {
    if (_linkLost) return (BackendQueryStatus.notSent, BackendLinkState.lost);
    _applyPreconditions(fault);
    switch (fault?.kind) {
      case FaultKind.linkLossBeforeBytes:
        _linkLost = true;
        return (BackendQueryStatus.notSent, BackendLinkState.lost);
      case FaultKind.linkLossAfterPartialBytes:
      case FaultKind.linkLossAfterAcceptanceBeforeReply:
        _linkLost = true;
        return (BackendQueryStatus.noAnswer, BackendLinkState.lost);
      case FaultKind.negativeResponse:
        return (BackendQueryStatus.refused, BackendLinkState.up);
      case FaultKind.missingResponse:
        return (BackendQueryStatus.noAnswer, BackendLinkState.up);
      case FaultKind.timeout:
      case FaultKind.busError:
        return (BackendQueryStatus.noAnswer, BackendLinkState.unknown);
      case FaultKind.competingRequest:
        return (BackendQueryStatus.notSent, BackendLinkState.up);
      case null:
      case FaultKind.watchdogExpiry:
      case FaultKind.identityChanged:
      case FaultKind.supplyDrop:
      case FaultKind.corruptedImageBlock:
      case FaultKind.verificationMismatch:
      case FaultKind.corruptedReadBlock:
      case FaultKind.acknowledgedWithoutEffect:
      case FaultKind.journalStorageFailure:
      case FaultKind.processDeath:
      case FaultKind.duplicateConfirmTap:
        return null;
    }
  }

  (BackendQueryStatus, BackendLinkState) _unanswered(SimAnswer answer) =>
      answer.kind == SimAnswerKind.refused
      ? (BackendQueryStatus.refused, BackendLinkState.up)
      : (BackendQueryStatus.noAnswer, BackendLinkState.up);

  @override
  Future<BackendIdentityResult> identify() => _withCheckpoint(() {
    final blocked = _queryFault(_begin(BackendStep.identify));
    if (blocked != null) {
      return BackendIdentityResult.unanswered(
        status: blocked.$1,
        linkState: blocked.$2,
      );
    }
    if (!ecu.powered) {
      return const BackendIdentityResult.unanswered(
        status: BackendQueryStatus.noAnswer,
        linkState: BackendLinkState.up,
      );
    }
    return BackendIdentityResult.answered(
      calibrationFingerprint: ecu.calibrationFingerprint,
      ecuInstanceId: ecu.instanceId,
    );
  });

  @override
  Future<SupplyMeasurement> measureSupply() => _withCheckpoint(() {
    final blocked = _queryFault(_begin(BackendStep.measureSupply));
    if (blocked != null) {
      return SupplyMeasurement.unanswered(
        status: blocked.$1,
        linkState: blocked.$2,
      );
    }
    // The reading comes from the rig, not from the model ECU, so it is
    // available even when the ECU is not powered well enough to answer.
    return SupplyMeasurement.answered(
      millivolts: ecu.supplyMillivolts,
      measuredAt: _clock() - supplyReadingAge,
    );
  });

  @override
  Future<BackendStepResult> enterProgramming() async =>
      _mutate(BackendStep.enterProgramming, null, ecu.enterProgramming);

  @override
  Future<BackendReadResult> readRegion(AddressInterval interval) => _withCheckpoint(() {
    final fault = _begin(BackendStep.readRegion, interval);
    final blocked = _queryFault(fault);
    if (blocked != null) {
      return BackendReadResult.unanswered(
        status: blocked.$1,
        linkState: blocked.$2,
      );
    }
    final (answer, bytes) = ecu.read(interval);
    if (bytes == null) {
      final (status, link) = _unanswered(answer);
      return BackendReadResult.unanswered(status: status, linkState: link);
    }
    if (fault?.kind == FaultKind.corruptedReadBlock && bytes.isNotEmpty) {
      bytes[0] = bytes[0] ^ 0x01;
    }
    return BackendReadResult.answered(bytes);
  });

  @override
  Future<BackendStepResult> eraseRegion(AddressInterval interval) async =>
      _mutate(BackendStep.eraseRegion, interval, () => ecu.erase(interval));

  @override
  Future<BackendStepResult> writeBlock(
    AddressInterval interval,
    Uint8List bytes,
  ) async {
    final occurrence = _occurrences[BackendStep.writeBlock] ?? 0;
    final corrupt =
        plan._match(BackendStep.writeBlock, occurrence)?.kind ==
        FaultKind.corruptedImageBlock;
    final data = Uint8List.fromList(bytes);
    // One flipped bit in transit. The model accepts the damaged block: it
    // has no way to know what was meant.
    if (corrupt && data.isNotEmpty) data[0] = data[0] ^ 0x01;
    return _mutate(
      BackendStep.writeBlock,
      interval,
      () => ecu.write(interval, data),
      partialEffect: (count) => ecu.write(interval, data, count: count),
    );
  }

  @override
  Future<BackendVerifyResult> verifyRegion(
    AddressInterval interval,
    String expectedSha256,
  ) => _withCheckpoint(() {
    final fault = _begin(BackendStep.verifyRegion, interval);
    final blocked = _queryFault(fault);
    if (blocked != null) {
      return BackendVerifyResult.unanswered(
        status: blocked.$1,
        linkState: blocked.$2,
      );
    }
    final (answer, matches) = ecu.regionMatches(interval, expectedSha256);
    if (matches == null) {
      final (status, link) = _unanswered(answer);
      return BackendVerifyResult.unanswered(status: status, linkState: link);
    }
    if (fault?.kind == FaultKind.verificationMismatch) {
      return const BackendVerifyResult.answered(matches: false);
    }
    return BackendVerifyResult.answered(matches: matches);
  });

  @override
  Future<BackendStepResult> leaveProgramming() async =>
      _mutate(BackendStep.leaveProgramming, null, ecu.leaveProgramming);

  @override
  Future<BackendObservation> observe() => _withCheckpoint(() {
    final blocked = _queryFault(_begin(BackendStep.observe));
    if (blocked != null) {
      return BackendObservation.unanswered(
        status: blocked.$1,
        linkState: blocked.$2,
      );
    }
    if (!ecu.powered) {
      return const BackendObservation.unanswered(
        status: BackendQueryStatus.noAnswer,
        linkState: BackendLinkState.up,
      );
    }
    return BackendObservation.answered(
      inProgrammingMode: ecu.inProgrammingMode,
      calibrationFingerprint: ecu.calibrationFingerprint,
      ecuInstanceId: ecu.instanceId,
    );
  });
}
