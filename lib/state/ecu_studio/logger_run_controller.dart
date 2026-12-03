library;

import 'dart:async';
import 'dart:collection';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ecu_studio/core/ecu_operation.dart';
import '../../ecu_studio/identity/ecu_identity_reader.dart' show IdentityOrigin;
import '../../ecu_studio/identity/operation_eligibility.dart';
import '../../ecu_studio/ssm/logger_definition.dart';
import '../../ecu_studio/ssm/ssm_logger.dart';
import 'ecu_studio_active_link.dart';
import 'ecu_studio_identity.dart';
import 'logger_definition_controller.dart';
import 'logger_ecu_controller.dart';
import 'logger_engine.dart';
import 'logger_profile.dart';
import 'logger_selection_controller.dart';

enum LoggerRunPhase { idle, starting, running, stopped }

/// Why a run ended, in the terms the screen explains.
enum LoggerStopCause {
  /// The user pressed stop.
  requested,

  /// The adapter session was closed or the adapter went away.
  adapterClosed,

  /// The link's connection generation changed under the run.
  generationChanged,
  tooManyFailures,

  /// The app could not take a sample it was handed.
  consumerFailed,

  /// The logger screen was left.
  screenLeft,

  /// The app went to the background.
  appBackgrounded,

  /// The ECU that answered the start is not the one that was probed.
  ecuChanged,

  /// The target changed or the ECU probe was invalidated during the run.
  ecuNeedsProbe,

  /// The adapter session's read gate refused the run's addresses, so the run
  /// ended before its first read.
  addressGateRefused,

  /// During the run, the ECU answered a check with another ECU id or with
  /// capabilities that resolve the selection differently. Nothing more was
  /// read and the run's addresses were withdrawn.
  ecuChangedDuringRun,
}

/// Counters of the current or last run, as the engine measured them.
final class LoggerStatsSnapshot {
  const LoggerStatsSnapshot({
    required this.samplesPerSecond,
    required this.latencyP50Micros,
    required this.latencyP95Micros,
    required this.errorCount,
    required this.skippedCycles,
  });

  LoggerStatsSnapshot.of(SsmLoggerStats stats)
    : samplesPerSecond = stats.samplesPerSecond,
      latencyP50Micros = stats.latencyP50Micros,
      latencyP95Micros = stats.latencyP95Micros,
      errorCount =
          stats.errors.values.fold(0, (sum, n) => sum + n) +
          stats.decodeFailures,
      skippedCycles = stats.skippedCycles;

  /// Null when the engine cannot state a rate.
  final double? samplesPerSecond;

  /// Null before the first answered request.
  final int? latencyP50Micros;
  final int? latencyP95Micros;

  /// Failed requests of every kind plus values that could not be scaled.
  final int errorCount;
  final int skippedCycles;
}

final class LoggerRunState {
  const LoggerRunState({
    this.phase = LoggerRunPhase.idle,
    this.stopCause,
    this.startFailure,
    this.eligibilityBlockers = const [],
    this.origin,
    this.ecuId,
    this.parameters = const [],
    this.requestsPerCycle,
    this.latest,
    this.lastOkMicros = const {},
    this.stats,
    this.startedMicros,
    this.nowMicros,
    this.bufferedCount = 0,
    this.droppedCount = 0,
  });

  final LoggerRunPhase phase;

  /// Set when [phase] is [LoggerRunPhase.stopped].
  final LoggerStopCause? stopCause;

  /// Why the last start attempt did not begin a run.
  final SsmStartFailure? startFailure;
  final List<EligibilityBlocker> eligibilityBlockers;
  final IdentityOrigin? origin;

  // A refused start leaves the previous sample buffer available for export.
  LoggerRunState _refused({
    SsmStartFailure? failure,
    List<EligibilityBlocker> blockers = const [],
  }) => LoggerRunState(
    startFailure: failure,
    eligibilityBlockers: blockers,
    origin: bufferedCount > 0 ? origin : null,
    ecuId: bufferedCount > 0 ? ecuId : null,
    parameters: bufferedCount > 0 ? parameters : const [],
    bufferedCount: bufferedCount,
    droppedCount: droppedCount,
  );

  /// ECU id of the current or last run.
  final String? ecuId;

  /// What the current or last run logs, in selection order.
  final List<SsmResolvedParameter> parameters;
  final int? requestsPerCycle;

  /// The most recent sample of the run.
  final SsmSample? latest;

  /// Per parameter id, the sample time of its last good reading. An id that
  /// is absent has not been read successfully in this run.
  final Map<String, int> lastOkMicros;
  final LoggerStatsSnapshot? stats;
  final int? startedMicros;

  /// Clock reading this state describes; frozen when the run ends.
  final int? nowMicros;

  /// Samples held in memory for export.
  final int bufferedCount;

  /// Samples discarded because the buffer was full.
  final int droppedCount;

  bool get isActive =>
      phase == LoggerRunPhase.starting || phase == LoggerRunPhase.running;

  Duration? get elapsed {
    final start = startedMicros;
    final now = nowMicros;
    if (start == null || now == null) return null;
    return Duration(microseconds: now - start);
  }

  /// Time since [id] was last read successfully, or null if it never was.
  Duration? ageOf(String id) {
    final at = lastOkMicros[id];
    final now = nowMicros;
    if (at == null || now == null) return null;
    return Duration(microseconds: now > at ? now - at : 0);
  }
}

/// A stop must reach the engine that installed this run's addresses, even
/// when a profile change has already replaced the engine provider's value.
final class _LoggerRun {
  _LoggerRun(this.active, this.engine);
  final EcuStudioActiveLink active;
  final EcuStudioLoggerEngine engine;
  LoggerStopCause? stopCause;
  bool deferReport = false;
}

/// Runs the one logger of the screen and keeps its samples in a bounded
/// in-memory buffer. Nothing here is written to storage.
class LoggerRunController extends Notifier<LoggerRunState> {
  final ListQueue<SsmSample> _buffer = ListQueue<SsmSample>();
  int _dropped = 0;
  Map<String, int> _lastOk = {};
  _LoggerRun? _run;
  SsmScheduledCall? _tick;
  EcuStudioLoggerWake? _wake;

  @override
  LoggerRunState build() {
    ref.listen(ecuStudioActiveLinkProvider, (_, next) {
      stop(
        next == null
            ? LoggerStopCause.adapterClosed
            : LoggerStopCause.generationChanged,
      );
    });
    ref.listen(ecuStudioIdentityProvider, (_, next) {
      final run = _run;
      if (run != null &&
          identical(run.active, ref.read(ecuStudioActiveLinkProvider))) {
        stop(LoggerStopCause.ecuNeedsProbe);
        ref.read(ecuStudioLoggerEcuProvider.notifier).invalidate();
      }
    });
    ref.listen(ecuStudioLoggerEcuProvider, (previous, next) {
      final run = _run;
      if (run != null &&
          identical(run.active, ref.read(ecuStudioActiveLinkProvider)) &&
          (!next.isReady || next.ecuId != previous?.ecuId)) {
        stop(LoggerStopCause.ecuNeedsProbe);
      }
    });
    ref.listen(
      ecuStudioLoggerProfileProvider.select(
        (profile) => profile.targets.first.target,
      ),
      (_, _) {
        stop(LoggerStopCause.ecuNeedsProbe);
        ref.read(ecuStudioLoggerEcuProvider.notifier).invalidate();
      },
    );
    ref.onDispose(() {
      final run = _run;
      _run = null;
      run?.engine.stop();
      _tick?.cancel();
      _tick = null;
      _releaseWake();
    });
    return const LoggerRunState();
  }

  /// The buffered samples of the current or last run, oldest first.
  List<SsmSample> bufferedSamples() => List.unmodifiable(_buffer);

  Future<void> start() async {
    if (state.isActive) return;
    final active = ref.read(ecuStudioActiveLinkProvider);
    final definition = ref.read(ecuStudioLoggerDefinitionProvider).loaded;
    final ecu = ref.read(ecuStudioLoggerEcuProvider);
    final selection = ref.read(ecuStudioLoggerSelectionProvider).ids;
    if (active == null || definition == null || !ecu.isReady) return;
    if (selection.isEmpty) {
      state = state._refused(failure: SsmStartFailure.noSelection);
      return;
    }
    final decision = ref
        .read(ecuStudioIdentityProvider)
        .eligibility(EcuStudioOperation.enhancedLogging);
    if (!decision.allowed) {
      state = state._refused(blockers: decision.blockers);
      return;
    }
    _buffer.clear();
    _dropped = 0;
    _lastOk = {};
    final run = _run = _LoggerRun(
      active,
      ref.read(ecuStudioLoggerEngineProvider),
    );
    state = LoggerRunState(phase: LoggerRunPhase.starting, origin: active.origin);
    if (!identical(run, _run)) return;
    final result = await run.engine.start(
      active,
      definition.definition,
      [for (final id in selection) SsmSelection(id)],
      onSample: (sample) => _onSample(run, sample),
      onStopped: (reason) => _onStopped(run, reason),
    );
    if (!ref.mounted || !identical(run, _run)) return;
    switch (result) {
      case null:
        _run = null;
        state = const LoggerRunState(
          startFailure: SsmStartFailure.alreadyActive,
        );
      case SsmStartRejected():
        _run = null;
        state = LoggerRunState(startFailure: result.reason);
      case SsmStarted():
        final now = run.engine.clock();
        state = LoggerRunState(
          phase: LoggerRunPhase.running,
          origin: active.origin,
          ecuId: result.ecuId,
          parameters: result.parameters,
          requestsPerCycle: result.requestsPerCycle,
          startedMicros: now,
          nowMicros: now,
          stats: _snapshot(run.engine),
        );
        if (!identical(run, _run)) return;
        if (result.ecuId != ecu.ecuId) {
          // A different ECU answered than the one the selection was made
          // for. Nothing has been read yet; the run ends here.
          stop(LoggerStopCause.ecuChanged);
          ref.read(ecuStudioLoggerEcuProvider.notifier).invalidate();
          return;
        }
        _holdWake();
        _armTick(run);
    }
  }

  /// Ends the run. [cause] is what the screen will say about it.
  void stop([LoggerStopCause cause = LoggerStopCause.requested]) =>
      _stop(cause);

  /// Withdraw read access during widget disposal and publish the UI state
  /// as soon as widget teardown finishes.
  void screenRemoved() => _stop(LoggerStopCause.screenLeft, deferReport: true);

  void _stop(LoggerStopCause cause, {bool deferReport = false}) {
    final run = _run;
    if (run == null || !ref.mounted) return;
    run.stopCause = cause;
    run.deferReport = deferReport;
    final report = run.engine.stop();
    if (report != null) {
      // The link still held one of the run's reads. The engine reports the
      // stop once it can no longer go out; this only covers an engine that
      // has no callback left (r11 row 6).
      unawaited(
        report.then((_) {
          if (identical(run, _run)) _onStopped(run, SsmStopReason.requested);
        }),
      );
      return;
    }
    // Profile disposal or a stop during the starting-state notification
    // can leave the engine with no callback to report this stop.
    if (identical(run, _run)) _onStopped(run, SsmStopReason.requested);
  }

  LoggerStatsSnapshot? _snapshot(EcuStudioLoggerEngine engine) {
    final stats = engine.stats;
    return stats == null ? null : LoggerStatsSnapshot.of(stats);
  }

  void _onSample(_LoggerRun run, SsmSample sample) {
    if (!ref.mounted ||
        !identical(run, _run) ||
        state.phase != LoggerRunPhase.running) {
      return;
    }
    final cap = ref.read(ecuStudioLoggerProfileProvider).sampleBufferCap;
    while (_buffer.length >= cap) {
      _buffer.removeFirst();
      _dropped++;
    }
    _buffer.add(sample);
    var changed = false;
    for (final entry in sample.values.entries) {
      if (entry.value.status == SsmValueStatus.ok) {
        if (!changed) {
          _lastOk = Map.of(_lastOk);
          changed = true;
        }
        _lastOk[entry.key] = sample.timestampMicros;
      }
    }
    _publish(run, latest: sample, nowMicros: sample.timestampMicros);
  }

  void _publish(_LoggerRun run, {SsmSample? latest, required int nowMicros}) {
    final current = state;
    final previousNow = current.nowMicros ?? nowMicros;
    state = LoggerRunState(
      phase: current.phase,
      origin: run.active.origin,
      stopCause: current.stopCause,
      ecuId: current.ecuId,
      parameters: current.parameters,
      requestsPerCycle: current.requestsPerCycle,
      latest: latest ?? current.latest,
      lastOkMicros: _lastOk,
      stats: _snapshot(run.engine),
      startedMicros: current.startedMicros,
      nowMicros: nowMicros > previousNow ? nowMicros : previousNow,
      bufferedCount: _buffer.length,
      droppedCount: _dropped,
    );
  }

  void _onStopped(_LoggerRun run, SsmStopReason reason) {
    if (!ref.mounted || !identical(run, _run)) return;
    _run = null;
    _tick?.cancel();
    _tick = null;
    _releaseWake();
    final cause =
        run.stopCause ??
        (run.engine.lastStartGateRefused
            ? LoggerStopCause.addressGateRefused
            : null) ??
        switch (reason) {
          SsmStopReason.requested => LoggerStopCause.requested,
          SsmStopReason.retired => LoggerStopCause.generationChanged,
          SsmStopReason.tooManyFailures => LoggerStopCause.tooManyFailures,
          SsmStopReason.consumerFailed => LoggerStopCause.consumerFailed,
          SsmStopReason.ecuChanged => LoggerStopCause.ecuChangedDuringRun,
        };
    final current = state;
    final now = run.engine.clock();
    final previousNow = current.nowMicros ?? now;
    final stopped = LoggerRunState(
      phase: LoggerRunPhase.stopped,
      origin: run.active.origin,
      stopCause: cause,
      ecuId: current.ecuId,
      parameters: current.parameters,
      requestsPerCycle: current.requestsPerCycle,
      latest: current.latest,
      lastOkMicros: _lastOk,
      stats: _snapshot(run.engine) ?? current.stats,
      startedMicros: current.startedMicros,
      nowMicros: current.startedMicros == null
          ? null
          : (now > previousNow ? now : previousNow),
      bufferedCount: _buffer.length,
      droppedCount: _dropped,
    );
    if (run.deferReport) {
      scheduleMicrotask(() {
        if (ref.mounted && identical(state, current)) state = stopped;
      });
    } else {
      state = stopped;
    }
  }

  void _armTick(_LoggerRun run) {
    if (!identical(run, _run)) return;
    _tick = run.engine.scheduler.schedule(
      ref.read(ecuStudioLoggerProfileProvider).tickInterval,
      () {
        if (!ref.mounted || !identical(run, _run)) return;
        _tick = null;
        _publish(run, nowMicros: run.engine.clock());
        _armTick(run);
      },
    );
  }

  void _holdWake() {
    if (_wake != null) return;
    final wake = ref.read(ecuStudioLoggerWakeProvider);
    _wake = wake;
    unawaited(_guarded(wake.hold));
  }

  void _releaseWake() {
    final wake = _wake;
    if (wake == null) return;
    _wake = null;
    unawaited(_guarded(wake.release));
  }

  /// A platform that cannot keep the display on must not end a run.
  static Future<void> _guarded(Future<void> Function() action) async {
    try {
      await action();
    } on Object {
      // The display keeps its normal policy.
    }
  }
}

final ecuStudioLoggerRunProvider =
    NotifierProvider<LoggerRunController, LoggerRunState>(
      LoggerRunController.new,
    );
