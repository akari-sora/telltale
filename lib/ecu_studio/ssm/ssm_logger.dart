/// Bounded, read-only SSM telemetry acquisition over a [DiagnosticLink].
///
/// The logger sends exactly two kinds of request: one ECU init per start and
/// address reads built from entries a [SsmLoggerDefinition] resolved for the
/// ECU that answered. It has no entry point that takes an address.
///
/// Time comes only from the injected clock and scheduler, so every timeout,
/// backoff step and statistic is reproducible in tests.
///
/// The cycle structure is this project's own. The one request per cycle with
/// all selected addresses mirrors RomRaider's non-TCU path
/// (RomRaider/RomRaider@9ee89f863c653105c673c694216128b8a426c352,
/// `src/main/java/com/romraider/logger/ecu/comms/io/connection/SSMLoggerConnection.java`
/// lines 128-146); no code was adapted from it.
library;

import 'dart:async';

import '../../diagnostics/diagnostic_link.dart';
import 'logger_definition.dart';
import 'ssm_codec.dart';

/// Monotonic time in microseconds. Only differences are meaningful.
typedef SsmMonotonicMicros = int Function();

/// A cancellable pending callback.
abstract interface class SsmScheduledCall {
  void cancel();
}

/// Runs a callback once after a delay. Injected so tests own time.
abstract interface class SsmScheduler {
  SsmScheduledCall schedule(Duration delay, void Function() callback);
}

class _TimerCall implements SsmScheduledCall {
  _TimerCall(this._timer);

  final Timer _timer;

  @override
  void cancel() => _timer.cancel();
}

/// [SsmScheduler] backed by `dart:async` timers, for production wiring.
class SsmTimerScheduler implements SsmScheduler {
  const SsmTimerScheduler();

  @override
  SsmScheduledCall schedule(Duration delay, void Function() callback) =>
      _TimerCall(Timer(delay, callback));
}

/// Retry spacing after failed cycles: `initial * multiplier^(n-1)` for the
/// n-th consecutive failure, never above [max].
class SsmBackoff {
  SsmBackoff({
    required this.initial,
    required this.max,
    required this.multiplier,
  }) {
    if (initial <= Duration.zero) {
      throw ArgumentError.value(initial, 'initial');
    }
    if (max < initial) throw ArgumentError.value(max, 'max');
    if (multiplier < 1) throw ArgumentError.value(multiplier, 'multiplier');
  }

  final Duration initial;
  final Duration max;

  /// Whole-number growth factor, so the schedule is exact in microseconds.
  final int multiplier;

  /// Delay after the [consecutiveFailures]-th failure in a row (1-based).
  Duration delayAfter(int consecutiveFailures) {
    if (consecutiveFailures < 1) {
      throw ArgumentError.value(consecutiveFailures, 'consecutiveFailures');
    }
    var micros = initial.inMicroseconds;
    final cap = max.inMicroseconds;
    // Without growth the loop below would run once per failure for nothing.
    if (multiplier == 1) return initial;
    for (var i = 1; i < consecutiveFailures; i++) {
      // Compared before multiplying so a large factor cannot overflow into a
      // small or negative delay.
      if (micros > cap ~/ multiplier) return max;
      micros *= multiplier;
    }
    return Duration(microseconds: micros);
  }
}

/// Limits one acquisition run must stay inside. Nothing here is a default:
/// the caller takes every number from an ECU profile.
class SsmLoggerBudget {
  SsmLoggerBudget({
    required this.minCycleInterval,
    required this.requestTimeout,
    required this.maxAddressesPerRequest,
    required this.maxConsecutiveFailures,
    required this.backoff,
  }) {
    if (minCycleInterval <= Duration.zero) {
      throw ArgumentError.value(minCycleInterval, 'minCycleInterval');
    }
    if (requestTimeout <= Duration.zero) {
      throw ArgumentError.value(requestTimeout, 'requestTimeout');
    }
    if (maxAddressesPerRequest < 1 ||
        maxAddressesPerRequest > ssmMaxAddressesPerReadRequest) {
      throw ArgumentError.value(
        maxAddressesPerRequest,
        'maxAddressesPerRequest',
      );
    }
    if (maxConsecutiveFailures < 1) {
      throw ArgumentError.value(
        maxConsecutiveFailures,
        'maxConsecutiveFailures',
      );
    }
  }

  /// Shortest time between the starts of two cycles.
  final Duration minCycleInterval;
  final Duration requestTimeout;

  /// Addresses per `A8` request. RomRaider sends one parameter per request
  /// to a TCU on CAN (SSMLoggerConnection.java lines 95-98); a caller
  /// targeting one sets this to 1.
  final int maxAddressesPerRequest;
  final int maxConsecutiveFailures;
  final SsmBackoff backoff;
}

enum SsmValueStatus {
  ok,

  /// Not read in this cycle because an earlier request of the same cycle
  /// failed. Carries no bytes: an older reading is never repeated here.
  stale,

  /// An answer arrived but could not be used.
  malformed,
  noAnswer,
  negative,
}

/// One parameter's reading within a sample.
class SsmValue {
  SsmValue._(this.status, List<int> rawBytes, this.scaled)
    : rawBytes = List.unmodifiable(rawBytes);

  final SsmValueStatus status;

  /// The bytes read, in address order. Empty unless an answer covered this
  /// parameter.
  final List<int> rawBytes;

  /// The scaled value. Null whenever [status] is not [SsmValueStatus.ok].
  final double? scaled;
}

/// The outcome of one acquisition cycle.
class SsmSample {
  SsmSample._(this.timestampMicros, this.sequence, Map<String, SsmValue> values)
    : values = Map.unmodifiable(values);

  /// Clock reading when the cycle finished, successful or not.
  final int timestampMicros;

  /// Counts emitted samples of one run from zero. Skipped cycles emit
  /// nothing and do not consume a number.
  final int sequence;

  /// Parameter id to reading, in selection order.
  final Map<String, SsmValue> values;
}

enum SsmLoggerState { idle, starting, running, stopped }

enum SsmStopReason {
  requested,

  /// The link's connection generation changed; the ECU behind it may differ.
  retired,
  tooManyFailures,
  consumerFailed,
}

enum SsmStartFailure {
  alreadyActive,
  capabilityMissing,
  noSelection,

  /// A request of an earlier run was never answered or failed by the link.
  linkBusy,
  retired,
  stoppedDuringStart,
  initNoAnswer,
  initMalformed,
  initNegative,
  linkFailure,
  nothingAvailable,

  /// A selected parameter spans more addresses than one request may carry.
  parameterExceedsRequestCap,
}

sealed class SsmStartResult {
  const SsmStartResult();
}

class SsmStarted extends SsmStartResult {
  SsmStarted._(
    this.ecuId,
    List<SsmResolvedParameter> parameters,
    Map<String, SsmUnavailableReason> unavailable,
    this.requestsPerCycle,
  ) : parameters = List.unmodifiable(parameters),
      unavailable = Map.unmodifiable(unavailable);

  /// ECU id from the init answer, ten upper-case hex digits.
  final String ecuId;

  /// What is being logged, in selection order.
  final List<SsmResolvedParameter> parameters;

  /// Selected ids that this ECU is not known to support, and why.
  final Map<String, SsmUnavailableReason> unavailable;
  final int requestsPerCycle;
}

class SsmStartRejected extends SsmStartResult {
  SsmStartRejected._(
    this.reason, [
    Map<String, SsmUnavailableReason> unavailable = const {},
  ]) : unavailable = Map.unmodifiable(unavailable);

  final SsmStartFailure reason;
  final Map<String, SsmUnavailableReason> unavailable;
}

enum SsmErrorKind { timeout, noAnswer, malformed, negative, linkFailure }

/// Counters and timings of the current or last run.
class SsmLoggerStats {
  SsmLoggerStats._({
    required this.cyclesAttempted,
    required this.cyclesSucceeded,
    required this.skippedCycles,
    required this.decodeFailures,
    required Map<SsmErrorKind, int> errors,
    required this.samplesPerSecond,
    required this.latencyP50Micros,
    required this.latencyP95Micros,
  }) : errors = Map.unmodifiable(errors);

  final int cyclesAttempted;
  final int cyclesSucceeded;

  /// Cycles not run because the consumer had not finished the last sample.
  final int skippedCycles;

  /// Values whose bytes arrived but could not be scaled.
  final int decodeFailures;
  final Map<SsmErrorKind, int> errors;

  /// Successful samples per second over the sliding window ending now, or
  /// null when more samples fell in the window than the bounded history
  /// keeps, in which case the true rate is not known.
  final double? samplesPerSecond;

  /// Nearest-rank percentiles over the most recent answered requests, or
  /// null before the first answer.
  final int? latencyP50Micros;
  final int? latencyP95Micros;
}

/// Most request latencies kept for percentiles.
const int ssmLoggerLatencyHistory = 512;

/// Most sample timestamps kept for the rate window.
const int ssmLoggerRateHistory = 4096;

typedef SsmSampleSink = FutureOr<void> Function(SsmSample sample);

enum _ExchangeKind {
  answered,
  timeout,
  noAnswer,
  malformed,
  linkFailure,
  retired,
}

class _Exchange {
  const _Exchange(this.kind, [this.bytes = const []]);

  final _ExchangeKind kind;
  final List<int> bytes;
}

class _Batch {
  final List<SsmResolvedParameter> parameters = [];
  int addressCount = 0;
}

/// Polls one ECU for the selected definition entries.
///
/// Lifecycle: [start] (one ECU init, resolve, plan) then one cycle per
/// [SsmLoggerBudget.minCycleInterval] until [stop], a connection generation
/// change, too many consecutive failures, or a failing consumer. Every cycle
/// that runs emits exactly one [SsmSample], including failed ones, so a gap
/// in the data is always visible as a row of failure statuses.
///
/// A failed read is followed by another read only after the backoff delay.
/// That is periodic polling of a read-only service, not a retry of an
/// operation whose effect is unknown: nothing this class sends changes ECU
/// state. ECU init is never repeated on its own.
class SsmLogger {
  SsmLogger({
    required this.link,
    required this.target,
    required this.ownership,
    required this.definition,
    required List<SsmSelection> selections,
    required this.budget,
    required this.clock,
    required this.scheduler,
    required this.onSample,
    required this.statsWindow,
    this.onStopped,
  }) : _selections = List.unmodifiable(selections) {
    if (statsWindow <= Duration.zero) {
      throw ArgumentError.value(statsWindow, 'statsWindow');
    }
  }

  static const Set<DiagnosticCapability> _requiredCapabilities = {
    DiagnosticCapability.applicationPdu,
    DiagnosticCapability.physicalEcuAddressing,
  };

  final DiagnosticLink link;

  /// Request and response CAN identifiers. They come from the caller's ECU
  /// profile; this class holds no default pair.
  final PhysicalCanDiagnosticTarget target;
  final DiagnosticOwnership ownership;
  final SsmLoggerDefinition definition;
  final SsmLoggerBudget budget;
  final SsmMonotonicMicros clock;
  final SsmScheduler scheduler;

  /// Receives every sample. While a returned future is pending no further
  /// cycle runs, so at most one sample is ever waiting on the consumer.
  final SsmSampleSink onSample;

  /// Width of the sliding window behind [SsmLoggerStats.samplesPerSecond].
  final Duration statsWindow;
  final void Function(SsmStopReason reason)? onStopped;

  List<SsmSelection> _selections;
  SsmLoggerState _state = SsmLoggerState.idle;
  SsmStopReason? _stopReason;

  /// Identifies one run. Every continuation compares its captured value with
  /// this, so work belonging to a stopped run is dropped.
  int _epoch = 0;
  int _generation = 0;
  int _requestCounter = 0;
  int _outstandingSends = 0;
  SsmScheduledCall? _pendingCycle;
  DiagnosticCancellationTokenSource? _activeCancellation;
  Completer<void>? _drained;
  List<_Batch> _batches = const [];
  List<SsmResolvedParameter> _parameters = const [];
  bool _consumerBusy = false;
  int _consecutiveFailures = 0;
  int _sequence = 0;

  int _cyclesAttempted = 0;
  int _cyclesSucceeded = 0;
  int _skippedCycles = 0;
  int _decodeFailures = 0;
  final Map<SsmErrorKind, int> _errors = {};
  final List<int> _latencies = [];
  final List<int> _sampleTimes = [];
  bool _sampleTimesDropped = false;

  SsmLoggerState get state => _state;

  /// Why the last run ended, or null while none has ended.
  SsmStopReason? get stopReason => _stopReason;

  bool _isCurrent(int epoch) => epoch == _epoch;

  /// Performs ECU init once, resolves the selection and begins cycling.
  ///
  /// A failed init is reported and not repeated; the caller decides whether
  /// to call [start] again.
  Future<SsmStartResult> start() async {
    if (_state == SsmLoggerState.starting || _state == SsmLoggerState.running) {
      return SsmStartRejected._(SsmStartFailure.alreadyActive);
    }
    if (!link.capabilities.containsAll(_requiredCapabilities)) {
      return SsmStartRejected._(SsmStartFailure.capabilityMissing);
    }
    if (_selections.isEmpty) {
      return SsmStartRejected._(SsmStartFailure.noSelection);
    }
    if (_outstandingSends > 0) {
      return SsmStartRejected._(SsmStartFailure.linkBusy);
    }
    final epoch = ++_epoch;
    _state = SsmLoggerState.starting;
    _stopReason = null;
    _generation = link.connectionGeneration;
    _resetRunCounters();

    SsmStartRejected reject(
      SsmStartFailure reason, [
      Map<String, SsmUnavailableReason> unavailable = const {},
    ]) {
      _state = SsmLoggerState.idle;
      return SsmStartRejected._(reason, unavailable);
    }

    final exchange = await _exchange(epoch, ssmBuildEcuInitRequest());
    if (!_isCurrent(epoch)) {
      return SsmStartRejected._(SsmStartFailure.stoppedDuringStart);
    }
    switch (exchange.kind) {
      case _ExchangeKind.answered:
        break;
      case _ExchangeKind.timeout:
      case _ExchangeKind.noAnswer:
        return reject(SsmStartFailure.initNoAnswer);
      case _ExchangeKind.malformed:
        return reject(SsmStartFailure.initMalformed);
      case _ExchangeKind.linkFailure:
        return reject(SsmStartFailure.linkFailure);
      case _ExchangeKind.retired:
        return reject(SsmStartFailure.retired);
    }
    final decoded = ssmDecodeEcuInitResponse(exchange.bytes);
    final SsmEcuInit init;
    switch (decoded) {
      case SsmEcuInitOk():
        init = decoded.init;
      case SsmEcuInitNegative():
        return reject(SsmStartFailure.initNegative);
      case SsmEcuInitMalformed():
        return reject(SsmStartFailure.initMalformed);
    }
    final resolution = definition.resolve(init, _selections);
    if (resolution.available.isEmpty) {
      return reject(SsmStartFailure.nothingAvailable, resolution.unavailable);
    }
    final batches = _pack(resolution.available, budget.maxAddressesPerRequest);
    if (batches == null) {
      return reject(
        SsmStartFailure.parameterExceedsRequestCap,
        resolution.unavailable,
      );
    }
    _batches = batches;
    _parameters = resolution.available;
    _state = SsmLoggerState.running;
    _scheduleCycle(epoch, Duration.zero);
    return SsmStarted._(
      init.ecuId,
      resolution.available,
      resolution.unavailable,
      batches.length,
    );
  }

  /// Ends the run. Safe to call repeatedly and from within callbacks. A
  /// response that arrives afterwards is dropped and produces no sample.
  void stop() => _stop(SsmStopReason.requested);

  /// Replaces the selection by stopping and starting again, with a fresh ECU
  /// init. The running cycle plan is never edited in place.
  ///
  /// A request still in flight is cancelled by [stop]; this waits for the
  /// link to release it, for at most one request timeout, so the new run
  /// never overlaps the old one's request. If the link does not release it in
  /// time the result is [SsmStartFailure.linkBusy].
  Future<SsmStartResult> reconfigure(List<SsmSelection> selections) async {
    stop();
    _selections = List.unmodifiable(selections);
    if (_outstandingSends > 0) {
      final drained = _drained ??= Completer<void>();
      final giveUp = scheduler.schedule(budget.requestTimeout, () {
        if (identical(_drained, drained)) _drained = null;
        if (!drained.isCompleted) drained.complete();
      });
      await drained.future;
      giveUp.cancel();
    }
    return start();
  }

  SsmLoggerStats get stats {
    final now = clock();
    final windowStart = now - statsWindow.inMicroseconds;
    var inWindow = 0;
    for (final time in _sampleTimes) {
      if (time > windowStart) inWindow++;
    }
    final saturated =
        _sampleTimesDropped &&
        _sampleTimes.isNotEmpty &&
        _sampleTimes.first > windowStart;
    final sorted = List<int>.of(_latencies)..sort();
    return SsmLoggerStats._(
      cyclesAttempted: _cyclesAttempted,
      cyclesSucceeded: _cyclesSucceeded,
      skippedCycles: _skippedCycles,
      decodeFailures: _decodeFailures,
      errors: _errors,
      samplesPerSecond: saturated
          ? null
          : inWindow * 1000000 / statsWindow.inMicroseconds,
      latencyP50Micros: _percentile(sorted, 50),
      latencyP95Micros: _percentile(sorted, 95),
    );
  }

  /// Nearest-rank percentile: the value at rank ceil(p/100 * n), 1-based.
  static int? _percentile(List<int> sorted, int percent) {
    if (sorted.isEmpty) return null;
    final rank = (percent * sorted.length + 99) ~/ 100;
    return sorted[rank - 1];
  }

  void _resetRunCounters() {
    _consecutiveFailures = 0;
    _sequence = 0;
    _cyclesAttempted = 0;
    _cyclesSucceeded = 0;
    _skippedCycles = 0;
    _decodeFailures = 0;
    _errors.clear();
    _latencies.clear();
    _sampleTimes.clear();
    _sampleTimesDropped = false;
    _consumerBusy = false;
  }

  void _stop(SsmStopReason reason) {
    if (_state != SsmLoggerState.starting && _state != SsmLoggerState.running) {
      return;
    }
    _state = SsmLoggerState.stopped;
    _stopReason = reason;
    _epoch++;
    _pendingCycle?.cancel();
    _pendingCycle = null;
    _activeCancellation?.cancel();
    _activeCancellation = null;
    onStopped?.call(reason);
  }

  /// First-fit decreasing by address count, stable within equal sizes. A
  /// parameter's addresses always stay together and in order. Returns null
  /// when one parameter alone exceeds [cap].
  static List<_Batch>? _pack(List<SsmResolvedParameter> parameters, int cap) {
    final ordered = List<SsmResolvedParameter>.of(parameters);
    // List.sort is not guaranteed stable, so order ties by original position.
    final position = {
      for (var i = 0; i < parameters.length; i++) parameters[i]: i,
    };
    ordered.sort((a, b) {
      final bySize = b.addresses.length.compareTo(a.addresses.length);
      return bySize != 0 ? bySize : position[a]!.compareTo(position[b]!);
    });
    final batches = <_Batch>[];
    for (final parameter in ordered) {
      final size = parameter.addresses.length;
      if (size > cap) return null;
      _Batch? home;
      for (final batch in batches) {
        if (batch.addressCount + size <= cap) {
          home = batch;
          break;
        }
      }
      if (home == null) {
        home = _Batch();
        batches.add(home);
      }
      home.parameters.add(parameter);
      home.addressCount += size;
    }
    return batches;
  }

  void _scheduleCycle(int epoch, Duration delay) {
    _pendingCycle = scheduler.schedule(delay, () {
      if (!_isCurrent(epoch)) return;
      _pendingCycle = null;
      _onCycleDue(epoch);
    });
  }

  void _onCycleDue(int epoch) {
    if (link.connectionGeneration != _generation) {
      _stop(SsmStopReason.retired);
      return;
    }
    if (_consumerBusy) {
      // Backpressure: nothing is queued. The cycle is dropped before any
      // request is sent and the consumer is checked again one interval later.
      _skippedCycles++;
      _scheduleCycle(epoch, budget.minCycleInterval);
      return;
    }
    unawaited(_runCycle(epoch));
  }

  void _countError(SsmErrorKind kind) {
    _errors[kind] = (_errors[kind] ?? 0) + 1;
  }

  Future<void> _runCycle(int epoch) async {
    final cycleStart = clock();
    _cyclesAttempted++;
    final values = <String, SsmValue>{};
    SsmValueStatus? failure;

    void fill(_Batch batch, SsmValueStatus status) {
      for (final parameter in batch.parameters) {
        values[parameter.id] = SsmValue._(status, const [], null);
      }
    }

    for (final batch in _batches) {
      if (failure != null) {
        fill(batch, SsmValueStatus.stale);
        continue;
      }
      if (_outstandingSends > 0) {
        // A request that timed out is still held by the link. Its outcome is
        // unknown, so no second request is stacked on top of it.
        _countError(SsmErrorKind.noAnswer);
        failure = SsmValueStatus.noAnswer;
        fill(batch, failure);
        continue;
      }
      final addresses = [
        for (final parameter in batch.parameters) ...parameter.addresses,
      ];
      final exchange = await _exchange(
        epoch,
        ssmBuildReadAddressRequest(addresses),
      );
      if (!_isCurrent(epoch)) return;
      switch (exchange.kind) {
        case _ExchangeKind.retired:
          _stop(SsmStopReason.retired);
          return;
        case _ExchangeKind.timeout:
          _countError(SsmErrorKind.timeout);
          failure = SsmValueStatus.noAnswer;
        case _ExchangeKind.noAnswer:
          _countError(SsmErrorKind.noAnswer);
          failure = SsmValueStatus.noAnswer;
        case _ExchangeKind.linkFailure:
          _countError(SsmErrorKind.linkFailure);
          failure = SsmValueStatus.noAnswer;
        case _ExchangeKind.malformed:
          _countError(SsmErrorKind.malformed);
          failure = SsmValueStatus.malformed;
        case _ExchangeKind.answered:
          final decoded = ssmDecodeReadAddressResponse(
            exchange.bytes,
            addresses.length,
          );
          switch (decoded) {
            case SsmReadNegative():
              _countError(SsmErrorKind.negative);
              failure = SsmValueStatus.negative;
            case SsmReadMalformed():
              _countError(SsmErrorKind.malformed);
              failure = SsmValueStatus.malformed;
            case SsmReadOk():
              var offset = 0;
              for (final parameter in batch.parameters) {
                final raw = decoded.data.sublist(
                  offset,
                  offset + parameter.addresses.length,
                );
                offset += raw.length;
                final scaled = parameter.decode(raw);
                if (scaled is double) {
                  values[parameter.id] = SsmValue._(
                    SsmValueStatus.ok,
                    raw,
                    scaled,
                  );
                } else {
                  _decodeFailures++;
                  values[parameter.id] = SsmValue._(
                    SsmValueStatus.malformed,
                    raw,
                    null,
                  );
                }
              }
          }
      }
      if (failure != null) fill(batch, failure);
    }

    final now = clock();
    final ordered = {
      for (final parameter in _parameters) parameter.id: values[parameter.id]!,
    };
    final sample = SsmSample._(now, _sequence++, ordered);

    final Duration nextDelay;
    if (failure == null) {
      _cyclesSucceeded++;
      _consecutiveFailures = 0;
      if (_sampleTimes.length >= ssmLoggerRateHistory) {
        _sampleTimes.removeAt(0);
        _sampleTimesDropped = true;
      }
      _sampleTimes.add(now);
      nextDelay = _remainingInterval(cycleStart, now);
    } else {
      _consecutiveFailures++;
      final backoff = budget.backoff.delayAfter(_consecutiveFailures);
      final remaining = _remainingInterval(cycleStart, now);
      nextDelay = backoff > remaining ? backoff : remaining;
    }

    _deliver(epoch, sample);
    if (!_isCurrent(epoch)) return;
    if (_consecutiveFailures >= budget.maxConsecutiveFailures) {
      _stop(SsmStopReason.tooManyFailures);
      return;
    }
    _scheduleCycle(epoch, nextDelay);
  }

  Duration _remainingInterval(int cycleStart, int now) {
    final remaining =
        budget.minCycleInterval.inMicroseconds - (now - cycleStart);
    return Duration(microseconds: remaining > 0 ? remaining : 0);
  }

  void _deliver(int epoch, SsmSample sample) {
    _consumerBusy = true;
    try {
      final result = onSample(sample);
      if (result is Future<void>) {
        result.then(
          (_) {
            if (_isCurrent(epoch)) _consumerBusy = false;
          },
          onError: (Object _) {
            if (_isCurrent(epoch)) _stop(SsmStopReason.consumerFailed);
          },
        );
      } else {
        _consumerBusy = false;
      }
    } on Object {
      _stop(SsmStopReason.consumerFailed);
    }
  }

  /// Sends one request and classifies what came back.
  ///
  /// The scheduler-driven watchdog bounds the wait even if the link never
  /// completes. A request abandoned that way stays counted in
  /// [_outstandingSends] until the link lets go of it.
  Future<_Exchange> _exchange(int epoch, ApplicationPdu pdu) {
    final completer = Completer<_Exchange>();
    final cancellation = DiagnosticCancellationTokenSource();
    _activeCancellation = cancellation;
    final id = DiagnosticRequestId(
      'ssm-${identityHashCode(this)}-${_requestCounter++}',
    );
    final sentAt = clock();
    final watchdog = scheduler.schedule(budget.requestTimeout, () {
      if (completer.isCompleted) return;
      cancellation.cancel();
      completer.complete(const _Exchange(_ExchangeKind.timeout));
    });
    final request = DiagnosticRequest(
      id: id,
      pdu: pdu,
      target: target,
      requiredCapabilities: _requiredCapabilities,
      connectionGeneration: _generation,
      responseTimeout: budget.requestTimeout,
      cancellation: cancellation.token,
      ownership: ownership,
    );
    _outstandingSends++;
    Future<DiagnosticResponse>.sync(() => link.send(request)).then(
      (response) {
        _sendReturned();
        if (completer.isCompleted) return;
        watchdog.cancel();
        final exchange = _classify(response, id);
        if (exchange.kind == _ExchangeKind.answered && _isCurrent(epoch)) {
          if (_latencies.length >= ssmLoggerLatencyHistory) {
            _latencies.removeAt(0);
          }
          _latencies.add(clock() - sentAt);
        }
        completer.complete(exchange);
      },
      onError: (Object error) {
        _sendReturned();
        if (completer.isCompleted) return;
        watchdog.cancel();
        completer.complete(_classifyError(error));
      },
    );
    return completer.future;
  }

  void _sendReturned() {
    _outstandingSends--;
    if (_outstandingSends == 0) {
      final drained = _drained;
      _drained = null;
      drained?.complete();
    }
  }

  _Exchange _classifyError(Object error) {
    if (error is DiagnosticLinkException) {
      switch (error.kind) {
        case DiagnosticFailureKind.retiredGeneration:
          return const _Exchange(_ExchangeKind.retired);
        case DiagnosticFailureKind.responseTimeout:
        case DiagnosticFailureKind.deadlineExpired:
          return const _Exchange(_ExchangeKind.timeout);
        case DiagnosticFailureKind.capabilityUnavailable:
        case DiagnosticFailureKind.unsupportedTarget:
        case DiagnosticFailureKind.cancelled:
        case DiagnosticFailureKind.retiredOperation:
        case DiagnosticFailureKind.transportFailure:
          return const _Exchange(_ExchangeKind.linkFailure);
      }
    }
    return const _Exchange(_ExchangeKind.linkFailure);
  }

  /// Accepts a response only when it is provably the addressed ECU's answer
  /// to this request: same request id, same generation, source attribution
  /// present, and exactly one message from the expected responder.
  _Exchange _classify(DiagnosticResponse response, DiagnosticRequestId id) {
    if (response.acceptedGeneration != _generation ||
        response.provenance.connectionGeneration != _generation) {
      return const _Exchange(_ExchangeKind.retired);
    }
    if (response.requestId != id) {
      return const _Exchange(_ExchangeKind.noAnswer);
    }
    switch (response.status) {
      case DiagnosticResponseStatus.noData:
        return const _Exchange(_ExchangeKind.noAnswer);
      case DiagnosticResponseStatus.error:
        return const _Exchange(_ExchangeKind.linkFailure);
      case DiagnosticResponseStatus.success:
        break;
    }
    if (!response.provenance.sourceAttributionAvailable) {
      return const _Exchange(_ExchangeKind.noAnswer);
    }
    final expected = target.expectedResponderIdentifier.value;
    final fromEcu = [
      for (final message in response.messages)
        if (message.sourceAddress?.value == expected) message,
    ];
    if (fromEcu.isEmpty) return const _Exchange(_ExchangeKind.noAnswer);
    if (fromEcu.length > 1) return const _Exchange(_ExchangeKind.malformed);
    return _Exchange(_ExchangeKind.answered, fromEcu.single.pdu.bytes);
  }
}
