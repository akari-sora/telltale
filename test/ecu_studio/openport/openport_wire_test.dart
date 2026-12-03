library;

import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/openport/openport_wire.dart';

import 'support/openport_test_support.dart';

// Fixture sources. "bisak" is bisak/openport-j2534@343fc1b5.
//   PROTOCOL = bisak docs/PROTOCOL.md
//   test_frames.c / test_golden.c / test_proto.c = bisak tests/unit/
//   corpus = bisak tests/fuzz/corpus/
// Expected values are typed by hand from those sources. Where the upstream
// parser behaves differently on purpose, the comment says so.

OpenPortMessageFrame _frame(
  int channel,
  int status,
  int? timestamp,
  List<int> payload,
) => OpenPortMessageFrame(
  channel: channel,
  status: OpenPortFrameStatus(status),
  timestampMicros: timestamp,
  payload: Uint8List.fromList(payload),
);

OpenPortAsciiReply _reply(
  OpenPortReplyKind kind,
  String line, {
  int? channel,
  List<int> fields = const [],
  List<int> trailing = const [],
  String? text,
}) => OpenPortAsciiReply(
  kind: kind,
  verb: line[2],
  rawLine: line,
  channel: channel,
  fields: fields,
  trailing: trailing,
  text: text,
);

List<OpenPortInbound> _parse(Iterable<List<int>> chunks) {
  final parser = OpenPortWireParser();
  final out = <OpenPortInbound>[];
  for (final chunk in chunks) {
    out.addAll(parser.add(Uint8List.fromList(chunk)));
  }
  out.addAll(parser.finish());
  return out;
}

/// Replays [bytes] whole, one byte per chunk and under 200 seeded random
/// fragmentations. Every replay must give exactly [expected].
void _expectUnderEveryFragmentation(
  List<int> bytes,
  List<OpenPortInbound> expected,
) {
  expect(_parse([bytes]), expected, reason: 'whole');
  expect(
    _parse([
      for (final b in bytes) [b],
    ]),
    expected,
    reason: 'byte at a time',
  );
  for (var seed = 0; seed < 200; seed++) {
    expect(
      _parse(fragment(bytes, Random(seed))),
      expected,
      reason: 'random fragmentation, seed $seed',
    );
  }
}

/// How many stream bytes an event accounts for.
int _span(OpenPortInbound event) => switch (event) {
  OpenPortAsciiReply() => event.rawLine.length + 2,
  OpenPortMessageFrame() =>
    5 + (event.timestampMicros == null ? 0 : 4) + event.payload.length,
  OpenPortJunk() => event.byteCount,
};

void main() {
  test('K-line command encoding preserves its existing bounded payload', () {
    final command = OpenPortCommand.transmit(
      channel: 3,
      txFlags: 0,
      budgetMicros: 50000,
      payload: [0x01],
      sequence: 311,
    );
    expect(command.bytes, [...ascii('att3 1 0 50000 311\r\n'), 1]);
  });
  group('binary frames', () {
    test('the frame captured from a real cable', () {
      // test_frames.c lines 8-27, also PROTOCOL section 7.1 and corpus
      // frame_real.bin: channel 6, status 0x10, timestamp 0x1950B80C, payload
      // the CAN id 0x7E0.
      final bytes = hex('61 72 36 09 10 19 50 b8 0c 00 00 07 e0');
      _expectUnderEveryFragmentation(bytes, [
        _frame(6, 0x10, 0x1950B80C, [0x00, 0x00, 0x07, 0xE0]),
      ]);
      final frame = _parse([bytes]).single as OpenPortMessageFrame;
      expect(frame.status.isTransmitIndication, isTrue);
      expect(frame.status.isStart, isFalse);
      expect(frame.status.isEnd, isFalse);
      expect(frame.status.isLoopback, isFalse);
    });

    test('status bits are the ones the wire uses', () {
      // PROTOCOL section 7.2; test_frames.c lines 29-44.
      const start = OpenPortFrameStatus(0x80);
      const end = OpenPortFrameStatus(0x40);
      const loopback = OpenPortFrameStatus(0x20);
      const txDone = OpenPortFrameStatus(0x10);
      const unknown08 = OpenPortFrameStatus(0x08);
      const extended = OpenPortFrameStatus(0x04);
      const wide = OpenPortFrameStatus(0x02);
      const bit01 = OpenPortFrameStatus(0x01);
      expect(
        [start.isStart, start.isEnd, start.isLoopback],
        [true, false, false],
      );
      expect([end.isStart, end.isEnd, end.isLoopback], [false, true, false]);
      expect(loopback.isLoopback, isTrue);
      expect(loopback.isTransmitIndication, isFalse);
      expect(txDone.isTransmitIndication, isTrue);
      expect(txDone.isLoopback, isFalse);
      expect(unknown08.hasUnknownBit08, isTrue);
      expect(extended.isExtendedAddressing, isTrue);
      expect(wide.is29BitId, isTrue);
      expect(wide.isStart, isFalse);
      expect(bit01.hasUnassignedBit01, isTrue);
      // 0xA0 is a loopback start, 0x60 a loopback end.
      const a0 = OpenPortFrameStatus(0xA0);
      const s60 = OpenPortFrameStatus(0x60);
      expect([a0.isStart, a0.isLoopback, a0.isEnd], [true, true, false]);
      expect([s60.isEnd, s60.isLoopback, s60.isStart], [true, true, false]);
      const plain = OpenPortFrameStatus(0x00);
      expect([
        plain.isStart,
        plain.isEnd,
        plain.isLoopback,
        plain.isTransmitIndication,
        plain.is29BitId,
        plain.isExtendedAddressing,
        plain.hasUnknownBit08,
        plain.hasUnassignedBit01,
      ], everyElement(isFalse));
    });

    test('every proper prefix of a frame yields nothing until the end', () {
      // test_frames.c lines 46-58.
      final bytes = hex('61 72 36 09 10 19 50 b8 0c 00 00 07 e0');
      for (var n = 1; n < bytes.length; n++) {
        final parser = OpenPortWireParser();
        expect(parser.add(Uint8List.sublistView(bytes, 0, n)), isEmpty);
        expect(parser.bufferedBytes, n);
      }
    });

    test('bounds: undersized, status-only, empty, minimum, maximum', () {
      // test_frames.c lines 60-110.
      // Shorter than status + timestamp: no timestamp is invented and the
      // body is delivered as data.
      _expectUnderEveryFragmentation(hex('61 72 36 03 00 11 22'), [
        _frame(6, 0x00, null, [0x11, 0x22]),
      ]);
      // Status byte only.
      _expectUnderEveryFragmentation(hex('61 72 36 01 40'), [
        _frame(6, 0x40, null, []),
      ]);
      // Zero length is malformed: four bytes of junk.
      _expectUnderEveryFragmentation(hex('61 72 36 00'), [
        const OpenPortJunk(4, OpenPortJunkReason.zeroLengthFrame),
      ]);
      // Exactly status + timestamp.
      _expectUnderEveryFragmentation(hex('61 72 36 05 40 00 00 00 01'), [
        _frame(6, 0x40, 1, []),
      ]);
      // The largest a one-byte length can describe: 255 = status + 4
      // timestamp bytes + 250 payload bytes, all 0xAB after the status.
      final max = Uint8List.fromList([
        0x61,
        0x72,
        0x35,
        0xFF,
        0x80,
        for (var i = 0; i < 254; i++) 0xAB,
      ]);
      expect(max.length, 4 + 255);
      _expectUnderEveryFragmentation(max, [
        _frame(5, 0x80, 0xABABABAB, [for (var i = 0; i < 250; i++) 0xAB]),
      ]);
    });

    test('a three-byte CAN body cannot hold a timestamp either', () {
      _expectUnderEveryFragmentation(hex('61 72 35 04 00 01 02 03'), [
        _frame(5, 0x00, null, [0x01, 0x02, 0x03]),
      ]);
    });

    test('K-line channels keep their own layout', () {
      // test_frames.c lines 112-160 and 281-297; PROTOCOL section 7.9.
      // A plain K-line data frame carries no timestamp.
      _expectUnderEveryFragmentation(hex('61 72 33 06 00 80 f0 10 01 ff'), [
        _frame(3, 0x00, null, [0x80, 0xF0, 0x10, 0x01, 0xFF]),
      ]);
      // START and END with a four-byte body: the timestamp and nothing else.
      _expectUnderEveryFragmentation(hex('61 72 33 05 80 00 01 02 03'), [
        _frame(3, 0x80, 0x00010203, []),
      ]);
      _expectUnderEveryFragmentation(hex('61 72 34 05 40 00 01 02 04'), [
        _frame(4, 0x40, 0x00010204, []),
      ]);
      // A bare END.
      _expectUnderEveryFragmentation(hex('61 72 33 01 40'), [
        _frame(3, 0x40, null, []),
      ]);
      // The same body on raw CAN does carry the timestamp.
      _expectUnderEveryFragmentation(
        hex('61 72 35 0a 00 00 01 02 03 80 f0 10 01 ff'),
        [
          _frame(5, 0x00, 0x00010203, [0x80, 0xF0, 0x10, 0x01, 0xFF]),
        ],
      );
      // A K-line END with more than four bytes is data.
      _expectUnderEveryFragmentation(
        hex('61 72 33 09 40 01 02 03 04 05 06 07 08'),
        [
          _frame(3, 0x40, null, [1, 2, 3, 4, 5, 6, 7, 8]),
        ],
      );
      // A 0x10 frame on K-line is data too: no transmit indication there.
      _expectUnderEveryFragmentation(hex('61 72 33 05 10 0a 0b 0c 0d'), [
        _frame(3, 0x10, null, [0x0A, 0x0B, 0x0C, 0x0D]),
      ]);
      // L line and the jack follow the K-line rule (channels 7, 8, 9).
      _expectUnderEveryFragmentation(hex('61 72 37 05 80 00 00 00 09'), [
        _frame(7, 0x80, 9, []),
      ]);
      for (final digit in [0x37, 0x38, 0x39]) {
        final bytes = Uint8List.fromList([
          0x61, 0x72, digit, 0x09, 0x00, //
          1, 2, 3, 4, 5, 6, 7, 8,
        ]);
        _expectUnderEveryFragmentation(bytes, [
          _frame(digit - 0x30, 0x00, null, [1, 2, 3, 4, 5, 6, 7, 8]),
        ]);
      }
    });

    test('the measured K-line echo', () {
      // PROTOCOL section 7.9, bench echo of 68 6A F1 01 00:
      //   ar3 05 a0 22 a6 cb 63   loopback start, timestamp
      //   ar3 06 20 68 6a f1 01 00   loopback data, no timestamp
      //   ar3 05 60 22 a7 28 b2   loopback end, timestamp
      final bytes = cat([
        hex('61 72 33 05 a0 22 a6 cb 63'),
        hex('61 72 33 06 20 68 6a f1 01 00'),
        hex('61 72 33 05 60 22 a7 28 b2'),
        ascii('aro\r\n'),
      ]);
      _expectUnderEveryFragmentation(bytes, [
        _frame(3, 0xA0, 0x22A6CB63, []),
        _frame(3, 0x20, null, [0x68, 0x6A, 0xF1, 0x01, 0x00]),
        _frame(3, 0x60, 0x22A728B2, []),
        _reply(OpenPortReplyKind.ok, 'aro'),
      ]);
    });

    test('a frame between a command and its reply, and several coalesced', () {
      // test_frames.c lines 230-248.
      final bytes = cat([
        hex('61 72 36 09 10 19 50 b8 0c 00 00 07 e0'),
        ascii('aro\r\n'),
        hex('61 72 36 09 10 19 50 b8 0c 00 00 07 e0'),
        ascii('arr 16 12480 300\r\n'),
      ]);
      _expectUnderEveryFragmentation(bytes, [
        _frame(6, 0x10, 0x1950B80C, [0x00, 0x00, 0x07, 0xE0]),
        _reply(OpenPortReplyKind.ok, 'aro'),
        _frame(6, 0x10, 0x1950B80C, [0x00, 0x00, 0x07, 0xE0]),
        _reply(
          OpenPortReplyKind.pinVoltage,
          'arr 16 12480 300',
          fields: [16, 12480],
          trailing: [300],
        ),
      ]);
    });

    test('payload bytes that look like framing are never scanned', () {
      // Payload after the timestamp: "ar6", CR LF, "aro", CR LF, "ar".
      final payload = [
        0x61, 0x72, 0x36, 0x0D, 0x0A, 0x61, 0x72, 0x6F, 0x0D, 0x0A, 0x61, //
        0x72,
      ];
      final bytes = cat([
        [0x61, 0x72, 0x36, 5 + payload.length, 0x40, 0x61, 0x72, 0x0D, 0x0A],
        payload,
        ascii('aro 400\r\n'),
      ]);
      _expectUnderEveryFragmentation(bytes, [
        // The timestamp bytes are "ar\r\n" as well: 0x61720D0A.
        _frame(6, 0x40, 0x61720D0A, payload),
        _reply(OpenPortReplyKind.ok, 'aro 400', trailing: [400]),
      ]);
    });
  });

  group('golden traces from a vehicle', () {
    test('Caddy VIN reply: id-only START, then id + data END', () {
      // test_golden.c lines 61-119: a ReadDataByIdentifier F190 answer from
      // a 2012 VW Caddy, timestamps 0x1000. The 17 VIN characters of the
      // upstream fixture are replaced by the synthetic TELLTALE0TEST0001,
      // same length, so the frame lengths are unchanged (0x09 and 0x1d).
      final bytes = cat([
        hex('61 72 36 09 80 00 00 10 00 00 00 07 e8'),
        hex('61 72 36 1d 40 00 00 10 00 00 00 07 e8 62 f1 90'),
        ascii('TELLTALE0TEST0001'),
      ]);
      _expectUnderEveryFragmentation(bytes, [
        _frame(6, 0x80, 0x1000, [0x00, 0x00, 0x07, 0xE8]),
        _frame(6, 0x40, 0x1000, [
          0x00, 0x00, 0x07, 0xE8, 0x62, 0xF1, 0x90, //
          0x54, 0x45, 0x4C, 0x4C, 0x54, 0x41, 0x4C, 0x45, 0x30, //
          0x54, 0x45, 0x53, 0x54, 0x30, 0x30, 0x30, 0x31,
        ]),
      ]);
    });

    test('raw CAN frames carry status 0x00', () {
      // test_golden.c lines 121-157: our own request echoed, then the
      // ECU's reply, both status 0x00 on channel 5.
      final bytes = cat([
        hex('61 72 35 11 00 00 00 20 00'),
        hex('00 00 07 df 02 01 00 55 55 55 55 55'),
        hex('61 72 35 11 00 00 00 20 01'),
        hex('00 00 07 e8 06 41 00 98 3b a0 13 00'),
      ]);
      _expectUnderEveryFragmentation(bytes, [
        _frame(5, 0x00, 0x2000, hex('00 00 07 df 02 01 00 55 55 55 55 55')),
        _frame(5, 0x00, 0x2001, hex('00 00 07 e8 06 41 00 98 3b a0 13 00')),
      ]);
    });

    test('0x10 is an 11-bit transmit indication, 0x12 a 29-bit one', () {
      // test_golden.c lines 159-191; PROTOCOL section 7.4.
      final bytes = cat([
        hex('61 72 36 09 10 00 00 30 00 00 00 07 e0'),
        hex('61 72 36 09 12 00 00 30 01 00 00 07 e0'),
      ]);
      final events = _parse([bytes]);
      _expectUnderEveryFragmentation(bytes, [
        _frame(6, 0x10, 0x3000, [0x00, 0x00, 0x07, 0xE0]),
        _frame(6, 0x12, 0x3001, [0x00, 0x00, 0x07, 0xE0]),
      ]);
      final narrow = (events[0] as OpenPortMessageFrame).status;
      final wide = (events[1] as OpenPortMessageFrame).status;
      expect(narrow.is29BitId, isFalse);
      expect(wide.is29BitId, isTrue);
      expect(wide.isTransmitIndication, isTrue);
      // 0x02 is not a start-of-message marker (PROTOCOL section 13).
      expect(wide.isStart, isFalse);
    });
  });

  group('70-byte chunk shapes (PROTOCOL section 7.6)', () {
    // "Message size (id + data)" 133 arrives as chunks of 73 + 64 payload
    // bytes after the announcement; 259 as 73 + 74 + 74 + 50. Each chunk
    // payload is the 4 id bytes plus data, so the data splits 69 + 60 and
    // 69 + 70 + 70 + 46.
    test('133 = 73 + 64', () {
      final data = pattern(129);
      final frames = segmentedFrames(0x7E8, data, timestamp: 0x100);
      expect(frames.map((f) => f.length - 9), [4, 73, 64]);
      final expected = [
        _frame(6, 0x80, 0x100, canId(0x7E8)),
        _frame(6, 0x00, 0x101, [...canId(0x7E8), ...data.sublist(0, 69)]),
        _frame(6, 0x40, 0x102, [...canId(0x7E8), ...data.sublist(69)]),
      ];
      _expectUnderEveryFragmentation(cat(frames), expected);
    });

    test('259 = 73 + 74 + 74 + 50', () {
      final data = pattern(255);
      final frames = segmentedFrames(0x7E8, data, timestamp: 0x200);
      expect(frames.map((f) => f.length - 9), [4, 73, 74, 74, 50]);
      final expected = [
        _frame(6, 0x80, 0x200, canId(0x7E8)),
        _frame(6, 0x00, 0x201, [...canId(0x7E8), ...data.sublist(0, 69)]),
        _frame(6, 0x00, 0x202, [...canId(0x7E8), ...data.sublist(69, 139)]),
        _frame(6, 0x00, 0x203, [...canId(0x7E8), ...data.sublist(139, 209)]),
        _frame(6, 0x40, 0x204, [...canId(0x7E8), ...data.sublist(209)]),
      ];
      _expectUnderEveryFragmentation(cat(frames), expected);
    });
  });

  group('ASCII replies', () {
    test('every reply example of PROTOCOL section 3', () {
      // The "Measured 2026-09-13" block and the reply table.
      final cases = <String, OpenPortAsciiReply>{
        'aro 2': _reply(OpenPortReplyKind.ok, 'aro 2', trailing: [2]),
        'arr 16 108 3': _reply(
          OpenPortReplyKind.pinVoltage,
          'arr 16 108 3',
          fields: [16, 108],
          trailing: [3],
        ),
        'arf6 0 8': _reply(
          OpenPortReplyKind.filterInstalled,
          'arf6 0 8',
          channel: 6,
          fields: [0],
          trailing: [8],
        ),
        'arg6 30 0 10': _reply(
          OpenPortReplyKind.configValue,
          'arg6 30 0 10',
          channel: 6,
          fields: [30, 0],
          trailing: [10],
        ),
        'are 1 9': _reply(
          OpenPortReplyKind.error,
          'are 1 9',
          fields: [1],
          trailing: [9],
        ),
        'are 13 14': _reply(
          OpenPortReplyKind.error,
          'are 13 14',
          fields: [13],
          trailing: [14],
        ),
        'are 7 10': _reply(
          OpenPortReplyKind.error,
          'are 7 10',
          fields: [7],
          trailing: [10],
        ),
        'aro 1': _reply(OpenPortReplyKind.ok, 'aro 1', trailing: [1]),
        'aro': _reply(OpenPortReplyKind.ok, 'aro'),
        'are 9': _reply(OpenPortReplyKind.error, 'are 9', fields: [9]),
        'ari main code version : 1.17.4877': _reply(
          OpenPortReplyKind.info,
          'ari main code version : 1.17.4877',
          text: 'main code version : 1.17.4877',
        ),
        'arm6 1 12': _reply(
          OpenPortReplyKind.periodicStarted,
          'arm6 1 12',
          channel: 6,
          fields: [1],
          trailing: [12],
        ),
        'arw3 8 8': _reply(
          OpenPortReplyKind.kLineInitResult,
          'arw3 8 8',
          channel: 3,
          fields: [8, 8],
        ),
        'ary3 2': _reply(OpenPortReplyKind.rawTailUnsupported, 'ary3 2'),
        'ary4 0 77': _reply(OpenPortReplyKind.rawTailUnsupported, 'ary4 0 77'),
        'arp 5 4': _reply(OpenPortReplyKind.rawTailUnsupported, 'arp 5 4'),
      };
      cases.forEach((line, expected) {
        _expectUnderEveryFragmentation(ascii('$line\r\n'), [expected]);
      });
      expect(cases['aro 2']!.sequence, 2);
      expect(cases['aro']!.sequence, isNull);
      expect(cases['are 1 9']!.errorCode, 1);
      expect(cases['are 1 9']!.sequence, isNull);
      expect(cases['arw3 8 8']!.sequence, isNull);
      expect(cases['arr 16 108 3']!.errorCode, isNull);
      expect(cases['ary3 2']!.losesSync, isTrue);
      expect(cases['arp 5 4']!.losesSync, isTrue);
      expect(cases['aro 2']!.losesSync, isFalse);
    });

    test(
      'a truncated numeric line preserves the complete reply fused to it',
      () {
        _expectUnderEveryFragmentation(ascii('arr 16 7aro 303\r\n'), [
          const OpenPortJunk(8, OpenPortJunkReason.malformedReply),
          _reply(OpenPortReplyKind.ok, 'aro 303', trailing: [303]),
        ]);
      },
    );

    test(
      'raw-tail bytes stay opaque through finish until an explicit reset',
      () {
        final parser = OpenPortWireParser();
        parser.add(ascii('arp 5 9\r\n'));
        expect(parser.isStopped, isTrue);
        expect(parser.add(ascii('aro 400\r\n')), isEmpty);
        expect(parser.finish(), [
          const OpenPortJunk(9, OpenPortJunkReason.afterSyncLoss),
        ]);
        expect(parser.isStopped, isTrue);
        parser.reset();
        expect(parser.add(ascii('aro 401\r\n')), [
          _reply(OpenPortReplyKind.ok, 'aro 401', trailing: [401]),
        ]);
      },
    );

    test('reply examples of test_proto.c', () {
      // test_proto.c lines 68-141.
      _expectUnderEveryFragmentation(ascii('are 10 6\r\n'), [
        _reply(
          OpenPortReplyKind.error,
          'are 10 6',
          fields: [10],
          trailing: [6],
        ),
      ]);
      _expectUnderEveryFragmentation(ascii('are 5 100 7\r\n'), [
        _reply(
          OpenPortReplyKind.error,
          'are 5 100 7',
          fields: [5],
          trailing: [100, 7],
        ),
      ]);
      _expectUnderEveryFragmentation(ascii('arr 16 12480\r\n'), [
        _reply(
          OpenPortReplyKind.pinVoltage,
          'arr 16 12480',
          fields: [16, 12480],
        ),
      ]);
      _expectUnderEveryFragmentation(ascii('arg6 1 500000 0\r\n'), [
        _reply(
          OpenPortReplyKind.configValue,
          'arg6 1 500000 0',
          channel: 6,
          fields: [1, 500000],
          trailing: [0],
        ),
      ]);
      _expectUnderEveryFragmentation(ascii('arf6 0 0\r\n'), [
        _reply(
          OpenPortReplyKind.filterInstalled,
          'arf6 0 0',
          channel: 6,
          fields: [0],
          trailing: [0],
        ),
      ]);
    });

    test('no prefix of a reply decodes early', () {
      // test_proto.c lines 147-156.
      final full = ascii('arr 16 12480\r\n');
      for (var n = 1; n < full.length; n++) {
        final parser = OpenPortWireParser();
        expect(parser.add(Uint8List.sublistView(full, 0, n)), isEmpty);
      }
    });

    test('an ary reply is loss of sync, its raw bytes are not trusted', () {
      // test_frames.c lines 162-184 feeds "ary3 2" CR LF 55 08 "aro" CR LF
      // and expects the two raw bytes to be consumed as part of the reply.
      // This driver never sends aty, so it does not trust the count: the
      // line is reported as a sync-losing reply and what follows is parsed
      // as an ordinary stream (two bytes of noise, then the aro).
      final bytes = cat([
        ascii('ary3 2\r\n'),
        [0x55, 0x08],
        ascii('aro\r\n'),
      ]);
      _expectUnderEveryFragmentation(bytes, [
        _reply(OpenPortReplyKind.rawTailUnsupported, 'ary3 2'),
        const OpenPortJunk(7, OpenPortJunkReason.afterSyncLoss),
      ]);
    });

    test('arw carries its bytes on the line and nothing after it', () {
      // test_frames.c lines 186-200.
      _expectUnderEveryFragmentation(ascii('arw3 8 8\r\naro\r\n'), [
        _reply(
          OpenPortReplyKind.kLineInitResult,
          'arw3 8 8',
          channel: 3,
          fields: [8, 8],
        ),
        _reply(OpenPortReplyKind.ok, 'aro'),
      ]);
    });
  });

  group('fuzz corpus (bisak tests/fuzz/corpus)', () {
    // Each file's bytes are embedded as read with a hex dump of the file.
    test('config.bin', () {
      _expectUnderEveryFragmentation(
        hex('61 72 67 36 20 31 20 35 30 30 30 30 30 20 30 0d 0a'),
        [
          _reply(
            OpenPortReplyKind.configValue,
            'arg6 1 500000 0',
            channel: 6,
            fields: [1, 500000],
            trailing: [0],
          ),
        ],
      );
    });

    test('desync.bin', () {
      _expectUnderEveryFragmentation(hex('de ad be 61 72 6f 0d 0a'), [
        const OpenPortJunk(3, OpenPortJunkReason.noise),
        _reply(OpenPortReplyKind.ok, 'aro'),
      ]);
    });

    test('err.bin', () {
      _expectUnderEveryFragmentation(hex('61 72 65 20 39 0d 0a'), [
        _reply(OpenPortReplyKind.error, 'are 9', fields: [9]),
      ]);
    });

    test('err_detail.bin', () {
      _expectUnderEveryFragmentation(hex('61 72 65 20 31 30 20 36 0d 0a'), [
        _reply(
          OpenPortReplyKind.error,
          'are 10 6',
          fields: [10],
          trailing: [6],
        ),
      ]);
    });

    test('filter.bin', () {
      _expectUnderEveryFragmentation(hex('61 72 66 36 20 30 20 30 0d 0a'), [
        _reply(
          OpenPortReplyKind.filterInstalled,
          'arf6 0 0',
          channel: 6,
          fields: [0],
          trailing: [0],
        ),
      ]);
    });

    test('frame_multi.bin', () {
      // A START frame with id 0x7E8, then an END frame whose payload is two
      // bytes: too short to hold a CAN id. The codec reports both as they
      // are; the adapter rejects the second (see the adapter tests).
      _expectUnderEveryFragmentation(
        hex(
          '61 72 36 09 80 00 00 20 00 00 00 07 e8 '
          '61 72 36 07 40 00 00 20 02 cc dd',
        ),
        [
          _frame(6, 0x80, 0x2000, [0x00, 0x00, 0x07, 0xE8]),
          _frame(6, 0x40, 0x2002, [0xCC, 0xDD]),
        ],
      );
    });

    test('frame_real.bin', () {
      _expectUnderEveryFragmentation(
        hex('61 72 36 09 10 19 50 b8 0c 00 00 07 e0'),
        [
          _frame(6, 0x10, 0x1950B80C, [0x00, 0x00, 0x07, 0xE0]),
        ],
      );
    });

    test('frame_single.bin', () {
      // Status 0xC0, START and END together, which no cable was seen to
      // send. The codec reports the bits as they are.
      _expectUnderEveryFragmentation(
        hex('61 72 36 0b c0 00 00 10 00 00 00 07 e8 7e 00'),
        [
          _frame(6, 0xC0, 0x1000, [0x00, 0x00, 0x07, 0xE8, 0x7E, 0x00]),
        ],
      );
    });

    test('frame_truncated.bin', () {
      // A header that promises 255 bytes and then the stream ends.
      _expectUnderEveryFragmentation(hex('61 72 36 ff'), [
        const OpenPortJunk(4, OpenPortJunkReason.truncatedAtEnd),
      ]);
    });

    test('info.bin', () {
      _expectUnderEveryFragmentation(
        hex(
          '61 72 69 20 6d 61 69 6e 20 63 6f 64 65 20 76 65 '
          '72 73 69 6f 6e 20 3a 20 31 2e 31 37 2e 34 38 37 '
          '37 0d 0a',
        ),
        [
          _reply(
            OpenPortReplyKind.info,
            'ari main code version : 1.17.4877',
            text: 'main code version : 1.17.4877',
          ),
        ],
      );
    });

    test('init_arw.bin', () {
      _expectUnderEveryFragmentation(
        hex(
          '61 72 77 33 20 38 35 20 38 20 37 0d 0a 61 72 6f '
          '20 38 0d 0a',
        ),
        [
          _reply(
            OpenPortReplyKind.kLineInitResult,
            'arw3 85 8 7',
            channel: 3,
            fields: [85, 8],
            trailing: [7],
          ),
          _reply(OpenPortReplyKind.ok, 'aro 8', trailing: [8]),
        ],
      );
    });

    test('ok.bin', () {
      _expectUnderEveryFragmentation(hex('61 72 6f 0d 0a'), [
        _reply(OpenPortReplyKind.ok, 'aro'),
      ]);
    });

    test('pin.bin', () {
      _expectUnderEveryFragmentation(
        hex('61 72 72 20 31 36 20 31 32 34 38 30 0d 0a'),
        [
          _reply(
            OpenPortReplyKind.pinVoltage,
            'arr 16 12480',
            fields: [16, 12480],
          ),
        ],
      );
    });
  });

  group('malformed and hostile input', () {
    test('garbage before, between and after messages', () {
      final bytes = cat([
        [0x00, 0xFF, 0x41],
        ascii('aro 300\r\n'),
        [0x0D, 0x0A, 0x7F],
        hex('61 72 36 09 40 00 00 00 05 00 00 07 e8'),
        [0x01, 0x02],
      ]);
      _expectUnderEveryFragmentation(bytes, [
        const OpenPortJunk(3, OpenPortJunkReason.noise),
        _reply(OpenPortReplyKind.ok, 'aro 300', trailing: [300]),
        const OpenPortJunk(3, OpenPortJunkReason.noise),
        _frame(6, 0x40, 5, [0x00, 0x00, 0x07, 0xE8]),
        const OpenPortJunk(2, OpenPortJunkReason.noise),
      ]);
    });

    test('junk held at a chunk end is not reported twice or early', () {
      final parser = OpenPortWireParser();
      expect(parser.add(hex('de ad')), isEmpty);
      expect(parser.add(hex('be')), isEmpty);
      expect(parser.add(ascii('aro\r\n')), [
        const OpenPortJunk(3, OpenPortJunkReason.noise),
        _reply(OpenPortReplyKind.ok, 'aro'),
      ]);
      expect(parser.finish(), isEmpty);
    });

    test('no boundary at all is all junk', () {
      // test_frames.c lines 258-262.
      _expectUnderEveryFragmentation(
        [1, 2, 3, 4, 5],
        [const OpenPortJunk(5, OpenPortJunkReason.noise)],
      );
    });

    test('lines that are not replies', () {
      // test_proto.c lines 161-177. "xyz" is noise; "arQ" is not a known
      // verb, so its bytes are noise too (two for the "ar", three after).
      _expectUnderEveryFragmentation(ascii('xyz\r\n'), [
        const OpenPortJunk(5, OpenPortJunkReason.noise),
      ]);
      _expectUnderEveryFragmentation(ascii('arQ\r\n'), [
        const OpenPortJunk(5, OpenPortJunkReason.noise),
      ]);
      // Upstream saturates a number beyond 32 bits; here the reply is
      // rejected, so a hostile field can never become a value.
      _expectUnderEveryFragmentation(ascii('are 99999999999999\r\n'), [
        const OpenPortJunk(20, OpenPortJunkReason.malformedReply),
      ]);
      // 4294967296 is one past 32 bits; 4294967295 still fits.
      _expectUnderEveryFragmentation(ascii('are 4294967296\r\n'), [
        const OpenPortJunk(16, OpenPortJunkReason.malformedReply),
      ]);
      _expectUnderEveryFragmentation(ascii('are 4294967295\r\n'), [
        _reply(OpenPortReplyKind.error, 'are 4294967295', fields: [4294967295]),
      ]);
    });

    test('each malformed reply shape is rejected whole', () {
      const shapes = <String>[
        'arok', // text fused to the verb
        'aro 1x', // token that is not a number
        'aro -1', // sign
        'aro 1 2', // more trailing tokens than aro can have
        'are', // error without a code
        'are 1 2 3 4', // too many tokens
        'arr 16', // pin without millivolts
        'arr 16 1 2 3', // too many tokens
        'arf6', // filter without an id
        'arf 6 0', // channel digit missing
        'arf2 0 300', // channel no cable uses
        'arg6 1', // config without a value
        'arm6', // periodic without an id
        'arwx 1', // channel that is not a digit
        'arw3 1 2 3 4 5 6 7 8 9', // more tokens than the cap
      ];
      for (final shape in shapes) {
        _expectUnderEveryFragmentation(ascii('$shape\r\naro 300\r\n'), [
          OpenPortJunk(shape.length + 2, OpenPortJunkReason.malformedReply),
          _reply(OpenPortReplyKind.ok, 'aro 300', trailing: [300]),
        ]);
      }
    });

    test('a channel digit no cable uses does not open a frame', () {
      // "ar1" then what would have been a 5-byte body, then a real reply.
      final bytes = cat([hex('61 72 31 05 40 00 00 00 01'), ascii('aro\r\n')]);
      _expectUnderEveryFragmentation(bytes, [
        const OpenPortJunk(2, OpenPortJunkReason.unknownChannel),
        const OpenPortJunk(7, OpenPortJunkReason.noise),
        _reply(OpenPortReplyKind.ok, 'aro'),
      ]);
    });

    test('a reply cut short does not swallow the frame after it', () {
      // "aro" without CR LF, immediately followed by the real frame.
      final bytes = cat([
        ascii('aro'),
        hex('61 72 36 09 10 19 50 b8 0c 00 00 07 e0'),
        ascii('aro 301\r\n'),
      ]);
      _expectUnderEveryFragmentation(bytes, [
        const OpenPortJunk(2, OpenPortJunkReason.malformedReply),
        const OpenPortJunk(1, OpenPortJunkReason.noise),
        _frame(6, 0x10, 0x1950B80C, [0x00, 0x00, 0x07, 0xE0]),
        _reply(OpenPortReplyKind.ok, 'aro 301', trailing: [301]),
      ]);
    });

    test('CR without LF breaks the line and resynchronises', () {
      final bytes = cat([ascii('aro\rXaro 302\r\n')]);
      _expectUnderEveryFragmentation(bytes, [
        const OpenPortJunk(2, OpenPortJunkReason.malformedReply),
        const OpenPortJunk(3, OpenPortJunkReason.noise),
        _reply(OpenPortReplyKind.ok, 'aro 302', trailing: [302]),
      ]);
    });

    test('an oversized line is cut at the cap and the stream recovers', () {
      List<OpenPortInbound> run(Iterable<List<int>> chunks) {
        final parser = OpenPortWireParser(maxLineLength: 16);
        final out = <OpenPortInbound>[];
        for (final chunk in chunks) {
          out.addAll(parser.add(Uint8List.fromList(chunk)));
          expect(parser.bufferedBytes, lessThanOrEqualTo(4 + 255));
        }
        out.addAll(parser.finish());
        return out;
      }

      // "ari " and 40 x characters, no terminator, then a real reply. The
      // 17th byte breaks the cap: the "ar" is dropped as lineTooLong and the
      // other 42 bytes of the run are noise.
      final bytes = cat([
        ascii('ari '),
        [for (var i = 0; i < 40; i++) 0x78],
        ascii('aro 303\r\n'),
      ]);
      final expected = [
        const OpenPortJunk(2, OpenPortJunkReason.lineTooLong),
        const OpenPortJunk(42, OpenPortJunkReason.noise),
        _reply(OpenPortReplyKind.ok, 'aro 303', trailing: [303]),
      ];
      expect(run([bytes]), expected);
      expect(
        run([
          for (final b in bytes) [b],
        ]),
        expected,
      );
      for (var seed = 0; seed < 100; seed++) {
        expect(run(fragment(bytes, Random(seed))), expected);
      }
      // One byte over the cap is refused even though it is terminated: the
      // "ar" is dropped and the other 15 line bytes and the CR LF are noise.
      final overCap = OpenPortWireParser(maxLineLength: 16);
      expect(
        [...overCap.add(ascii('ari 8901234567890\r\n')), ...overCap.finish()],
        [
          const OpenPortJunk(2, OpenPortJunkReason.lineTooLong),
          const OpenPortJunk(17, OpenPortJunkReason.noise),
        ],
      );
      // A line of exactly the cap is still accepted.
      final atCap = OpenPortWireParser(maxLineLength: 16);
      expect(atCap.add(ascii('ari 890123456789\r\n')), [
        _reply(
          OpenPortReplyKind.info,
          'ari 890123456789',
          text: '890123456789',
        ),
      ]);
    });

    test('an endless junk run is reported in bounded pieces', () {
      final parser = OpenPortWireParser(maxJunkRun: 8);
      final out = <OpenPortInbound>[
        ...parser.add(Uint8List.fromList([for (var i = 0; i < 20; i++) 0xFF])),
      ];
      expect(out, [
        const OpenPortJunk(8, OpenPortJunkReason.noise),
        const OpenPortJunk(8, OpenPortJunkReason.noise),
      ]);
      expect(parser.finish(), [
        const OpenPortJunk(4, OpenPortJunkReason.noise),
      ]);
    });

    test('a truncated line at the end of the stream is junk', () {
      _expectUnderEveryFragmentation(ascii('arr 16 124'), [
        const OpenPortJunk(10, OpenPortJunkReason.truncatedAtEnd),
      ]);
      _expectUnderEveryFragmentation(ascii('aro\r'), [
        const OpenPortJunk(4, OpenPortJunkReason.truncatedAtEnd),
      ]);
      _expectUnderEveryFragmentation(ascii('a'), [
        const OpenPortJunk(1, OpenPortJunkReason.truncatedAtEnd),
      ]);
    });

    test('parser limits are validated', () {
      expect(() => OpenPortWireParser(maxLineLength: 7), throwsRangeError);
      expect(() => OpenPortWireParser(maxLineLength: 1025), throwsRangeError);
      expect(() => OpenPortWireParser(maxJunkRun: 0), throwsRangeError);
    });

    test(
      'seeded mixtures preserve independently specified events in order',
      () {
        for (var seed = 0; seed < 150; seed++) {
          final random = Random(seed);
          final bytes = <int>[];
          final expected = <OpenPortInbound>[];
          for (var i = 0; i < 40; i++) {
            final n = random.nextInt(6) + 1;
            bytes.addAll(List.filled(n, 0xFF));
            expected.add(OpenPortJunk(n, OpenPortJunkReason.noise));
            if (random.nextBool()) {
              bytes.addAll(ascii('aro 300\r\n'));
              expected.add(
                _reply(OpenPortReplyKind.ok, 'aro 300', trailing: [300]),
              );
            } else {
              bytes.addAll(hex('61 72 36 09 10 19 50 b8 0c 00 00 07 e0'));
              expected.add(_frame(6, 0x10, 0x1950B80C, [0, 0, 7, 0xE0]));
            }
          }
          expect(
            _parse(fragment(bytes, random)),
            expected,
            reason: 'seed $seed',
          );
        }
      },
    );

    test('random streams: bounded buffer, every byte accounted for once', () {
      // Valid messages mixed with garbage and with truncated copies of
      // themselves. Whatever comes out, the events must cover the input
      // exactly, and chunking must not change them.
      final messages = <Uint8List>[
        ascii('aro 300\r\n'),
        ascii('are 9 301\r\n'),
        ascii('ari main code version : 1.17.4877\r\n'),
        ascii('arf6 3 302\r\n'),
        hex('61 72 36 09 10 19 50 b8 0c 00 00 07 e0'),
        hex('61 72 36 03 00 11 22'),
        hex('61 72 33 06 00 80 f0 10 01 ff'),
        cat(segmentedFrames(0x7E8, pattern(129))),
      ];
      for (var seed = 0; seed < 150; seed++) {
        final random = Random(seed);
        final stream = <int>[];
        for (var i = 0; i < 40; i++) {
          final pick = random.nextInt(10);
          if (pick < 6) {
            stream.addAll(messages[random.nextInt(messages.length)]);
          } else if (pick < 8) {
            final message = messages[random.nextInt(messages.length)];
            stream.addAll(message.sublist(0, random.nextInt(message.length)));
          } else {
            for (var n = random.nextInt(12); n > 0; n--) {
              stream.add(random.nextInt(256));
            }
          }
        }
        final parser = OpenPortWireParser();
        final chunked = <OpenPortInbound>[];
        for (final piece in fragment(stream, random, maxPiece: 70)) {
          chunked.addAll(parser.add(piece));
          expect(parser.bufferedBytes, lessThanOrEqualTo(4 + 255));
        }
        chunked.addAll(parser.finish());
        final whole = _parse([stream]);
        expect(chunked, whole, reason: 'seed $seed');
        expect(
          whole.fold<int>(0, (sum, event) => sum + _span(event)),
          stream.length,
          reason: 'seed $seed',
        );
      }
    });
  });

  test('an error with one trailing integer preserves both interpretations', () {
    final reply =
        _parse([ascii('are 10 258\r\n')]).single as OpenPortAsciiReply;
    expect(reply.trailing, [258]);
    expect(reply.sequence, isNull);
    final numbered =
        _parse([ascii('are 10 6 258\r\n')]).single as OpenPortAsciiReply;
    expect(numbered.sequence, 258);
  });

  test('J2534 Figure 42 uses four or five ISO address bytes', () {
    OpenPortCommand command(int flags, int size) => OpenPortCommand.transmit(
      channel: 6,
      txFlags: flags,
      budgetMicros: 1000000,
      payload: List.filled(size, 0),
      sequence: 301,
    );
    // bisak src/op_j2534.c:542: raw CAN includes the four-byte identifier
    // and can carry zero through eight data bytes.
    OpenPortCommand rawCan(int size) => OpenPortCommand.transmit(
      channel: 5,
      txFlags: 0,
      budgetMicros: 50000,
      payload: List.filled(size, 0),
      sequence: 320,
    );
    expect(() => rawCan(3), throwsRangeError);
    expect(rawCan(4).bytes, [...ascii('att5 4 0 50000 320\r\n'), 0, 0, 0, 0]);
    expect(rawCan(12).bytes, [
      ...ascii('att5 12 0 50000 320\r\n'),
      ...List<int>.filled(12, 0),
    ]);
    expect(() => rawCan(13), throwsRangeError);
    expect(command(0x40, 4).bytes.length, greaterThan(4));
    expect(() => command(0xC0, 4), throwsRangeError);
    expect(command(0xC0, 4100).bytes.length, greaterThan(4100));
    expect(() => command(0xC0, 4101), throwsRangeError);
    expect(() => command(0x40, 4100), throwsRangeError);
  });

  group('commands', () {
    test('what the vendor DLL sends, byte for byte', () {
      // PROTOCOL section 4, "What Tactrix's DLL sends". The DLL's numbers
      // there are 2..14; this driver's numbers start at 256, so each
      // expectation below carries the listed number plus 1000.
      expect(
        OpenPortCommand.openChannel(
          channel: 4,
          connectFlags: 0,
          baudRate: 10400,
          sequence: 1003,
        ).bytes,
        ascii('ato4 0 10400 0 1003\r\n'),
      );
      expect(
        OpenPortCommand.openChannel(
          channel: 3,
          connectFlags: 0,
          baudRate: 10400,
          bookkeeping: 3,
          sequence: 1007,
        ).bytes,
        ascii('ato3 0 10400 3 1007\r\n'),
      );
      expect(OpenPortCommand.lineFlushPreamble(), hex('0d 0a 0d 0a'));
      expect(OpenPortCommand.identify().bytes, ascii('ati\r\n'));
      expect(
        OpenPortCommand.closeAllChannels(sequence: 1002).bytes,
        ascii('ata 1002\r\n'),
      );
      expect(
        OpenPortCommand.readPin(pin: 16, sequence: 1003).bytes,
        ascii('atr 16 1003\r\n'),
      );
      expect(
        OpenPortCommand.openChannel(
          channel: 6,
          connectFlags: 0,
          baudRate: 500000,
          sequence: 1004,
        ).bytes,
        ascii('ato6 0 500000 0 1004\r\n'),
      );
      expect(
        OpenPortCommand.setConfig(
          channel: 6,
          parameter: 30,
          value: 0,
          sequence: 1005,
        ).bytes,
        ascii('ats6 30 0 1005\r\n'),
      );
      expect(
        OpenPortCommand.setConfig(
          channel: 6,
          parameter: 31,
          value: 0,
          sequence: 1006,
        ).bytes,
        ascii('ats6 31 0 1006\r\n'),
      );
      // "atf6 3 64 4 7 + 12 bytes": mask, pattern, flow control, four each.
      expect(
        OpenPortCommand.installFilter(
          channel: 6,
          type: OpenPortFilterType.flowControl,
          txFlags: 0x40,
          mask: [0xFF, 0xFF, 0xFF, 0xFF],
          pattern: [0x00, 0x00, 0x07, 0xE8],
          flowControl: [0x00, 0x00, 0x07, 0xE0],
          sequence: 1007,
        ).bytes,
        cat([
          ascii('atf6 3 64 4 1007\r\n'),
          hex('ff ff ff ff 00 00 07 e8 00 00 07 e0'),
        ]),
      );
      // "att6 6 64 1000000 8 + payload": six bytes are id + two data bytes.
      expect(
        OpenPortCommand.transmit(
          channel: 6,
          txFlags: 0x40,
          budgetMicros: 1000000,
          payload: [0x00, 0x00, 0x07, 0xDF, 0x01, 0x00],
          sequence: 1008,
        ).bytes,
        cat([ascii('att6 6 64 1000000 1008\r\n'), hex('00 00 07 df 01 00')]),
      );
      // "att6 153 64 5000000 9 + payload".
      final long = [0x00, 0x00, 0x07, 0xE0, ...pattern(149)];
      expect(
        OpenPortCommand.transmit(
          channel: 6,
          txFlags: 0x40,
          budgetMicros: 5000000,
          payload: long,
          sequence: 1009,
        ).bytes,
        cat([ascii('att6 153 64 5000000 1009\r\n'), long]),
      );
      expect(
        OpenPortCommand.removeFilter(
          channel: 6,
          filterId: 0,
          sequence: 1011,
        ).bytes,
        ascii('atk6 0 1011\r\n'),
      );
      expect(
        OpenPortCommand.closeChannel(channel: 6, sequence: 1012).bytes,
        ascii('atc6 1012\r\n'),
      );
      expect(
        OpenPortCommand.reset(sequence: 1013).bytes,
        ascii('atz 1013\r\n'),
      );
    });

    test('encoder examples of test_proto.c, numbered', () {
      // test_proto.c lines 8-57 give the unnumbered lines; the number 256
      // is appended before CR LF as op_cmd_number does (lines 116-120).
      expect(
        OpenPortCommand.openChannel(
          channel: 5,
          connectFlags: 0x100,
          baudRate: 250000,
          sequence: 256,
        ).bytes,
        ascii('ato5 256 250000 0 256\r\n'),
      );
      expect(
        OpenPortCommand.getConfig(
          channel: 6,
          parameter: 1,
          sequence: 256,
        ).bytes,
        ascii('atg6 1 256\r\n'),
      );
      expect(
        OpenPortCommand.setConfig(
          channel: 6,
          parameter: 0x1E,
          value: 8,
          sequence: 256,
        ).bytes,
        ascii('ats6 30 8 256\r\n'),
      );
      expect(
        OpenPortCommand.removeAllFilters(channel: 5, sequence: 256).bytes,
        ascii('atk5 -1 256\r\n'),
      );
      final command = OpenPortCommand.transmit(
        channel: 6,
        txFlags: 0x40,
        budgetMicros: 5000000,
        payload: pattern(261),
        sequence: 65535,
      );
      expect(command.line, 'att6 261 64 5000000 65535');
      expect(command.lineLength, 'att6 261 64 5000000 65535'.length + 2);
      expect(command.bytes.length, command.lineLength + 261);
      expect(command.sequence, 65535);
    });

    test('only allowlisted verbs can be built', () {
      // One command per builder. The switch is exhaustive over the verb
      // enum, so a new verb cannot be added without appearing here.
      List<OpenPortCommand> build(OpenPortVerb verb) => switch (verb) {
        OpenPortVerb.identify => [OpenPortCommand.identify()],
        OpenPortVerb.closeAllChannels => [
          OpenPortCommand.closeAllChannels(sequence: 300),
        ],
        OpenPortVerb.reset => [OpenPortCommand.reset(sequence: 300)],
        OpenPortVerb.openChannel => [
          OpenPortCommand.openChannel(
            channel: 6,
            connectFlags: 0,
            baudRate: 500000,
            sequence: 300,
          ),
        ],
        OpenPortVerb.closeChannel => [
          OpenPortCommand.closeChannel(channel: 6, sequence: 300),
        ],
        OpenPortVerb.installFilter => [
          OpenPortCommand.installFilter(
            channel: 6,
            type: OpenPortFilterType.flowControl,
            txFlags: 0x40,
            mask: [0xFF, 0xFF, 0xFF, 0xFF],
            pattern: [0, 0, 7, 0xE8],
            flowControl: [0, 0, 7, 0xE0],
            sequence: 300,
          ),
          OpenPortCommand.installFilter(
            channel: 5,
            type: OpenPortFilterType.pass,
            txFlags: 0,
            mask: [0, 0, 0, 0],
            pattern: [0, 0, 0, 0],
            sequence: 300,
          ),
        ],
        OpenPortVerb.removeFilter => [
          OpenPortCommand.removeFilter(channel: 6, filterId: 0, sequence: 300),
          OpenPortCommand.removeAllFilters(channel: 6, sequence: 300),
        ],
        OpenPortVerb.getConfig => [
          OpenPortCommand.getConfig(channel: 6, parameter: 1, sequence: 300),
        ],
        OpenPortVerb.setConfig => [
          OpenPortCommand.setConfig(
            channel: 6,
            parameter: 30,
            value: 0,
            sequence: 300,
          ),
        ],
        OpenPortVerb.transmit => [
          OpenPortCommand.transmit(
            channel: 6,
            txFlags: 0x40,
            budgetMicros: 1000000,
            payload: [0, 0, 7, 0xDF, 1, 0],
            sequence: 300,
          ),
        ],
        OpenPortVerb.readPin => [
          OpenPortCommand.readPin(pin: 16, sequence: 300),
        ],
      };

      // The allowlist of the work packet, typed here independently.
      const allowed = {'i', 'a', 'z', 'o', 'c', 'f', 'k', 'g', 's', 't', 'r'};
      // Bootloader, application service, pin voltage, periodic start / stop
      // / clear, five-baud and fast init.
      const forbidden = {'x', 'p', 'v', 'm', 'n', 'l', 'w', 'y'};
      expect(OpenPortVerb.values.map((v) => v.letter).toSet(), allowed);
      expect(OpenPortVerb.values.length, allowed.length);

      final seen = <String>{};
      for (final verb in OpenPortVerb.values) {
        for (final command in build(verb)) {
          final bytes = command.bytes;
          expect(command.verb, verb);
          expect(bytes[0], 0x61, reason: '$command');
          expect(bytes[1], 0x74, reason: '$command');
          final letter = String.fromCharCode(bytes[2]);
          expect(letter, verb.letter, reason: '$command');
          expect(allowed, contains(letter));
          expect(forbidden, isNot(contains(letter)));
          seen.add(letter);
          // Exactly one line: the first CR LF is where the line ends.
          var firstCrLf = -1;
          for (var i = 0; i + 1 < bytes.length; i++) {
            if (bytes[i] == 0x0D && bytes[i + 1] == 0x0A) {
              firstCrLf = i;
              break;
            }
          }
          expect(firstCrLf, command.lineLength - 2, reason: '$command');
          // The line is printable ASCII throughout.
          for (var i = 0; i < firstCrLf; i++) {
            expect(bytes[i], inInclusiveRange(0x20, 0x7E));
          }
          // Every command but ati ends in its number.
          if (verb == OpenPortVerb.identify) {
            expect(command.sequence, isNull);
            expect(command.line, 'ati');
          } else {
            expect(command.sequence, 300);
            expect(command.line, endsWith(' 300'));
          }
        }
      }
      expect(seen, allowed);
    });

    test('command bytes cannot be altered after the fact', () {
      final command = OpenPortCommand.reset(sequence: 300);
      expect(() => command.bytes[2] = 0x78, throwsUnsupportedError);
    });

    test('numbers outside 256..65535 are refused', () {
      for (final bad in [-1, 0, 1, 255, 65536, 1 << 20]) {
        expect(() => OpenPortCommand.reset(sequence: bad), throwsRangeError);
        expect(
          () => OpenPortCommand.closeAllChannels(sequence: bad),
          throwsRangeError,
        );
        expect(
          () => OpenPortCommand.readPin(pin: 16, sequence: bad),
          throwsRangeError,
        );
        expect(
          () => OpenPortCommand.transmit(
            channel: 6,
            txFlags: 0x40,
            budgetMicros: 1000000,
            payload: [0, 0, 7, 0xDF, 1, 0],
            sequence: bad,
          ),
          throwsRangeError,
        );
      }
      expect(OpenPortCommand.reset(sequence: 256).line, 'atz 256');
      expect(OpenPortCommand.reset(sequence: 65535).line, 'atz 65535');
    });

    test('arguments that would desynchronise the cable are refused', () {
      // Channel digits outside 3..9.
      for (final channel in [-1, 0, 2, 10]) {
        expect(
          () => OpenPortCommand.closeChannel(channel: channel, sequence: 300),
          throwsRangeError,
        );
      }
      // Empty and oversize transmit (test_proto.c lines 53-54).
      expect(
        () => OpenPortCommand.transmit(
          channel: 6,
          txFlags: 0,
          budgetMicros: 1000000,
          payload: const [],
          sequence: 300,
        ),
        throwsRangeError,
      );
      expect(
        () => OpenPortCommand.transmit(
          channel: 6,
          txFlags: 0,
          budgetMicros: 1000000,
          payload: List.filled(4100, 0),
          sequence: 300,
        ),
        throwsRangeError,
      );
      expect(
        OpenPortCommand.transmit(
          channel: 6,
          txFlags: 0,
          budgetMicros: 1000000,
          payload: List.filled(4099, 0),
          sequence: 300,
        ).bytes.length,
        'att6 4099 0 1000000 300'.length + 2 + 4099,
      );
      // A zero budget makes the outcome unobservable.
      expect(
        () => OpenPortCommand.transmit(
          channel: 6,
          txFlags: 0,
          budgetMicros: 0,
          payload: [1],
          sequence: 300,
        ),
        throwsRangeError,
      );
      // A value that is not a byte.
      expect(
        () => OpenPortCommand.transmit(
          channel: 6,
          txFlags: 0,
          budgetMicros: 1,
          payload: [256],
          sequence: 300,
        ),
        throwsArgumentError,
      );
      // Filter messages of different lengths, a missing flow-control
      // message, a flow-control message on a pass filter, empty and
      // oversize masks.
      OpenPortCommand filter({
        OpenPortFilterType type = OpenPortFilterType.flowControl,
        List<int> mask = const [0xFF, 0xFF, 0xFF, 0xFF],
        List<int> pattern = const [0, 0, 7, 0xE8],
        List<int>? flowControl = const [0, 0, 7, 0xE0],
      }) => OpenPortCommand.installFilter(
        channel: 6,
        type: type,
        txFlags: 0x40,
        mask: mask,
        pattern: pattern,
        flowControl: flowControl,
        sequence: 300,
      );
      expect(filter().line, 'atf6 3 64 4 300');
      expect(() => filter(pattern: const [0, 0, 7]), throwsArgumentError);
      expect(() => filter(flowControl: const [0, 0, 7]), throwsArgumentError);
      expect(() => filter(flowControl: null), throwsArgumentError);
      expect(() => filter(type: OpenPortFilterType.pass), throwsArgumentError);
      expect(() => filter(mask: const [], pattern: const []), throwsRangeError);
      expect(
        () => filter(
          mask: List.filled(13, 0),
          pattern: List.filled(13, 0),
          flowControl: List.filled(13, 0),
        ),
        throwsRangeError,
      );
      expect(
        filter(type: OpenPortFilterType.pass, flowControl: null).bytes,
        cat([ascii('atf6 1 64 4 300\r\n'), hex('ff ff ff ff 00 00 07 e8')]),
      );
      // Pins that are not readable answer are 19; they are not built.
      for (final pin in [0, 7, 9, 13, 15, 18]) {
        expect(
          () => OpenPortCommand.readPin(pin: pin, sequence: 300),
          throwsArgumentError,
        );
      }
      for (final pin in [8, 12, 16, 17]) {
        expect(
          OpenPortCommand.readPin(pin: pin, sequence: 300).line,
          'atr $pin 300',
        );
      }
      expect(
        () => OpenPortCommand.openChannel(
          channel: 6,
          connectFlags: -1,
          baudRate: 500000,
          sequence: 300,
        ),
        throwsRangeError,
      );
    });

    test('sequence numbers run 256..65535 and wrap back to 256', () {
      final fresh = OpenPortSequencer();
      expect([fresh.next(), fresh.next(), fresh.next()], [256, 257, 258]);
      final late = OpenPortSequencer(first: 65534);
      expect(
        [late.next(), late.next(), late.next(), late.next()],
        [65534, 65535, 256, 257],
      );
      expect(() => OpenPortSequencer(first: 255), throwsRangeError);
      expect(() => OpenPortSequencer(first: 65536), throwsRangeError);
    });
  });
}
