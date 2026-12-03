library;

import 'dart:async';
import 'dart:typed_data';

import '../core/adapter_byte_pipe.dart';
import 'openport_diagnostic_link.dart' show OpenPortSessionRead;
import 'openport_request.dart';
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
//    (upstream truncates it), and a middle chunk without a START is dropped
//    (upstream starts a message from it);
//  * reassembly is kept per source id, so two ECUs answering one functional
//    request cannot be merged;
//  * the adapter takes a read bound by the owning link to the admitted PDU,
//    the active owner and this adapter.
//
// Attribution. A frame carries no request number (op_device.c lines 304-307),
// so nothing on the wire says which request an answer belongs to. This file
// therefore refuses, by construction, every case it can name:
//  * a frame counts only inside an exchange, after that exchange's own `aro`,
//    for an id the exchange asked;
//  * a segmented message that started before that point, or was left
//    unfinished by an earlier exchange, is discarded up to and including its
//    END, across exchanges;
//  * a lone END with 1..7 data bytes is a complete single-frame response
//    (PROTOCOL.md section 7.3) once any earlier assembly has drained;
//  * every complete message is judged against the exact request before it is
//    kept (echoed service and selectors, implied length);
//  * where a late answer would pass that judgement anyway (the same request
//    repeated, an SSM read, a negative response), a responder that was asked
//    and did not answer is quarantined: no new exchange may address it until
//    the guard time of OpenPortLimits.staleAnswerGuard has passed.
// What remains unprovable without hardware is listed at that limit.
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

  /// Upper bound of one exchange, from the moment it is started.
  final Duration maxExchangeDuration;

  /// Minimum quiet interval after an unanswered exchange ends. Frames carry
  /// no request number. The 250 ms default is a local USB/ECU guard, not a
  /// measured maximum response lifetime. Pending responses also get their
  /// extended waiting window. Hardware must establish a suitable bound.
  static const defaultStaleAnswerGuard = Duration(milliseconds: 250);
  final Duration staleAnswerGuard;

  /// Largest reassembled message (ISO 15765-2 classic limit).
  final int maxMessageBytes;

  /// Maximum data bytes across all in-progress assemblies on the channel.
  /// The default allows one full ISO 15765 message per hardware filter.
  final int maxBufferedAssemblyBytes;

  /// Most messages one exchange keeps; later ones are dropped and reported.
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
    this.staleAnswerGuard = defaultStaleAnswerGuard,
    this.maxMessageBytes = 4095,
    this.maxBufferedAssemblyBytes = 10 * 4095,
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

  /// At least one message that answers a request was received from the ECU
  /// that request addressed.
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
  /// The pipe closed, or its incoming stream failed.
  /// [OpenPortException.closureCause] names why once the pipe has said so.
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

/// What is known about one transmit.
enum OpenPortTransmitOutcome {
  /// Refused before the write: a responder the request addresses is still
  /// inside the guard time of an earlier unanswered request
  /// ([OpenPortLimits.staleAnswerGuard]), or still holds a reply this request
  /// would accept for an earlier request it did not answer
  /// ([OpenPortAdapter.replyLifetime]). Nothing was sent.
  quarantined,

  /// The pipe refused the write before any byte left. Nothing was sent.
  refusedNotWritten,

  /// Nothing was written, and neither the pipe nor the cable is at fault:
  /// less than [OpenPortAdapter.minimumWriteTimeout] of the bound was left
  /// at the write (reason `time_limit_before_transmission`), or the write
  /// was withdrawn before its first transfer because the grant it was
  /// admitted under was revoked (reason `write_revoked`).
  notSent,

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

/// Typed failure of an [OpenPortAdapter] call.
final class OpenPortException implements Exception {
  final OpenPortFailureKind kind;

  /// Stable machine-readable detail, never a sentence.
  final String reason;

  /// Set for [OpenPortFailureKind.pipeClosed] once the pipe reported its
  /// closure. Null while only a stream error is known.
  final PipeClosureCause? closureCause;

  /// Raw `are` code for [OpenPortFailureKind.adapterRejected] and for a
  /// rejected handshake step.
  final int? adapterErrorCode;

  /// For a failed exchange: what was known about its transmit when the
  /// failure struck. Null for calls that transmit nothing to a vehicle.
  final OpenPortTransmitOutcome? transmit;

  /// The absolute exchange deadline had passed when this fault was delivered.
  final bool deadlineExpired;

  const OpenPortException(
    this.kind,
    this.reason, {
    this.closureCause,
    this.adapterErrorCode,
    this.transmit,
    this.deadlineExpired = false,
  });

  /// True when bytes of a vehicle-bound transmit may have left before the
  /// failure. Such a request must not be repeated automatically.
  bool get possiblySent =>
      transmit == OpenPortTransmitOutcome.unknownPossiblySent ||
      transmit == OpenPortTransmitOutcome.acceptedWithIndication ||
      transmit == OpenPortTransmitOutcome.acceptedWithoutIndication;

  OpenPortAdapterError? get adapterError => adapterErrorCode == null
      ? null
      : OpenPortAdapterError.fromCode(adapterErrorCode!);

  @override
  String toString() =>
      'OpenPortException($kind, $reason'
      '${closureCause == null ? '' : ', $closureCause'}'
      '${adapterErrorCode == null ? '' : ', are $adapterErrorCode'}'
      '${transmit == null ? '' : ', $transmit'})';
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

  /// Neither id may be the functional id 0x7DF: flow control sent there
  /// reaches no ECU, so a segmented answer would stall without an error.
  OpenPortFlowControlPair({required this.requestId, required this.responseId}) {
    if (requestId < 0 || requestId > 0x7FF) {
      throw RangeError.range(requestId, 0, 0x7FF, 'requestId');
    }
    if (responseId < 0 || responseId > 0x7FF) {
      throw RangeError.range(responseId, 0, 0x7FF, 'responseId');
    }
    if (!OpenPortRequestPolicy.isPhysicalId(requestId)) {
      throw ArgumentError.value(requestId, 'requestId', 'functional id');
    }
    if (!OpenPortRequestPolicy.isPhysicalId(responseId)) {
      throw ArgumentError.value(responseId, 'responseId', 'functional id');
    }
    if (requestId == responseId) {
      throw ArgumentError.value(responseId, 'responseId', 'equals requestId');
    }
  }

  /// The eight pairs of the legislated-OBD ECUs: 0x7E0..0x7E7 answered from
  /// 0x7E8..0x7EF. A functional request needs all of them installed.
  static List<OpenPortFlowControlPair> legislatedObd() => [
    for (var i = 0; i < 8; i++)
      OpenPortFlowControlPair(requestId: 0x7E0 + i, responseId: 0x7E8 + i),
  ];

  @override
  bool operator ==(Object other) =>
      other is OpenPortFlowControlPair &&
      requestId == other.requestId &&
      responseId == other.responseId;

  @override
  int get hashCode => Object.hash(requestId, responseId);

  @override
  String toString() =>
      'OpenPortFlowControlPair('
      '0x${requestId.toRadixString(16)} <- 0x${responseId.toRadixString(16)})';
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
  String toString() =>
      'OpenPortMessage(0x${sourceId.toRadixString(16)}, '
      '${data.length} bytes)';
}

/// Why an exchange stopped.
enum OpenPortExchangeEnd {
  /// It never reached the point of collecting answers.
  notStarted,

  /// The one ECU that was asked answered.
  answered,

  /// The response window closed.
  windowClosed,

  /// The absolute deadline of the exchange passed first. Whatever was
  /// collected is incomplete by definition.
  deadlineExpired,
}

/// Result of [OpenPortAdapter.exchange].
final class OpenPortExchangeResult {
  final OpenPortTransmitOutcome transmit;

  /// The `are` code the cable answered the transmit with, for
  /// [OpenPortTransmitOutcome.adapterRejected].
  final int? adapterErrorCode;

  /// Stable detail for an outcome other than accepted.
  final String? reason;

  final OpenPortExchangeEnd end;

  /// Messages that answer the request (positive or negative response), from
  /// the ids it addressed, in arrival order.
  final List<OpenPortMessage> messages;

  /// "Response pending" messages seen, in arrival order.
  final List<OpenPortMessage> pendingMessages;

  /// Addressed ECUs still owing a final answer to an observed response-pending.
  final Set<int> pendingResponderIds;

  /// Addressed ECUs without a complete final answer when collection ended.
  final Set<int> unresolvedResponderIds;

  /// Complete messages from an addressed id that were not an answer to this
  /// request. They are not kept.
  final int mismatchedMessages;

  /// Messages this request would accept that an earlier request the same
  /// responder did not answer would accept too: they may be its late answer,
  /// so they are credited to no one. They are not kept.
  final int withheldMessages;

  /// Answers dropped because the exchange already held its maximum.
  final int messagesOverLimit;

  /// Messages from an addressed id that were announced or begun and did not
  /// complete intact (unfinished at the end, damaged, over the size cap).
  final int incompleteMessages;

  /// For [OpenPortTransmitOutcome.quarantined]: how long until the request
  /// may be sent.
  final Duration? retryAfter;

  OpenPortExchangeResult({
    required this.transmit,
    this.adapterErrorCode,
    this.reason,
    this.end = OpenPortExchangeEnd.notStarted,
    List<OpenPortMessage> messages = const [],
    List<OpenPortMessage> pendingMessages = const [],
    Iterable<int> pendingResponderIds = const [],
    Iterable<int> unresolvedResponderIds = const [],
    this.mismatchedMessages = 0,
    this.withheldMessages = 0,
    this.messagesOverLimit = 0,
    this.incompleteMessages = 0,
    this.retryAfter,
  }) : messages = List.unmodifiable(messages),
       pendingMessages = List.unmodifiable(pendingMessages),
       pendingResponderIds = Set.unmodifiable(pendingResponderIds),
       unresolvedResponderIds = Set.unmodifiable(unresolvedResponderIds);

  bool get wasAccepted =>
      transmit == OpenPortTransmitOutcome.acceptedWithIndication ||
      transmit == OpenPortTransmitOutcome.acceptedWithoutIndication;

  /// True only when the exchange ran its course and nothing at all came back
  /// from the ids it addressed: no answer, no pending, no mismatch, nothing
  /// broken or dropped. Only this is silence.
  bool get wasSilent =>
      wasAccepted &&
      end == OpenPortExchangeEnd.windowClosed &&
      messages.isEmpty &&
      pendingMessages.isEmpty &&
      mismatchedMessages == 0 &&
      withheldMessages == 0 &&
      messagesOverLimit == 0 &&
      incompleteMessages == 0;

  OpenPortAdapterError? get adapterError => adapterErrorCode == null
      ? null
      : OpenPortAdapterError.fromCode(adapterErrorCode!);

  @override
  String toString() =>
      'OpenPortExchangeResult($transmit, ${end.name}, '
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

  /// Replies whose number is absent or not the waiting command's, and
  /// replies of a kind this driver never asks for.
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

  /// Frames from an id the running exchange did not ask for, or that no
  /// filter of this session admits.
  int framesFromUnexpectedId = 0;

  /// Frames too short for a timestamp and an id, with an impossible
  /// combination of START and END, or with a chunk size the cable does not
  /// produce.
  int framesMalformed = 0;

  /// Frames carrying a status bit this driver does not handle (29-bit id,
  /// extended addressing, the unknown 0x08, the unassigned 0x01).
  int framesUnsupportedStatus = 0;

  /// Loopback echoes.
  int loopbackFrames = 0;

  /// Transmit indications seen, matching or not.
  int transmitIndications = 0;

  /// Orphan chunks and frames discarded while draining a stale, damaged or
  /// over-limit transfer.
  int chunksWithoutAnnouncement = 0;

  /// Messages dropped because they would exceed a source or channel byte cap.
  int messagesOverCap = 0;

  /// Answers dropped because the exchange already held its maximum.
  int messagesOverLimit = 0;

  /// Complete messages that were not an answer to the running request.
  int messagesMismatched = 0;

  /// Messages the running request would accept that may be the late answer
  /// to an earlier unanswered request, credited to no one.
  int messagesWithheld = 0;

  /// Announced messages that never completed.
  int incompleteMessages = 0;

  /// Exchanges refused because a responder was quarantined.
  int exchangesQuarantined = 0;

  static int _bump(int value, [int by = 1]) =>
      value >= _ceiling - by ? _ceiling : value + by;
}

final class _CommandOutcome {
  final OpenPortAsciiReply? reply;
  final OpenPortException? failure;
  final bool timedOut;
  final PipeWriteDisposition? refusal;

  /// Set when nothing was written and neither the pipe nor the cable is at
  /// fault (see [OpenPortTransmitOutcome.notSent]).
  final String? withheld;

  /// Whether the pipe reported the command as written. False while unknown.
  final bool written;

  const _CommandOutcome.reply(OpenPortAsciiReply this.reply)
    : failure = null,
      timedOut = false,
      refusal = null,
      withheld = null,
      written = true;

  const _CommandOutcome.failed(
    OpenPortException this.failure, {
    required this.written,
  }) : reply = null,
       timedOut = false,
       refusal = null,
       withheld = null;

  const _CommandOutcome.timedOut()
    : reply = null,
      failure = null,
      timedOut = true,
      refusal = null,
      withheld = null,
      written = true;

  const _CommandOutcome.refused(PipeWriteDisposition this.refusal)
    : reply = null,
      failure = null,
      timedOut = false,
      withheld = null,
      written = false;

  const _CommandOutcome.withheld(String this.withheld)
    : reply = null,
      failure = null,
      timedOut = false,
      refusal = PipeWriteDisposition.provenNotWritten,
      written = false;
}

final class _PendingCommand {
  final int? sequence;
  final _Exchange? exchange;
  final Completer<_CommandOutcome> completer = Completer<_CommandOutcome>();
  OpenPortTimer? timer;

  /// Set synchronously when the waiter is settled, so the code that awaits
  /// the write can tell what happened meanwhile.
  OpenPortAsciiReply? earlyReply;
  OpenPortException? earlyFailure;

  _PendingCommand(this.sequence, this.exchange);

  void settle(_CommandOutcome outcome) {
    timer?.cancel();
    timer = null;
    if (!completer.isCompleted) completer.complete(outcome);
  }
}

final class _Assembly {
  final BytesBuilder bytes = BytesBuilder(copy: true);
  int chunks = 0;
}

final class _Exchange {
  final OpenPortAdmittedRequest request;
  final Duration responseWindow;
  final int hardDeadlineMicros;
  final Map<int, _Assembly> assemblies = {};
  final Set<int> overflowedSources = {};
  final List<OpenPortMessage> messages = [];
  final List<OpenPortMessage> pendingMessages = [];
  final Set<int> answered = {};

  /// The reservations live when this request was admitted, per responder.
  /// They hold for the whole exchange, whatever the clock says when a
  /// message is read (r11 row 2).
  final Map<int, List<_Reservation>> heldAtAdmission = {};

  /// Ids still being discarded through the END of an earlier message when
  /// this request's window opened. The first frame that flag consumes may
  /// be this request's answer, so it makes the exchange incomplete, once.
  final Set<int> flaggedAtAdmission = {};
  final Map<int, int> lastPendingMicros = {};
  final Completer<OpenPortException?> done = Completer<OpenPortException?>();
  OpenPortTimer? timer;
  bool acked = false;
  int windowDeadlineMicros = 0;
  bool transmitIndicated = false;
  bool finished = false;
  OpenPortExchangeEnd end = OpenPortExchangeEnd.notStarted;
  int extensions = 0;
  int mismatched = 0;
  int withheld = 0;
  int overLimit = 0;
  int incomplete = 0;

  _Exchange({
    required this.request,
    required this.responseWindow,
    required this.hardDeadlineMicros,
  });

  // At most one assembly per installed filter (at most ten).
  int get bufferedAssemblyBytes => assemblies.values.fold<int>(
    0,
    (sum, assembly) => sum + assembly.bytes.length,
  );

  OpenPortTransmitOutcome get acceptedOutcome => transmitIndicated
      ? OpenPortTransmitOutcome.acceptedWithIndication
      : OpenPortTransmitOutcome.acceptedWithoutIndication;
}

/// What the ECUs on a bus may still send. It is kept with the process number
/// pool, for every opening and every pipe that shares it: nothing on the
/// wire tells two openings of one cable, or two buses, apart, so an answer
/// an ECU still owes may arrive on any of them. Nothing in it is released
/// early, so an answer on one bus can never clear what another bus owes.
///
/// What the cable has already sent belongs to one opening only and is kept
/// by the adapter ([OpenPortAdapter._discardThroughEnd]): a new opening's
/// numbered `atz` and `ata` are answered after everything the cable sent
/// before them, and both close every channel (PROTOCOL.md sections 2 to 4).
///
/// An expiry is always read on the clock that created it; scheduler origins
/// can differ. Each map is bounded by the 11-bit responder space.
final class _ResponderHistory {
  final active = <int>{};
  final guards = <int, ({OpenPortScheduler clock, int until})>{};

  /// Per responder, the requests it did not answer whose answers may still
  /// come, each until [OpenPortAdapter.replyLifetime] after its exchange.
  final reservations = <int, List<_Reservation>>{};
}

/// A request a responder did not answer, holding the replies it would
/// accept until [until].
final class _Reservation {
  _Reservation(this.request, this.clock, this.until);

  final OpenPortAdmittedRequest request;
  final OpenPortScheduler clock;
  final int until;

  int get remainingMicros => until - clock.nowMicros();
}

/// A pipe that can withdraw writes it has accepted and not yet begun to
/// transfer (the USB pipe, whose native writer queues). Defined here, where
/// it is used.
abstract interface class OpenPortWithdrawableWrites {
  /// Every write handed over before this call that has not begun its first
  /// transfer is answered as proven not written, reason `revoked`. Completes
  /// once the pipe confirms that none of them can begin.
  Future<void> withdrawQueuedWrites();
}

/// A pipe that knows whether the cable was last held by another engine of
/// this process, whose reply history this isolate does not see (r13 item 5).
abstract interface class OpenPortOwnerHandoff {
  bool get afterOtherOwner;
}

/// One session with an OpenPort 2.0.
///
/// Calls are not queued: a second call while one is in flight fails with
/// [OpenPortFailureKind.busy]. Nothing is ever sent twice.
final class OpenPortAdapter {
  static const int _channel = OpenPortChannel.iso15765;
  static const String _identityPrefix = 'main code version : ';
  static const String _streamErrorReason = 'incoming_stream_error';

  /// The shortest write timeout the pipes accept: both refuse less than a
  /// millisecond (openport_usb_platform.dart, network_openport.dart). A
  /// write is never handed less: with less left, nothing is written.
  static const Duration minimumWriteTimeout = Duration(milliseconds: 1);

  /// How long a request that went unanswered holds the replies it would
  /// accept: ISO 15765-4's P2*CAN maximum, 5,000 ms, the longest an ECU may
  /// take to answer after a response-pending notice. A floor that no
  /// [OpenPortLimits] value shortens. That no answer comes later is assumed,
  /// not measured.
  static const Duration replyLifetime = Duration(seconds: 5);

  final AdapterBytePipe _pipe;
  final OpenPortScheduler _scheduler;
  final OpenPortLimits limits;
  final OpenPortCounters counters = OpenPortCounters();
  final OpenPortSequencer _sequencer;
  final OpenPortWireParser _parser;
  final StreamController<OpenPortStage> _stageChanges =
      StreamController<OpenPortStage>.broadcast();

  StreamSubscription<Uint8List>? _subscription;
  Completer<void>? _inputDrained;
  static const _inputSliceBytes = 4096;
  OpenPortStage _stage = OpenPortStage.pipeOpen;
  OpenPortException? _fault;
  final _ended = Completer<void>();

  /// Completes at the first terminal fault or owner close.
  Future<void> get ended => _ended.future;
  _PendingCommand? _pending;
  _Exchange? _exchange;
  bool _busy = false;
  Future<OpenPortCloseOutcome>? _closeFuture;
  bool _cableChannelMayBeOpen = false;
  String? _firmwareVersion;
  List<OpenPortFlowControlPair> _pairs = const [];
  Set<int> _responderIds = const {};
  // On this pipe's ISO 15765 channel, keep one flag per source whose
  // remaining chunks belong to an old or damaged message. Retain no bytes.
  final Set<int> _discardThroughEnd = {};

  static final _histories = Expando<_ResponderHistory>();
  late final _ResponderHistory _history = _histories[_sequencer] ??=
      _ResponderHistory();
  // A different live pipe cannot release this pipe's unanswered number.
  final Set<int> _lateNumbers = {};
  // The pool's identify lease: the [ended] completer of the opening whose
  // `ati` is still owed an `ari`.
  static final _identifying = Expando<Completer<void>>();

  static final _processNumbers = OpenPortSequencer(
    first: 256 + DateTime.now().millisecondsSinceEpoch % 65280,
  );

  /// Whether an opening on [_processNumbers] has discarded one reply
  /// lifetime of input since this process started. Not persisted: a new
  /// process cannot know what was owed before it (r11 row 4).
  static bool _processHistoryKnown = false;

  OpenPortAdapter({
    required AdapterBytePipe pipe,
    required OpenPortScheduler scheduler,
    OpenPortLimits limits = const OpenPortLimits(),
  }) : this._(
         pipe: pipe,
         scheduler: scheduler,
         limits: limits,
         sequencer: _processNumbers,
       );

  /// Isolates deterministic fixture numbers from live command leases.
  OpenPortAdapter.forTesting({
    required AdapterBytePipe pipe,
    required OpenPortScheduler scheduler,
    OpenPortLimits limits = const OpenPortLimits(),
    required OpenPortSequencer sequencer,
  }) : this._(
         pipe: pipe,
         scheduler: scheduler,
         limits: limits,
         sequencer: sequencer,
       );

  OpenPortAdapter._({
    required this._pipe,
    required this._scheduler,
    required this.limits,
    required this._sequencer,
  }) : _parser = OpenPortWireParser(maxLineLength: limits.maxLineLength) {
    if (limits.maxMessageBytes < 1 || limits.maxMessageBytes > 4095) {
      throw RangeError.range(
        limits.maxMessageBytes,
        1,
        4095,
        'maxMessageBytes',
      );
    }
    if (limits.maxFilters < 1 || limits.maxFilters > 10) {
      throw RangeError.range(limits.maxFilters, 1, 10, 'maxFilters');
    }
    if (limits.maxBufferedAssemblyBytes < 1) {
      throw RangeError.range(
        limits.maxBufferedAssemblyBytes,
        1,
        null,
        'maxBufferedAssemblyBytes',
      );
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
    if (limits.staleAnswerGuard <= Duration.zero) {
      throw ArgumentError.value(limits.staleAnswerGuard, 'staleAnswerGuard');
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

  /// Stage transitions. Delivered asynchronously, so a listener can call
  /// back into the session without re-entering the transition it observes.
  Stream<OpenPortStage> get stageChanges => _stageChanges.stream;

  /// Firmware version reported by `ati`, once identified.
  String? get firmwareVersion => _firmwareVersion;

  /// The terminal failure of the session, when there is one.
  OpenPortException? get fault => _fault;

  /// Flow-control pairs whose filters the cable acknowledged.
  List<OpenPortFlowControlPair> get flowControlPairs => _pairs;

  /// Ids the channel can receive from.
  Set<int> get responderIds => _responderIds;

  bool get isChannelOpen =>
      _fault == null &&
      _closeFuture == null &&
      _pipe.isOpen &&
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

  /// How long until [responderId] may be addressed again; zero when it may.
  Duration quarantineRemaining(int responderId) {
    final guard = _history.guards[responderId];
    if (guard == null) return Duration.zero;
    final remaining = guard.until - guard.clock.nowMicros();
    return remaining > 0 ? Duration(microseconds: remaining) : Duration.zero;
  }

  /// Completes once [duration] has passed on this session's clock, the clock
  /// [OpenPortExchangeResult.retryAfter] is counted on. Sends nothing.
  Future<void> delay(Duration duration) {
    final done = Completer<void>();
    _scheduler.schedule(duration, done.complete);
    return done.future;
  }

  /// Whether a large inbound chunk is still being dispatched in slices. An
  /// exchange is refused as busy until it is not. False once the session
  /// failed: the slicer then stops on its next turn, and an exchange gets
  /// the failure instead of a wait.
  bool get inputPending => _inputDrained != null && _fault == null;

  /// Waits until no inbound chunk is being dispatched in slices, for at most
  /// [within] on this session's clock. Returns how long it waited, or null
  /// when [within] passed first. Sends nothing.
  Future<Duration?> settleInput(Duration within) async {
    final start = _scheduler.nowMicros();
    final deadline = start + within.inMicroseconds;
    while (_inputDrained != null && _fault == null) {
      if (_scheduler.nowMicros() >= deadline) return null;
      await _waitForInput(deadline);
    }
    return Duration(microseconds: _scheduler.nowMicros() - start);
  }

  /// The live reservations [responderId] holds. Read at admission only:
  /// an exchange keeps what was live then until it ends (r11 row 2).
  Iterable<_Reservation> _reservations(int responderId) =>
      (_history.reservations[responderId] ?? const <_Reservation>[]).where(
        (reservation) => reservation.remainingMicros > 0,
      );

  /// How long until no responder [request] addresses holds a reply it would
  /// accept. A reply is never tagged with its request: `7F <sid> <nrc>`
  /// names only the service and answers any request of it (the judge in
  /// openport_request.dart), so two requests of one service can share a
  /// reply, and two of different services never can.
  Duration _reservedFor(OpenPortAdmittedRequest request) {
    var longest = 0;
    for (final id in request.responderIds) {
      for (final reservation in _reservations(id)) {
        final left = reservation.remainingMicros;
        if (reservation.request.bytes[0] == request.bytes[0] &&
            left > longest) {
          longest = left;
        }
      }
    }
    return Duration(microseconds: longest);
  }

  /// [request] may have reached [responderId], which did not answer: the
  /// replies it would accept are held for it until [replyLifetime] has
  /// passed, or longer if a limit is longer. Nothing releases them sooner.
  void _reserve(int responderId, OpenPortAdmittedRequest request) {
    var lifetime = replyLifetime;
    if (limits.pendingResponseWindow > lifetime) {
      lifetime = limits.pendingResponseWindow;
    }
    if (limits.staleAnswerGuard > lifetime) lifetime = limits.staleAnswerGuard;
    final held = _history.reservations[responderId] ??= [];
    held.removeWhere((reservation) => reservation.remainingMicros <= 0);
    held.add(
      _Reservation(
        request,
        _scheduler,
        _scheduler.nowMicros() + lifetime.inMicroseconds,
      ),
    );
  }

  /// Withdraws the read this session is about to transmit, whatever it
  /// carries, if its write has not begun its first transfer, on a pipe that
  /// can withdraw queued writes (r11 row 6). The owning link calls this when
  /// the grant it was admitted under is revoked. Completes once the pipe has
  /// confirmed that the write cannot begin, or has released the cable; null
  /// when there is nothing to withdraw. A withdrawn read ends as
  /// [OpenPortTransmitOutcome.notSent].
  Future<void>? withdrawTransmit() {
    final exchange = _exchange;
    final pipe = _pipe;
    if (exchange == null ||
        exchange.acked ||
        pipe is! OpenPortWithdrawableWrites) {
      return null;
    }
    return (pipe as OpenPortWithdrawableWrites).withdrawQueuedWrites();
  }

  // ---- inbound -----------------------------------------------------------

  void _onBytes(Uint8List chunk) {
    if (_fault != null) return;
    if (chunk.length <= _inputSliceBytes) {
      _parser.addTo(chunk, _onEvent);
      return;
    }
    // Retain one incoming chunk. The subscription keeps subsequent chunks in
    // order while this one yields to the event loop between bounded slices.
    final subscription = _subscription;
    final drained = _inputDrained = Completer<void>();
    subscription?.pause();
    var offset = 0;
    void consume() {
      if (_fault == null) {
        final end = (offset + _inputSliceBytes).clamp(0, chunk.length);
        _parser.addTo(Uint8List.sublistView(chunk, offset, end), _onEvent);
        offset = end;
      }
      if (offset < chunk.length && _fault == null) {
        Timer.run(consume);
      } else {
        _inputDrained = null;
        subscription?.resume();
        drained.complete();
      }
    }

    consume();
  }

  // A coalesced tail can contain a terminal fault. Do not start a dependent
  // handshake step or deliver success before that tail has been dispatched.
  Future<void> _waitForInput(int? deadlineMicros) async {
    final drained = _inputDrained;
    if (drained == null) return;
    if (deadlineMicros == null) {
      await drained.future;
      return;
    }
    final left = deadlineMicros - _scheduler.nowMicros();
    if (left <= 0) return;
    final expired = Completer<void>();
    final timer = _scheduler.schedule(
      Duration(microseconds: left),
      expired.complete,
    );
    try {
      await Future.any([drained.future, expired.future]);
    } finally {
      timer.cancel();
    }
  }

  void _onEvent(OpenPortInbound event) {
    if (_fault != null) return;
    switch (event) {
      case OpenPortAsciiReply():
        _onReply(event);
      case OpenPortMessageFrame():
        _onFrame(event);
      case OpenPortJunk():
        counters.junkEvents = OpenPortCounters._bump(counters.junkEvents);
        counters.junkBytes = OpenPortCounters._bump(
          counters.junkBytes,
          event.byteCount,
        );
    }
  }

  void _onStreamError(Object error, StackTrace stackTrace) {
    // The stream failing is not the pipe saying why it closed. The cause is
    // left open so that the pipe's own closure can still name it.
    _failSession(
      const OpenPortException(
        OpenPortFailureKind.pipeClosed,
        _streamErrorReason,
      ),
    );
  }

  void _onPipeClosed(PipeClosure closure) {
    final authoritative = OpenPortException(
      OpenPortFailureKind.pipeClosed,
      'pipe_closed',
      closureCause: closure.cause,
    );
    final current = _fault;
    if (current != null &&
        current.kind == OpenPortFailureKind.pipeClosed &&
        current.closureCause == null) {
      // A stream error got there first; the pipe's word replaces the guess.
      _fault = authoritative;
      _setStage(OpenPortStage.closed);
      return;
    }
    _failSession(authoritative);
  }

  /// Ends the session: every waiting call fails with [fault] and so does
  /// every later one. The first fault wins; a later one adds nothing true.
  void _failSession(OpenPortException fault) {
    _fault ??= fault;
    if (!_ended.isCompleted) _ended.complete();
    _cancelWaiters(_fault!);
    // What this opening's cable left unfinished ends with it: a later
    // opening's numbered `atz` and `ata` close every channel and are
    // answered after it (DEV-1 P1). Only what the ECUs owe outlives it.
    if (_fault!.kind == OpenPortFailureKind.pipeClosed) {
      _setStage(OpenPortStage.closed);
    }
  }

  /// Settles whoever is waiting and cancels their timers. Runs even when a
  /// fault already existed, so nothing armed after it can outlive a release.
  void _cancelWaiters(OpenPortException fault) {
    final pending = _pending;
    _pending = null;
    if (pending != null) {
      pending.earlyFailure = fault;
      pending.settle(_CommandOutcome.failed(fault, written: false));
    }
    final exchange = _exchange;
    if (exchange != null) {
      _finishExchange(exchange, exchange.end, failure: fault);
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
        const OpenPortException(OpenPortFailureKind.syncLost, 'raw_tail_reply'),
      );
      return;
    }
    if (reply.kind == OpenPortReplyKind.kLineInitResult ||
        reply.kind == OpenPortReplyKind.periodicStarted) {
      // Answers to verbs this driver cannot send. Whatever number such a
      // line carries, it is nobody's reply here.
      counters.repliesWrongSequence = OpenPortCounters._bump(
        counters.repliesWrongSequence,
      );
      return;
    }
    final pending = _pending;
    if (reply.kind == OpenPortReplyKind.info &&
        identical(_identifying[_sequencer], _ended)) {
      _identifying[_sequencer] = null;
    }
    if (pending == null) {
      counters.repliesWithoutWaiter = OpenPortCounters._bump(
        counters.repliesWithoutWaiter,
      );
      final late = reply.sequence;
      if (late != null &&
          reply.kind != OpenPortReplyKind.info &&
          late >= OpenPortCommand.minSequence &&
          late <= OpenPortCommand.maxSequence) {
        // The answer a timed-out command was still owed: its number is free.
        if (_lateNumbers.remove(late)) _sequencer.resolve(late);
      }
      return;
    }
    final bool matches;
    if (pending.sequence == null) {
      // Only `ati` is unnumbered, and only an `ari` answers it.
      matches = reply.kind == OpenPortReplyKind.info;
    } else {
      // A numbered command is answered `are <code> <number>` (PROTOCOL.md
      // section 3, `atg6 127 9 -> are 1 9`; section 4, `are 9 <number>`).
      // The parser cannot tell a lone `are` tail from a detail; the waiting
      // command can: a tail equal to its own number, never below 256, is
      // that number, as in op_device.c stash_reply. Any other lone tail
      // stays evidence only (round-1 finding 15).
      matches =
          reply.kind != OpenPortReplyKind.info &&
          (reply.sequence == pending.sequence ||
              (reply.kind == OpenPortReplyKind.error &&
                  reply.trailing.length == 1 &&
                  reply.trailing.single == pending.sequence));
    }
    if (!matches) {
      counters.repliesWrongSequence = OpenPortCounters._bump(
        counters.repliesWrongSequence,
      );
      final late = reply.sequence;
      if (late != null &&
          reply.kind != OpenPortReplyKind.info &&
          late >= OpenPortCommand.minSequence &&
          late <= OpenPortCommand.maxSequence) {
        if (_lateNumbers.remove(late)) _sequencer.resolve(late);
      }
      return;
    }
    _pending = null;
    pending.earlyReply = reply;
    final exchange = pending.exchange;
    if (exchange != null &&
        identical(exchange, _exchange) &&
        reply.kind == OpenPortReplyKind.ok) {
      _startCollecting(exchange);
    }
    pending.settle(_CommandOutcome.reply(reply));
  }

  void _startCollecting(_Exchange exchange) {
    // A START that arrived between admission and this `aro` has set its
    // flag too; the window opens with every flag of now (r13 item 3).
    exchange.flaggedAtAdmission
      ..clear()
      ..addAll(exchange.request.responderIds.where(_discardThroughEnd.contains));
    exchange.acked = true;
    _armWindow(exchange, exchange.responseWindow);
  }

  /// Arms the timer for whichever comes first, the end of [window] or the
  /// exchange's absolute deadline, and remembers which.
  void _armWindow(_Exchange exchange, Duration window) {
    exchange.timer?.cancel();
    exchange.timer = null;
    final now = _scheduler.nowMicros();
    final untilDeadline = exchange.hardDeadlineMicros - now;
    if (untilDeadline <= 0) {
      _finishExchange(exchange, OpenPortExchangeEnd.deadlineExpired);
      return;
    }
    final windowMicros = window.inMicroseconds;
    final byDeadline = untilDeadline <= windowMicros;
    exchange.windowDeadlineMicros = now + windowMicros;
    exchange.timer = _scheduler.schedule(
      Duration(microseconds: byDeadline ? untilDeadline : windowMicros),
      () => _finishExchange(
        exchange,
        byDeadline
            ? OpenPortExchangeEnd.deadlineExpired
            : OpenPortExchangeEnd.windowClosed,
      ),
    );
  }

  void _finishExchange(
    _Exchange exchange,
    OpenPortExchangeEnd end, {
    OpenPortException? failure,
  }) {
    if (exchange.finished) return;
    exchange.finished = true;
    exchange.end = end;
    if (_inputDrained != null &&
        (end == OpenPortExchangeEnd.windowClosed ||
            end == OpenPortExchangeEnd.deadlineExpired)) {
      // Bytes that came within the window are still being sliced; whatever
      // they hold can no longer be placed (r13 item 4).
      exchange.incomplete = OpenPortCounters._bump(exchange.incomplete);
    }
    exchange.timer?.cancel();
    exchange.timer = null;
    if (identical(_exchange, exchange)) _exchange = null;
    for (final id in exchange.assemblies.keys) {
      // Its remaining chunks, END included, belong to no later request.
      _discardThroughEnd.add(id);
      exchange.incomplete = OpenPortCounters._bump(exchange.incomplete);
      counters.incompleteMessages = OpenPortCounters._bump(
        counters.incompleteMessages,
      );
    }
    exchange.assemblies.clear();
    if (!exchange.done.isCompleted) exchange.done.complete(failure);
  }

  /// Bars every addressed responder that has not answered from being
  /// addressed again until its answer can no longer be on its way.
  void _quarantineUnanswered(_Exchange exchange) {
    final guardEnd =
        _scheduler.nowMicros() + limits.staleAnswerGuard.inMicroseconds;
    final pendingWindow = limits.pendingResponseWindow.inMicroseconds;
    for (final id in exchange.request.responderIds) {
      // Every responder without a credited final answer is reserved. A
      // START is not proof of this request's answer (r13 item 1).
      if (exchange.answered.contains(id)) {
        // It answered; unless it then began a message that is not ours.
        if (!_discardThroughEnd.contains(id)) continue;
      }
      final lastPending = exchange.lastPendingMicros[id];
      final pendingEnd = (lastPending ?? -pendingWindow) + pendingWindow;
      _quarantine(id, pendingEnd > guardEnd ? pendingEnd : guardEnd);
      _reserve(id, exchange.request);
    }
  }

  void _quarantine(int id, int untilMicros) {
    final remaining = untilMicros - _scheduler.nowMicros();
    if (remaining > quarantineRemaining(id).inMicroseconds) {
      _history.guards[id] = (clock: _scheduler, until: untilMicros);
    }
  }

  void _onFrame(OpenPortMessageFrame frame) {
    if (frame.channel != _channel) {
      counters.framesOnOtherChannel = OpenPortCounters._bump(
        counters.framesOnOtherChannel,
      );
      return;
    }
    final status = frame.status;
    final payload = frame.payload;
    if (status.isLoopback) {
      counters.loopbackFrames = OpenPortCounters._bump(counters.loopbackFrames);
      return;
    }
    var exchange = _exchange;
    if (exchange != null && (!exchange.acked || exchange.finished)) {
      exchange = null;
    }
    if (exchange != null &&
        _scheduler.nowMicros() >= exchange.hardDeadlineMicros) {
      // The deadline has passed even if its timer has not fired yet. A frame
      // that arrives now is too late to count.
      _finishExchange(exchange, OpenPortExchangeEnd.deadlineExpired);
      exchange = null;
    }
    if (exchange != null &&
        _scheduler.nowMicros() >= exchange.windowDeadlineMicros) {
      _finishExchange(exchange, OpenPortExchangeEnd.windowClosed);
      exchange = null;
    }
    if (status.isTransmitIndication) {
      counters.transmitIndications = OpenPortCounters._bump(
        counters.transmitIndications,
      );
      if (exchange != null &&
          status.value == 0x10 &&
          frame.timestampMicros != null &&
          payload.length == 4 &&
          _readId(payload) == exchange.request.requestId) {
        exchange.transmitIndicated = true;
      }
      return;
    }
    if (status.is29BitId ||
        status.isExtendedAddressing ||
        status.hasUnknownBit08 ||
        status.hasUnassignedBit01) {
      counters.framesUnsupportedStatus = OpenPortCounters._bump(
        counters.framesUnsupportedStatus,
      );
      return;
    }
    final timestamp = frame.timestampMicros;
    if (timestamp == null || payload.length < 4) {
      counters.framesMalformed = OpenPortCounters._bump(
        counters.framesMalformed,
      );
      // Whose it was cannot be told, so it may have been the answer
      // (r13 item 2).
      if (exchange != null) {
        exchange.incomplete = OpenPortCounters._bump(exchange.incomplete);
      }
      return;
    }
    final id = _readId(payload);
    // Until filters are published, queued frames can still announce or end
    // old transfers. Only a discard flag can be retained per physical 11-bit
    // id. Once installed, the filters further bound this to their sources.
    final knownSource = _responderIds.isEmpty
        ? OpenPortRequestPolicy.isPhysicalId(id)
        : _responderIds.contains(id);
    if (!knownSource) {
      counters.framesFromUnexpectedId = OpenPortCounters._bump(
        counters.framesFromUnexpectedId,
      );
      return;
    }
    final dataLength = payload.length - 4;
    final announcement = status.isStart && !status.isEnd && dataLength == 0;

    if (exchange == null || !exchange.request.responderIds.contains(id)) {
      // Nothing on the wire ties a frame to a request. The only ordering the
      // cable offers is that an answer follows the `aro` of its own request,
      // so anything outside that belongs to an earlier request or to nobody.
      // Its segmentation is still followed, so that the rest of a message
      // that starts here is not mistaken for data later.
      if (exchange == null) {
        counters.framesOutsideExchange = OpenPortCounters._bump(
          counters.framesOutsideExchange,
        );
      } else {
        counters.framesFromUnexpectedId = OpenPortCounters._bump(
          counters.framesFromUnexpectedId,
        );
      }
      _discardFrame(id, status);
      return;
    }

    if (_discardThroughEnd.contains(id) ||
        exchange.overflowedSources.contains(id)) {
      // Follow even a quarantined source's START/END across the next boundary.
      counters.chunksWithoutAnnouncement = OpenPortCounters._bump(
        counters.chunksWithoutAnnouncement,
      );
      if (exchange.flaggedAtAdmission.remove(id)) {
        // An earlier message from this id never ended here. Whether this
        // frame ends it or answers this request cannot be told, so the
        // exchange is incomplete, never silent.
        exchange.incomplete = OpenPortCounters._bump(exchange.incomplete);
      }
      _discardFrame(id, status);
      return;
    }

    if (status.isStart) {
      // An announcement carries the id and nothing else, and START with END
      // was never seen on a cable (PROTOCOL.md section 7.3).
      if (!announcement) {
        counters.framesMalformed = OpenPortCounters._bump(
          counters.framesMalformed,
        );
        _dropAssembly(exchange, id, throughEnd: !status.isEnd);
        return;
      }
      if (exchange.assemblies.containsKey(id)) {
        exchange.incomplete = OpenPortCounters._bump(exchange.incomplete);
        counters.incompleteMessages = OpenPortCounters._bump(
          counters.incompleteMessages,
        );
      }
      exchange.assemblies[id] = _Assembly();
      return;
    }

    final assembly = exchange.assemblies[id];
    if (assembly == null) {
      if (!status.isEnd) {
        // A middle chunk of a message whose announcement was not seen.
        counters.chunksWithoutAnnouncement = OpenPortCounters._bump(
          counters.chunksWithoutAnnouncement,
        );
        exchange.incomplete = OpenPortCounters._bump(exchange.incomplete);
        _discardThroughEnd.add(id);
        return;
      }
      if (dataLength < 1) {
        exchange.incomplete = OpenPortCounters._bump(exchange.incomplete);
        counters.framesMalformed = OpenPortCounters._bump(
          counters.framesMalformed,
        );
        return;
      }
      if (dataLength > limits.maxMessageBytes) {
        _assemblyOverflow(exchange, id, throughEnd: false);
      } else if (dataLength <= 7) {
        // PROTOCOL section 7.3: the END is the whole single-frame message.
        _complete(exchange, id, Uint8List.sublistView(payload, 4), timestamp);
      } else {
        // A longer END needed an announcement.
        counters.chunksWithoutAnnouncement = OpenPortCounters._bump(
          counters.chunksWithoutAnnouncement,
        );
        exchange.incomplete = OpenPortCounters._bump(exchange.incomplete);
      }
      return;
    }

    // The cable delivers a segmented message as a first chunk of 69 data
    // bytes and further chunks of 70, the last one shorter or equal
    // (PROTOCOL.md section 7.6). A message of 8..69 bytes is one chunk. Any
    // other size is not something the cable produced intact.
    final bool sizeOk;
    if (assembly.chunks == 0) {
      // An announced message is segmented: eight bytes or more (r13 item 2).
      sizeOk = status.isEnd
          ? dataLength >= 8 && dataLength <= 69
          : dataLength == 69;
    } else {
      sizeOk = status.isEnd
          ? dataLength >= 1 && dataLength <= 70
          : dataLength == 70;
    }
    if (!sizeOk) {
      counters.framesMalformed = OpenPortCounters._bump(
        counters.framesMalformed,
      );
      _dropAssembly(exchange, id, throughEnd: !status.isEnd);
      return;
    }
    if (assembly.bytes.length + dataLength > limits.maxMessageBytes ||
        exchange.bufferedAssemblyBytes + dataLength >
            limits.maxBufferedAssemblyBytes) {
      _assemblyOverflow(exchange, id, throughEnd: !status.isEnd);
      return;
    }
    assembly.bytes.add(Uint8List.sublistView(payload, 4));
    assembly.chunks += 1;
    if (status.isEnd) {
      exchange.assemblies.remove(id);
      _complete(exchange, id, assembly.bytes.takeBytes(), timestamp);
    }
  }

  /// Remember an unfinished transfer without retaining payload bytes.
  void _discardFrame(int id, OpenPortFrameStatus status) {
    if (status.isEnd && !status.isStart) {
      _discardThroughEnd.remove(id);
    } else {
      _discardThroughEnd.add(id);
    }
  }

  void _assemblyOverflow(
    _Exchange exchange,
    int id, {
    required bool throughEnd,
  }) {
    counters.messagesOverCap = OpenPortCounters._bump(counters.messagesOverCap);
    _dropAssembly(exchange, id, throughEnd: throughEnd);
    exchange.overflowedSources.add(id);
    exchange.answered.remove(id);
    _quarantine(
      id,
      _scheduler.nowMicros() + limits.staleAnswerGuard.inMicroseconds,
    );
  }

  /// Gives up on what [id] is sending. With [throughEnd] its further chunks
  /// are discarded up to and including the END.
  void _dropAssembly(_Exchange exchange, int id, {required bool throughEnd}) {
    exchange.assemblies.remove(id);
    exchange.incomplete = OpenPortCounters._bump(exchange.incomplete);
    if (throughEnd) {
      _discardThroughEnd.add(id);
    } else {
      _discardThroughEnd.remove(id);
    }
  }

  static int _readId(Uint8List payload) =>
      (payload[0] << 24) | (payload[1] << 16) | (payload[2] << 8) | payload[3];

  /// A complete message from an addressed id. It is judged against the
  /// request before it is kept, counted or allowed to change the stage, so
  /// that unrelated messages can neither pose as the answer nor crowd it out.
  void _complete(_Exchange exchange, int id, Uint8List data, int timestamp) {
    final verdict = exchange.request.judge(data);
    if (verdict == OpenPortResponseVerdict.mismatch) {
      exchange.mismatched = OpenPortCounters._bump(exchange.mismatched);
      counters.messagesMismatched = OpenPortCounters._bump(
        counters.messagesMismatched,
      );
      return;
    }
    if ((exchange.heldAtAdmission[id] ?? const <_Reservation>[]).any(
      (reservation) =>
          reservation.request.judge(data) != OpenPortResponseVerdict.mismatch,
    )) {
      // An earlier request this responder did not answer would accept these
      // bytes too, and they carry nothing that says which request they
      // answer. They may be its late answer, so they are nobody's (Q1, Q2).
      // A request to one ECU never gets here: it waits until no such
      // request is held (see [exchange]).
      exchange.withheld = OpenPortCounters._bump(exchange.withheld);
      counters.messagesWithheld = OpenPortCounters._bump(
        counters.messagesWithheld,
      );
      return;
    }
    if (exchange.messages.length + exchange.pendingMessages.length >=
        limits.maxMessagesPerExchange) {
      exchange.overLimit = OpenPortCounters._bump(exchange.overLimit);
      counters.messagesOverLimit = OpenPortCounters._bump(
        counters.messagesOverLimit,
      );
      return;
    }
    final message = OpenPortMessage(
      sourceId: id,
      data: Uint8List.fromList(data),
      cableTimestampMicros: timestamp,
    );
    if (verdict == OpenPortResponseVerdict.pending) {
      exchange.answered.remove(id);
      exchange.pendingMessages.add(message);
      exchange.lastPendingMicros[id] = _scheduler.nowMicros();
      if (exchange.extensions < limits.maxWindowExtensions) {
        exchange.extensions += 1;
        _armWindow(exchange, limits.pendingResponseWindow);
      }
      return;
    }
    exchange.messages.add(message);
    exchange.answered.add(id);
    exchange.lastPendingMicros.remove(id);
    if (!exchange.request.isFunctional) {
      // One ECU was asked, and it has answered. A functional request keeps
      // listening: nothing says how many ECUs will answer.
      _finishExchange(exchange, OpenPortExchangeEnd.answered);
    }
  }

  // ---- command engine ----------------------------------------------------

  /// Sends one command and waits for the reply that echoes its number.
  ///
  /// The waiting state is registered before the write so that a reply
  /// delivered while the write is still returning finds its waiter. The
  /// command is written exactly once whatever happens. Three signals are
  /// reconciled afterwards: what the pipe said about the write, whether a
  /// reply arrived, and whether the session failed meanwhile.
  Future<_CommandOutcome> _run(
    OpenPortCommand command,
    Duration replyTimeout, {
    _Exchange? exchange,
    int? deadlineMicros,
  }) async {
    final outcome = await _issue(
      command,
      replyTimeout,
      exchange: exchange,
      deadlineMicros: deadlineMicros,
    );
    if (_inputDrained != null) await _waitForInput(deadlineMicros);
    return outcome;
  }

  Future<_CommandOutcome> _issue(
    OpenPortCommand command,
    Duration replyTimeout, {
    _Exchange? exchange,
    int? deadlineMicros,
  }) async {
    final fault = _fault;
    if (fault != null) {
      return _CommandOutcome.failed(fault, written: false);
    }
    // The bound is carried to the write as what is left of it now (Q5).
    // With less than the pipes accept, nothing is written: the time since
    // the link admitted the read is never made up by rounding up.
    final remaining = deadlineMicros == null
        ? null
        : deadlineMicros - _scheduler.nowMicros();
    if (remaining != null && remaining < minimumWriteTimeout.inMicroseconds) {
      return const _CommandOutcome.withheld('time_limit_before_transmission');
    }
    final sequence = command.sequence;
    if (sequence != null) {
      _sequencer.markUnresolved(sequence);
    } else {
      if (_identifying[_sequencer] != null) {
        throw const OpenPortException(
          OpenPortFailureKind.adapterDidNotIdentify,
          'identify_boundary_unproven',
        );
      }
      _identifying[_sequencer] = _ended;
    }
    final pending = _PendingCommand(sequence, exchange);
    _pending = pending;
    var writeTimeout = limits.writeTimeout;
    if (remaining != null && remaining < writeTimeout.inMicroseconds) {
      writeTimeout = Duration(microseconds: remaining);
    }
    PipeWriteResult result;
    try {
      if (deadlineMicros == null) {
        result = await _pipe.write(command.bytes, timeout: writeTimeout);
      } else {
        final bounded = Completer<PipeWriteResult>();
        const lateWrite = PipeWriteResult(
          disposition: PipeWriteDisposition.partialOrUnknown,
          bytesAccepted: 0,
          reason: 'write_timeout',
        );
        final cutoffMicros =
            _scheduler.nowMicros() + writeTimeout.inMicroseconds;
        final timeout = _scheduler.schedule(writeTimeout, () {
          if (!bounded.isCompleted) bounded.complete(lateWrite);
        });
        try {
          unawaited(
            _pipe
                .write(command.bytes, timeout: writeTimeout)
                .then(
                  (value) {
                    if (bounded.isCompleted) return;
                    // A success read after the cutoff, before its timer ran,
                    // is not taken as one (r13 item 6).
                    bounded.complete(
                      value.disposition == PipeWriteDisposition.written &&
                              _scheduler.nowMicros() >= cutoffMicros
                          ? lateWrite
                          : value,
                    );
                  },
                  onError: (Object error, StackTrace stack) {
                    if (!bounded.isCompleted) {
                      bounded.completeError(error, stack);
                    }
                  },
                ),
          );
          result = await bounded.future;
        } finally {
          timeout.cancel();
        }
      }
    } on Object {
      // A write that threw proves nothing about what left.
      result = const PipeWriteResult(
        disposition: PipeWriteDisposition.partialOrUnknown,
        bytesAccepted: 0,
        reason: 'write_threw',
      );
    }
    switch (result.disposition) {
      case PipeWriteDisposition.provenNotWritten:
        // No byte left, so no reply can be this command's, and nothing that
        // happened meanwhile can make it "possibly sent".
        if (identical(_pending, pending)) _pending = null;
        if (sequence != null) {
          _sequencer.resolve(sequence);
        } else if (identical(_identifying[_sequencer], _ended)) {
          // Only its own: once this opening ended, a newer one may already
          // hold the lease (P3).
          _identifying[_sequencer] = null;
        }
        if (pending.earlyReply != null) {
          counters.repliesWrongSequence = OpenPortCounters._bump(
            counters.repliesWrongSequence,
          );
        }
        pending.settle(
          const _CommandOutcome.refused(PipeWriteDisposition.provenNotWritten),
        );
        final failure = _fault;
        if (failure != null) {
          return _CommandOutcome.failed(failure, written: false);
        }
        if (exchange != null && result.reason == 'revoked') {
          // Withdrawn before its first transfer: its grant was revoked
          // (see [withdrawTransmit]).
          return const _CommandOutcome.withheld('write_revoked');
        }
        if (exchange != null &&
            result.reason == 'deadline_before_first_transfer') {
          // The pipe's own cutoff passed before the first transfer: a typed
          // no-write timeout, not a refused write (r11 row 7).
          return const _CommandOutcome.withheld(
            'time_limit_before_transmission',
          );
        }
        return const _CommandOutcome.refused(
          PipeWriteDisposition.provenNotWritten,
        );
      case PipeWriteDisposition.partialOrUnknown:
        if (identical(_pending, pending)) _pending = null;
        if (sequence != null) _lateNumbers.add(sequence);
        pending.settle(
          const _CommandOutcome.refused(PipeWriteDisposition.partialOrUnknown),
        );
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
        final reply = pending.earlyReply;
        if (reply != null) {
          if (sequence != null) _sequencer.resolve(sequence);
          return _CommandOutcome.reply(reply);
        }
        final failure = pending.earlyFailure;
        if (failure != null) {
          if (sequence != null) _lateNumbers.add(sequence);
          return _CommandOutcome.failed(failure, written: true);
        }
        var timeout = replyTimeout;
        if (deadlineMicros != null) {
          final remaining = deadlineMicros - _scheduler.nowMicros();
          if (remaining <= 0) {
            if (identical(_pending, pending)) _pending = null;
            if (sequence != null) _lateNumbers.add(sequence);
            pending.settle(const _CommandOutcome.timedOut());
            return const _CommandOutcome.timedOut();
          }
          if (remaining < timeout.inMicroseconds) {
            timeout = Duration(microseconds: remaining);
          }
        }
        pending.timer = _scheduler.schedule(timeout, () {
          if (identical(_pending, pending)) _pending = null;
          // Its reply may still come. Until it does, the number is not
          // handed out again.
          if (sequence != null) _lateNumbers.add(sequence);
          pending.settle(const _CommandOutcome.timedOut());
        });
        final outcome = await pending.completer.future;
        if (outcome.failure != null) {
          if (sequence != null) _lateNumbers.add(sequence);
          return _CommandOutcome.failed(outcome.failure!, written: true);
        }
        if (!outcome.timedOut && outcome.reply != null && sequence != null) {
          _sequencer.resolve(sequence);
        }
        return outcome;
    }
  }

  void _enter(Set<OpenPortStage> allowed, String operation) {
    final fault = _fault;
    if (fault != null) throw fault;
    if (_busy || _closeFuture != null || _inputDrained != null) {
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
  ///
  /// The session's fault is checked first, even when a reply matched: a
  /// loss of sync that arrived in the same chunk as the reply must stop the
  /// caller before its next write or stage change.
  OpenPortAsciiReply _require(
    _CommandOutcome outcome,
    OpenPortReplyKind expected,
    String step, {
    bool handshake = false,
  }) {
    final fault = _fault;
    if (fault != null) throw fault;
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
  /// `ati` is the one command without a number, so its answer cannot be
  /// matched by number. The numbered `atz` and `ata` before it are the input
  /// boundary for previously buffered input. An unnumbered reply still owed from an
  /// earlier identification arrives while one of them is waiting and is
  /// dropped. While the opening that sent an unanswered `ati` lives, a
  /// further `ati` is refused, even across openings using the same number
  /// pool; once that opening has ended, this boundary releases it.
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
      // Both closed every channel (PROTOCOL.md section 4), so no message
      // begun before them can end on this opening: a START seen meanwhile
      // must not hide the first genuine answer (r11 row 5).
      _discardThroughEnd.clear();
      // The cable answers in command order (PROTOCOL.md section 9.2) and has
      // now answered this pipe's numbered `atz` and `ata` by number. An `ari`
      // it still owed an `ati` written before them came ahead of those
      // answers and was dropped while they waited (op_device.c sync_device).
      // The lease of an opening that has ended is therefore released; a live
      // owner, this one included, keeps its own until its `ari` arrives.
      final lease = _identifying[_sequencer];
      if (lease != null && !identical(lease, _ended) && lease.isCompleted) {
        _identifying[_sequencer] = null;
      }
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
  /// [pairs] is copied before it is checked, and only the filters the cable
  /// acknowledged from that copy are published: a list changed while this
  /// call is waiting cannot make the session claim a filter it never sent.
  ///
  /// If a step fails after `ato` was accepted, the channel stays open on the
  /// cable and this session will not try again; [close] closes it.
  Future<void> openIso15765Channel({
    required List<OpenPortFlowControlPair> pairs,
    int baudRate = 500000,
  }) async {
    final requested = List<OpenPortFlowControlPair>.of(pairs, growable: false);
    if (requested.isEmpty || requested.length > limits.maxFilters) {
      throw RangeError.range(
        requested.length,
        1,
        limits.maxFilters,
        'pairs.length',
      );
    }
    final responders = <int>{};
    for (final pair in requested) {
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
          (!opened.timedOut && opened.reply?.kind == OpenPortReplyKind.error)) {
        _cableChannelMayBeOpen = false;
      }
      _require(opened, OpenPortReplyKind.ok, 'open_channel');
      final installed = <OpenPortFlowControlPair>[];
      for (final pair in requested) {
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
        installed.add(pair);
      }
      final pipe = _pipe;
      final firstOfProcess =
          identical(_sequencer, _processNumbers) && !_processHistoryKnown;
      // Another engine of this process held the cable last; its reply
      // history is in another isolate (r13 item 5).
      final afterOtherOwner =
          pipe is OpenPortOwnerHandoff &&
          (pipe as OpenPortOwnerHandoff).afterOtherOwner;
      if (firstOfProcess || afterOtherOwner) {
        // What an ECU still owes from before this history began is unknown
        // (r11 row 4). Whatever the channel delivers through one reply
        // lifetime is discarded before any read is admitted; nothing of it
        // can end after that.
        await Future.any([delay(replyLifetime), ended]);
        if (_fault == null) {
          _discardThroughEnd.clear();
          if (firstOfProcess) _processHistoryKnown = true;
        }
      }
      final fault = _fault;
      if (fault != null) throw fault;
      _pairs = List.unmodifiable(installed);
      _responderIds = Set.unmodifiable(responders);
      _discardThroughEnd.retainAll(responders);
      _setStage(OpenPortStage.channelOpen);
    } finally {
      _busy = false;
    }
  }

  static List<int> _idBytes(int id) => [
    (id >> 24) & 0xFF,
    (id >> 16) & 0xFF,
    (id >> 8) & 0xFF,
    id & 0xFF,
  ];

  /// Transmits the admitted read and collects the messages that answer it until
  /// [responseWindow] closes. A request to one ECU ends as soon as that ECU
  /// answers.
  ///
  /// The owning link creates [OpenPortSessionRead] only after checking the
  /// allowlist, ownership and any required SSM address grant.
  ///
  /// [maxDuration] is one absolute bound, counted from this call, over the
  /// write, the wait for the cable's acknowledgement and the collection.
  /// Reaching it ends the exchange as
  /// [OpenPortExchangeEnd.deadlineExpired], never as an ordinary close.
  ///
  /// The window starts when the cable accepts the transmit. Frames that
  /// arrive before that, outside any exchange, or from another id are
  /// dropped and counted; they are never kept for a later request.
  ///
  /// Never repeats the transmit. What became of it is in
  /// [OpenPortExchangeResult.transmit]. Throws [OpenPortException] when the
  /// session cannot be used or fails meanwhile; the exception then carries
  /// what was known about the transmit.
  Future<OpenPortExchangeResult> exchange(
    OpenPortSessionRead admission, {
    required Duration responseWindow,
    Duration? maxDuration,
  }) async {
    if (!identical(admission.adapter, this)) {
      throw const OpenPortException(
        OpenPortFailureKind.invalidState,
        'foreign_read',
      );
    }
    final request = admission.request;
    if (request.bytes.isEmpty ||
        request.bytes.length > limits.maxMessageBytes) {
      throw RangeError.range(
        request.bytes.length,
        1,
        limits.maxMessageBytes,
        'request.bytes.length',
      );
    }
    if (responseWindow <= Duration.zero) {
      throw ArgumentError.value(responseWindow, 'responseWindow');
    }
    final hardLimit =
        maxDuration == null || maxDuration > limits.maxExchangeDuration
        ? limits.maxExchangeDuration
        : maxDuration;
    if (hardLimit <= Duration.zero) {
      throw ArgumentError.value(maxDuration, 'maxDuration');
    }
    // No suspension from here to the write: the owning link waits for
    // pending inbound slices and admits the read again before calling, so
    // what it checked still holds when the bytes leave (see [settleInput]).
    final deadlineMicros = _scheduler.nowMicros() + hardLimit.inMicroseconds;
    _enter(const {
      OpenPortStage.channelOpen,
      OpenPortStage.ecuAnswered,
    }, 'exchange');
    var reserved = false;
    try {
      for (final id in request.responderIds) {
        if (!hasFlowControlPair(
          request.isFunctional ? id - 8 : request.requestId,
          id,
        )) {
          // Without its filter the cable would never deliver this id, and
          // the silence would look like an ECU that did not answer.
          throw OpenPortException(
            OpenPortFailureKind.invalidState,
            'exchange_no_filter_for_${id.toRadixString(16)}',
          );
        }
      }
      var longestQuarantine = Duration.zero;
      for (final id in request.responderIds) {
        final remaining = quarantineRemaining(id);
        if (remaining > longestQuarantine) longestQuarantine = remaining;
      }
      if (longestQuarantine > Duration.zero) {
        counters.exchangesQuarantined = OpenPortCounters._bump(
          counters.exchangesQuarantined,
        );
        return OpenPortExchangeResult(
          transmit: OpenPortTransmitOutcome.quarantined,
          reason: 'responder_quarantined',
          retryAfter: longestQuarantine,
        );
      }
      // Past the guard, an earlier request the ECU did not answer may still
      // be answered, with bytes this one would accept (Q1). One ECU was
      // asked, so the request waits until that reply can no longer come. A
      // functional request cannot be withheld from one responder: for it,
      // such bytes are credited to no one (see [_complete]).
      if (!request.isFunctional) {
        final reserved = _reservedFor(request);
        if (reserved > Duration.zero) {
          counters.exchangesQuarantined = OpenPortCounters._bump(
            counters.exchangesQuarantined,
          );
          return OpenPortExchangeResult(
            transmit: OpenPortTransmitOutcome.quarantined,
            reason: 'reply_reserved',
            retryAfter: reserved,
          );
        }
      }
      _history.guards.removeWhere(
        (_, guard) => guard.until <= guard.clock.nowMicros(),
      );
      _history.reservations.removeWhere((_, held) {
        held.removeWhere((reservation) => reservation.remainingMicros <= 0);
        return held.isEmpty;
      });
      if (request.responderIds.any(_history.active.contains)) {
        throw const OpenPortException(
          OpenPortFailureKind.busy,
          'exchange_responder_busy',
        );
      }
      _history.active.addAll(request.responderIds);
      reserved = true;

      final command = OpenPortCommand.transmit(
        channel: _channel,
        txFlags: OpenPortTxFlags.iso15765FramePad,
        budgetMicros: limits.transmitBudget.inMicroseconds,
        payload: [..._idBytes(request.requestId), ...request.bytes],
        sequence: _sequencer.next(),
      );
      final exchange = _Exchange(
        request: request,
        responseWindow: responseWindow,
        hardDeadlineMicros: deadlineMicros,
      );
      for (final id in request.responderIds) {
        final held = _reservations(id).toList(growable: false);
        if (held.isNotEmpty) exchange.heldAtAdmission[id] = held;
      }
      _exchange = exchange;
      final outcome = await _run(
        command,
        limits.transmitAckTimeout,
        exchange: exchange,
        deadlineMicros: deadlineMicros,
      );
      final expired = _scheduler.nowMicros() >= deadlineMicros;

      if (outcome.refusal == PipeWriteDisposition.provenNotWritten ||
          (outcome.failure != null && !outcome.written)) {
        // Proven not written. Whatever else happened, nothing left.
        _abandon(exchange);
        final failure = _fault ?? outcome.failure;
        if (failure != null) {
          throw OpenPortException(
            failure.kind,
            failure.reason,
            closureCause: failure.closureCause,
            transmit: OpenPortTransmitOutcome.refusedNotWritten,
            deadlineExpired: expired,
          );
        }
        if (outcome.withheld case final reason?) {
          // Not written, and neither the pipe nor the cable is at fault.
          return OpenPortExchangeResult(
            transmit: OpenPortTransmitOutcome.notSent,
            reason: reason,
          );
        }
        return OpenPortExchangeResult(
          transmit: OpenPortTransmitOutcome.refusedNotWritten,
          reason: 'transmit_not_written',
        );
      }
      if (outcome.refusal != null) {
        _quarantineAll(request);
        _abandon(exchange);
        final fault = _fault;
        if (fault != null &&
            (exchange.acked || fault.kind == OpenPortFailureKind.pipeClosed)) {
          throw OpenPortException(
            fault.kind,
            fault.reason,
            closureCause: fault.closureCause,
            deadlineExpired: expired,
            transmit: exchange.acked
                ? exchange.acceptedOutcome
                : OpenPortTransmitOutcome.unknownPossiblySent,
          );
        }
        return OpenPortExchangeResult(
          transmit: OpenPortTransmitOutcome.unknownPossiblySent,
          reason: 'transmit_write_unknown',
          end: expired
              ? OpenPortExchangeEnd.deadlineExpired
              : OpenPortExchangeEnd.notStarted,
        );
      }
      if (!exchange.acked) {
        // Written, and the cable never said `aro` for it.
        final failure = outcome.failure ?? _fault;
        _abandon(exchange);
        if (failure != null) {
          _quarantineAll(request);
          throw OpenPortException(
            failure.kind,
            failure.reason,
            closureCause: failure.closureCause,
            transmit: OpenPortTransmitOutcome.unknownPossiblySent,
            deadlineExpired: expired,
          );
        }
        final reply = outcome.reply;
        if (!outcome.timedOut &&
            reply != null &&
            reply.kind == OpenPortReplyKind.error) {
          // Refused by the cable: with nothing acknowledging on the bus no
          // ECU received the request, so no answer can be on its way.
          return OpenPortExchangeResult(
            transmit: OpenPortTransmitOutcome.adapterRejected,
            adapterErrorCode: reply.errorCode,
            reason: 'transmit_rejected',
          );
        }
        _quarantineAll(request);
        return OpenPortExchangeResult(
          transmit: OpenPortTransmitOutcome.unknownPossiblySent,
          reason: reply != null
              ? 'transmit_unexpected_${reply.kind.name}'
              : 'transmit_no_reply',
          end: expired
              ? OpenPortExchangeEnd.deadlineExpired
              : OpenPortExchangeEnd.notStarted,
        );
      }
      final terminal = await exchange.done.future;
      if (_inputDrained != null) await _waitForInput(deadlineMicros);
      final failure = _fault ?? terminal;
      _quarantineUnanswered(exchange);
      if (failure != null) {
        throw OpenPortException(
          failure.kind,
          failure.reason,
          closureCause: failure.closureCause,
          transmit: exchange.acceptedOutcome,
          deadlineExpired: _scheduler.nowMicros() >= deadlineMicros,
        );
      }
      final late = _scheduler.nowMicros() >= deadlineMicros;
      if (!late &&
          (exchange.messages.isNotEmpty ||
              exchange.pendingMessages.isNotEmpty)) {
        _setStage(OpenPortStage.ecuAnswered);
      }
      return OpenPortExchangeResult(
        transmit: exchange.acceptedOutcome,
        end: late ? OpenPortExchangeEnd.deadlineExpired : exchange.end,
        messages: exchange.messages,
        pendingMessages: exchange.pendingMessages,
        mismatchedMessages: exchange.mismatched,
        withheldMessages: exchange.withheld,
        messagesOverLimit: exchange.overLimit,
        incompleteMessages: exchange.incomplete,
        pendingResponderIds: exchange.lastPendingMicros.keys,
        unresolvedResponderIds: request.responderIds.difference(
          exchange.answered,
        ),
      );
    } finally {
      if (reserved) _history.active.removeAll(request.responderIds);
      _busy = false;
    }
  }

  /// The request may be on the bus and nothing says when: every responder it
  /// addressed is barred for the guard time, counted from now, and holds
  /// the replies it would accept for [replyLifetime].
  void _quarantineAll(OpenPortAdmittedRequest request) {
    final until =
        _scheduler.nowMicros() + limits.staleAnswerGuard.inMicroseconds;
    for (final id in request.responderIds) {
      _quarantine(id, until);
      _reserve(id, request);
    }
  }

  /// An early ACK may already have opened an assembly before a refused
  /// write settled. Its remaining chunks still belong to this exchange.
  void _abandon(_Exchange exchange) {
    _finishExchange(exchange, OpenPortExchangeEnd.notStarted);
  }

  /// Reads OBD pin 16 through `atr 16`. A read of the cable's own ADC; it
  /// puts nothing on a vehicle bus.
  Future<int> readBatteryMillivolts() async {
    _enter(const {
      OpenPortStage.adapterIdentified,
      OpenPortStage.channelOpen,
      OpenPortStage.ecuAnswered,
    }, 'read_battery');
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
  /// the pipe. The pipe is always released. Calling it again, at any time,
  /// returns the outcome of the one close that ran.
  ///
  /// The closing commands are skipped when the session has a fault or a call
  /// is still in flight (the cable's parser state is then not known well
  /// enough to send it more), and when the cable never identified (there is
  /// nothing of this session's to undo on a device that may not be one).
  Future<OpenPortCloseOutcome> close() {
    final existing = _closeFuture;
    if (existing != null) return existing;
    final completion = Completer<OpenPortCloseOutcome>();
    _closeFuture = completion.future;
    completion.complete(_close());
    return completion.future;
  }

  Future<OpenPortCloseOutcome> _close() async {
    var outcome = OpenPortCloseOutcome.clean;
    try {
      if (_fault != null ||
          _busy ||
          _inputDrained != null ||
          !_pipe.isOpen ||
          _stage == OpenPortStage.pipeOpen ||
          _stage == OpenPortStage.closed) {
        outcome = OpenPortCloseOutcome.commandsSkipped;
      } else {
        _busy = true;
        final builders = <OpenPortCommand Function()>[
          if (_cableChannelMayBeOpen)
            () => OpenPortCommand.closeChannel(
              channel: _channel,
              sequence: _sequencer.next(),
            ),
          () => OpenPortCommand.reset(sequence: _sequencer.next()),
        ];
        for (final build in builders) {
          final result = await _run(build(), limits.commandTimeout);
          if (_fault != null || result.reply?.kind != OpenPortReplyKind.ok) {
            outcome = OpenPortCloseOutcome.commandFailed;
            // A refused or unanswered close command is not followed by more.
            break;
          }
        }
      }
    } finally {
      await _releasePipe();
    }
    return outcome;
  }

  Future<void> _releasePipe() async {
    const released = OpenPortException(
      OpenPortFailureKind.pipeClosed,
      'closed_by_owner',
      closureCause: PipeClosureCause.closedByOwner,
    );
    // Unconditional: a waiter or timer armed after an earlier fault must not
    // survive the release.
    _failSession(released);
    _setStage(OpenPortStage.closed);
    try {
      await _pipe.close();
    } finally {
      final subscription = _subscription;
      _subscription = null;
      try {
        await subscription?.cancel();
      } finally {
        if (!_stageChanges.isClosed) unawaited(_stageChanges.close());
      }
    }
  }
}
