library;

import 'dart:typed_data';

// Framing codec of the Tactrix OpenPort 2.0 native wire protocol. No I/O.
//
// Tactrix publishes no specification. Every layout fact here comes from the
// measured reading in bisak/openport-j2534@343fc1b5 `docs/PROTOCOL.md`
// (sections 2, 3, 4 and 7), and the parsing rules are adapted from that
// repository's `src/op_proto.c` (`op_parse`, `op_frame_has_timestamp`,
// `op_resync_offset`, the `op_cmd_*` encoders; GPL-3.0-or-later).
//
// Deliberate differences from that source, each because this app must fail
// closed rather than guess:
//  * a number that does not fit 32 bits is a malformed reply, not a
//    saturated value;
//  * `ary` / `arp` replies, which carry raw bytes after their line, are
//    reported as loss of sync instead of having their length trusted. This
//    driver never sends the verbs that produce them;
//  * only the channel digits the cable is known to use (3..9) open a binary
//    frame;
//  * commands exist only for an allowlist of verbs. There is no way to build
//    a line from a string.
//
// The inbound parser is a byte-at-a-time state machine so that its output
// depends on the byte sequence alone, never on how the USB layer happened to
// chunk it.

/// Firmware protocol numbers, which double as channel digits on the wire.
abstract final class OpenPortChannel {
  /// Raw CAN, OBD pins 6 and 14.
  static const int can = 5;

  /// ISO 15765 (the cable does the ISO-TP segmentation), pins 6 and 14.
  static const int iso15765 = 6;

  /// Lowest and highest digit the cable uses (PROTOCOL.md section 5).
  static const int lowest = 3;
  static const int highest = 9;

  /// CAN-shaped channels always carry a timestamp after the status byte; the
  /// K-line shaped ones (3, 4, 7, 8, 9) only on a bare START or END frame.
  static bool isCanShaped(int channel) => channel == can || channel == iso15765;

  static bool isKnown(int channel) => channel >= lowest && channel <= highest;
}

/// J2534 transmit flags this driver uses.
abstract final class OpenPortTxFlags {
  /// ISO15765_FRAME_PAD. A legislated-OBD ECU ignores a diagnostic frame that
  /// is shorter than eight data bytes, and the cable pads only when asked
  /// (PROTOCOL.md section 11).
  static const int iso15765FramePad = 0x40;
}

/// Status byte of a binary message frame (PROTOCOL.md section 7.2).
extension type const OpenPortFrameStatus(int value) {
  /// 0x80: a segmented message begins; the frame carries the CAN id only.
  bool get isStart => value & 0x80 != 0;

  /// 0x40: this frame completes a message.
  bool get isEnd => value & 0x40 != 0;

  /// 0x20: an echo of the cable's own transmit. Never received data.
  bool get isLoopback => value & 0x20 != 0;

  /// 0x10: the transmit indication. Never received data.
  bool get isTransmitIndication => value & 0x10 != 0;

  /// 0x08: meaning unknown; the vendor DLL delivers nothing for such a frame.
  bool get hasUnknownBit08 => value & 0x08 != 0;

  /// 0x04: ISO 15765 extended addressing (five-byte header). Read from the
  /// vendor DLL only, never seen on a cable.
  bool get isExtendedAddressing => value & 0x04 != 0;

  /// 0x02: the CAN id is 29-bit. It is NOT a start-of-message marker
  /// (PROTOCOL.md sections 7.4 and 13).
  bool get is29BitId => value & 0x02 != 0;

  /// 0x01: no source assigns it a meaning.
  bool get hasUnassignedBit01 => value & 0x01 != 0;
}

/// One thing the cable sent.
sealed class OpenPortInbound {
  const OpenPortInbound();
}

/// What an ASCII reply line was recognised as.
enum OpenPortReplyKind {
  /// `aro [seq]`
  ok,

  /// `are <code> [detail] [seq]`
  error,

  /// `ari <text>`
  info,

  /// `arr <pin> <millivolts> [seq]`
  pinVoltage,

  /// `arf<ch> <filter_id> [seq]`
  filterInstalled,

  /// `arg<ch> <param> <value> [seq]`
  configValue,

  /// `arm<ch> <id> [seq]`. This driver never starts a periodic message.
  periodicStarted,

  /// `arw<ch> <b> ...`. This driver never sends a K-line init.
  kLineInitResult,

  /// `ary...` / `arp...`: raw bytes follow the line. Their count cannot be
  /// trusted from a verb this driver never requested, so the stream position
  /// is unknown from here on.
  rawTailUnsupported,
}

bool _intListEquals(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// A complete `ar<letter>...\r\n` line.
final class OpenPortAsciiReply extends OpenPortInbound {
  final OpenPortReplyKind kind;

  /// The single verb letter after `ar`.
  final String verb;

  /// Channel digit fused to the verb (`arf6`), when the verb has one.
  final int? channel;

  /// The verb's own fixed fields, in wire order: the error code for `are`,
  /// pin and millivolts for `arr`, filter id for `arf`, parameter and value
  /// for `arg`, message id for `arm`. Empty otherwise.
  final List<int> fields;

  /// Numeric tokens after the fixed fields.
  final List<int> trailing;

  /// Text of an `ari` line.
  final String? text;

  /// The line without its CR LF.
  final String rawLine;

  OpenPortAsciiReply({
    required this.kind,
    required this.verb,
    required this.rawLine,
    this.channel,
    List<int> fields = const [],
    List<int> trailing = const [],
    this.text,
  }) : fields = List.unmodifiable(fields),
       trailing = List.unmodifiable(trailing);

  /// A lone error tail could equally be an echoed detail. Keep it in
  /// [trailing] and never use it as proof that a write was rejected.
  int? get sequence =>
      trailing.isEmpty ||
          (kind == OpenPortReplyKind.error && trailing.length == 1)
      ? null
      : trailing.last;

  /// The J2534 return code of an `are` line.
  int? get errorCode => kind == OpenPortReplyKind.error ? fields.first : null;

  /// Whether the stream position is unknown after this line.
  bool get losesSync => kind == OpenPortReplyKind.rawTailUnsupported;

  @override
  bool operator ==(Object other) =>
      other is OpenPortAsciiReply &&
      kind == other.kind &&
      verb == other.verb &&
      channel == other.channel &&
      text == other.text &&
      rawLine == other.rawLine &&
      _intListEquals(fields, other.fields) &&
      _intListEquals(trailing, other.trailing);

  @override
  int get hashCode => Object.hash(kind, rawLine);

  @override
  String toString() => 'OpenPortAsciiReply($kind, "$rawLine")';
}

/// A complete binary frame: `'a' 'r' <digit> <len> <status> ...`.
final class OpenPortMessageFrame extends OpenPortInbound {
  final int channel;
  final OpenPortFrameStatus status;

  /// Cable microseconds since power-on, or null when the frame carries no
  /// timestamp. Never invented: a CAN frame too short to hold one, and every
  /// K-line data frame, report null.
  final int? timestampMicros;

  /// Everything after the status byte and the timestamp. For CAN and
  /// ISO 15765 it starts with the four-byte big-endian CAN id.
  final Uint8List payload;

  OpenPortMessageFrame({
    required this.channel,
    required this.status,
    required this.timestampMicros,
    required Uint8List payload,
  }) : payload = payload.asUnmodifiableView();

  @override
  bool operator ==(Object other) =>
      other is OpenPortMessageFrame &&
      channel == other.channel &&
      status == other.status &&
      timestampMicros == other.timestampMicros &&
      _intListEquals(payload, other.payload);

  @override
  int get hashCode =>
      Object.hash(channel, status, timestampMicros, payload.length);

  @override
  String toString() {
    final hex = payload
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join(' ');
    return 'OpenPortMessageFrame(ch $channel, status '
        '0x${status.value.toRadixString(16)}, ts $timestampMicros, [$hex])';
  }
}

/// Why bytes were discarded.
enum OpenPortJunkReason {
  /// Bytes that belong to no message.
  noise,

  /// `ar` followed by a digit no cable channel uses.
  unknownChannel,

  /// A frame header whose length byte is zero.
  zeroLengthFrame,

  /// A terminated or broken line that is not a well-formed known reply.
  malformedReply,

  /// A line that ran past the cap without a terminator.
  lineTooLong,

  /// The stream ended inside a message.
  truncatedAtEnd,

  /// Bytes after a raw-tail reply. The parser has stopped interpreting.
  afterSyncLoss,
}

/// A run of discarded bytes.
final class OpenPortJunk extends OpenPortInbound {
  final int byteCount;
  final OpenPortJunkReason reason;

  const OpenPortJunk(this.byteCount, this.reason);

  @override
  bool operator ==(Object other) =>
      other is OpenPortJunk &&
      byteCount == other.byteCount &&
      reason == other.reason;

  @override
  int get hashCode => Object.hash(byteCount, reason);

  @override
  String toString() => 'OpenPortJunk($byteCount, $reason)';
}

enum _ParserState {
  idle,
  sawA,
  sawAr,
  frameLength,
  frameBody,
  line,
  lineCr,
  stopped,
}

typedef _Sink = void Function(OpenPortInbound event);

/// Incremental parser for the device-to-host stream.
///
/// Memory is bounded by construction: the working buffer never holds more
/// than one frame (4 + 255 bytes) or one line of [maxLineLength] bytes.
final class OpenPortWireParser {
  /// Largest value of the one-byte frame length field.
  static const int maxFrameBodyLength = 255;

  static const int _a = 0x61;
  static const int _r = 0x72;
  static const int _cr = 0x0D;
  static const int _lf = 0x0A;
  static const int _space = 0x20;

  /// Longest accepted line from `a` up to, not including, CR LF.
  final int maxLineLength;

  /// A junk run is reported at least this often, so an endless stream of
  /// garbage cannot hide behind one event that never arrives.
  final int maxJunkRun;

  final Uint8List _buffer;
  int _length = 0;
  int _frameRemaining = 0;
  _ParserState _state = _ParserState.idle;
  int _junkCount = 0;
  OpenPortJunkReason? _junkReason;

  OpenPortWireParser({this.maxLineLength = 128, this.maxJunkRun = 4096})
    : _buffer = Uint8List(
        maxLineLength + 2 > 4 + maxFrameBodyLength
            ? maxLineLength + 2
            : 4 + maxFrameBodyLength,
      ) {
    if (maxLineLength < 8 || maxLineLength > 1024) {
      throw RangeError.range(maxLineLength, 8, 1024, 'maxLineLength');
    }
    if (maxJunkRun < 1 || maxJunkRun > 65536) {
      throw RangeError.range(maxJunkRun, 1, 65536, 'maxJunkRun');
    }
  }

  /// Bytes held while waiting for the rest of a message.
  int get bufferedBytes => _length;

  /// Feeds [chunk] and returns what it completed, in stream order.
  ///
  /// A junk run still open at the end of the chunk is held back until the
  /// next real message or [finish], so that the events do not depend on where
  /// the chunk boundary fell.
  List<OpenPortInbound> add(Uint8List chunk) {
    final out = <OpenPortInbound>[];
    addTo(chunk, out.add);
    return out;
  }

  /// Feeds [chunk] and hands each completed event to [sink] as soon as it is
  /// complete, without collecting the chunk's events first. A consumer that
  /// stops caring (a session that just failed) therefore never has a backlog
  /// built for it.
  void addTo(Uint8List chunk, void Function(OpenPortInbound event) sink) {
    for (var i = 0; i < chunk.length; i++) {
      _step(chunk[i], sink);
    }
  }

  /// Whether a raw-tail reply stopped the parser. Nothing is interpreted
  /// until [reset].
  bool get isStopped => _state == _ParserState.stopped;

  /// Returns to idle and forgets everything held. The caller asserts that the
  /// next byte fed is the start of a message.
  void reset() {
    _reset();
    _junkCount = 0;
    _junkReason = null;
  }

  /// Declares the end of the stream: a message still incomplete is reported
  /// as [OpenPortJunkReason.truncatedAtEnd] and the parser returns to idle.
  List<OpenPortInbound> finish() {
    final out = <OpenPortInbound>[];
    if (_state != _ParserState.idle && _state != _ParserState.stopped) {
      final held = _length;
      _reset();
      _junk(held, OpenPortJunkReason.truncatedAtEnd, out.add);
    }
    _flushJunk(out.add);
    return out;
  }

  void _reset() {
    _length = 0;
    _frameRemaining = 0;
    _state = _ParserState.idle;
  }

  void _push(int byte) {
    _buffer[_length] = byte;
    _length += 1;
  }

  void _junk(int count, OpenPortJunkReason reason, _Sink out) {
    if (_junkReason != null && _junkReason != reason) _flushJunk(out);
    _junkReason = reason;
    for (var i = 0; i < count; i++) {
      _junkCount += 1;
      if (_junkCount == maxJunkRun) {
        _flushJunk(out);
        _junkReason = reason;
      }
    }
    if (_junkCount == 0) _junkReason = null;
  }

  void _flushJunk(_Sink out) {
    final reason = _junkReason;
    if (reason != null && _junkCount > 0) {
      out(OpenPortJunk(_junkCount, reason));
    }
    _junkCount = 0;
    _junkReason = null;
  }

  void _emit(OpenPortInbound event, _Sink out) {
    _flushJunk(out);
    out(event);
  }

  static bool _isDigit(int byte) => byte >= 0x30 && byte <= 0x39;

  /// Verb letters that can follow `ar`. Anything else is not a line start,
  /// which keeps resynchronisation from locking onto arbitrary text.
  static bool _isReplyVerb(int byte) {
    switch (byte) {
      case 0x6F: // o
      case 0x65: // e
      case 0x69: // i
      case 0x72: // r
      case 0x66: // f
      case 0x67: // g
      case 0x6D: // m
      case 0x77: // w
      case 0x79: // y
      case 0x70: // p
        return true;
      default:
        return false;
    }
  }

  void _step(int byte, _Sink out) {
    switch (_state) {
      case _ParserState.stopped:
        _junk(1, OpenPortJunkReason.afterSyncLoss, out);
      case _ParserState.idle:
        if (byte == _a) {
          _push(byte);
          _state = _ParserState.sawA;
        } else {
          _junk(1, OpenPortJunkReason.noise, out);
        }
      case _ParserState.sawA:
        if (byte == _r) {
          _push(byte);
          _state = _ParserState.sawAr;
        } else {
          _reset();
          _junk(1, OpenPortJunkReason.noise, out);
          _step(byte, out);
        }
      case _ParserState.sawAr:
        if (_isDigit(byte)) {
          if (OpenPortChannel.isKnown(byte - 0x30)) {
            _push(byte);
            _state = _ParserState.frameLength;
          } else {
            _reset();
            _junk(2, OpenPortJunkReason.unknownChannel, out);
            _step(byte, out);
          }
        } else if (_isReplyVerb(byte)) {
          _push(byte);
          _state = _ParserState.line;
        } else {
          _reset();
          _junk(2, OpenPortJunkReason.noise, out);
          _step(byte, out);
        }
      case _ParserState.frameLength:
        if (byte == 0) {
          _reset();
          _junk(4, OpenPortJunkReason.zeroLengthFrame, out);
        } else {
          _push(byte);
          _frameRemaining = byte;
          _state = _ParserState.frameBody;
        }
      case _ParserState.frameBody:
        // Once the header is aligned the body is taken by length alone; its
        // bytes are never inspected for `ar`, CR or LF.
        _push(byte);
        _frameRemaining -= 1;
        if (_frameRemaining == 0) {
          final frame = _buildFrame();
          _reset();
          _emit(frame, out);
        }
      case _ParserState.line:
        if (byte == _cr) {
          _push(byte);
          _state = _ParserState.lineCr;
        } else if (byte >= _space && byte <= 0x7E) {
          _push(byte);
          if (_length > maxLineLength) {
            _rejectLine(OpenPortJunkReason.lineTooLong, out);
          }
        } else {
          _push(byte);
          _rejectLine(OpenPortJunkReason.malformedReply, out);
        }
      case _ParserState.lineCr:
        if (byte == _lf) {
          final lineLength = _length - 1;
          final reply = _parseLine(lineLength);
          if (reply == null) {
            // Not consumed whole: a real reply may be fused to the end of a
            // line that lost its own terminator, so the text is rescanned.
            _push(byte);
            // Preserve one malformed event if there is no other header.
            var boundary = 2;
            while (boundary + 2 < _length &&
                !(_buffer[boundary] == _a &&
                    _buffer[boundary + 1] == _r &&
                    (_isReplyVerb(_buffer[boundary + 2]) ||
                        _isDigit(_buffer[boundary + 2])))) {
              boundary++;
            }
            if (boundary + 2 < _length) {
              final suffix = Uint8List.fromList(
                _buffer.sublist(boundary, _length),
              );
              _reset();
              _junk(boundary, OpenPortJunkReason.malformedReply, out);
              for (final b in suffix) {
                _step(b, out);
              }
            } else {
              final count = _length;
              _reset();
              _junk(count, OpenPortJunkReason.malformedReply, out);
            }
          } else {
            _reset();
            _emit(reply, out);
            // The bytes after a raw-tail line are payload of unknown length.
            // Reading them as messages would invent events.
            if (reply.losesSync) _state = _ParserState.stopped;
          }
        } else {
          _push(byte);
          _rejectLine(OpenPortJunkReason.malformedReply, out);
        }
    }
  }

  /// Gives up on a line that cannot be one: drops its `ar` and rescans the
  /// rest, because a real message may start inside what looked like a line
  /// (a reply cut short, then a frame). Each call discards two bytes, so the
  /// rescan terminates.
  void _rejectLine(OpenPortJunkReason reason, _Sink out) {
    final rest = Uint8List.fromList(Uint8List.sublistView(_buffer, 2, _length));
    _reset();
    _junk(2, reason, out);
    for (var i = 0; i < rest.length; i++) {
      _step(rest[i], out);
    }
  }

  OpenPortMessageFrame _buildFrame() {
    final channel = _buffer[2] - 0x30;
    final bodyLength = _buffer[3];
    final status = OpenPortFrameStatus(_buffer[4]);
    final restLength = bodyLength - 1;
    final bool hasTimestamp;
    if (OpenPortChannel.isCanShaped(channel)) {
      hasTimestamp = restLength >= 4;
    } else {
      hasTimestamp = (status.isStart || status.isEnd) && restLength == 4;
    }
    int? timestamp;
    var payloadStart = 5;
    if (hasTimestamp) {
      timestamp =
          (_buffer[5] << 24) |
          (_buffer[6] << 16) |
          (_buffer[7] << 8) |
          _buffer[8];
      payloadStart = 9;
    }
    return OpenPortMessageFrame(
      channel: channel,
      status: status,
      timestampMicros: timestamp,
      payload: Uint8List.fromList(
        Uint8List.sublistView(_buffer, payloadStart, 4 + bodyLength),
      ),
    );
  }

  /// Parses `_buffer[0..lineLength)`, a printable line starting `ar<verb>`.
  /// Returns null for anything that is not exactly a known reply shape.
  OpenPortAsciiReply? _parseLine(int lineLength) {
    final rawLine = String.fromCharCodes(_buffer, 0, lineLength);
    final verb = rawLine[2];
    var index = 3;

    if (verb == 'y' || verb == 'p') {
      return OpenPortAsciiReply(
        kind: OpenPortReplyKind.rawTailUnsupported,
        verb: verb,
        rawLine: rawLine,
      );
    }

    int? channel;
    if (verb == 'f' || verb == 'g' || verb == 'm' || verb == 'w') {
      if (index >= lineLength || !_isDigit(_buffer[index])) return null;
      channel = _buffer[index] - 0x30;
      if (!OpenPortChannel.isKnown(channel)) return null;
      index += 1;
    }

    // The verb (and its channel digit) ends at a space or at the line end.
    if (index < lineLength && _buffer[index] != _space) return null;

    if (verb == 'i') {
      while (index < lineLength && _buffer[index] == _space) {
        index += 1;
      }
      return OpenPortAsciiReply(
        kind: OpenPortReplyKind.info,
        verb: verb,
        rawLine: rawLine,
        text: rawLine.substring(index),
      );
    }

    final tokens = <int>[];
    while (index < lineLength) {
      while (index < lineLength && _buffer[index] == _space) {
        index += 1;
      }
      if (index >= lineLength) break;
      var value = 0;
      var digits = 0;
      while (index < lineLength && _isDigit(_buffer[index])) {
        value = value * 10 + (_buffer[index] - 0x30);
        digits += 1;
        if (digits > 10 || value > 0xFFFFFFFF) return null;
        index += 1;
      }
      if (digits == 0) return null;
      if (index < lineLength && _buffer[index] != _space) return null;
      tokens.add(value);
      if (tokens.length > 8) return null;
    }

    final OpenPortReplyKind kind;
    final int fixed;
    final int maxTrailing;
    switch (verb) {
      case 'o':
        kind = OpenPortReplyKind.ok;
        fixed = 0;
        maxTrailing = 1;
      case 'e':
        kind = OpenPortReplyKind.error;
        fixed = 1;
        maxTrailing = 2;
      case 'r':
        kind = OpenPortReplyKind.pinVoltage;
        fixed = 2;
        maxTrailing = 1;
      case 'f':
        kind = OpenPortReplyKind.filterInstalled;
        fixed = 1;
        maxTrailing = 1;
      case 'g':
        kind = OpenPortReplyKind.configValue;
        fixed = 2;
        maxTrailing = 1;
      case 'm':
        kind = OpenPortReplyKind.periodicStarted;
        fixed = 1;
        maxTrailing = 1;
      case 'w':
        // Two key bytes, then the optional number (PROTOCOL.md section 3).
        kind = OpenPortReplyKind.kLineInitResult;
        fixed = 2;
        maxTrailing = 1;
      default:
        return null;
    }
    if (tokens.length < fixed || tokens.length > fixed + maxTrailing) {
      return null;
    }
    if (verb == 'w' && (tokens[0] > 0xFF || tokens[1] > 0xFF)) return null;
    return OpenPortAsciiReply(
      kind: kind,
      verb: verb,
      rawLine: rawLine,
      channel: channel,
      fields: tokens.sublist(0, fixed),
      trailing: tokens.sublist(fixed),
    );
  }
}

/// The only command verbs this driver can put on the wire.
///
/// Absent on purpose, and therefore unrepresentable: `atx` (restarts the
/// cable into its bootloader), `atp` (application service, used by the
/// firmware updater), `atv` (drives a voltage or a ground onto an OBD pin),
/// `atm` / `atn` / `atl` (periodic messages that keep transmitting after the
/// app is gone) and `atw` / `aty` (K-line initialisation).
enum OpenPortVerb {
  identify('i'),
  closeAllChannels('a'),
  reset('z'),
  openChannel('o'),
  closeChannel('c'),
  installFilter('f'),
  removeFilter('k'),
  getConfig('g'),
  setConfig('s'),
  transmit('t'),
  readPin('r');

  const OpenPortVerb(this.letter);

  /// The letter after `at`.
  final String letter;
}

/// J2534 filter types accepted by `atf`.
enum OpenPortFilterType {
  pass(1),
  block(2),
  flowControl(3);

  const OpenPortFilterType(this.wireValue);

  final int wireValue;
}

/// One complete host-to-device command.
///
/// [bytes] is the ASCII line, CR LF and the binary payload together, because
/// they must leave in a single write: a payload that follows its line about
/// 15 ms later draws `are 10` and is then read as the next command
/// (PROTOCOL.md section 2).
///
/// There is no public constructor and no builder that takes a string. A
/// command can only be one of the factories below.
final class OpenPortCommand {
  /// Lowest command number. Below 256 a number could be mistaken for a
  /// K-line key byte, an `are` detail or the 0 that ends an unnumbered
  /// `arf` / `arg` (PROTOCOL.md section 3).
  static const int minSequence = 256;
  static const int maxSequence = 65535;

  /// Normal-addressing ISO 15765 payload limit, including the four-byte ID.
  /// Extended addressing contributes one additional address byte.
  static const int maxTransmitPayload = 4099;

  /// Pins that answer `atr`; every other pin answers `are 19`
  /// (PROTOCOL.md section 8.2).
  static const Set<int> readablePins = {8, 12, 16, 17};

  final OpenPortVerb verb;

  /// The number the reply must echo; null only for `ati`, which ignores one.
  final int? sequence;

  /// Line, CR LF and payload. Unmodifiable.
  final Uint8List bytes;

  /// Length of the ASCII line including its CR LF.
  final int lineLength;

  /// Takes only what follows `at<letter>`. The verb letter is written here,
  /// from the enum, so no factory can emit a verb other than its own.
  OpenPortCommand._(
    this.verb,
    this.sequence,
    String arguments, [
    List<int>? payload,
  ]) : lineLength = 3 + arguments.length + 2,
       bytes = _assemble(verb, arguments, payload);

  static Uint8List _assemble(
    OpenPortVerb verb,
    String arguments,
    List<int>? payload,
  ) {
    final builder = BytesBuilder(copy: false);
    builder.add(const [0x61, 0x74]);
    builder.add(verb.letter.codeUnits);
    builder.add(arguments.codeUnits);
    builder.add(const [0x0D, 0x0A]);
    if (payload != null) builder.add(payload);
    return builder.toBytes().asUnmodifiableView();
  }

  /// The line without CR LF, for logs and tests.
  String get line => String.fromCharCodes(bytes, 0, lineLength - 2);

  /// Bytes sent once before the first command. They end a partial line a
  /// previous session may have left in the cable's parser, which otherwise
  /// swallows the next command (PROTOCOL.md section 9.1). Not a command and
  /// never answered.
  static Uint8List lineFlushPreamble() =>
      Uint8List.fromList(const [0x0D, 0x0A, 0x0D, 0x0A]);

  static int _sequence(int sequence) {
    if (sequence < minSequence || sequence > maxSequence) {
      throw RangeError.range(sequence, minSequence, maxSequence, 'sequence');
    }
    return sequence;
  }

  static int _channel(int channel) {
    if (!OpenPortChannel.isKnown(channel)) {
      throw RangeError.range(
        channel,
        OpenPortChannel.lowest,
        OpenPortChannel.highest,
        'channel',
      );
    }
    return channel;
  }

  static int _u32(int value, String name) {
    if (value < 0 || value > 0xFFFFFFFF) {
      throw RangeError.range(value, 0, 0xFFFFFFFF, name);
    }
    return value;
  }

  static void _bytesInRange(List<int> bytes, String name) {
    for (final b in bytes) {
      if (b < 0 || b > 255) {
        throw ArgumentError.value(b, name, 'not a byte');
      }
    }
  }

  /// `ati`: reports the firmware version. Carries no number.
  factory OpenPortCommand.identify() =>
      OpenPortCommand._(OpenPortVerb.identify, null, '');

  /// `ata`: closes every channel and switches every output off.
  factory OpenPortCommand.closeAllChannels({required int sequence}) =>
      OpenPortCommand._(
        OpenPortVerb.closeAllChannels,
        sequence,
        ' ${_sequence(sequence)}',
      );

  /// `atz`: resets the cable.
  factory OpenPortCommand.reset({required int sequence}) => OpenPortCommand._(
    OpenPortVerb.reset,
    sequence,
    ' ${_sequence(sequence)}',
  );

  /// `ato<ch> <flags> <baud> 0`. The cable ignores the fourth field.
  factory OpenPortCommand.openChannel({
    required int channel,
    required int connectFlags,
    required int baudRate,
    int bookkeeping = 0,
    required int sequence,
  }) => OpenPortCommand._(
    OpenPortVerb.openChannel,
    sequence,
    '${_channel(channel)} ${_u32(connectFlags, 'connectFlags')} '
    '${_u32(baudRate, 'baudRate')} ${_u32(bookkeeping, 'bookkeeping')} ${_sequence(sequence)}',
  );

  /// `atc<ch>`.
  factory OpenPortCommand.closeChannel({
    required int channel,
    required int sequence,
  }) => OpenPortCommand._(
    OpenPortVerb.closeChannel,
    sequence,
    '${_channel(channel)} ${_sequence(sequence)}',
  );

  /// `atf<ch> <type> <txflags> <len>` followed by mask, pattern and, for a
  /// flow-control filter, the flow-control message. `<len>` is the length of
  /// ONE of them; a wrong payload length knocks the cable's parser out of
  /// step, so the three lengths are checked here.
  factory OpenPortCommand.installFilter({
    required int channel,
    required OpenPortFilterType type,
    required int txFlags,
    required List<int> mask,
    required List<int> pattern,
    List<int>? flowControl,
    required int sequence,
  }) {
    if (mask.isEmpty || mask.length > 12) {
      throw RangeError.range(mask.length, 1, 12, 'mask.length');
    }
    if (pattern.length != mask.length) {
      throw ArgumentError.value(pattern.length, 'pattern.length');
    }
    final needsFlowControl = type == OpenPortFilterType.flowControl;
    if (needsFlowControl != (flowControl != null)) {
      throw ArgumentError.value(flowControl, 'flowControl');
    }
    if (flowControl != null && flowControl.length != mask.length) {
      throw ArgumentError.value(flowControl.length, 'flowControl.length');
    }
    _bytesInRange(mask, 'mask');
    _bytesInRange(pattern, 'pattern');
    if (flowControl != null) _bytesInRange(flowControl, 'flowControl');
    return OpenPortCommand._(
      OpenPortVerb.installFilter,
      sequence,
      '${_channel(channel)} ${type.wireValue} ${_u32(txFlags, 'txFlags')} '
      '${mask.length} ${_sequence(sequence)}',
      [...mask, ...pattern, ...?flowControl],
    );
  }

  /// `atk<ch> <filter_id>`.
  factory OpenPortCommand.removeFilter({
    required int channel,
    required int filterId,
    required int sequence,
  }) => OpenPortCommand._(
    OpenPortVerb.removeFilter,
    sequence,
    '${_channel(channel)} ${_u32(filterId, 'filterId')} '
    '${_sequence(sequence)}',
  );

  /// `atk<ch> -1`: removes every filter of the channel.
  factory OpenPortCommand.removeAllFilters({
    required int channel,
    required int sequence,
  }) => OpenPortCommand._(
    OpenPortVerb.removeFilter,
    sequence,
    '${_channel(channel)} -1 ${_sequence(sequence)}',
  );

  /// `atg<ch> <param>`.
  factory OpenPortCommand.getConfig({
    required int channel,
    required int parameter,
    required int sequence,
  }) => OpenPortCommand._(
    OpenPortVerb.getConfig,
    sequence,
    '${_channel(channel)} ${_u32(parameter, 'parameter')} '
    '${_sequence(sequence)}',
  );

  /// `ats<ch> <param> <value>`.
  factory OpenPortCommand.setConfig({
    required int channel,
    required int parameter,
    required int value,
    required int sequence,
  }) => OpenPortCommand._(
    OpenPortVerb.setConfig,
    sequence,
    '${_channel(channel)} ${_u32(parameter, 'parameter')} '
    '${_u32(value, 'value')} ${_sequence(sequence)}',
  );

  /// `att<ch> <len> <txflags> <budget_us>` followed by the message.
  ///
  /// Always numbered: an `att` without a number is never answered and makes
  /// the cable deaf for about a second (PROTOCOL.md section 4). The budget
  /// must be non-zero for the same reason a number is required: the outcome
  /// of a transmit has to be observable.
  factory OpenPortCommand.transmit({
    required int channel,
    required int txFlags,
    required int budgetMicros,
    required List<int> payload,
    required int sequence,
  }) {
    // bisak/openport-j2534 src/op_j2534.c:529-547: raw CAN includes the
    // four-byte id; ISO 15765 adds an address byte when flag 0x80 is set.
    // For the offline K-line encoder, retain its existing nonempty bound.
    final int least;
    final int most;
    if (channel == OpenPortChannel.iso15765) {
      final extended = (txFlags & 0x80) != 0;
      least = extended ? 5 : 4;
      most = extended ? 4100 : maxTransmitPayload;
    } else if (channel == OpenPortChannel.can) {
      least = 4;
      most = 12;
    } else {
      least = 1;
      most = maxTransmitPayload;
    }
    if (payload.length < least || payload.length > most) {
      throw RangeError.range(payload.length, least, most, 'payload.length');
    }
    if (budgetMicros < 1 || budgetMicros > 0xFFFFFFFF) {
      throw RangeError.range(budgetMicros, 1, 0xFFFFFFFF, 'budgetMicros');
    }
    _bytesInRange(payload, 'payload');
    return OpenPortCommand._(
      OpenPortVerb.transmit,
      sequence,
      '${_channel(channel)} ${payload.length} ${_u32(txFlags, 'txFlags')} '
      '$budgetMicros ${_sequence(sequence)}',
      payload,
    );
  }

  /// `atr <pin>`: reads a pin voltage. Note the space before the pin.
  factory OpenPortCommand.readPin({required int pin, required int sequence}) {
    if (!readablePins.contains(pin)) {
      throw ArgumentError.value(pin, 'pin', 'not a readable pin');
    }
    return OpenPortCommand._(
      OpenPortVerb.readPin,
      sequence,
      ' $pin ${_sequence(sequence)}',
    );
  }

  @override
  String toString() => 'OpenPortCommand($line)';
}

/// Hands out command numbers in 256..65535, wrapping back to 256.
///
/// A number whose command was never answered stays withheld: its reply may
/// still be in the cable or in a USB buffer, and if the number were handed
/// out again that old reply would complete the new command (PROTOCOL.md
/// section 9.2).
final class OpenPortSequencer {
  /// Finite number space. Exhaustion fails closed until a reply is drained.
  static const int maxUnresolved = 65280;

  int _next;
  final Set<int> _unresolved = <int>{};

  OpenPortSequencer({int first = OpenPortCommand.minSequence})
    : _next = OpenPortCommand._sequence(first);

  /// Numbers currently withheld.
  int get unresolvedCount => _unresolved.length;

  bool isUnresolved(int sequence) => _unresolved.contains(sequence);

  static int _after(int value) => value == OpenPortCommand.maxSequence
      ? OpenPortCommand.minSequence
      : value + 1;

  /// Returns the next number that is not withheld, and advances.
  int next() {
    if (_unresolved.length == maxUnresolved) {
      throw StateError('openport_sequence_exhausted');
    }
    var value = _next;
    while (_unresolved.contains(value)) {
      value = _after(value);
    }
    _next = _after(value);
    return value;
  }

  /// Withholds [sequence]: its command went out and nothing answered it.
  void markUnresolved(int sequence) {
    OpenPortCommand._sequence(sequence);
    _unresolved.add(sequence);
  }

  /// Releases [sequence]: its late reply has now been seen and dropped.
  void resolve(int sequence) => _unresolved.remove(sequence);
}
