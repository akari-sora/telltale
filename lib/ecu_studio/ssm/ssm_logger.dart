/// Bounded, read-only SSM telemetry acquisition over a [DiagnosticLink].
///
/// The logger sends exactly two kinds of request: ECU init (once per start,
/// and on a [SsmLateAnswerBarrier] link as the barrier after an unanswered
/// read) and address reads built from entries a [SsmLoggerDefinition]
/// resolved for the ECU that answered. It has no entry point that takes an
/// address.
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
import '../identity/ecu_identity_reader.dart' show DiagnosticRetryLater;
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

/// Implemented by a link that may hand an `A8` read an `E8` sent for an
/// earlier read. `E8` echoes no address, so a late one passes as the answer
/// to any later read of the same length. On such a link, after a read that
/// went unanswered, [SsmLogger] sends `AA` and requires `EA` before its next
/// `A8`, and checks that the `EA` still describes the run's ECU.
///
/// The `EA` is not what keeps the old `E8` out: that would need the ECU to
/// answer in request order, which is not measured. The OpenPort link holds
/// every `A8` back until an unanswered one's reply can no longer come
/// (OpenPortAdapter.replyLifetime), and the logger waits that out as a hold
/// back, not as a failure.
abstract interface class SsmLateAnswerBarrier {}

class _TimerCall implements SsmScheduledCall {
  _TimerCall(this._timer);

  final Timer _timer;

  @override
  void cancel() => _timer.cancel();
}

/// The finest delay the platform timer honours. The Dart VM timer takes
/// whole milliseconds and drops the remainder, so a positive delay below this
/// would fire at once and a loop built on it would spin.
const Duration ssmLoggerTimerGranularity = Duration(milliseconds: 1);

/// [SsmScheduler] backed by `dart:async` timers, for production wiring.
class SsmTimerScheduler implements SsmScheduler {
  const SsmTimerScheduler();

  /// [delay] rounded up to whole milliseconds, so a callback never runs
  /// earlier than asked. Zero and negative delays stay "as soon as possible".
  static Duration effectiveDelay(Duration delay) {
    if (delay <= Duration.zero) return Duration.zero;
    final micros = delay.inMicroseconds;
    return Duration(milliseconds: 1 + (micros - 1) ~/ 1000);
  }

  @override
  SsmScheduledCall schedule(Duration delay, void Function() callback) =>
      _TimerCall(Timer(effectiveDelay(delay), callback));
}

/// Retry spacing after failed cycles: `initial * multiplier^(n-1)` for the
/// n-th consecutive failure, never above [max].
class SsmBackoff {
  SsmBackoff({
    required this.initial,
    required this.max,
    required this.multiplier,
  }) {
    if (initial < ssmLoggerTimerGranularity) {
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
    // Below the timer granularity an interval would be truncated to zero and
    // the cycle (or the timeout) would fire immediately, for ever.
    if (minCycleInterval < ssmLoggerTimerGranularity) {
      throw ArgumentError.value(minCycleInterval, 'minCycleInterval');
    }
    if (requestTimeout < ssmLoggerTimerGranularity) {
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
///
/// Final with a private constructor: only the logger creates one, so a
/// scaled number can never be paired with a failure status by other code.
final class SsmValue {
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
///
/// Final with a private constructor: a sample exists only because the logger
/// run that requested it produced it.
final class SsmSample {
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

  /// The `EA` that answered the barrier `AA` after an unanswered read named
  /// another ECU id, or capability bits under which the selection resolves
  /// differently. The run's addresses are withdrawn before any further read.
  ecuChanged,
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
    this.authorizedAddresses,
  ) : parameters = List.unmodifiable(parameters),
      unavailable = Map.unmodifiable(unavailable);

  /// ECU id from the init answer, ten upper-case hex digits.
  final String ecuId;

  /// What is being logged, in selection order.
  final List<SsmResolvedParameter> parameters;

  /// Selected ids that this ECU is not known to support, and why.
  final Map<String, SsmUnavailableReason> unavailable;
  final int requestsPerCycle;

  /// Every address this run reads, and nothing else. Unmodifiable. See
  /// [SsmLogger.onAuthorizedAddresses] for how it reaches the link's gate.
  final Set<int> authorizedAddresses;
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

  /// The link held the request back and sent nothing
  /// ([DiagnosticRetryLater]): again after the one wait, or for longer than
  /// the request may take. Not an ECU failure.
  refused,
}

class _Exchange {
  const _Exchange(this.kind, [this.bytes = const []])
    : retryAfter = Duration.zero;

  const _Exchange.refused(this.retryAfter)
    : kind = _ExchangeKind.refused,
      bytes = const [];

  final _ExchangeKind kind;
  final List<int> bytes;

  /// For [_ExchangeKind.refused]: how long the link asked to wait.
  final Duration retryAfter;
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
/// state. ECU init is never repeated on its own; the `AA` sent on a
/// [SsmLateAnswerBarrier] link after an unanswered read is a barrier. Its
/// answer changes nothing in the run, unless it names another ECU id or
/// resolves the selection differently: then the run stops
/// ([SsmStopReason.ecuChanged]).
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
    this.onAuthorizedAddresses,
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

  /// Tells the session layer which addresses the link may let through.
  ///
  /// Contract: the link's SSM address-read gate denies by default. After ECU
  /// init has identified the ECU and the selection has been resolved against
  /// the parsed definition, and before the first read request is sent, this
  /// is called once with the exact unmodifiable set of 24-bit addresses the
  /// run will read ([SsmResolution.authorizedAddresses]); the session layer
  /// installs that set into the gate. When the run ends for any reason it is
  /// called again with the empty set, which the session layer installs to
  /// return the gate to deny-all. The logger never names an address outside
  /// the set it announced, so a gate holding the set changes nothing for an
  /// honest run and refuses everything else.
  ///
  /// Without this callback nothing is installed and a gated link refuses
  /// every read: the run then fails closed with link failures.
  final void Function(Set<int> addresses)? onAuthorizedAddresses;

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

  /// What the run's ECU init resolved the selection to. A later `EA` must
  /// resolve it the same way.
  SsmResolution? _resolution;
  bool _consumerBusy = false;
  bool _addressesAnnounced = false;

  /// An `A8` of this run went unanswered on a [SsmLateAnswerBarrier] link
  /// and no `AA`/`EA` has followed it yet.
  bool _barrierOwed = false;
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
    // The init below precedes every read of this run, so it is the barrier
    // for anything an earlier run left unanswered.
    _barrierOwed = false;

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
    // The answer is stamped with the generation it was requested under, so
    // only the live value shows that the connection was replaced meanwhile.
    if (link.connectionGeneration != _generation) {
      return reject(SsmStartFailure.retired);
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
      case _ExchangeKind.refused:
        // Held back by the link and never sent: try again shortly.
        return reject(SsmStartFailure.linkBusy);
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
    final transport = link;
    final linkCap = transport is SsmReadCapacity
        ? (transport as SsmReadCapacity).maxSsmAddressesPerRequest
        : budget.maxAddressesPerRequest;
    final cap = linkCap < budget.maxAddressesPerRequest
        ? linkCap
        : budget.maxAddressesPerRequest;
    final batches = _pack(resolution.available, cap);
    if (batches == null) {
      return reject(
        SsmStartFailure.parameterExceedsRequestCap,
        resolution.unavailable,
      );
    }
    _batches = batches;
    _parameters = resolution.available;
    _resolution = resolution;
    _state = SsmLoggerState.running;
    _addressesAnnounced = true;
    try {
      onAuthorizedAddresses?.call(resolution.authorizedAddresses);
    } on Object {
      _stop(SsmStopReason.consumerFailed);
      return SsmStartRejected._(SsmStartFailure.linkFailure);
    }
    if (_isCurrent(epoch) && link.connectionGeneration != _generation) {
      _stop(SsmStopReason.retired);
      return SsmStartRejected._(SsmStartFailure.retired);
    }
    if (!_isCurrent(epoch)) {
      return SsmStartRejected._(SsmStartFailure.stoppedDuringStart);
    }
    _scheduleCycle(epoch, Duration.zero);
    return SsmStarted._(
      init.ecuId,
      resolution.available,
      resolution.unavailable,
      batches.length,
      resolution.authorizedAddresses,
    );
  }

  /// Ends the run. Safe to call repeatedly and from within callbacks. A
  /// response that arrives afterwards is dropped and produces no sample.
  void stop() {
    // A reconfiguration may be waiting for an old send while already stopped.
    _reconfiguration++;
    _stop(SsmStopReason.requested);
  }

  int _reconfiguration = 0;

  /// Replaces the selection by stopping and starting again, with a fresh ECU
  /// init. The running cycle plan is never edited in place.
  ///
  /// A request still in flight is cancelled by [stop]; this waits for the
  /// link to release it, for at most one request timeout, so the new run
  /// never overlaps the old one's request. If the link does not release it in
  /// time the result is [SsmStartFailure.linkBusy].
  Future<SsmStartResult> reconfigure(List<SsmSelection> selections) async {
    stop();
    final operation = _reconfiguration;
    final generation = link.connectionGeneration;
    _selections = List.unmodifiable(selections);
    if (_outstandingSends > 0) {
      final drained = _drained ??= Completer<void>();
      final giveUp = scheduler.schedule(budget.requestTimeout, () {
        if (identical(_drained, drained)) _drained = null;
        if (!drained.isCompleted) drained.complete();
      });
      await drained.future;
      giveUp.cancel();
      if (operation != _reconfiguration) {
        return SsmStartRejected._(SsmStartFailure.stoppedDuringStart);
      }
      if (generation != link.connectionGeneration) {
        return SsmStartRejected._(SsmStartFailure.retired);
      }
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
    // _consumerBusy is deliberately left alone: a consumer call from the
    // previous run may still be pending, and the new run must wait for it.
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
    // A request this run made may still be queued in the link, the init
    // `AA` before any address was announced included (r13 item 7).
    final requested = _activeCancellation != null;
    _activeCancellation?.cancel();
    _activeCancellation = null;
    try {
      if (_addressesAnnounced || requested) {
        _addressesAnnounced = false;
        onAuthorizedAddresses?.call(const <int>{});
      }
    } finally {
      onStopped?.call(reason);
    }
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
    // Set when the link held a request back and sent nothing. The cycle
    // reads nothing more, and that is no ECU failure.
    Duration? heldBack;

    void fill(_Batch batch, SsmValueStatus status) {
      for (final parameter in batch.parameters) {
        values[parameter.id] = SsmValue._(status, const [], null);
      }
    }

    for (final batch in _batches) {
      if (failure != null || heldBack != null) {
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
      if (_barrierOwed) {
        // An earlier read went unanswered and its E8 may still come. No A8
        // goes out until the ECU has answered AA with EA.
        final barrier = await _exchange(epoch, ssmBuildEcuInitRequest());
        if (!_isCurrent(epoch)) return;
        if (link.connectionGeneration != _generation ||
            barrier.kind == _ExchangeKind.retired) {
          _stop(SsmStopReason.retired);
          return;
        }
        if (barrier.kind == _ExchangeKind.refused) {
          heldBack = barrier.retryAfter;
          fill(batch, SsmValueStatus.stale);
          continue;
        }
        final recovered = barrier.kind == _ExchangeKind.answered
            ? ssmDecodeEcuInitResponse(barrier.bytes)
            : null;
        if (recovered is SsmEcuInitOk) {
          // The EA must still describe the ECU the run's addresses were
          // resolved for; otherwise nothing more is read from it.
          if (!_describesRun(recovered.init)) {
            _stop(SsmStopReason.ecuChanged);
            return;
          }
          _barrierOwed = false;
        } else {
          _countError(switch (barrier.kind) {
            _ExchangeKind.timeout => SsmErrorKind.timeout,
            _ExchangeKind.noAnswer => SsmErrorKind.noAnswer,
            _ExchangeKind.linkFailure => SsmErrorKind.linkFailure,
            _ => SsmErrorKind.malformed,
          });
          failure = SsmValueStatus.noAnswer;
          fill(batch, failure);
          continue;
        }
      }
      final exchange = await _exchange(
        epoch,
        ssmBuildReadRequest(batch.parameters),
      );
      // Whatever came back belongs to this run only if the run is still the
      // current one and the connection it was sent on is still the live one.
      // The response's own stamps cannot show the second: they name the
      // generation the request was made under.
      if (!_isCurrent(epoch)) return;
      if (link.connectionGeneration != _generation) {
        _stop(SsmStopReason.retired);
        return;
      }
      // A request the link held back never left, so no answer to it is late.
      if (exchange.kind != _ExchangeKind.answered &&
          exchange.kind != _ExchangeKind.refused &&
          link is SsmLateAnswerBarrier) {
        _barrierOwed = true;
      }
      switch (exchange.kind) {
        case _ExchangeKind.retired:
          _stop(SsmStopReason.retired);
          return;
        case _ExchangeKind.refused:
          heldBack = exchange.retryAfter;
          fill(batch, SsmValueStatus.stale);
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
            batch.addressCount,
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

    // Every request was answered but not one value could be scaled: the run
    // is producing nothing usable, so it is paced and stopped like any other
    // failing run instead of polling at full rate.
    final nothingUsable =
        failure == null &&
        heldBack == null &&
        ordered.values.every((value) => value.status != SsmValueStatus.ok);
    if (nothingUsable) _countError(SsmErrorKind.malformed);

    final Duration nextDelay;
    if (failure == null && heldBack != null) {
      // Neither a success nor an ECU failure: no backoff, and the next cycle
      // comes no sooner than the link asked.
      final remaining = _remainingInterval(cycleStart, now);
      nextDelay = heldBack > remaining ? heldBack : remaining;
    } else if (failure == null && !nothingUsable) {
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

    if (!_isCurrent(epoch)) return;
    if (link.connectionGeneration != _generation) {
      _stop(SsmStopReason.retired);
      return;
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
        // The flag follows the consumer, not the run: it clears only when
        // this call returns, so a restart cannot start a second delivery
        // while this one is pending. Errors belong to the run that delivered it.
        result.then(
          (_) {
            _consumerBusy = false;
          },
          onError: (Object _) {
            _consumerBusy = false;
            if (_isCurrent(epoch)) _stop(SsmStopReason.consumerFailed);
          },
        );
      } else {
        _consumerBusy = false;
      }
    } on Object {
      _consumerBusy = false;
      if (_isCurrent(epoch)) _stop(SsmStopReason.consumerFailed);
    }
  }

  /// Whether [init] still describes the ECU the run was resolved for: the
  /// same id, and the selection resolving to the same entries and addresses
  /// under its capability bits.
  bool _describesRun(SsmEcuInit init) {
    final run = _resolution;
    if (run == null || init.ecuId != run.ecuId) return false;
    final again = definition.resolve(init, _selections).available;
    if (again.length != run.available.length) return false;
    for (var i = 0; i < again.length; i++) {
      final before = run.available[i];
      final now = again[i];
      if (now.id != before.id ||
          now.addresses.length != before.addresses.length) {
        return false;
      }
      for (var j = 0; j < now.addresses.length; j++) {
        if (now.addresses[j] != before.addresses[j]) return false;
      }
    }
    return true;
  }

  /// Sends one request and classifies what came back.
  ///
  /// The scheduler-driven watchdog bounds the wait even if the link never
  /// completes. A request abandoned that way stays counted in
  /// [_outstandingSends] until the link lets go of it.
  ///
  /// A link that holds the request back without sending it
  /// ([DiagnosticRetryLater]) is waited out once, if that leaves time within
  /// [SsmLoggerBudget.requestTimeout], and the request is then handed to the
  /// link again as a new request, which the link admits afresh. Held back
  /// again, or for longer, it is [_ExchangeKind.refused].
  Future<_Exchange> _exchange(int epoch, ApplicationPdu pdu) {
    final completer = Completer<_Exchange>();
    final cancellation = DiagnosticCancellationTokenSource();
    _activeCancellation = cancellation;
    final startedAt = clock();
    // Set while waiting out a hold-back, when nothing is in flight.
    Duration? heldBack;
    final watchdog = scheduler.schedule(budget.requestTimeout, () {
      if (completer.isCompleted) return;
      cancellation.cancel();
      final waiting = heldBack;
      completer.complete(
        waiting != null
            ? _Exchange.refused(waiting)
            : const _Exchange(_ExchangeKind.timeout),
      );
    });
    bool current() =>
        _isCurrent(epoch) && link.connectionGeneration == _generation;
    int left() => budget.requestTimeout.inMicroseconds - (clock() - startedAt);

    void attempt({required bool retried}) {
      final id = DiagnosticRequestId(
        'ssm-${identityHashCode(this)}-${_requestCounter++}',
      );
      final sentAt = clock();
      final request = DiagnosticRequest(
        id: id,
        pdu: pdu,
        target: target,
        requiredCapabilities: _requiredCapabilities,
        connectionGeneration: _generation,
        responseTimeout: retried
            ? Duration(microseconds: left())
            : budget.requestTimeout,
        cancellation: cancellation.token,
        ownership: ownership,
      );
      _outstandingSends++;
      Future<DiagnosticResponse>.sync(() => link.send(request)).then(
        (response) {
          _sendReturned();
          if (completer.isCompleted) return;
          watchdog.cancel();
          if (!current()) {
            completer.complete(const _Exchange(_ExchangeKind.retired));
            return;
          }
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
          if (!current()) {
            watchdog.cancel();
            completer.complete(const _Exchange(_ExchangeKind.retired));
            return;
          }
          // Nothing was sent: not an ECU failure, so it is handled before
          // the failure mapping.
          if (error is DiagnosticRetryLater) {
            final retryAfter = error.retryAfter;
            if (retried || retryAfter.inMicroseconds >= left()) {
              watchdog.cancel();
              completer.complete(_Exchange.refused(retryAfter));
              return;
            }
            heldBack = retryAfter;
            void resume() {
              if (completer.isCompleted) return;
              heldBack = null;
              if (!current()) {
                watchdog.cancel();
                completer.complete(const _Exchange(_ExchangeKind.retired));
              } else if (left() <= 0) {
                watchdog.cancel();
                completer.complete(_Exchange.refused(retryAfter));
              } else {
                attempt(retried: true);
              }
            }

            error.untilRetry().then(
              (_) => resume(),
              onError: (Object _) => resume(),
            );
            return;
          }
          watchdog.cancel();
          completer.complete(_classifyError(error));
        },
      );
    }

    attempt(retried: false);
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
    if (response.requestId != id || response.provenance.target != target) {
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
