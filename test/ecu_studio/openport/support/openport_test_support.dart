library;

import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:torque_obd/ecu_studio/core/adapter_byte_pipe.dart';
import 'package:torque_obd/ecu_studio/openport/openport_adapter.dart';
import 'package:torque_obd/diagnostics/diagnostic_link.dart';
import 'package:torque_obd/ecu_studio/openport/openport_diagnostic_link.dart';
import 'package:torque_obd/ecu_studio/openport/openport_wire.dart';

/// Parses `61 72 36 ...` into bytes. Whitespace separated hex pairs only.
Uint8List hex(String text) {
  final parts = text.trim().split(RegExp(r'\s+'));
  return Uint8List.fromList([
    for (final part in parts)
      if (part.isNotEmpty) int.parse(part, radix: 16),
  ]);
}

/// ASCII text as bytes.
Uint8List ascii(String text) => Uint8List.fromList(text.codeUnits);

/// Concatenates byte lists.
Uint8List cat(List<List<int>> parts) =>
    Uint8List.fromList([for (final part in parts) ...part]);

/// Four-byte big-endian CAN id, as it sits at the front of a CAN payload.
List<int> canId(int id) => [
  (id >> 24) & 0xFF,
  (id >> 16) & 0xFF,
  (id >> 8) & 0xFF,
  id & 0xFF,
];

/// Test-side frame encoder for CAN-shaped channels, written from the layout
/// table of PROTOCOL.md section 7.1 and independent of the parser:
/// `'a' 'r' <channel digit> <len> <status> <timestamp be32> <payload>`,
/// where len counts status, timestamp and payload.
Uint8List canFrame(int channel, int status, int timestamp, List<int> payload) {
  final length = 1 + 4 + payload.length;
  if (length > 255) throw ArgumentError.value(payload.length, 'payload');
  return Uint8List.fromList([
    0x61,
    0x72,
    0x30 + channel,
    length,
    status,
    (timestamp >> 24) & 0xFF,
    (timestamp >> 16) & 0xFF,
    (timestamp >> 8) & 0xFF,
    timestamp & 0xFF,
    ...payload,
  ]);
}

/// A single-frame ISO 15765 response (PROTOCOL section 7.3).
Uint8List singleFrame(int id, List<int> data, {int timestamp = 0}) =>
    canFrame(6, 0x40, timestamp, [...canId(id), ...data]);

/// A deterministic byte pattern for long messages: 1, 2, 3 ... wrapping at
/// 251 so that it never lines up with a chunk size.
List<int> pattern(int length, {int offset = 0}) => [
  for (var i = 0; i < length; i++) (i + offset) % 251 + 1,
];

/// The frames a cable sends for one segmented ISO 15765 message, per the
/// measured shape of PROTOCOL.md section 7.6: an id-only START announcement,
/// then chunks that each repeat the id, the first holding 69 data bytes and
/// later ones up to 70, the last one marked END.
List<Uint8List> segmentedFrames(int id, List<int> data, {int timestamp = 0}) {
  // A message that fits one CAN frame, seven bytes or fewer, arrives as one
  // END frame with nothing before it (PROTOCOL.md section 7.3); a START
  // announces only a segmented message. The END keeps its timestamp.
  if (data.length <= 7) {
    return [
      canFrame(6, 0x40, timestamp + 1, [...canId(id), ...data]),
    ];
  }
  final frames = <Uint8List>[canFrame(6, 0x80, timestamp, canId(id))];
  var offset = 0;
  var first = true;
  while (offset < data.length) {
    final size = min(first ? 69 : 70, data.length - offset);
    final last = offset + size == data.length;
    frames.add(
      canFrame(6, last ? 0x40 : 0x00, timestamp + frames.length, [
        ...canId(id),
        ...data.sublist(offset, offset + size),
      ]),
    );
    offset += size;
    first = false;
  }
  return frames;
}

/// Splits [bytes] into pieces of 1..[maxPiece] bytes chosen by [random].
List<Uint8List> fragment(List<int> bytes, Random random, {int maxPiece = 9}) {
  final pieces = <Uint8List>[];
  var offset = 0;
  while (offset < bytes.length) {
    final size = min(1 + random.nextInt(maxPiece), bytes.length - offset);
    pieces.add(Uint8List.fromList(bytes.sublist(offset, offset + size)));
    offset += size;
  }
  return pieces;
}

/// Lets queued microtasks and zero-delay events run. Timeouts are never
/// driven this way; they belong to [ManualScheduler].
Future<void> settle() async {
  for (var i = 0; i < 8; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

final class _ManualTimer implements OpenPortTimer {
  final int dueMicros;
  final void Function() callback;
  bool cancelled = false;

  _ManualTimer(this.dueMicros, this.callback);

  @override
  void cancel() => cancelled = true;
}

/// A clock that only moves when the test says so.
final class ManualScheduler implements OpenPortScheduler {
  int _now = 1000;
  final List<_ManualTimer> _timers = [];

  @override
  int nowMicros() => _now;

  @override
  OpenPortTimer schedule(Duration delay, void Function() callback) {
    final timer = _ManualTimer(_now + delay.inMicroseconds, callback);
    _timers.add(timer);
    return timer;
  }

  /// Timers that are armed and not cancelled.
  int get activeTimers => _timers.where((t) => !t.cancelled).length;

  /// Simulates an overdue timer whose event-loop turn has not run yet.
  void jump(Duration duration) => _now += duration.inMicroseconds;

  /// Advances the clock, firing due timers in order at their own instant.
  void elapse(Duration duration) {
    final target = _now + duration.inMicroseconds;
    while (true) {
      _timers.removeWhere((t) => t.cancelled);
      _ManualTimer? next;
      for (final timer in _timers) {
        if (timer.dueMicros <= target &&
            (next == null || timer.dueMicros < next.dueMicros)) {
          next = timer;
        }
      }
      if (next == null) break;
      _timers.remove(next);
      _now = max(_now, next.dueMicros);
      next.callback();
    }
    _now = target;
  }
}

/// A scriptable [AdapterBytePipe].
///
/// Harsher than a cable: inbound bytes are delivered synchronously, so a
/// reply injected from [onWritten] reaches the listener while `write` has
/// not yet returned.
final class FakeAdapterBytePipe
    implements
        AdapterBytePipe,
        OpenPortWithdrawableWrites,
        OpenPortOwnerHandoff {
  @override
  int generation;

  /// Every write that was attempted while the pipe was open, verbatim.
  final List<Uint8List> writes = [];

  /// The disposition each entry of [writes] was answered with.
  final List<PipeWriteDisposition> dispositions = [];

  /// Writes attempted after the pipe closed.
  int writesAfterClose = 0;

  int closeCalls = 0;

  /// Chooses the disposition of the write with the given index. Null or a
  /// null result means written.
  PipeWriteDisposition? Function(Uint8List bytes, int index)? dispositionFor;

  /// Called for every attempted write before its disposition is decided,
  /// so a test can make something arrive while the write is in progress
  /// whatever the write then reports.
  void Function(Uint8List bytes)? onAttempt;

  /// Called after a write was answered as written.
  void Function(Uint8List bytes)? onWritten;
  Future<void>? holdWrite;

  /// When set, a write answered as proven not written returns only once this
  /// completes, as a refusal reported late would.
  Future<void>? holdRefusal;

  /// The reason a write answered as proven not written gives.
  String refusalReason = 'scripted_refusal';

  /// When set, a write waits until this completes before any byte leaves,
  /// as in the USB pipe's native queue; [withdrawQueuedWrites] answers it as
  /// proven not written, reason `revoked`.
  Future<void>? holdQueued;
  Completer<void>? _queuedWithdrawal;
  int withdrawals = 0;

  @override
  Future<void> withdrawQueuedWrites() async {
    withdrawals += 1;
    final queued = _queuedWithdrawal;
    _queuedWithdrawal = null;
    if (queued != null && !queued.isCompleted) queued.complete();
    if (withdrawalConfirmed case final confirmed?) await confirmed;
  }

  /// Whether the cable was last held by another engine of the process.
  @override
  bool afterOtherOwner = false;

  /// When set, a withdrawal completes only once this does, as a native
  /// confirmation that waits for a write in its transfer would.
  Future<void>? withdrawalConfirmed;

  /// When set, the next write throws instead of returning.
  Object? throwOnNextWrite;
  Object? throwOnClose;
  void Function(Duration)? onWriteTimeout;

  final StreamController<Uint8List> _incoming = StreamController<Uint8List>(
    sync: true,
  );
  final Completer<PipeClosure> _closed = Completer<PipeClosure>();

  FakeAdapterBytePipe({this.generation = 7});

  @override
  bool get isOpen => !_closed.isCompleted;

  @override
  Stream<Uint8List> get incoming => _incoming.stream;

  @override
  Future<PipeClosure> get closed => _closed.future;

  /// Lines of every recorded write, CR LF and payload stripped.
  List<String> get lines => [for (final write in writes) _lineOf(write)];

  static String _lineOf(Uint8List write) {
    for (var i = 0; i + 1 < write.length; i++) {
      if (write[i] == 0x0D && write[i + 1] == 0x0A) {
        return String.fromCharCodes(write, 0, i);
      }
    }
    return String.fromCharCodes(write);
  }

  /// Delivers [bytes] as one chunk.
  void inject(List<int> bytes) {
    if (_incoming.isClosed || bytes.isEmpty) return;
    _incoming.add(Uint8List.fromList(bytes));
  }

  /// Delivers [bytes] one byte per chunk.
  void injectByteAtATime(List<int> bytes) {
    for (final b in bytes) {
      inject([b]);
    }
  }

  /// Delivers [bytes] in the given pieces.
  void injectPieces(List<List<int>> pieces) {
    for (final piece in pieces) {
      inject(piece);
    }
  }

  /// Ends the pipe as the platform would.
  void closeWith(PipeClosureCause cause, [String? detail]) {
    if (_closed.isCompleted) return;
    _closed.complete(PipeClosure(cause, detail));
    unawaited(_incoming.close());
  }

  @override
  Future<PipeWriteResult> write(
    Uint8List bytes, {
    required Duration timeout,
  }) async {
    if (_closed.isCompleted) {
      writesAfterClose += 1;
      return const PipeWriteResult(
        disposition: PipeWriteDisposition.provenNotWritten,
        bytesAccepted: 0,
        reason: 'closed',
      );
    }
    onWriteTimeout?.call(timeout);
    final hold = holdQueued;
    if (hold != null) {
      final withdrawal = _queuedWithdrawal = Completer<void>();
      await Future.any([hold, withdrawal.future]);
      if (withdrawal.isCompleted) {
        return const PipeWriteResult(
          disposition: PipeWriteDisposition.provenNotWritten,
          bytesAccepted: 0,
          reason: 'revoked',
        );
      }
      _queuedWithdrawal = null;
    }
    final copy = Uint8List.fromList(bytes);
    final index = writes.length;
    final thrown = throwOnNextWrite;
    if (thrown != null) {
      throwOnNextWrite = null;
      writes.add(copy);
      dispositions.add(PipeWriteDisposition.partialOrUnknown);
      throw thrown;
    }
    onAttempt?.call(copy);
    final disposition =
        dispositionFor?.call(copy, index) ?? PipeWriteDisposition.written;
    writes.add(copy);
    dispositions.add(disposition);
    switch (disposition) {
      case PipeWriteDisposition.written:
        onWritten?.call(copy);
        if (holdWrite case final pause?) await pause;
        return PipeWriteResult(
          disposition: disposition,
          bytesAccepted: copy.length,
        );
      case PipeWriteDisposition.provenNotWritten:
        if (holdRefusal case final pause?) await pause;
        return PipeWriteResult(
          disposition: PipeWriteDisposition.provenNotWritten,
          bytesAccepted: 0,
          reason: refusalReason,
        );
      case PipeWriteDisposition.partialOrUnknown:
        return const PipeWriteResult(
          disposition: PipeWriteDisposition.partialOrUnknown,
          bytesAccepted: 1,
          reason: 'scripted_partial',
        );
    }
  }

  @override
  Future<void> close() async {
    closeCalls += 1;
    closeWith(PipeClosureCause.closedByOwner);
    if (throwOnClose case final Object error) throw error;
  }
}

/// One `att` as the scripted cable saw it.
final class SeenTransmit {
  final int canId;
  final List<int> data;
  final int sequence;
  final String line;

  SeenTransmit(this.canId, this.data, this.sequence, this.line);
}

/// A small scripted cable on the far side of a [FakeAdapterBytePipe].
///
/// It answers the handshake and channel commands the way PROTOCOL.md
/// sections 3 and 4 record the real cable answering, echoing each command's
/// number. A test overrides single verbs to misbehave.
final class ScriptedCable {
  final FakeAdapterBytePipe pipe;

  /// Verb letters the cable does not answer at all.
  final Set<String> silent = {};

  /// Verb letter to the `are` code it answers with.
  final Map<String, int> errors = {};

  /// Replaces the whole answer for a verb letter. Gets the line and its
  /// trailing number.
  final Map<String, List<int> Function(String line, int? sequence)> overrides =
      {};

  /// What the cable sends after accepting a transmit, following its `aro`
  /// and transmit indication. Null means the bus stays silent.
  List<int> Function(SeenTransmit transmit)? onTransmit;

  /// Whether an accepted transmit produces the 0x10 indication.
  bool sendTransmitIndication = true;

  /// Delivers every answer one byte per chunk.
  bool byteAtATime = false;

  String identity = 'main code version : 1.17.4877';
  int batteryMillivolts = 12480;
  int _nextFilterId = 0;
  final List<SeenTransmit> transmits = [];

  ScriptedCable(this.pipe) {
    pipe.onWritten = _onWritten;
  }

  void _send(List<int> bytes) {
    if (byteAtATime) {
      pipe.injectByteAtATime(bytes);
    } else {
      pipe.inject(bytes);
    }
  }

  void _onWritten(Uint8List bytes) {
    var lineEnd = -1;
    for (var i = 0; i + 1 < bytes.length; i++) {
      if (bytes[i] == 0x0D && bytes[i + 1] == 0x0A) {
        lineEnd = i;
        break;
      }
    }
    if (lineEnd <= 0) return; // the line-flush preamble
    final line = String.fromCharCodes(bytes, 0, lineEnd);
    if (line.length < 3 || !line.startsWith('at')) return;
    final verb = line[2];
    final tokens = line.split(' ');
    final sequence = verb == 'i' ? null : int.tryParse(tokens.last);
    if (silent.contains(verb)) return;
    final override = overrides[verb];
    if (override != null) {
      _send(override(line, sequence));
      return;
    }
    final error = errors[verb];
    if (error != null) {
      // The measured form for a numbered command (PROTOCOL.md section 3,
      // `atg6 127 9 -> are 1 9`; section 4, `are 9 <number>`).
      _send(ascii('are $error $sequence\r\n'));
      return;
    }
    switch (verb) {
      case 'i':
        _send(ascii('ari $identity\r\n'));
      case 'z':
      case 'a':
      case 'o':
      case 'c':
      case 'k':
      case 's':
        _send(ascii('aro $sequence\r\n'));
      case 'f':
        _send(ascii('arf6 $_nextFilterId $sequence\r\n'));
        _nextFilterId += 1;
      case 'r':
        _send(ascii('arr 16 $batteryMillivolts $sequence\r\n'));
      case 't':
        final payload = bytes.sublist(lineEnd + 2);
        final id =
            (payload[0] << 24) |
            (payload[1] << 16) |
            (payload[2] << 8) |
            payload[3];
        final seen = SeenTransmit(id, payload.sublist(4), sequence!, line);
        transmits.add(seen);
        _send(
          cat([
            ascii('aro $sequence\r\n'),
            if (sendTransmitIndication) canFrame(6, 0x10, 0x5000, canId(id)),
            ...?(onTransmit == null ? null : [onTransmit!(seen)]),
          ]),
        );
    }
  }
}

/// A request to one ECU, admitted through the allowlist: by default
/// `22 F1 90` to 0x7E0, answered from 0x7E8.
OpenPortAdmittedRequest physicalRequest({
  List<int> pdu = const [0x22, 0xF1, 0x90],
  int requestId = 0x7E0,
  int responderId = 0x7E8,
}) => OpenPortRequestPolicy.admitPhysical(
  pdu,
  requestId: requestId,
  responderId: responderId,
)!;

/// A functional request admitted through the allowlist: by default `09 04`
/// (calibration ids), which any of 0x7E8..0x7EF may answer.
OpenPortAdmittedRequest functionalRequest([
  List<int> pdu = const [0x09, 0x04],
]) => OpenPortRequestPolicy.admitFunctional(pdu)!;

/// A positive answer to `22 F1 90` carrying [data] (at least one byte).
List<int> didAnswer(List<int> data) => [0x62, 0xF1, 0x90, ...data];

/// A positive answer to `09 04` carrying [data] (at least two bytes).
List<int> infoAnswer(List<int> data) {
  final records = (data.length + 15) ~/ 16;
  return [
    0x49,
    0x04,
    records,
    ...data,
    ...List.filled(16 * records - data.length, 0),
  ];
}

/// A fake pipe, a manual clock, a scripted cable and the adapter on top.
final class OpenPortRig {
  final FakeAdapterBytePipe pipe;
  final ManualScheduler clock;
  final ScriptedCable cable;
  final OpenPortAdapter adapter;
  final OpenPortSequencer sequencer;

  static const owner = DiagnosticOwnership(
    mode: DiagnosticOwnershipMode.oneShot,
    token: 'fixture-owner',
  );
  final gate = OpenPortSsmAddressGate();
  late final link = OpenPortDiagnosticLink(
    adapter: adapter,
    ssmAddressGate: gate,
    mayTransmit: (claim) => identical(claim.token, owner.token),
  );

  Future<OpenPortExchangeResult> exchange(
    OpenPortAdmittedRequest read, {
    required Duration responseWindow,
    Duration? maxDuration,
  }) => link.exchangeRead(
    read,
    ownership: owner,
    generation: pipe.generation,
    responseWindow: responseWindow,
    maxDuration: maxDuration,
  );

  void authorizeEngine(Set<int> addresses) {
    // Create the owning link before installing its first grant.
    final generation = link.connectionGeneration;
    gate.authorizeSsmAddresses(
      addresses,
      generation: generation,
      ownership: owner,
      target: PhysicalCanDiagnosticTarget(
        requestIdentifier: DiagnosticCanIdentifier.standard(0x7E0),
        expectedResponderIdentifier: DiagnosticCanIdentifier.standard(0x7E8),
      ),
    );
  }

  OpenPortRig._(
    this.pipe,
    this.clock,
    this.cable,
    this.adapter,
    this.sequencer,
  );

  /// Numbers start at [firstSequence] unless a [sequencer] is shared in.
  factory OpenPortRig({
    OpenPortLimits limits = const OpenPortLimits(),
    int firstSequence = 256,
    OpenPortSequencer? sequencer,
    ManualScheduler? clock,
  }) {
    final pipe = FakeAdapterBytePipe();
    final scheduler = clock ?? ManualScheduler();
    final cable = ScriptedCable(pipe);
    final numbers = sequencer ?? OpenPortSequencer(first: firstSequence);
    final adapter = OpenPortAdapter.forTesting(
      pipe: pipe,
      scheduler: scheduler,
      limits: limits,
      sequencer: numbers,
    );
    return OpenPortRig._(pipe, scheduler, cable, adapter, numbers);
  }

  /// An adapter on the process's own number pool, as the app builds it, and
  /// so on the process's reply history. [sequencer] is not that pool.
  factory OpenPortRig.processPool() {
    final pipe = FakeAdapterBytePipe();
    final scheduler = ManualScheduler();
    final cable = ScriptedCable(pipe);
    final adapter = OpenPortAdapter(pipe: pipe, scheduler: scheduler);
    return OpenPortRig._(pipe, scheduler, cable, adapter, OpenPortSequencer());
  }

  /// The eight legislated-OBD pairs, 0x7E0..0x7E7 answered from
  /// 0x7E8..0x7EF. With them the handshake uses numbers 256 and 257, the
  /// channel open 258, the filters 259..266, and the first transmit 267.
  static List<OpenPortFlowControlPair> defaultPairs() =>
      OpenPortFlowControlPair.legislatedObd();

  /// Runs the handshake and opens the channel with [pairs].
  Future<void> bringUp({List<OpenPortFlowControlPair>? pairs}) async {
    await adapter.open();
    await adapter.openIso15765Channel(pairs: pairs ?? defaultPairs());
  }
}
