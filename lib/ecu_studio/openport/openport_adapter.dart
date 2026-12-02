library;

import 'dart:async';
import 'dart:typed_data';

import '../core/adapter_byte_pipe.dart';
import 'openport_wire.dart';

// Session with one Tactrix OpenPort 2.0 over an AdapterBytePipe.
//
// Behaviour follows bisak/openport-j2534@343fc1b5 `docs/PROTOCOL.md`; the
// reply-matching rule (a waiting command claims only the reply that echoes
// its number, everything else is dropped) and the ISO 15765 reassembly rules
// are adapted from that repository's `src/op_device.c` (`stash_reply`,
// `absorb_frame`, `sync_device`; GPL-3.0-or-later).
//
// Deliberate differences from that source:
//  * no command is ever sent twice. Upstream repeats `atz` up to three times
//    at open; here an unanswered handshake is reported and the owner decides;
//  * a reassembled message that would exceed the cap is dropped whole
//    (upstream truncates it), and a chunk without an announcement is dropped
//    (upstream starts a message from it);
//  * reassembly is kept per source id, so two ECUs answering one functional
//    request cannot be merged;
//  * frames are accepted only inside an exchange, after that exchange's own
//    `aro`, and only for ids the exchange asked for.
//
// Everything that reacts to received bytes runs synchronously inside the
// inbound handler. The cable can deliver `aro`, the transmit indication and
// the ECU's answer in one USB packet, before any awaiting code resumes, so
// the waiting state is registered before the write and advanced in place.

/// A cancellable timer handed out by [OpenPortScheduler].
abstract interface class OpenPortTimer {
  void cancel();
}

/// Time source of the session. Injected so that every timeout in a test is
/// driven by the test, never by a real clock.
abstract interface class OpenPortScheduler {
  /// Monotonic microseconds. Only differences are used.
  int nowMicros();

  /// Calls [callback] once after [delay] unless cancelled first.
  OpenPortTimer schedule(Duration delay, void Function() callback);
}

final class _SystemTimer implements OpenPortTimer {
  final Timer _timer;

  _SystemTimer(this._timer);

  @override
  void cancel() => _timer.cancel();
}

/// [OpenPortScheduler] backed by [Stopwatch] and [Timer].
final class SystemOpenPortScheduler implements OpenPortScheduler {
  final Stopwatch _stopwatch = Stopwatch()..start();

  @override
  int nowMicros() => _stopwatch.elapsedMicroseconds;

  @override
  OpenPortTimer schedule(Duration delay, void Function() callback) =>
      _SystemTimer(Timer(delay, callback));
}

/// Bounds and timeouts of a session.
final class OpenPortLimits {
  /// Handed to the pipe for each write.
  final Duration writeTimeout;

  /// How long a command other than a transmit may stay unanswered.
  final Duration commandTimeout;

  /// How long the cable may try to get a message onto the bus (`att`'s
  /// budget field).
  final Duration transmitBudget;

  /// How long a transmit may stay unanswered. Must exceed [transmitBudget]:
  /// with nothing acknowledging on the bus the cable answers `are 9` only
  /// after the budget, about 1.0 to 1.3 s for a 1 s budget.
  final Duration transmitAckTimeout;

  /// The response window an ECU's "response pending" restarts.
  final Duration pendingResponseWindow;

  /// How many times one exchange may restart its window.
  final int maxWindowExtensions;

  /// Upper bound of one exchange after its transmit was accepted.
  final Duration maxExchangeDuration;

  /// Largest reassembled message (ISO 15765-2 classic limit).
  final int maxMessageBytes;

  /// Most messages one exchange keeps; later ones are dropped and counted.
  final int maxMessagesPerExchange;

  /// Most flow-control filters on the channel. The cable itself refuses an
  /// eleventh with `are 12`.
  final int maxFilters;

  /// See [OpenPortWireParser.maxLineLength].
  final int maxLineLength;

  const OpenPortLimits({
    this.writeTimeout = const Duration(seconds: 1),
    this.commandTimeout = const Duration(seconds: 1),
    this.transmitBudget = const Duration(seconds: 1),
    this.transmitAckTimeout = const Duration(seconds: 2),
    this.pendingResponseWindow = const Duration(seconds: 5),
    this.maxWindowExtensions = 8,
    this.maxExchangeDuration = const Duration(seconds: 30),
    this.maxMessageBytes = 4095,
    this.maxMessagesPerExchange = 16,
    this.maxFilters = 10,
    this.maxLineLength = 128,
  });
}

/// How far the session has provably got. Each stage is evidence of a
/// different thing and none implies the next: an identified adapter says
/// nothing about the vehicle, and an open channel says nothing about an ECU.
enum OpenPortStage {
  /// The byte pipe exists. Nothing is known about what is behind it.
  pipeOpen,

  /// The cable answered the reset, the close-all and reported its firmware.
  adapterIdentified,

  /// The ISO 15765 channel is open and its flow-control filters installed.
  channelOpen,

  /// At least one complete message from an expected ECU id was received.
  ecuAnswered,

  /// The pipe is gone or the session was closed.
  closed,
}

/// J2534 return codes the cable reports in `are <code>` (PROTOCOL.md
/// section 6).
enum OpenPortAdapterError {
  notSupported(1),
  invalidProtocolId(3),
  invalidIoctlValue(5),
  failed(7),
  timeout(9),
  invalidMessage(10),
  exceededLimit(12),
  invalidMessageId(13),
  pinInvalid(19),
  channelInUse(20),
  invalidFilterId(22),
  oemVoltageTooHigh(119),
  oemVoltageTooLow(120);

  const OpenPortAdapterError(this.code);

  final int code;

  /// Null for a code the table does not list; the raw code is still carried
  /// by whoever reports it.
  static OpenPortAdapterError? fromCode(int code) {
    for (final value in values) {
      if (value.code == code) return value;
    }
    return null;
  }
}

/// Why a session call failed.
enum OpenPortFailureKind {
  /// The pipe closed. [OpenPortException.closureCause] names why.
  pipeClosed,

  /// The pipe refused the write before any byte left.
  writeRefused,

  /// Some bytes of a command may have left. The cable's parser may now be
  /// out of step, so the session refuses further use.
  writeOutcomeUnknown,

  /// The cable did not complete the reset / close-all / identify handshake.
  /// A cable in the wrong mode or with a microSD card inserted lands here.
  /// This is not a vehicle fault.
  adapterDidNotIdentify,

  /// The cable answered `are <code>`.
  adapterRejected,

  /// The cable did not answer a command.
  noReply,

  /// The cable answered with the right number but the wrong kind of reply.
  unexpectedReply,

  /// The inbound stream can no longer be followed.
  syncLost,

  /// The call is not valid in the current stage.
  invalidState,

  /// Another call is in flight. One command at a time.
  busy,
}

/// Typed failure of an [OpenPortAdapter] call.
final class OpenPortException implements Exception {
  final OpenPortFailureKind kind;

  /// Stable machine-readable detail, never a sentence.
  final String reason;

  /// Set for [OpenPortFailureKind.pipeClosed].
  final PipeClosureCause? closureCause;

  /// Raw `are` code for [OpenPortFailureKind.adapterRejected] and for a
  /// rejected handshake step.
  final int? adapterErrorCode;

  /// True when bytes of a vehicle-bound transmit may have left before the
  /// failure. Such a request must not be repeated automatically.
  final bool possiblySent;

  const OpenPortException(
    this.kind,
    this.reason, {
    this.closureCause,
    this.adapterErrorCode,
    this.possiblySent = false,
  });

  OpenPortAdapterError? get adapterError => adapterErrorCode == null
      ? null
      : OpenPortAdapterError.fromCode(adapterErrorCode!);

  @override
  String toString() => 'OpenPortException($kind, $reason'
      '${closureCause == null ? '' : ', $closureCause'}'
      '${adapterErrorCode == null ? '' : ', are $adapterErrorCode'}'
      '${possiblySent ? ', possibly sent' : ''})';
}

/// A request id and the one ECU id that answers it. Each pair becomes one
/// flow-control filter; without it the cable delivers nothing from that ECU
/// and a segmented answer stalls after its first frame (PROTOCOL.md
/// section 11).
final class OpenPortFlowControlPair {
  /// Where the cable sends flow control: the ECU's physical request id.
  final int requestId;

  /// The id the ECU answers from.
  final int responseId;

  OpenPortFlowControlPair({required this.requestId, required this.responseId}) {
    if (requestId < 0 || requestId > 0x7FF) {
      throw RangeError.range(requestId, 0, 0x7FF, 'requestId');
    }
    if (responseId < 0 || responseId > 0x7FF) {
      throw RangeError.range(responseId, 0, 0x7FF, 'responseId');
    }
    if (requestId == responseId) {
      throw ArgumentError.value(responseId, 'responseId', 'equals requestId');
    }
  }

  @override
  bool operator ==(Object other) =>
      other is OpenPortFlowControlPair &&
      requestId == other.requestId &&
      responseId == other.responseId;

  @override
  int get hashCode => Object.hash(requestId, responseId);

  @override
  String toString() => 'OpenPortFlowControlPair('
      '0x${requestId.toRadixString(16)} <- 0x${responseId.toRadixString(16)})';
}

/// What is known about one transmit.
enum OpenPortTransmitOutcome {
  /// The pipe refused the write before any byte left. Nothing was sent.
  refusedNotWritten,

  /// The cable answered `are <code>`. With code 9 nothing on the bus
  /// acknowledged the frame.
  adapterRejected,

  /// The cable answered `aro` and reported the transmit indication.
  acceptedWithIndication,

  /// The cable answered `aro` but no transmit indication was seen before the
  /// exchange ended.
  acceptedWithoutIndication,

  /// Bytes may have left and nothing confirms what happened: the pipe
  /// reported a partial or unknown write, or the cable never answered. Never
  /// repeated automatically.
  unknownPossiblySent,
}

/// One complete ISO-TP message from one ECU.
final class OpenPortMessage {
  /// 11-bit CAN id of the sender.
  final int sourceId;

  /// The message without the CAN id. Unmodifiable, 1..4095 bytes.
  final Uint8List data;

  /// The cable's timestamp of the frame that completed the message.
  final int cableTimestampMicros;

  OpenPortMessage({
    required this.sourceId,
    required Uint8List data,
    required this.cableTimestampMicros,
  }) : data = data.asUnmodifiableView();

  @override
  String toString() => 'OpenPortMessage(0x${sourceId.toRadixString(16)}, '
      '${data.length} bytes)';
}

/// What the caller wants after seeing a message, decided while the exchange
/// is still running.
enum OpenPortMessageVerdict {
  /// Keep collecting until the window closes.
  keepWaiting,

  /// The exchange has what it needs; stop now.
  complete,

  /// The ECU asked for more time; restart the window with
  /// [OpenPortLimits.pendingResponseWindow].
  extendWindow,
}

/// Result of [OpenPortAdapter.exchange].
final class OpenPortExchangeResult {
  final OpenPortTransmitOutcome transmit;

  /// Raw `are` code when [transmit] is
  /// [OpenPortTransmitOutcome.adapterRejected].
  final int? adapterErrorCode;

  /// Stable detail for an outcome other than accepted.
  final String? reason;

  /// Complete messages from the expected ids, in arrival order.
  final List<OpenPortMessage> messages;

  OpenPortExchangeResult({
    required this.transmit,
    this.adapterErrorCode,
    this.reason,
    List<OpenPortMessage> messages = const [],
  }) : messages = List.unmodifiable(messages);

  bool get wasAccepted =>
      transmit == OpenPortTransmitOutcome.acceptedWithIndication ||
      transmit == OpenPortTransmitOutcome.acceptedWithoutIndication;

  OpenPortAdapterError? get adapterError => adapterErrorCode == null
      ? null
      : OpenPortAdapterError.fromCode(adapterErrorCode!);

  @override
  String toString() => 'OpenPortExchangeResult($transmit, '
      '${messages.length} messages'
      '${adapterErrorCode == null ? '' : ', are $adapterErrorCode'})';
}

/// How [OpenPortAdapter.close] went.
enum OpenPortCloseOutcome {
  /// Channel closed (when one was open), cable reset, pipe released.
  clean,

  /// The pipe was released without the closing commands, because the
  /// session was no longer in a state where sending them is safe.
  commandsSkipped,

  /// A closing command was refused or unanswered. The pipe was released.
  commandFailed,
}

/// Counters of everything received and not delivered. Each saturates.
final class OpenPortCounters {
  static const int _ceiling = 0x7FFFFFFF;

  /// Replies that arrived with no command waiting.
  int repliesWithoutWaiter = 0;

  /// Replies whose number is absent or not the waiting command's.
  int repliesWrongSequence = 0;

  /// `ary` / `arp` lines, which end the session.
  int rawTailReplies = 0;

  /// Junk events and bytes reported by the parser.
  int junkEvents = 0;
  int junkBytes = 0;

  /// Frames on a channel this session did not open.
  int framesOnOtherChannel = 0;

  /// Frames outside an exchange or before the exchange's own `aro`.
  int framesOutsideExchange = 0;

  /// Frames from an id the running exchange did not ask for.
  int framesFromUnexpectedId = 0;

  /// Frames too short for a timestamp and an id, or with an impossible
  /// combination of START and END.
  int framesMalformed = 0;

  /// Frames carrying a status bit this driver does not handle (29-bit id,
  /// extended addressing, the unknown 0x08, the unassigned 0x01).
  int framesUnsupportedStatus = 0;

  /// Loopback echoes.
  int loopbackFrames = 0;

  /// Transmit indications seen, matching or not.
  int transmitIndications = 0;

  /// Data chunks whose source had no open announcement.
  int chunksWithoutAnnouncement = 0;

  /// Messages dropped because they would exceed the size cap.
  int messagesOverCap = 0;

  /// Messages dropped because the exchange already held its maximum.
  int messagesOverLimit = 0;

  /// Announced messages that never completed.
  int incompleteMessages = 0;

  static int _bump(int value, [int by = 1]) =>
      value >= _ceiling - by ? _ceiling : value + by;
}

final class _CommandOutcome {
  final OpenPortAsciiReply? reply;
  final OpenPortException? failure;
  final bool timedOut;
  final PipeWriteDisposition? refusal;

  const _CommandOutcome.reply(OpenPortAsciiReply this.reply)
      : failure = null,
        timedOut = false,
        refusal = null;

  const _CommandOutcome.failed(OpenPortException this.failure)
      : reply = null,
        timedOut = false,
        refusal = null;

  const _CommandOutcome.timedOut()
      : reply = null,
        failure = null,
        timedOut = true,
        refusal = null;

  const _CommandOutcome.refused(PipeWriteDisposition this.refusal)
      : reply = null,
        failure = null,
        timedOut = false;
}

final class _PendingCommand {
  final OpenPortVerb verb;
  final int? sequence;
  final _Exchange? exchange;
  final Completer<_CommandOutcome> completer = Completer<_CommandOutcome>();
  OpenPortTimer? timer;

  _PendingCommand(this.verb, this.sequence, this.exchange);

  void settle(_CommandOutcome outcome) {
    timer?.cancel();
    timer = null;
    if (!completer.isCompleted) completer.complete(outcome);
  }
}

final class _Assembly {
  final BytesBuilder bytes = BytesBuilder(copy: true);

  /// True while the rest of this source's message is being thrown away, up
  /// to and including its END frame.
  bool discarding;

  _Assembly({this.discarding = false});
}

final class _Exchange {
  final int requestId;
  final Set<int> responderIds;
  final Duration responseWindow;
  final int hardDeadlineMicros;
  final OpenPortMessageVerdict Function(OpenPortMessage message)? onMessage;
  final Map<int, _Assembly> assemblies = {};
  final List<OpenPortMessage> messages = [];
  final Completer<OpenPortException?> done = Completer<OpenPortException?>();
  OpenPortTimer? timer;
  bool acked = false;
  bool transmitIndicated = false;
  bool finished = false;
  int extensions = 0;

  _Exchange({
    required this.requestId,
    required this.responderIds,
    required this.responseWindow,
    required this.hardDeadlineMicros,
    required this.onMessage,
  });
}

/// One session with an OpenPort 2.0.
///
/// Calls are not queued: a second call while one is in flight fails with
/// [OpenPortFailureKind.busy]. Nothing is ever sent twice.
final class OpenPortAdapter {
  static const int _channel = OpenPortChannel.iso15765;
  static const String _identityPrefix = 'main code version : ';

  final AdapterBytePipe _pipe;
  final OpenPortScheduler _scheduler;
  final OpenPortLimits limits;
  final OpenPortCounters counters = OpenPortCounters();
  final OpenPortSequencer _sequencer;
  final OpenPortWireParser _parser;
  final StreamController<OpenPortStage> _stageChanges =
      StreamController<OpenPortStage>.broadcast(sync: true);

  StreamSubscription<Uint8List>? _subscription;
  OpenPortStage _stage = OpenPortStage.pipeOpen;
  OpenPortException? _fault;
  _PendingCommand? _pending;
  _Exchange? _exchange;
  bool _busy = false;
  bool _closing = false;
  bool _cableChannelMayBeOpen = false;
  String? _firmwareVersion;
  List<OpenPortFlowControlPair> _pairs = const [];
  Set<int> _responderIds = const {};

  OpenPortAdapter({
    required this._pipe,
    required this._scheduler,
    this.limits = const OpenPortLimits(),
    int firstSequence = OpenPortCommand.minSequence,
  })  : _sequencer = OpenPortSequencer(first: firstSequence),
        _parser = OpenPortWireParser(maxLineLength: limits.maxLineLength) {
    if (limits.maxMessageBytes < 1 || limits.maxMessageBytes > 4095) {
      throw RangeError.range(limits.maxMessageBytes, 1, 4095, 'maxMessageBytes');
    }
    if (limits.maxFilters < 1 || limits.maxFilters > 10) {
      throw RangeError.range(limits.maxFilters, 1, 10, 'maxFilters');
    }
    if (limits.maxMessagesPerExchange < 1 ||
        limits.maxMessagesPerExchange > 256) {
      throw RangeError.range(
        limits.maxMessagesPerExchange,
        1,
        256,
        'maxMessagesPerExchange',
      );
    }
    if (limits.transmitAckTimeout <= limits.transmitBudget) {
      throw ArgumentError.value(
        limits.transmitAckTimeout,
        'transmitAckTimeout',
        'must exceed transmitBudget',
      );
    }
    _subscription = _pipe.incoming.listen(
      _onBytes,
      onError: _onStreamError,
      cancelOnError: false,
    );
    unawaited(_pipe.closed.then(_onPipeClosed));
  }

  /// The pipe generation this session belongs to.
  int get generation => _pipe.generation;

  OpenPortStage get stage => _stage;

  /// Stage transitions, delivered synchronously as they happen.
  Stream<OpenPortStage> get stageChanges => _stageChanges.stream;

  /// Firmware version reported by `ati`, once identified.
  String? get firmwareVersion => _firmwareVersion;

  /// The terminal failure of the session, when there is one.
  OpenPortException? get fault => _fault;

  /// Flow-control pairs installed on the channel.
  List<OpenPortFlowControlPair> get flowControlPairs => _pairs;

  /// Ids the channel can receive from.
  Set<int> get responderIds => _responderIds;

  bool get isChannelOpen =>
      _fault == null &&
      (_stage == OpenPortStage.channelOpen ||
          _stage == OpenPortStage.ecuAnswered);

  /// Whether a filter pairs exactly [requestId] with [responseId].
  bool hasFlowControlPair(int requestId, int responseId) {
    for (final pair in _pairs) {
      if (pair.requestId == requestId && pair.responseId == responseId) {
        return true;
      }
    }
    return false;
  }

  // ---- inbound -----------------------------------------------------------

  void _onBytes(Uint8List chunk) {
    if (_fault != null) return;
    for (final event in _parser.add(chunk)) {
      switch (event) {
        case OpenPortAsciiReply():
          _onReply(event);
        case OpenPortMessageFrame():
          _onFrame(event);
        case OpenPortJunk():
          counters.junkEvents = OpenPortCounters._bump(counters.junkEvents);
          counters.junkBytes =
              OpenPortCounters._bump(counters.junkBytes, event.byteCount);
      }
      if (_fault != null) return;
    }
  }

  void _onStreamError(Object error, StackTrace stackTrace) {
    _failSession(
      const OpenPortException(
        OpenPortFailureKind.pipeClosed,
        'incoming_stream_error',
        closureCause: PipeClosureCause.ioFailure,
      ),
    );
  }

  void _onPipeClosed(PipeClosure closure) {
    _failSession(
      OpenPortException(
        OpenPortFailureKind.pipeClosed,
        'pipe_closed',
        closureCause: closure.cause,
      ),
    );
  }

  /// Ends the session: every waiting call fails with [fault] and so does
  /// every later one. The first fault wins; a later one adds nothing true.
  void _failSession(OpenPortException fault) {
    if (_fault != null) return;
    _fault = fault;
    final pending = _pending;
    _pending = null;
    pending?.settle(_CommandOutcome.failed(fault));
    final exchange = _exchange;
    if (exchange != null) _finishExchange(exchange, fault);
    if (fault.kind == OpenPortFailureKind.pipeClosed) {
      _setStage(OpenPortStage.closed);
    }
  }

  void _setStage(OpenPortStage stage) {
    if (_stage == stage) return;
    _stage = stage;
    if (!_stageChanges.isClosed) _stageChanges.add(stage);
  }

  void _onReply(OpenPortAsciiReply reply) {
    if (reply.losesSync) {
      counters.rawTailReplies = OpenPortCounters._bump(counters.rawTailReplies);
      _failSession(
        const OpenPortException(
          OpenPortFailureKind.syncLost,
          'raw_tail_reply',
        ),
      );
      return;
    }
    final pending = _pending;
    if (pending == null) {
      counters.repliesWithoutWaiter =
          OpenPortCounters._bump(counters.repliesWithoutWaiter);
      return;
    }
    final bool matches;
    if (pending.sequence == null) {
      // Only `ati` is unnumbered, and only an `ari` answers it.
      matches = reply.kind == OpenPortReplyKind.info;
    } else {
      matches = reply.kind != OpenPortReplyKind.info &&
          reply.sequence == pending.sequence;
    }
    if (!matches) {
      counters.repliesWrongSequence =
          OpenPortCounters._bump(counters.repliesWrongSequence);
      return;
    }
    _pending = null;
    final exchange = pending.exchange;
    if (exchange != null &&
        identical(exchange, _exchange) &&
        reply.kind == OpenPortReplyKind.ok) {
      _startCollecting(exchange);
    }
    pending.settle(_CommandOutcome.reply(reply));
  }

  void _startCollecting(_Exchange exchange) {
    exchange.acked = true;
    _armWindow(exchange, exchange.responseWindow);
  }

  void _armWindow(_Exchange exchange, Duration window) {
    exchange.timer?.cancel();
    final now = _scheduler.nowMicros();
    var micros = window.inMicroseconds;
    final untilHardDeadline = exchange.hardDeadlineMicros - now;
    if (untilHardDeadline < micros) micros = untilHardDeadline;
    if (micros <= 0) {
      exchange.timer = null;
      _finishExchange(exchange, null);
      return;
    }
    exchange.timer = _scheduler.schedule(
      Duration(microseconds: micros),
      () => _finishExchange(exchange, null),
    );
  }

  void _finishExchange(_Exchange exchange, OpenPortException? failure) {
    if (exchange.finished) return;
    exchange.finished = true;
    exchange.timer?.cancel();
    exchange.timer = null;
    if (identical(_exchange, exchange)) _exchange = null;
    for (final assembly in exchange.assemblies.values) {
      if (!assembly.discarding) {
        counters.incompleteMessages =
            OpenPortCounters._bump(counters.incompleteMessages);
      }
    }
    exchange.assemblies.clear();
    exchange.done.complete(failure);
  }

  void _onFrame(OpenPortMessageFrame frame) {
    if (frame.channel != _channel) {
      counters.framesOnOtherChannel =
          OpenPortCounters._bump(counters.framesOnOtherChannel);
      return;
    }
    final exchange = _exchange;
    if (exchange == null || !exchange.acked || exchange.finished) {
      // Nothing on the wire ties a frame to a request. The only ordering the
      // cable offers is that an answer follows the `aro` of its own request,
      // so anything earlier belongs to an earlier request or to nobody.
      counters.framesOutsideExchange =
          OpenPortCounters._bump(counters.framesOutsideExchange);
      return;
    }
    final status = frame.status;
    final payload = frame.payload;
    if (status.isLoopback) {
      counters.loopbackFrames = OpenPortCounters._bump(counters.loopbackFrames);
      return;
    }
    if (status.isTransmitIndication) {
      counters.transmitIndications =
          OpenPortCounters._bump(counters.transmitIndications);
      if (status.value == 0x10 &&
          frame.timestampMicros != null &&
          payload.length == 4 &&
          _readId(payload) == exchange.requestId) {
        exchange.transmitIndicated = true;
      }
      return;
    }
    if (status.is29BitId ||
        status.isExtendedAddressing ||
        status.hasUnknownBit08 ||
        status.hasUnassignedBit01) {
      counters.framesUnsupportedStatus =
          OpenPortCounters._bump(counters.framesUnsupportedStatus);
      return;
    }
    final timestamp = frame.timestampMicros;
    if (timestamp == null || payload.length < 4) {
      counters.framesMalformed =
          OpenPortCounters._bump(counters.framesMalformed);
      return;
    }
    final id = _readId(payload);
    if (!exchange.responderIds.contains(id)) {
      // Checked before any buffer is allocated, so ids nobody asked for
      // cannot grow the reassembly map.
      counters.framesFromUnexpectedId =
          OpenPortCounters._bump(counters.framesFromUnexpectedId);
      return;
    }
    final dataLength = payload.length - 4;

    if (status.isStart) {
      // An announcement carries the id and nothing else, and START with END
      // was never seen on a cable (PROTOCOL.md section 7.3).
      if (status.isEnd || dataLength != 0) {
        counters.framesMalformed =
            OpenPortCounters._bump(counters.framesMalformed);
        return;
      }
      final previous = exchange.assemblies[id];
      if (previous != null && !previous.discarding) {
        counters.incompleteMessages =
            OpenPortCounters._bump(counters.incompleteMessages);
      }
      exchange.assemblies[id] = _Assembly();
      return;
    }

    final assembly = exchange.assemblies[id];
    if (assembly == null) {
      if (!status.isEnd) {
        // A middle chunk of a message whose announcement was not seen. The
        // rest of that message, END included, must not surface as data.
        counters.chunksWithoutAnnouncement =
            OpenPortCounters._bump(counters.chunksWithoutAnnouncement);
        exchange.assemblies[id] = _Assembly(discarding: true);
        return;
      }
      if (dataLength < 1) {
        counters.framesMalformed =
            OpenPortCounters._bump(counters.framesMalformed);
        return;
      }
      if (dataLength > 7) {
        // An unannounced END is a message that fitted one CAN frame, which
        // holds at most seven data bytes. Anything longer is the tail of a
        // segmented message whose start was missed.
        counters.chunksWithoutAnnouncement =
            OpenPortCounters._bump(counters.chunksWithoutAnnouncement);
        return;
      }
      _deliver(exchange, id, Uint8List.sublistView(payload, 4), timestamp);
      return;
    }

    if (assembly.discarding) {
      if (status.isEnd) exchange.assemblies.remove(id);
      return;
    }
    if (dataLength < 1) {
      counters.framesMalformed =
          OpenPortCounters._bump(counters.framesMalformed);
      assembly.bytes.clear();
      if (status.isEnd) {
        exchange.assemblies.remove(id);
      } else {
        assembly.discarding = true;
      }
      return;
    }
    if (assembly.bytes.length + dataLength > limits.maxMessageBytes) {
      counters.messagesOverCap =
          OpenPortCounters._bump(counters.messagesOverCap);
      assembly.bytes.clear();
      if (status.isEnd) {
        exchange.assemblies.remove(id);
      } else {
        assembly.discarding = true;
      }
      return;
    }
    assembly.bytes.add(Uint8List.sublistView(payload, 4));
    if (status.isEnd) {
      exchange.assemblies.remove(id);
      _deliver(exchange, id, assembly.bytes.takeBytes(), timestamp);
    }
  }

  static int _readId(Uint8List payload) =>
      (payload[0] << 24) | (payload[1] << 16) | (payload[2] << 8) | payload[3];

  void _deliver(_Exchange exchange, int id, Uint8List data, int timestamp) {
    if (exchange.messages.length >= limits.maxMessagesPerExchange) {
      counters.messagesOverLimit =
          OpenPortCounters._bump(counters.messagesOverLimit);
      return;
    }
    final message = OpenPortMessage(
      sourceId: id,
      data: Uint8List.fromList(data),
      cableTimestampMicros: timestamp,
    );
    exchange.messages.add(message);
    _setStage(OpenPortStage.ecuAnswered);
    OpenPortMessageVerdict verdict;
    try {
      verdict = exchange.onMessage?.call(message) ??
          OpenPortMessageVerdict.keepWaiting;
    } on Object {
      // A callback that throws must not take the inbound handler down with
      // it; the exchange simply runs to the end of its window.
      verdict = OpenPortMessageVerdict.keepWaiting;
    }
    switch (verdict) {
      case OpenPortMessageVerdict.keepWaiting:
        break;
      case OpenPortMessageVerdict.complete:
        _finishExchange(exchange, null);
      case OpenPortMessageVerdict.extendWindow:
        if (exchange.extensions < limits.maxWindowExtensions) {
          exchange.extensions += 1;
          _armWindow(exchange, limits.pendingResponseWindow);
        }
    }
  }

  // ---- command engine ----------------------------------------------------

  /// Sends one command and waits for the reply that echoes its number.
  ///
  /// The waiting state is registered before the write so that a reply
  /// delivered while the write is still returning finds its waiter. The
  /// command is written exactly once whatever happens.
  Future<_CommandOutcome> _run(
    OpenPortCommand command,
    Duration replyTimeout, {
    _Exchange? exchange,
  }) async {
    final pending = _PendingCommand(command.verb, command.sequence, exchange);
    _pending = pending;
    PipeWriteResult result;
    try {
      result = await _pipe.write(command.bytes, timeout: limits.writeTimeout);
    } on Object {
      // A write that threw proves nothing about what left.
      result = const PipeWriteResult(
        disposition: PipeWriteDisposition.partialOrUnknown,
        bytesAccepted: 0,
        reason: 'write_threw',
      );
    }
    if (pending.completer.isCompleted) {
      // Already answered, or failed by the pipe closing during the write.
      return pending.completer.future;
    }
    switch (result.disposition) {
      case PipeWriteDisposition.provenNotWritten:
        if (identical(_pending, pending)) _pending = null;
        return const _CommandOutcome.refused(
          PipeWriteDisposition.provenNotWritten,
        );
      case PipeWriteDisposition.partialOrUnknown:
        if (identical(_pending, pending)) _pending = null;
        // The cable may hold half a line or half a payload and would read
        // the next command as the rest of it (PROTOCOL.md section 9.1).
        _failSession(
          const OpenPortException(
            OpenPortFailureKind.writeOutcomeUnknown,
            'write_partial_or_unknown',
          ),
        );
        return const _CommandOutcome.refused(
          PipeWriteDisposition.partialOrUnknown,
        );
      case PipeWriteDisposition.written:
        pending.timer = _scheduler.schedule(replyTimeout, () {
          if (identical(_pending, pending)) _pending = null;
          pending.settle(const _CommandOutcome.timedOut());
        });
        return pending.completer.future;
    }
  }

  void _enter(Set<OpenPortStage> allowed, String operation) {
    final fault = _fault;
    if (fault != null) throw fault;
    if (_busy || _closing) {
      throw OpenPortException(OpenPortFailureKind.busy, '${operation}_busy');
    }
    if (!allowed.contains(_stage)) {
      throw OpenPortException(
        OpenPortFailureKind.invalidState,
        '${operation}_in_${_stage.name}',
      );
    }
    _busy = true;
  }

  /// Turns a command outcome into its reply or the matching exception.
  OpenPortAsciiReply _require(
    _CommandOutcome outcome,
    OpenPortReplyKind expected,
    String step, {
    bool handshake = false,
  }) {
    final failure = outcome.failure;
    if (failure != null) throw failure;
    if (outcome.refusal == PipeWriteDisposition.provenNotWritten) {
      throw OpenPortException(
        OpenPortFailureKind.writeRefused,
        '${step}_not_written',
      );
    }
    if (outcome.refusal != null) {
      throw OpenPortException(
        OpenPortFailureKind.writeOutcomeUnknown,
        '${step}_write_unknown',
      );
    }
    if (outcome.timedOut) {
      throw OpenPortException(
        handshake
            ? OpenPortFailureKind.adapterDidNotIdentify
            : OpenPortFailureKind.noReply,
        '${step}_no_reply',
      );
    }
    final reply = outcome.reply!;
    if (reply.kind == OpenPortReplyKind.error) {
      throw OpenPortException(
        handshake
            ? OpenPortFailureKind.adapterDidNotIdentify
            : OpenPortFailureKind.adapterRejected,
        '${step}_rejected',
        adapterErrorCode: reply.errorCode,
      );
    }
    if (reply.kind != expected) {
      throw OpenPortException(
        handshake
            ? OpenPortFailureKind.adapterDidNotIdentify
            : OpenPortFailureKind.unexpectedReply,
        '${step}_unexpected_${reply.kind.name}',
      );
    }
    return reply;
  }

  // ---- public operations -------------------------------------------------

  /// Brings the cable to a known state and identifies it: line flush, `atz`,
  /// `ata`, `ati` (PROTOCOL.md section 4). Each is sent once.
  ///
  /// May be called again by the owner after
  /// [OpenPortFailureKind.adapterDidNotIdentify]; the session itself never
  /// repeats a step.
  Future<void> open() async {
    _enter(const {OpenPortStage.pipeOpen}, 'open');
    try {
      PipeWriteResult flush;
      try {
        flush = await _pipe.write(
          OpenPortCommand.lineFlushPreamble(),
          timeout: limits.writeTimeout,
        );
      } on Object {
        flush = const PipeWriteResult(
          disposition: PipeWriteDisposition.partialOrUnknown,
          bytesAccepted: 0,
          reason: 'write_threw',
        );
      }
      final fault = _fault;
      if (fault != null) throw fault;
      if (flush.disposition == PipeWriteDisposition.provenNotWritten) {
        throw const OpenPortException(
          OpenPortFailureKind.writeRefused,
          'line_flush_not_written',
        );
      }
      if (flush.disposition == PipeWriteDisposition.partialOrUnknown) {
        const unknown = OpenPortException(
          OpenPortFailureKind.writeOutcomeUnknown,
          'line_flush_write_unknown',
        );
        _failSession(unknown);
        throw unknown;
      }
      _require(
        await _run(
          OpenPortCommand.reset(sequence: _sequencer.next()),
          limits.commandTimeout,
        ),
        OpenPortReplyKind.ok,
        'reset',
        handshake: true,
      );
      _require(
        await _run(
          OpenPortCommand.closeAllChannels(sequence: _sequencer.next()),
          limits.commandTimeout,
        ),
        OpenPortReplyKind.ok,
        'close_all',
        handshake: true,
      );
      final identity = _require(
        await _run(OpenPortCommand.identify(), limits.commandTimeout),
        OpenPortReplyKind.info,
        'identify',
        handshake: true,
      );
      final version = _parseFirmwareVersion(identity.text ?? '');
      if (version == null) {
        throw const OpenPortException(
          OpenPortFailureKind.adapterDidNotIdentify,
          'identify_unrecognised_text',
        );
      }
      _firmwareVersion = version;
      _setStage(OpenPortStage.adapterIdentified);
    } finally {
      _busy = false;
    }
  }

  /// Accepts only the one identity line a cable is known to send,
  /// `main code version : X`, with a short version of plain characters.
  /// Anything else is not evidence of an OpenPort in its normal mode.
  static String? _parseFirmwareVersion(String text) {
    if (!text.startsWith(_identityPrefix)) return null;
    final version = text.substring(_identityPrefix.length);
    if (version.isEmpty || version.length > 32) return null;
    for (var i = 0; i < version.length; i++) {
      final c = version.codeUnitAt(i);
      final isDigit = c >= 0x30 && c <= 0x39;
      final isLetter = (c >= 0x41 && c <= 0x5A) || (c >= 0x61 && c <= 0x7A);
      if (!isDigit && !isLetter && c != 0x2E && c != 0x2D && c != 0x5F) {
        return null;
      }
    }
    return version;
  }

  /// Opens the ISO 15765 channel and installs one flow-control filter per
  /// pair. Until a filter is installed the cable delivers nothing.
  ///
  /// If a step fails after `ato` was accepted, the channel stays open on the
  /// cable and this session will not try again; [close] closes it.
  Future<void> openIso15765Channel({
    required List<OpenPortFlowControlPair> pairs,
    int baudRate = 500000,
  }) async {
    if (pairs.isEmpty || pairs.length > limits.maxFilters) {
      throw RangeError.range(pairs.length, 1, limits.maxFilters, 'pairs.length');
    }
    final responders = <int>{};
    for (final pair in pairs) {
      if (!responders.add(pair.responseId)) {
        throw ArgumentError.value(pair, 'pairs', 'duplicate responseId');
      }
    }
    if (baudRate < 1 || baudRate > 1000000) {
      throw RangeError.range(baudRate, 1, 1000000, 'baudRate');
    }
    _enter(const {OpenPortStage.adapterIdentified}, 'open_channel');
    try {
      if (_cableChannelMayBeOpen) {
        throw const OpenPortException(
          OpenPortFailureKind.invalidState,
          'open_channel_half_open',
        );
      }
      // Set before the write: once `ato` may have left, the cable may hold
      // an open channel whatever the reply turns out to be.
      _cableChannelMayBeOpen = true;
      final opened = await _run(
        OpenPortCommand.openChannel(
          channel: _channel,
          connectFlags: 0,
          baudRate: baudRate,
          sequence: _sequencer.next(),
        ),
        limits.commandTimeout,
      );
      if (opened.refusal == PipeWriteDisposition.provenNotWritten ||
          opened.reply?.kind == OpenPortReplyKind.error) {
        _cableChannelMayBeOpen = false;
      }
      _require(opened, OpenPortReplyKind.ok, 'open_channel');
      for (final pair in pairs) {
        final reply = _require(
          await _run(
            OpenPortCommand.installFilter(
              channel: _channel,
              type: OpenPortFilterType.flowControl,
              txFlags: OpenPortTxFlags.iso15765FramePad,
              mask: const [0xFF, 0xFF, 0xFF, 0xFF],
              pattern: _idBytes(pair.responseId),
              flowControl: _idBytes(pair.requestId),
              sequence: _sequencer.next(),
            ),
            limits.commandTimeout,
          ),
          OpenPortReplyKind.filterInstalled,
          'install_filter',
        );
        if (reply.channel != _channel) {
          throw const OpenPortException(
            OpenPortFailureKind.unexpectedReply,
            'install_filter_wrong_channel',
          );
        }
      }
      _pairs = List.unmodifiable(pairs);
      _responderIds = Set.unmodifiable(responders);
      _setStage(OpenPortStage.channelOpen);
    } finally {
      _busy = false;
    }
  }

  static List<int> _idBytes(int id) =>
      [(id >> 24) & 0xFF, (id >> 16) & 0xFF, (id >> 8) & 0xFF, id & 0xFF];

  /// Transmits one ISO-TP message to [requestId] and collects the complete
  /// messages [responderIds] send back until [responseWindow] closes.
  ///
  /// The window starts when the cable accepts the transmit. Frames that
  /// arrive before that, outside any exchange, or from another id are
  /// dropped and counted; they are never kept for a later request.
  ///
  /// Never repeats the transmit. What became of it is in
  /// [OpenPortExchangeResult.transmit]. Throws [OpenPortException] when the
  /// session cannot be used or the pipe closes meanwhile.
  Future<OpenPortExchangeResult> exchange({
    required int requestId,
    required List<int> data,
    required Set<int> responderIds,
    required Duration responseWindow,
    Duration? maxDuration,
    OpenPortMessageVerdict Function(OpenPortMessage message)? onMessage,
  }) async {
    if (requestId < 0 || requestId > 0x7FF) {
      throw RangeError.range(requestId, 0, 0x7FF, 'requestId');
    }
    if (data.isEmpty || data.length > limits.maxMessageBytes) {
      throw RangeError.range(data.length, 1, limits.maxMessageBytes, 'data');
    }
    if (responderIds.isEmpty) {
      throw ArgumentError.value(responderIds, 'responderIds', 'empty');
    }
    if (responseWindow <= Duration.zero) {
      throw ArgumentError.value(responseWindow, 'responseWindow');
    }
    final hardLimit = maxDuration == null || maxDuration > limits.maxExchangeDuration
        ? limits.maxExchangeDuration
        : maxDuration;
    if (hardLimit <= Duration.zero) {
      throw ArgumentError.value(maxDuration, 'maxDuration');
    }
    _enter(
      const {OpenPortStage.channelOpen, OpenPortStage.ecuAnswered},
      'exchange',
    );
    try {
      for (final id in responderIds) {
        if (!_responderIds.contains(id)) {
          // Without its filter the cable would never deliver this id, and
          // the silence would look like an ECU that did not answer.
          throw OpenPortException(
            OpenPortFailureKind.invalidState,
            'exchange_no_filter_for_${id.toRadixString(16)}',
          );
        }
      }
      final command = OpenPortCommand.transmit(
        channel: _channel,
        txFlags: OpenPortTxFlags.iso15765FramePad,
        budgetMicros: limits.transmitBudget.inMicroseconds,
        payload: [..._idBytes(requestId), ...data],
        sequence: _sequencer.next(),
      );
      final exchange = _Exchange(
        requestId: requestId,
        responderIds: Set.of(responderIds),
        responseWindow: responseWindow,
        hardDeadlineMicros: _scheduler.nowMicros() + hardLimit.inMicroseconds,
        onMessage: onMessage,
      );
      _exchange = exchange;
      final ackTimeout = hardLimit < limits.transmitAckTimeout
          ? hardLimit
          : limits.transmitAckTimeout;
      final outcome = await _run(command, ackTimeout, exchange: exchange);

      final failure = outcome.failure;
      if (failure != null) {
        _abandon(exchange);
        // Closed or desynchronised after the write was started: bytes may
        // have left.
        throw OpenPortException(
          failure.kind,
          failure.reason,
          closureCause: failure.closureCause,
          possiblySent: true,
        );
      }
      if (outcome.refusal == PipeWriteDisposition.provenNotWritten) {
        _abandon(exchange);
        return OpenPortExchangeResult(
          transmit: OpenPortTransmitOutcome.refusedNotWritten,
          reason: 'transmit_not_written',
        );
      }
      if (outcome.refusal != null) {
        _abandon(exchange);
        return OpenPortExchangeResult(
          transmit: OpenPortTransmitOutcome.unknownPossiblySent,
          reason: 'transmit_write_unknown',
        );
      }
      if (outcome.timedOut) {
        _abandon(exchange);
        return OpenPortExchangeResult(
          transmit: OpenPortTransmitOutcome.unknownPossiblySent,
          reason: 'transmit_no_reply',
        );
      }
      final reply = outcome.reply!;
      if (reply.kind == OpenPortReplyKind.error) {
        _abandon(exchange);
        return OpenPortExchangeResult(
          transmit: OpenPortTransmitOutcome.adapterRejected,
          adapterErrorCode: reply.errorCode,
          reason: 'transmit_rejected',
        );
      }
      if (reply.kind != OpenPortReplyKind.ok) {
        _abandon(exchange);
        return OpenPortExchangeResult(
          transmit: OpenPortTransmitOutcome.unknownPossiblySent,
          reason: 'transmit_unexpected_${reply.kind.name}',
        );
      }
      final closed = await exchange.done.future;
      if (closed != null) {
        throw OpenPortException(
          closed.kind,
          closed.reason,
          closureCause: closed.closureCause,
          possiblySent: true,
        );
      }
      return OpenPortExchangeResult(
        transmit: exchange.transmitIndicated
            ? OpenPortTransmitOutcome.acceptedWithIndication
            : OpenPortTransmitOutcome.acceptedWithoutIndication,
        messages: exchange.messages,
      );
    } finally {
      _busy = false;
    }
  }

  /// Drops an exchange that never started collecting.
  void _abandon(_Exchange exchange) {
    exchange.finished = true;
    exchange.timer?.cancel();
    exchange.timer = null;
    exchange.assemblies.clear();
    if (identical(_exchange, exchange)) _exchange = null;
  }

  /// Reads OBD pin 16 through `atr 16`. A read of the cable's own ADC; it
  /// puts nothing on a vehicle bus.
  Future<int> readBatteryMillivolts() async {
    _enter(
      const {
        OpenPortStage.adapterIdentified,
        OpenPortStage.channelOpen,
        OpenPortStage.ecuAnswered,
      },
      'read_battery',
    );
    try {
      final reply = _require(
        await _run(
          OpenPortCommand.readPin(pin: 16, sequence: _sequencer.next()),
          limits.commandTimeout,
        ),
        OpenPortReplyKind.pinVoltage,
        'read_battery',
      );
      if (reply.fields[0] != 16) {
        throw const OpenPortException(
          OpenPortFailureKind.unexpectedReply,
          'read_battery_wrong_pin',
        );
      }
      return reply.fields[1];
    } finally {
      _busy = false;
    }
  }

  /// Closes the channel when one may be open, resets the cable and releases
  /// the pipe. Idempotent. The pipe is always released.
  ///
  /// The closing commands are skipped when the session has a fault or a call
  /// is still in flight (the cable's parser state is then not known well
  /// enough to send it more), and when the cable never identified (there is
  /// nothing of this session's to undo on a device that may not be one).
  Future<OpenPortCloseOutcome> close() async {
    if (_closing || _stage == OpenPortStage.closed) {
      await _releasePipe();
      return OpenPortCloseOutcome.commandsSkipped;
    }
    _closing = true;
    var outcome = OpenPortCloseOutcome.clean;
    if (_fault != null ||
        _busy ||
        !_pipe.isOpen ||
        _stage == OpenPortStage.pipeOpen) {
      outcome = OpenPortCloseOutcome.commandsSkipped;
    } else {
      final commands = <OpenPortCommand>[
        if (_cableChannelMayBeOpen)
          OpenPortCommand.closeChannel(
            channel: _channel,
            sequence: _sequencer.next(),
          ),
        OpenPortCommand.reset(sequence: _sequencer.next()),
      ];
      for (final command in commands) {
        final result = await _run(command, limits.commandTimeout);
        if (result.reply?.kind != OpenPortReplyKind.ok) {
          outcome = OpenPortCloseOutcome.commandFailed;
          // A refused or unanswered close command is not followed by more.
          break;
        }
      }
    }
    await _releasePipe();
    return outcome;
  }

  Future<void> _releasePipe() async {
    _failSession(
      const OpenPortException(
        OpenPortFailureKind.pipeClosed,
        'closed_by_owner',
        closureCause: PipeClosureCause.closedByOwner,
      ),
    );
    _setStage(OpenPortStage.closed);
    await _pipe.close();
    final subscription = _subscription;
    _subscription = null;
    await subscription?.cancel();
    if (!_stageChanges.isClosed) await _stageChanges.close();
  }
}
