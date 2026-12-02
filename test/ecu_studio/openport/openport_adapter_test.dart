library;

import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/core/adapter_byte_pipe.dart';
import 'package:torque_obd/ecu_studio/openport/openport_adapter.dart';

import 'support/openport_test_support.dart';

// Fixture sources as in openport_wire_test.dart: "PROTOCOL" is
// bisak/openport-j2534@343fc1b5 docs/PROTOCOL.md, test_golden.c and the
// corpus are that repository's tests.

/// Matches an [OpenPortException] of [kind], optionally with [reason].
Matcher _fails(OpenPortFailureKind kind, [String? reason]) => throwsA(
      isA<OpenPortException>()
          .having((e) => e.kind, 'kind', kind)
          .having((e) => e.reason, 'reason', reason ?? anything),
    );

/// A single-frame ISO 15765 answer: status 0x40, id + data.
Uint8List _single(int id, List<int> data, {int timestamp = 0x6000}) =>
    canFrame(6, 0x40, timestamp, [...canId(id), ...data]);

/// Starts an exchange and lets the write and the cable's answer happen.
Future<Future<OpenPortExchangeResult>> _start(
  OpenPortRig rig, {
  int requestId = 0x7DF,
  List<int> data = const [0x01, 0x00],
  Set<int> responderIds = const {0x7E8},
  Duration window = const Duration(milliseconds: 200),
  Duration? maxDuration,
  OpenPortMessageVerdict Function(OpenPortMessage message)? onMessage,
}) async {
  final future = rig.adapter.exchange(
    requestId: requestId,
    data: data,
    responderIds: responderIds,
    responseWindow: window,
    maxDuration: maxDuration,
    onMessage: onMessage,
  );
  // Observed here so that a failure is reported by the test's own expect.
  unawaited(future.then<void>((_) {}, onError: (Object _) {}));
  await settle();
  return future;
}

/// Runs an exchange to the end of its window.
Future<OpenPortExchangeResult> _run(
  OpenPortRig rig, {
  int requestId = 0x7DF,
  List<int> data = const [0x01, 0x00],
  Set<int> responderIds = const {0x7E8},
  Duration window = const Duration(milliseconds: 200),
}) async {
  final future = await _start(
    rig,
    requestId: requestId,
    data: data,
    responderIds: responderIds,
    window: window,
  );
  rig.clock.elapse(window);
  return future;
}

void main() {
  group('handshake and stages', () {
    test('open sends flush, atz, ata, ati once each, in that order', () async {
      // PROTOCOL section 4: "It opens with \r\n\r\n, atz, ata and ati."
      final rig = OpenPortRig();
      final stages = <OpenPortStage>[];
      rig.adapter.stageChanges.listen(stages.add);
      expect(rig.adapter.stage, OpenPortStage.pipeOpen);
      await rig.adapter.open();
      expect(rig.pipe.writes, [
        hex('0d 0a 0d 0a'),
        ascii('atz 256\r\n'),
        ascii('ata 257\r\n'),
        ascii('ati\r\n'),
      ]);
      expect(rig.adapter.stage, OpenPortStage.adapterIdentified);
      expect(rig.adapter.firmwareVersion, '1.17.4877');
      expect(stages, [OpenPortStage.adapterIdentified]);
      expect(rig.adapter.generation, 7);
    });

    test('the handshake survives byte-at-a-time delivery', () async {
      final rig = OpenPortRig();
      rig.cable.byteAtATime = true;
      await rig.bringUp();
      expect(rig.adapter.stage, OpenPortStage.channelOpen);
      expect(rig.adapter.firmwareVersion, '1.17.4877');
    });

    test('each stage is reached separately and none is skipped', () async {
      final rig = OpenPortRig();
      final stages = <OpenPortStage>[];
      rig.adapter.stageChanges.listen(stages.add);
      await rig.adapter.open();
      expect(rig.adapter.stage, OpenPortStage.adapterIdentified);
      await rig.adapter.openIso15765Channel(pairs: OpenPortRig.defaultPairs());
      expect(rig.adapter.stage, OpenPortStage.channelOpen);
      // A silent bus leaves the stage at channelOpen: an open channel is
      // not evidence of an ECU.
      final silent = await _run(rig);
      expect(silent.messages, isEmpty);
      expect(rig.adapter.stage, OpenPortStage.channelOpen);
      rig.cable.onTransmit = (_) => _single(0x7E8, [0x41, 0x00, 0x98, 0x3B]);
      final answered = await _run(rig);
      expect(answered.messages, hasLength(1));
      expect(rig.adapter.stage, OpenPortStage.ecuAnswered);
      expect(stages, [
        OpenPortStage.adapterIdentified,
        OpenPortStage.channelOpen,
        OpenPortStage.ecuAnswered,
      ]);
    });

    test('a cable that never answers ati did not identify', () async {
      // The microSD / wrong-mode case: bytes go out, nothing comes back.
      final rig = OpenPortRig();
      rig.cable.silent.add('i');
      final future = rig.adapter.open();
      final expectation = expectLater(
        future,
        _fails(OpenPortFailureKind.adapterDidNotIdentify, 'identify_no_reply'),
      );
      await settle();
      expect(rig.pipe.lines.last, 'ati');
      rig.clock.elapse(const Duration(seconds: 1));
      await expectation;
      expect(rig.adapter.stage, OpenPortStage.pipeOpen);
      expect(rig.adapter.firmwareVersion, isNull);
      // Nothing was repeated, then or later.
      rig.clock.elapse(const Duration(seconds: 30));
      await settle();
      expect(rig.pipe.lines, ['', 'atz 256', 'ata 257', 'ati']);
    });

    test('a cable that never answers the reset did not identify', () async {
      final rig = OpenPortRig();
      rig.cable.silent.add('z');
      final future = rig.adapter.open();
      final expectation = expectLater(
        future,
        _fails(OpenPortFailureKind.adapterDidNotIdentify, 'reset_no_reply'),
      );
      await settle();
      // Just before the timeout nothing has been decided.
      rig.clock.elapse(const Duration(milliseconds: 999));
      await settle();
      expect(rig.clock.activeTimers, 1);
      rig.clock.elapse(const Duration(milliseconds: 1));
      await expectation;
      // Upstream repeats atz up to three times; this driver sends it once.
      expect(rig.pipe.lines, ['', 'atz 256']);
      expect(rig.adapter.stage, OpenPortStage.pipeOpen);
    });

    test('a rejected reset carries the J2534 code', () async {
      final rig = OpenPortRig();
      rig.cable.errors['z'] = 7;
      await expectLater(
        rig.adapter.open(),
        throwsA(
          isA<OpenPortException>()
              .having(
                (e) => e.kind,
                'kind',
                OpenPortFailureKind.adapterDidNotIdentify,
              )
              .having((e) => e.adapterErrorCode, 'code', 7)
              .having(
                (e) => e.adapterError,
                'error',
                OpenPortAdapterError.failed,
              ),
        ),
      );
      expect(rig.pipe.lines, ['', 'atz 256']);
    });

    test('an identity line that is not the known one is not accepted', () async {
      for (final text in [
        'bootloader version : 1.0',
        // Same length of prefix, same version, different words.
        'boot code version : 1.17.4877',
        'Main code version : 1.17.4877',
        'main code version : ',
        'main code version : 1.17 4877',
        'main code version : ${'9' * 33}',
        '',
      ]) {
        final rig = OpenPortRig();
        rig.cable.identity = text;
        await expectLater(
          rig.adapter.open(),
          _fails(
            OpenPortFailureKind.adapterDidNotIdentify,
            'identify_unrecognised_text',
          ),
          reason: text,
        );
        expect(rig.adapter.stage, OpenPortStage.pipeOpen);
        expect(rig.adapter.firmwareVersion, isNull);
      }
    });

    test('the owner may run the handshake again; the session never does',
        () async {
      final rig = OpenPortRig();
      rig.cable.silent.add('i');
      final first = rig.adapter.open();
      final expectation = expectLater(
        first,
        _fails(OpenPortFailureKind.adapterDidNotIdentify),
      );
      await settle();
      rig.clock.elapse(const Duration(seconds: 1));
      await expectation;
      rig.cable.silent.clear();
      await rig.adapter.open();
      expect(rig.adapter.stage, OpenPortStage.adapterIdentified);
      expect(
        rig.pipe.lines,
        ['', 'atz 256', 'ata 257', 'ati', '', 'atz 258', 'ata 259', 'ati'],
      );
    });

    test('calls are refused in the wrong stage', () async {
      final rig = OpenPortRig();
      await expectLater(
        rig.adapter.readBatteryMillivolts(),
        _fails(OpenPortFailureKind.invalidState, 'read_battery_in_pipeOpen'),
      );
      await expectLater(
        rig.adapter.openIso15765Channel(pairs: OpenPortRig.defaultPairs()),
        _fails(OpenPortFailureKind.invalidState, 'open_channel_in_pipeOpen'),
      );
      await expectLater(
        rig.adapter.exchange(
          requestId: 0x7DF,
          data: const [0x01, 0x00],
          responderIds: const {0x7E8},
          responseWindow: const Duration(milliseconds: 100),
        ),
        _fails(OpenPortFailureKind.invalidState, 'exchange_in_pipeOpen'),
      );
      expect(rig.pipe.writes, isEmpty);
      await rig.adapter.open();
      await expectLater(
        rig.adapter.open(),
        _fails(OpenPortFailureKind.invalidState, 'open_in_adapterIdentified'),
      );
      // Identified, but no channel and no filter yet: nothing is transmitted.
      final before = rig.pipe.writes.length;
      await expectLater(
        rig.adapter.exchange(
          requestId: 0x7DF,
          data: const [0x01, 0x00],
          responderIds: const {0x7E8},
          responseWindow: const Duration(milliseconds: 100),
        ),
        _fails(
          OpenPortFailureKind.invalidState,
          'exchange_in_adapterIdentified',
        ),
      );
      expect(rig.pipe.writes.length, before);
    });

    test('one call at a time', () async {
      final rig = OpenPortRig();
      await rig.adapter.open();
      rig.cable.silent.add('r');
      final first = rig.adapter.readBatteryMillivolts();
      final firstFails =
          expectLater(first, _fails(OpenPortFailureKind.noReply));
      await settle();
      final before = rig.pipe.writes.length;
      await expectLater(
        rig.adapter.readBatteryMillivolts(),
        _fails(OpenPortFailureKind.busy, 'read_battery_busy'),
      );
      expect(rig.pipe.writes.length, before);
      rig.clock.elapse(const Duration(seconds: 1));
      await firstFails;
    });

    test('limits are validated', () {
      OpenPortAdapter build(OpenPortLimits limits) => OpenPortAdapter(
            pipe: FakeAdapterBytePipe(),
            scheduler: ManualScheduler(),
            limits: limits,
          );
      expect(
        () => build(const OpenPortLimits(maxMessageBytes: 4096)),
        throwsRangeError,
      );
      expect(
        () => build(const OpenPortLimits(maxFilters: 11)),
        throwsRangeError,
      );
      expect(
        () => build(const OpenPortLimits(maxMessagesPerExchange: 0)),
        throwsRangeError,
      );
      expect(
        () => build(
          const OpenPortLimits(
            transmitBudget: Duration(seconds: 1),
            transmitAckTimeout: Duration(seconds: 1),
          ),
        ),
        throwsArgumentError,
      );
    });
  });

  group('channel and filters', () {
    test('ato6 then one padded flow-control filter per pair', () async {
      // PROTOCOL section 4: "ato6 0 500000 0 4", "atf6 3 64 4 7 + 12 bytes"
      // (mask, pattern, flow control). Section 11: the padding flag is
      // required and flow control goes to the ECU's physical request id.
      final rig = OpenPortRig();
      await rig.adapter.open();
      await rig.adapter.openIso15765Channel(
        pairs: [
          OpenPortFlowControlPair(requestId: 0x7E0, responseId: 0x7E8),
          OpenPortFlowControlPair(requestId: 0x7E2, responseId: 0x7EA),
        ],
      );
      expect(rig.pipe.writes.sublist(4), [
        ascii('ato6 0 500000 0 258\r\n'),
        cat([
          ascii('atf6 3 64 4 259\r\n'),
          hex('ff ff ff ff 00 00 07 e8 00 00 07 e0'),
        ]),
        cat([
          ascii('atf6 3 64 4 260\r\n'),
          hex('ff ff ff ff 00 00 07 ea 00 00 07 e2'),
        ]),
      ]);
      expect(rig.adapter.responderIds, {0x7E8, 0x7EA});
      expect(rig.adapter.hasFlowControlPair(0x7E0, 0x7E8), isTrue);
      expect(rig.adapter.hasFlowControlPair(0x7E0, 0x7EA), isFalse);
      expect(rig.adapter.isChannelOpen, isTrue);
    });

    test('pairs are bounded and validated before anything is written',
        () async {
      final rig = OpenPortRig();
      await rig.adapter.open();
      final before = rig.pipe.writes.length;
      // The cable refuses an eleventh live filter (PROTOCOL section 6).
      final eleven = [
        for (var i = 0; i < 11; i++)
          OpenPortFlowControlPair(requestId: 0x700 + i, responseId: 0x780 + i),
      ];
      await expectLater(
        rig.adapter.openIso15765Channel(pairs: eleven),
        throwsRangeError,
      );
      await expectLater(
        rig.adapter.openIso15765Channel(pairs: const []),
        throwsRangeError,
      );
      await expectLater(
        rig.adapter.openIso15765Channel(
          pairs: [
            OpenPortFlowControlPair(requestId: 0x7E0, responseId: 0x7E8),
            OpenPortFlowControlPair(requestId: 0x7E1, responseId: 0x7E8),
          ],
        ),
        throwsArgumentError,
      );
      expect(rig.pipe.writes.length, before);
      expect(
        () => OpenPortFlowControlPair(requestId: 0x800, responseId: 0x7E8),
        throwsRangeError,
      );
      expect(
        () => OpenPortFlowControlPair(requestId: 0x7E0, responseId: 0x18DAF110),
        throwsRangeError,
      );
      expect(
        () => OpenPortFlowControlPair(requestId: 0x7E0, responseId: 0x7E0),
        throwsArgumentError,
      );
    });

    test('a refused channel open is reported with its code', () async {
      final rig = OpenPortRig();
      await rig.adapter.open();
      rig.cable.errors['o'] = 20;
      await expectLater(
        rig.adapter.openIso15765Channel(pairs: OpenPortRig.defaultPairs()),
        throwsA(
          isA<OpenPortException>()
              .having((e) => e.kind, 'kind', OpenPortFailureKind.adapterRejected)
              .having((e) => e.adapterErrorCode, 'code', 20)
              .having(
                (e) => e.adapterError,
                'error',
                OpenPortAdapterError.channelInUse,
              ),
        ),
      );
      expect(rig.adapter.stage, OpenPortStage.adapterIdentified);
      expect(rig.pipe.lines.where((l) => l.startsWith('atf')), isEmpty);
    });

    test('a failed filter leaves the channel half open and is not retried',
        () async {
      final rig = OpenPortRig();
      await rig.adapter.open();
      rig.cable.errors['f'] = 12;
      await expectLater(
        rig.adapter.openIso15765Channel(pairs: OpenPortRig.defaultPairs()),
        throwsA(
          isA<OpenPortException>()
              .having((e) => e.kind, 'kind', OpenPortFailureKind.adapterRejected)
              .having((e) => e.reason, 'reason', 'install_filter_rejected')
              .having(
                (e) => e.adapterError,
                'error',
                OpenPortAdapterError.exceededLimit,
              ),
        ),
      );
      expect(rig.adapter.stage, OpenPortStage.adapterIdentified);
      expect(rig.adapter.isChannelOpen, isFalse);
      expect(rig.adapter.responderIds, isEmpty);
      // One ato, one atf, nothing more.
      expect(rig.pipe.lines.sublist(4), ['ato6 0 500000 0 258', 'atf6 3 64 4 259']);
      final before = rig.pipe.writes.length;
      await expectLater(
        rig.adapter.openIso15765Channel(pairs: OpenPortRig.defaultPairs()),
        _fails(OpenPortFailureKind.invalidState, 'open_channel_half_open'),
      );
      expect(rig.pipe.writes.length, before);
      // close still closes the channel that is open on the cable.
      rig.cable.errors.clear();
      expect(await rig.adapter.close(), OpenPortCloseOutcome.clean);
      expect(rig.pipe.lines.sublist(before), ['atc6 260', 'atz 261']);
    });

    test('an arf for another channel is not accepted as this filter', () async {
      final rig = OpenPortRig();
      await rig.adapter.open();
      rig.cable.overrides['f'] = (line, seq) => ascii('arf5 0 $seq\r\n');
      await expectLater(
        rig.adapter.openIso15765Channel(pairs: OpenPortRig.defaultPairs()),
        _fails(
          OpenPortFailureKind.unexpectedReply,
          'install_filter_wrong_channel',
        ),
      );
    });

    test('an exchange for an id without a filter writes nothing', () async {
      final rig = OpenPortRig();
      await rig.bringUp(
        pairs: [OpenPortFlowControlPair(requestId: 0x7E0, responseId: 0x7E8)],
      );
      final before = rig.pipe.writes.length;
      await expectLater(
        rig.adapter.exchange(
          requestId: 0x7DF,
          data: const [0x01, 0x00],
          responderIds: const {0x7E8, 0x7E9},
          responseWindow: const Duration(milliseconds: 100),
        ),
        _fails(OpenPortFailureKind.invalidState, 'exchange_no_filter_for_7e9'),
      );
      expect(rig.pipe.writes.length, before);
    });
  });

  group('transmit outcome', () {
    test('the request leaves as one padded att with id and data', () async {
      // PROTOCOL section 4: "att6 6 64 1000000 8 + payload".
      final rig = OpenPortRig();
      await rig.bringUp();
      final before = rig.pipe.writes.length;
      await _run(rig);
      expect(rig.pipe.writes.sublist(before), [
        cat([
          ascii('att6 6 64 1000000 263\r\n'),
          hex('00 00 07 df 01 00'),
        ]),
      ]);
    });

    test('aro with the 0x10 indication', () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      final result = await _run(rig);
      expect(result.transmit, OpenPortTransmitOutcome.acceptedWithIndication);
      expect(result.wasAccepted, isTrue);
      expect(result.messages, isEmpty);
      expect(rig.adapter.counters.transmitIndications, 1);
    });

    test('aro without the indication is a different outcome', () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.cable.sendTransmitIndication = false;
      final result = await _run(rig);
      expect(result.transmit, OpenPortTransmitOutcome.acceptedWithoutIndication);
      expect(result.wasAccepted, isTrue);
    });

    test('an indication for another id does not confirm this transmit',
        () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.cable.sendTransmitIndication = false;
      rig.cable.onTransmit = (_) => cat([
            canFrame(6, 0x10, 1, canId(0x7E0)), // not 0x7DF
            canFrame(6, 0x12, 2, canId(0x7DF)), // 29-bit marker
            canFrame(6, 0x10, 3, [0x07, 0xDF]), // not an id
          ]);
      final result = await _run(rig);
      expect(result.transmit, OpenPortTransmitOutcome.acceptedWithoutIndication);
      expect(result.messages, isEmpty);
      expect(rig.adapter.counters.transmitIndications, 3);
    });

    test('are 9: the cable rejected it, nothing acknowledged on the bus',
        () async {
      // PROTOCOL sections 4 and 6: "are 9 <number>" after about a second.
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.cable.errors['t'] = 9;
      final before = rig.pipe.writes.length;
      final result = await rig.adapter.exchange(
        requestId: 0x7DF,
        data: const [0x01, 0x00],
        responderIds: const {0x7E8},
        responseWindow: const Duration(milliseconds: 200),
      );
      expect(result.transmit, OpenPortTransmitOutcome.adapterRejected);
      expect(result.adapterErrorCode, 9);
      expect(result.adapterError, OpenPortAdapterError.timeout);
      expect(result.wasAccepted, isFalse);
      expect(rig.pipe.writes.length, before + 1);
      expect(rig.clock.activeTimers, 0);
    });

    test('no reply at all: outcome unknown, possibly sent, not repeated',
        () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.cable.silent.add('t');
      final before = rig.pipe.writes.length;
      final future = await _start(rig);
      rig.clock.elapse(const Duration(milliseconds: 1999));
      await settle();
      expect(rig.clock.activeTimers, 1);
      rig.clock.elapse(const Duration(milliseconds: 1));
      final result = await future;
      expect(result.transmit, OpenPortTransmitOutcome.unknownPossiblySent);
      expect(result.reason, 'transmit_no_reply');
      rig.clock.elapse(const Duration(seconds: 60));
      await settle();
      expect(rig.pipe.writes.length, before + 1);
      // The session is still usable: the cable is merely slow or deaf.
      expect(rig.adapter.fault, isNull);
    });

    test('a reply of the wrong kind with the right number is not an accept',
        () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.cable.overrides['t'] = (line, seq) => ascii('arf6 0 $seq\r\n');
      final result = await rig.adapter.exchange(
        requestId: 0x7DF,
        data: const [0x01, 0x00],
        responderIds: const {0x7E8},
        responseWindow: const Duration(milliseconds: 200),
      );
      expect(result.transmit, OpenPortTransmitOutcome.unknownPossiblySent);
      expect(result.reason, 'transmit_unexpected_filterInstalled');
    });

    test('exchange arguments are validated before anything is written',
        () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      final before = rig.pipe.writes.length;
      Future<OpenPortExchangeResult> call({
        int requestId = 0x7DF,
        List<int> data = const [0x01, 0x00],
        Set<int> responders = const {0x7E8},
        Duration window = const Duration(milliseconds: 100),
        Duration? maxDuration,
      }) =>
          rig.adapter.exchange(
            requestId: requestId,
            data: data,
            responderIds: responders,
            responseWindow: window,
            maxDuration: maxDuration,
          );
      await expectLater(call(requestId: 0x800), throwsRangeError);
      await expectLater(call(data: const []), throwsRangeError);
      await expectLater(call(data: List.filled(4096, 0)), throwsRangeError);
      await expectLater(call(responders: const {}), throwsArgumentError);
      await expectLater(call(window: Duration.zero), throwsArgumentError);
      await expectLater(call(maxDuration: Duration.zero), throwsArgumentError);
      expect(rig.pipe.writes.length, before);
    });
  });

  group('receive', () {
    test('a single 0x40 frame is a whole message', () async {
      // PROTOCOL section 7.3, first row.
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.cable.onTransmit = (_) =>
          _single(0x7E8, [0x41, 0x00, 0x98, 0x3B, 0xA0, 0x13], timestamp: 0x77);
      final result = await _run(rig);
      expect(result.messages, hasLength(1));
      expect(result.messages.single.sourceId, 0x7E8);
      expect(result.messages.single.data, [0x41, 0x00, 0x98, 0x3B, 0xA0, 0x13]);
      expect(result.messages.single.cableTimestampMicros, 0x77);
      expect(
        () => result.messages.single.data[0] = 0,
        throwsUnsupportedError,
      );
    });

    test('Caddy VIN: id-only START then id + data END, id present once',
        () async {
      // test_golden.c lines 61-119, VIN replaced by TELLTALE0TEST0001.
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.cable.onTransmit = (_) => cat([
            hex('61 72 36 09 80 00 00 10 00 00 00 07 e8'),
            hex('61 72 36 1d 40 00 00 10 00 00 00 07 e8 62 f1 90'),
            ascii('TELLTALE0TEST0001'),
          ]);
      final result = await _run(
        rig,
        requestId: 0x7E0,
        data: const [0x22, 0xF1, 0x90],
      );
      expect(result.messages, hasLength(1));
      expect(result.messages.single.sourceId, 0x7E8);
      expect(
        result.messages.single.data,
        cat([
          [0x62, 0xF1, 0x90],
          ascii('TELLTALE0TEST0001'),
        ]),
      );
      expect(rig.adapter.counters.incompleteMessages, 0);
    });

    test('133 = 73 + 64 and 259 = 73 + 74 + 74 + 50 reassemble', () async {
      // PROTOCOL section 7.6. The id is stripped from every chunk.
      for (final size in [129, 255]) {
        final rig = OpenPortRig();
        await rig.bringUp();
        final data = pattern(size);
        rig.cable.onTransmit = (_) => cat(segmentedFrames(0x7E8, data));
        final result = await _run(rig);
        expect(result.messages, hasLength(1), reason: '$size');
        expect(result.messages.single.data, data, reason: '$size');
      }
    });

    test('the same answer under every fragmentation of the byte stream',
        () async {
      final data = pattern(255);
      final stream = cat([
        ...segmentedFrames(0x7E8, data),
        _single(0x7E9, [0x41, 0x00, 0x01]),
      ]);
      Future<void> check(void Function(OpenPortRig rig) deliver) async {
        final rig = OpenPortRig();
        await rig.bringUp();
        final future = await _start(rig, responderIds: {0x7E8, 0x7E9});
        deliver(rig);
        rig.clock.elapse(const Duration(milliseconds: 200));
        final result = await future;
        expect(result.messages.map((m) => m.sourceId), [0x7E8, 0x7E9]);
        expect(result.messages[0].data, data);
        expect(result.messages[1].data, [0x41, 0x00, 0x01]);
      }

      await check((rig) => rig.pipe.inject(stream));
      await check((rig) => rig.pipe.injectByteAtATime(stream));
      for (var seed = 0; seed < 60; seed++) {
        await check(
          (rig) => rig.pipe.injectPieces(fragment(stream, Random(seed))),
        );
      }
    });

    test('two sources whose segmented answers interleave stay apart',
        () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      final a = pattern(129);
      final b = pattern(255, offset: 100);
      final framesA = segmentedFrames(0x7EA, a);
      final framesB = segmentedFrames(0x7EC, b);
      // A-start, B-start, A1, B1, B2, A2(end), B3, B4(end).
      rig.cable.onTransmit = (_) => cat([
            framesA[0],
            framesB[0],
            framesA[1],
            framesB[1],
            framesB[2],
            framesA[2],
            framesB[3],
            framesB[4],
          ]);
      final result = await _run(rig, responderIds: {0x7EA, 0x7EC});
      expect(result.messages.map((m) => m.sourceId), [0x7EA, 0x7EC]);
      expect(result.messages[0].data, a);
      expect(result.messages[1].data, b);
    });

    test('a chunk without an announcement is dropped up to its END',
        () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      final frames = segmentedFrames(0x7E8, pattern(255));
      // The announcement and the first chunk are missing. The tail is two
      // middle chunks and a 46-byte END; then a real single-frame answer.
      rig.cable.onTransmit = (_) => cat([
            frames[2],
            frames[3],
            frames[4],
            _single(0x7E8, [0x41, 0x00, 0x01]),
          ]);
      final result = await _run(rig);
      expect(result.messages, hasLength(1));
      expect(result.messages.single.data, [0x41, 0x00, 0x01]);
      expect(rig.adapter.counters.chunksWithoutAnnouncement, 1);
    });

    test('a short END after orphan chunks is not taken for a message',
        () async {
      // The tail of a segmented message can be seven bytes or fewer, which
      // is exactly what a single-frame message looks like. Once a middle
      // chunk without announcement was seen, the END that follows belongs
      // to the same lost message.
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.cable.onTransmit = (_) => cat([
            canFrame(6, 0x00, 1, [...canId(0x7E8), ...pattern(70)]),
            canFrame(6, 0x40, 2, [...canId(0x7E8), 0xAA, 0xBB, 0xCC]),
          ]);
      final result = await _run(rig);
      expect(result.messages, isEmpty);
      expect(rig.adapter.counters.chunksWithoutAnnouncement, 1);
    });

    test('an unannounced END longer than one CAN frame is not a message',
        () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.cable.onTransmit = (_) => cat([
            // Eight data bytes: one more than a single frame can hold.
            canFrame(6, 0x40, 1, [...canId(0x7E8), 1, 2, 3, 4, 5, 6, 7, 8]),
            // Seven is the most a single frame holds.
            canFrame(6, 0x40, 2, [...canId(0x7E8), 1, 2, 3, 4, 5, 6, 7]),
          ]);
      final result = await _run(rig);
      expect(result.messages, hasLength(1));
      expect(result.messages.single.data, [1, 2, 3, 4, 5, 6, 7]);
      expect(rig.adapter.counters.chunksWithoutAnnouncement, 1);
    });

    test('a message over the cap is dropped whole, not truncated', () async {
      final rig = OpenPortRig(limits: const OpenPortLimits(maxMessageBytes: 128));
      await rig.bringUp();
      rig.cable.onTransmit = (_) => cat([
            ...segmentedFrames(0x7E8, pattern(129)), // one byte over
            ...segmentedFrames(0x7E8, pattern(128, offset: 7)), // at the cap
          ]);
      final result = await _run(rig);
      expect(result.messages, hasLength(1));
      expect(result.messages.single.data, pattern(128, offset: 7));
      expect(rig.adapter.counters.messagesOverCap, 1);
    });

    test('the 4095-byte limit itself: 4095 delivered, 4096 dropped', () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      final most = pattern(4095);
      rig.cable.onTransmit = (_) => cat([
            ...segmentedFrames(0x7E8, pattern(4096, offset: 3)),
            ...segmentedFrames(0x7E8, most),
          ]);
      final result = await _run(rig);
      expect(result.messages, hasLength(1));
      expect(result.messages.single.data.length, 4095);
      expect(result.messages.single.data, most);
      expect(rig.adapter.counters.messagesOverCap, 1);
    });

    test('over-cap chunks of a dropped message cannot leak into the next',
        () async {
      final rig = OpenPortRig(limits: const OpenPortLimits(maxMessageBytes: 100));
      await rig.bringUp();
      final frames = segmentedFrames(0x7E8, pattern(255));
      rig.cable.onTransmit = (_) => cat(frames);
      final result = await _run(rig);
      expect(result.messages, isEmpty);
      expect(rig.adapter.counters.messagesOverCap, 1);
      expect(rig.adapter.counters.chunksWithoutAnnouncement, 0);
      expect(rig.adapter.counters.incompleteMessages, 0);
    });

    test('loopback and transmit-indication frames are never ECU data',
        () async {
      // PROTOCOL sections 7.5 and 7.7. Each carries a responder id and
      // plausible data; none may be delivered.
      final rig = OpenPortRig();
      await rig.bringUp();
      final body = [...canId(0x7E8), 0x41, 0x00, 0x01];
      rig.cable.onTransmit = (_) => cat([
            canFrame(6, 0x20, 1, body), // loopback
            canFrame(6, 0x60, 2, body), // loopback end
            canFrame(6, 0xA0, 3, canId(0x7E8)), // loopback start
            canFrame(6, 0x10, 4, body), // transmit indication with data
            canFrame(6, 0x50, 5, body), // indication + END
            canFrame(6, 0x30, 6, body), // loopback + indication
          ]);
      final result = await _run(rig);
      expect(result.messages, isEmpty);
      expect(rig.adapter.counters.loopbackFrames, 4);
      // The cable's own indication for 0x7DF plus the two crafted ones.
      expect(rig.adapter.counters.transmitIndications, 3);
      expect(rig.adapter.stage, OpenPortStage.channelOpen);
    });

    test('frames with status bits this driver does not handle are dropped',
        () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      final body = [...canId(0x7E8), 0x41, 0x00, 0x01];
      rig.cable.onTransmit = (_) => cat([
            canFrame(6, 0x42, 1, body), // 29-bit id
            canFrame(6, 0x44, 2, body), // extended addressing
            canFrame(6, 0x48, 3, body), // the unknown 0x08
            canFrame(6, 0x41, 4, body), // the unassigned 0x01
          ]);
      final result = await _run(rig);
      expect(result.messages, isEmpty);
      expect(rig.adapter.counters.framesUnsupportedStatus, 4);
    });

    test('corpus oddities are counted, never delivered and never thrown',
        () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.cable.onTransmit = (_) => cat([
            // frame_multi.bin: START for 0x7E8, then an END whose payload
            // (cc dd) is too short to hold an id.
            hex('61 72 36 09 80 00 00 20 00 00 00 07 e8'),
            hex('61 72 36 07 40 00 00 20 02 cc dd'),
            // frame_single.bin: START and END together.
            hex('61 72 36 0b c0 00 00 10 00 00 00 07 e8 7e 00'),
            // An announcement that carries data, and an END with no data.
            canFrame(6, 0x80, 9, [...canId(0x7E8), 0x10]),
            canFrame(6, 0x40, 10, canId(0x7E8)),
            // A CAN frame too short for a timestamp (test_frames.c bounds).
            hex('61 72 36 03 40 11 22'),
          ]);
      final result = await _run(rig);
      expect(result.messages, isEmpty);
      // cc dd, 0xC0, START with data, empty END, no timestamp. The empty
      // END closes the announcement opened by the first frame.
      expect(rig.adapter.counters.framesMalformed, 5);
      expect(rig.adapter.counters.incompleteMessages, 0);
    });

    test('an announcement that never completes is counted, not delivered',
        () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      final frames = segmentedFrames(0x7E8, pattern(255));
      rig.cable.onTransmit = (_) => cat([frames[0], frames[1]]);
      final result = await _run(rig);
      expect(result.messages, isEmpty);
      expect(rig.adapter.counters.incompleteMessages, 1);
      // A second announcement replaces an unfinished one.
      rig.cable.onTransmit = (_) => cat([
            frames[0],
            frames[1],
            ...segmentedFrames(0x7E8, pattern(129)),
          ]);
      final again = await _run(rig);
      expect(again.messages.single.data, pattern(129));
      expect(rig.adapter.counters.incompleteMessages, 2);
    });

    test('frames from an id that was not asked are dropped', () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.cable.onTransmit = (_) => cat([
            _single(0x7E9, [0x41, 0x00, 0x02]), // has a filter, not asked
            _single(0x123, [0x41, 0x00, 0x03]), // no filter at all
            ...segmentedFrames(0x7EA, pattern(129)), // segmented, not asked
            _single(0x7E8, [0x41, 0x00, 0x01]),
          ]);
      final result = await _run(rig);
      expect(result.messages.map((m) => m.sourceId), [0x7E8]);
      expect(rig.adapter.counters.framesFromUnexpectedId, 5);
    });

    test('frames on another channel are dropped', () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.cable.onTransmit = (_) => cat([
            canFrame(5, 0x00, 1, [...canId(0x7E8), 0x06, 0x41, 0x00]),
            hex('61 72 33 06 00 80 f0 10 01 ff'),
          ]);
      final result = await _run(rig);
      expect(result.messages, isEmpty);
      expect(rig.adapter.counters.framesOnOtherChannel, 2);
    });

    test('frames outside an exchange are never kept for a later one',
        () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      // Arrives with no request outstanding.
      rig.pipe.inject(_single(0x7E8, [0x41, 0x0C, 0x11, 0x22]));
      rig.pipe.inject(cat(segmentedFrames(0x7E8, pattern(129))));
      expect(rig.adapter.counters.framesOutsideExchange, 4);
      final result = await _run(rig);
      expect(result.messages, isEmpty);
      expect(rig.adapter.stage, OpenPortStage.channelOpen);
    });

    test('an answer after its deadline does not satisfy the next request',
        () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      final first = await _run(rig, data: const [0x01, 0x0C]);
      expect(first.messages, isEmpty);
      // The late answer to 01 0C arrives between the two requests ...
      rig.pipe.inject(_single(0x7E8, [0x41, 0x0C, 0x11, 0x22]));
      // ... and one more is still in the cable's queue when the next att is
      // written: it reaches the host before that request's aro.
      rig.cable.overrides['t'] = (line, seq) => cat([
            _single(0x7E8, [0x41, 0x0C, 0x33, 0x44]),
            ascii('aro $seq\r\n'),
            canFrame(6, 0x10, 9, canId(0x7DF)),
          ]);
      final second = await _run(rig, data: const [0x01, 0x0D]);
      expect(second.transmit, OpenPortTransmitOutcome.acceptedWithIndication);
      expect(second.messages, isEmpty);
      expect(rig.adapter.counters.framesOutsideExchange, 2);
    });

    test('a half-received message does not survive into the next exchange',
        () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      final frames = segmentedFrames(0x7E8, pattern(129));
      rig.cable.onTransmit = (_) => cat([frames[0], frames[1]]);
      final first = await _run(rig);
      expect(first.messages, isEmpty);
      // The END of the old message lands in the next exchange's window.
      rig.cable.onTransmit = (_) => frames[2];
      final second = await _run(rig);
      expect(second.messages, isEmpty);
      expect(rig.adapter.counters.chunksWithoutAnnouncement, 1);
    });

    test('messages per exchange are bounded', () async {
      final rig =
          OpenPortRig(limits: const OpenPortLimits(maxMessagesPerExchange: 2));
      await rig.bringUp();
      rig.cable.onTransmit = (_) => cat([
            _single(0x7E8, [0x41, 0x00, 0x01]),
            _single(0x7E8, [0x41, 0x00, 0x02]),
            _single(0x7E8, [0x41, 0x00, 0x03]),
          ]);
      final result = await _run(rig);
      expect(result.messages.map((m) => m.data[2]), [1, 2]);
      expect(rig.adapter.counters.messagesOverLimit, 1);
    });

    test('junk in the stream is counted and does not end the session',
        () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.cable.onTransmit = (_) => cat([
            [0xDE, 0xAD, 0xBE],
            _single(0x7E8, [0x41, 0x00, 0x01]),
          ]);
      final result = await _run(rig);
      expect(result.messages, hasLength(1));
      expect(rig.adapter.counters.junkEvents, 1);
      expect(rig.adapter.counters.junkBytes, 3);
      expect(rig.adapter.fault, isNull);
    });
  });

  group('response window', () {
    test('the window opens at the aro and closes on time', () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      final future = await _start(rig, window: const Duration(milliseconds: 50));
      rig.clock.elapse(const Duration(milliseconds: 49));
      rig.pipe.inject(_single(0x7E8, [0x41, 0x00, 0x01]));
      rig.clock.elapse(const Duration(milliseconds: 1));
      // One microsecond too late.
      rig.pipe.inject(_single(0x7E8, [0x41, 0x00, 0x02]));
      final result = await future;
      expect(result.messages.map((m) => m.data[2]), [1]);
      expect(rig.adapter.counters.framesOutsideExchange, 1);
    });

    test('a complete verdict ends the exchange at once', () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.cable.onTransmit = (_) => cat([
            _single(0x7E8, [0x62, 0xF1, 0x90, 0x01]),
            _single(0x7E8, [0x62, 0xF1, 0x90, 0x02]),
          ]);
      final result = await rig.adapter.exchange(
        requestId: 0x7E0,
        data: const [0x22, 0xF1, 0x90],
        responderIds: const {0x7E8},
        responseWindow: const Duration(seconds: 5),
        onMessage: (_) => OpenPortMessageVerdict.complete,
      );
      // No clock movement was needed, and the second frame was outside.
      expect(result.messages.map((m) => m.data[3]), [1]);
      expect(rig.adapter.counters.framesOutsideExchange, 1);
      expect(rig.clock.activeTimers, 0);
    });

    test('response pending restarts the window, a bounded number of times',
        () async {
      final rig = OpenPortRig(
        limits: const OpenPortLimits(
          pendingResponseWindow: Duration(seconds: 5),
          maxWindowExtensions: 2,
        ),
      );
      await rig.bringUp();
      OpenPortMessageVerdict verdict(OpenPortMessage m) => m.data[0] == 0x7F
          ? OpenPortMessageVerdict.extendWindow
          : OpenPortMessageVerdict.complete;
      final future = await _start(
        rig,
        requestId: 0x7E0,
        data: const [0x22, 0xF1, 0x90],
        window: const Duration(milliseconds: 100),
        onMessage: verdict,
      );
      rig.clock.elapse(const Duration(milliseconds: 90));
      rig.pipe.inject(_single(0x7E8, [0x7F, 0x22, 0x78]));
      // Past the original window, inside the extension.
      rig.clock.elapse(const Duration(seconds: 4));
      rig.pipe.inject(_single(0x7E8, [0x7F, 0x22, 0x78]));
      rig.clock.elapse(const Duration(seconds: 4));
      // The third pending is not allowed to extend again.
      rig.pipe.inject(_single(0x7E8, [0x7F, 0x22, 0x78]));
      rig.clock.elapse(const Duration(milliseconds: 999));
      await settle();
      expect(rig.clock.activeTimers, 1);
      rig.clock.elapse(const Duration(milliseconds: 1));
      final result = await future;
      expect(result.messages, hasLength(3));
    });

    test('a verdict callback that throws does not break the session', () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.cable.onTransmit = (_) => _single(0x7E8, [0x41, 0x00, 0x01]);
      final future = await _start(
        rig,
        onMessage: (_) => throw StateError('callback'),
      );
      rig.clock.elapse(const Duration(milliseconds: 200));
      final result = await future;
      expect(result.messages, hasLength(1));
      expect(rig.adapter.fault, isNull);
      rig.cable.onTransmit = null;
      expect((await _run(rig)).wasAccepted, isTrue);
    });

    test('maxDuration caps the window and its extensions', () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      final future = await _start(
        rig,
        window: const Duration(seconds: 10),
        maxDuration: const Duration(milliseconds: 300),
        onMessage: (_) => OpenPortMessageVerdict.extendWindow,
      );
      rig.clock.elapse(const Duration(milliseconds: 200));
      rig.pipe.inject(_single(0x7E8, [0x7F, 0x01, 0x78]));
      rig.clock.elapse(const Duration(milliseconds: 99));
      await settle();
      expect(rig.clock.activeTimers, 1);
      rig.clock.elapse(const Duration(milliseconds: 1));
      final result = await future;
      expect(result.messages, hasLength(1));
      rig.pipe.inject(_single(0x7E8, [0x41, 0x00, 0x01]));
      expect(rig.adapter.counters.framesOutsideExchange, 1);
    });

    test('maxDuration also bounds the wait for the aro', () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.cable.silent.add('t');
      final future = await _start(
        rig,
        maxDuration: const Duration(milliseconds: 300),
      );
      rig.clock.elapse(const Duration(milliseconds: 300));
      final result = await future;
      expect(result.transmit, OpenPortTransmitOutcome.unknownPossiblySent);
    });
  });

  group('sequence numbers', () {
    test('wrap from 65535 back to 256 across real commands', () async {
      final rig = OpenPortRig(firstSequence: 65534);
      await rig.bringUp(
        pairs: [OpenPortFlowControlPair(requestId: 0x7E0, responseId: 0x7E8)],
      );
      expect(rig.pipe.lines, [
        '',
        'atz 65534',
        'ata 65535',
        'ati',
        'ato6 0 500000 0 256',
        'atf6 3 64 4 257',
      ]);
    });

    test('a reply with the wrong number is ignored', () async {
      final rig = OpenPortRig();
      rig.cable.overrides['z'] = (line, seq) => cat([
            ascii('aro ${seq! + 1}\r\n'), // someone else's number
            ascii('aro\r\n'), // no number at all
            ascii('aro 2\r\n'), // a vendor-DLL sized number
          ]);
      final future = rig.adapter.open();
      final expectation = expectLater(
        future,
        _fails(OpenPortFailureKind.adapterDidNotIdentify, 'reset_no_reply'),
      );
      await settle();
      rig.clock.elapse(const Duration(seconds: 1));
      await expectation;
      expect(rig.adapter.counters.repliesWrongSequence, 3);
    });

    test('an are detail equal to nothing of ours is not a number match',
        () async {
      // "are 10 6": 6 is a detail. With numbers starting at 256 it can
      // never be mistaken for the command's number.
      final rig = OpenPortRig();
      await rig.adapter.open();
      rig.cable.overrides['r'] = (line, seq) => ascii('are 10 6\r\n');
      final future = rig.adapter.readBatteryMillivolts();
      final expectation =
          expectLater(future, _fails(OpenPortFailureKind.noReply));
      await settle();
      rig.clock.elapse(const Duration(seconds: 1));
      await expectation;
      expect(rig.adapter.counters.repliesWrongSequence, 1);
    });

    test('a late reply of a timed-out command is not given to the next',
        () async {
      // PROTOCOL section 9.2.
      final rig = OpenPortRig();
      await rig.adapter.open();
      rig.cable.silent.add('r');
      final first = rig.adapter.readBatteryMillivolts();
      final firstFails = expectLater(
        first,
        _fails(OpenPortFailureKind.noReply, 'read_battery_no_reply'),
      );
      await settle();
      expect(rig.pipe.lines.last, 'atr 16 258');
      rig.clock.elapse(const Duration(seconds: 1));
      await firstFails;

      // The next command is waiting when the stale answer shows up.
      final second = rig.adapter.readBatteryMillivolts();
      await settle();
      expect(rig.pipe.lines.last, 'atr 16 259');
      rig.pipe.inject(ascii('arr 16 9999 258\r\n'));
      await settle();
      expect(rig.adapter.counters.repliesWrongSequence, 1);
      rig.pipe.inject(ascii('arr 16 12480 259\r\n'));
      expect(await second, 12480);
    });

    test('a reply with nobody waiting is dropped', () async {
      final rig = OpenPortRig();
      await rig.adapter.open();
      rig.pipe.inject(ascii('aro 300\r\n'));
      rig.pipe.inject(ascii('ari main code version : 9.9.9\r\n'));
      rig.pipe.inject(ascii('arr 16 1 259\r\n'));
      expect(rig.adapter.counters.repliesWithoutWaiter, 3);
      expect(rig.adapter.firmwareVersion, '1.17.4877');
      expect(await rig.adapter.readBatteryMillivolts(), 12480);
    });

    test('a stale ari cannot answer a numbered command', () async {
      final rig = OpenPortRig();
      rig.cable.overrides['z'] =
          (line, seq) => ascii('ari main code version : 0.0.1\r\n');
      final future = rig.adapter.open();
      final expectation = expectLater(
        future,
        _fails(OpenPortFailureKind.adapterDidNotIdentify, 'reset_no_reply'),
      );
      await settle();
      rig.clock.elapse(const Duration(seconds: 1));
      await expectation;
      expect(rig.adapter.firmwareVersion, isNull);
    });
  });

  group('battery voltage', () {
    test('atr 16 returns the millivolts of pin 16', () async {
      // PROTOCOL section 4: "atr 16 3  READ_VBATT".
      final rig = OpenPortRig();
      await rig.adapter.open();
      rig.cable.batteryMillivolts = 11894;
      expect(await rig.adapter.readBatteryMillivolts(), 11894);
      expect(rig.pipe.writes.last, ascii('atr 16 258\r\n'));
    });

    test('a frame between the command and its reply does not disturb it',
        () async {
      final rig = OpenPortRig();
      await rig.adapter.open();
      rig.cable.overrides['r'] = (line, seq) => cat([
            hex('61 72 36 09 10 19 50 b8 0c 00 00 07 e0'),
            ascii('arr 16 12480 $seq\r\n'),
          ]);
      expect(await rig.adapter.readBatteryMillivolts(), 12480);
      expect(rig.adapter.counters.framesOutsideExchange, 1);
    });

    test('an answer for another pin is not the battery', () async {
      final rig = OpenPortRig();
      await rig.adapter.open();
      rig.cable.overrides['r'] = (line, seq) => ascii('arr 12 5075 $seq\r\n');
      await expectLater(
        rig.adapter.readBatteryMillivolts(),
        _fails(OpenPortFailureKind.unexpectedReply, 'read_battery_wrong_pin'),
      );
    });

    test('are 19 and a wrong reply kind are typed failures', () async {
      final rig = OpenPortRig();
      await rig.adapter.open();
      rig.cable.errors['r'] = 19;
      await expectLater(
        rig.adapter.readBatteryMillivolts(),
        throwsA(
          isA<OpenPortException>()
              .having((e) => e.kind, 'kind', OpenPortFailureKind.adapterRejected)
              .having(
                (e) => e.adapterError,
                'error',
                OpenPortAdapterError.pinInvalid,
              ),
        ),
      );
      rig.cable.errors.clear();
      rig.cable.overrides['r'] = (line, seq) => ascii('aro $seq\r\n');
      await expectLater(
        rig.adapter.readBatteryMillivolts(),
        _fails(OpenPortFailureKind.unexpectedReply, 'read_battery_unexpected_ok'),
      );
    });

    test('an unknown are code keeps its raw value', () {
      expect(OpenPortAdapterError.fromCode(9), OpenPortAdapterError.timeout);
      expect(OpenPortAdapterError.fromCode(120), OpenPortAdapterError.oemVoltageTooLow);
      expect(OpenPortAdapterError.fromCode(2), isNull);
      const e = OpenPortException(
        OpenPortFailureKind.adapterRejected,
        'x',
        adapterErrorCode: 2,
      );
      expect(e.adapterError, isNull);
      expect(e.adapterErrorCode, 2);
    });
  });

  group('pipe write faults', () {
    /// Index of the first write whose line starts with [prefix].
    PipeWriteDisposition? Function(Uint8List, int) failing(
      String prefix,
      PipeWriteDisposition disposition,
    ) =>
        (bytes, index) {
          final text = String.fromCharCodes(bytes);
          return text.startsWith(prefix) ? disposition : null;
        };

    Future<void> expectNoMoreWrites(OpenPortRig rig, int count) async {
      rig.clock.elapse(const Duration(seconds: 60));
      await settle();
      expect(rig.pipe.writes.length, count);
    }

    test('handshake: flush refused before any byte left', () async {
      final rig = OpenPortRig();
      rig.pipe.dispositionFor =
          failing('\r\n', PipeWriteDisposition.provenNotWritten);
      await expectLater(
        rig.adapter.open(),
        _fails(OpenPortFailureKind.writeRefused, 'line_flush_not_written'),
      );
      expect(rig.adapter.fault, isNull);
      await expectNoMoreWrites(rig, 1);
    });

    test('handshake: flush outcome unknown ends the session', () async {
      final rig = OpenPortRig();
      rig.pipe.dispositionFor =
          failing('\r\n', PipeWriteDisposition.partialOrUnknown);
      await expectLater(
        rig.adapter.open(),
        _fails(
          OpenPortFailureKind.writeOutcomeUnknown,
          'line_flush_write_unknown',
        ),
      );
      await expectLater(
        rig.adapter.open(),
        _fails(OpenPortFailureKind.writeOutcomeUnknown),
      );
      await expectNoMoreWrites(rig, 1);
    });

    test('handshake: atz refused before any byte left', () async {
      final rig = OpenPortRig();
      rig.pipe.dispositionFor =
          failing('atz', PipeWriteDisposition.provenNotWritten);
      await expectLater(
        rig.adapter.open(),
        _fails(OpenPortFailureKind.writeRefused, 'reset_not_written'),
      );
      expect(rig.adapter.stage, OpenPortStage.pipeOpen);
      expect(rig.adapter.fault, isNull);
      await expectNoMoreWrites(rig, 2);
    });

    test('handshake: atz outcome unknown ends the session', () async {
      final rig = OpenPortRig();
      rig.pipe.dispositionFor =
          failing('atz', PipeWriteDisposition.partialOrUnknown);
      await expectLater(
        rig.adapter.open(),
        _fails(OpenPortFailureKind.writeOutcomeUnknown, 'reset_write_unknown'),
      );
      expect(rig.adapter.fault?.kind, OpenPortFailureKind.writeOutcomeUnknown);
      await expectLater(
        rig.adapter.open(),
        _fails(OpenPortFailureKind.writeOutcomeUnknown),
      );
      await expectNoMoreWrites(rig, 2);
    });

    test('handshake: a write that throws is an unknown outcome', () async {
      final rig = OpenPortRig();
      rig.pipe.throwOnNextWrite = StateError('usb');
      await expectLater(
        rig.adapter.open(),
        _fails(OpenPortFailureKind.writeOutcomeUnknown),
      );
      await expectNoMoreWrites(rig, 1);
    });

    test('filter install: refused before any byte left', () async {
      final rig = OpenPortRig();
      await rig.adapter.open();
      rig.pipe.dispositionFor =
          failing('atf', PipeWriteDisposition.provenNotWritten);
      await expectLater(
        rig.adapter.openIso15765Channel(pairs: OpenPortRig.defaultPairs()),
        _fails(OpenPortFailureKind.writeRefused, 'install_filter_not_written'),
      );
      expect(rig.adapter.stage, OpenPortStage.adapterIdentified);
      // flush, atz, ata, ati, ato, one atf.
      await expectNoMoreWrites(rig, 6);
    });

    test('filter install: outcome unknown ends the session', () async {
      // A partial atf is the exact hazard of PROTOCOL section 9.1.
      final rig = OpenPortRig();
      await rig.adapter.open();
      rig.pipe.dispositionFor =
          failing('atf', PipeWriteDisposition.partialOrUnknown);
      await expectLater(
        rig.adapter.openIso15765Channel(pairs: OpenPortRig.defaultPairs()),
        _fails(
          OpenPortFailureKind.writeOutcomeUnknown,
          'install_filter_write_unknown',
        ),
      );
      await expectLater(
        rig.adapter.readBatteryMillivolts(),
        _fails(OpenPortFailureKind.writeOutcomeUnknown),
      );
      await expectNoMoreWrites(rig, 6);
      // Closing does not send commands into a cable that may be out of step.
      expect(await rig.adapter.close(), OpenPortCloseOutcome.commandsSkipped);
      expect(rig.pipe.writes.length, 6);
      expect(rig.pipe.closeCalls, 1);
    });

    test('channel open: refused write leaves no half-open channel', () async {
      final rig = OpenPortRig();
      await rig.adapter.open();
      rig.pipe.dispositionFor =
          failing('ato', PipeWriteDisposition.provenNotWritten);
      await expectLater(
        rig.adapter.openIso15765Channel(pairs: OpenPortRig.defaultPairs()),
        _fails(OpenPortFailureKind.writeRefused, 'open_channel_not_written'),
      );
      // The owner may try again: nothing reached the cable.
      rig.pipe.dispositionFor = null;
      await rig.adapter.openIso15765Channel(pairs: OpenPortRig.defaultPairs());
      expect(rig.adapter.stage, OpenPortStage.channelOpen);
    });

    test('transmit: refused before any byte left is reported, not retried',
        () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      final before = rig.pipe.writes.length;
      rig.pipe.dispositionFor =
          failing('att', PipeWriteDisposition.provenNotWritten);
      final result = await rig.adapter.exchange(
        requestId: 0x7DF,
        data: const [0x01, 0x00],
        responderIds: const {0x7E8},
        responseWindow: const Duration(milliseconds: 200),
      );
      expect(result.transmit, OpenPortTransmitOutcome.refusedNotWritten);
      expect(result.reason, 'transmit_not_written');
      expect(result.messages, isEmpty);
      await expectNoMoreWrites(rig, before + 1);
      // Proven not written: the session is intact.
      expect(rig.adapter.fault, isNull);
      rig.pipe.dispositionFor = null;
      final next = await _run(rig);
      expect(next.transmit, OpenPortTransmitOutcome.acceptedWithIndication);
    });

    test('transmit: partial or unknown is possibly sent and ends the session',
        () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      final before = rig.pipe.writes.length;
      rig.pipe.dispositionFor =
          failing('att', PipeWriteDisposition.partialOrUnknown);
      final result = await rig.adapter.exchange(
        requestId: 0x7DF,
        data: const [0x01, 0x00],
        responderIds: const {0x7E8},
        responseWindow: const Duration(milliseconds: 200),
      );
      expect(result.transmit, OpenPortTransmitOutcome.unknownPossiblySent);
      expect(result.reason, 'transmit_write_unknown');
      // An answer that does arrive is not picked up by anyone.
      rig.pipe.inject(_single(0x7E8, [0x41, 0x00, 0x01]));
      rig.pipe.dispositionFor = null;
      await expectLater(
        rig.adapter.exchange(
          requestId: 0x7DF,
          data: const [0x01, 0x00],
          responderIds: const {0x7E8},
          responseWindow: const Duration(milliseconds: 200),
        ),
        _fails(OpenPortFailureKind.writeOutcomeUnknown),
      );
      await expectNoMoreWrites(rig, before + 1);
    });

    test('transmit: a write that throws is possibly sent', () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      final before = rig.pipe.writes.length;
      rig.pipe.throwOnNextWrite = StateError('usb');
      final result = await rig.adapter.exchange(
        requestId: 0x7DF,
        data: const [0x01, 0x00],
        responderIds: const {0x7E8},
        responseWindow: const Duration(milliseconds: 200),
      );
      expect(result.transmit, OpenPortTransmitOutcome.unknownPossiblySent);
      await expectNoMoreWrites(rig, before + 1);
    });
  });

  group('pipe closure', () {
    const causes = [
      PipeClosureCause.detached,
      PipeClosureCause.permissionRevoked,
      PipeClosureCause.ioFailure,
      PipeClosureCause.closedByOwner,
    ];

    Matcher closedBy(PipeClosureCause cause, {bool? possiblySent}) => throwsA(
          isA<OpenPortException>()
              .having((e) => e.kind, 'kind', OpenPortFailureKind.pipeClosed)
              .having((e) => e.closureCause, 'cause', cause)
              .having(
                (e) => e.possiblySent,
                'possiblySent',
                possiblySent ?? anything,
              ),
        );

    for (final cause in causes) {
      test('$cause during the handshake', () async {
        final rig = OpenPortRig();
        rig.cable.silent.add('z');
        final future = rig.adapter.open();
        final expectation = expectLater(future, closedBy(cause));
        await settle();
        rig.pipe.closeWith(cause);
        await expectation;
        expect(rig.adapter.stage, OpenPortStage.closed);
        expect(rig.adapter.fault?.closureCause, cause);
        final writes = rig.pipe.writes.length;
        await expectLater(rig.adapter.open(), closedBy(cause));
        rig.clock.elapse(const Duration(seconds: 60));
        await settle();
        expect(rig.pipe.writes.length, writes);
        expect(rig.pipe.writesAfterClose, 0);
        expect(rig.clock.activeTimers, 0);
      });

      test('$cause during filter install', () async {
        final rig = OpenPortRig();
        await rig.adapter.open();
        rig.cable.silent.add('f');
        final future =
            rig.adapter.openIso15765Channel(pairs: OpenPortRig.defaultPairs());
        final expectation = expectLater(future, closedBy(cause));
        await settle();
        rig.pipe.closeWith(cause);
        await expectation;
        expect(rig.adapter.stage, OpenPortStage.closed);
        expect(rig.pipe.writesAfterClose, 0);
        await expectLater(rig.adapter.readBatteryMillivolts(), closedBy(cause));
        expect(rig.pipe.writesAfterClose, 0);
      });

      test('$cause while waiting for the transmit reply', () async {
        final rig = OpenPortRig();
        await rig.bringUp();
        rig.cable.silent.add('t');
        final future = rig.adapter.exchange(
          requestId: 0x7DF,
          data: const [0x01, 0x00],
          responderIds: const {0x7E8},
          responseWindow: const Duration(milliseconds: 200),
        );
        final expectation =
            expectLater(future, closedBy(cause, possiblySent: true));
        await settle();
        rig.pipe.closeWith(cause);
        await expectation;
        expect(rig.pipe.writesAfterClose, 0);
        expect(rig.clock.activeTimers, 0);
      });

      test('$cause while collecting answers', () async {
        final rig = OpenPortRig();
        await rig.bringUp();
        final frames = segmentedFrames(0x7E8, pattern(129));
        rig.cable.onTransmit = (_) => cat([frames[0], frames[1]]);
        final future = rig.adapter.exchange(
          requestId: 0x7DF,
          data: const [0x01, 0x00],
          responderIds: const {0x7E8},
          responseWindow: const Duration(milliseconds: 200),
        );
        final expectation =
            expectLater(future, closedBy(cause, possiblySent: true));
        await settle();
        rig.pipe.closeWith(cause);
        await expectation;
        expect(rig.adapter.stage, OpenPortStage.closed);
        expect(rig.pipe.writesAfterClose, 0);
        expect(rig.clock.activeTimers, 0);
      });

      test('$cause while idle fails every later call', () async {
        final rig = OpenPortRig();
        await rig.bringUp();
        rig.pipe.closeWith(cause);
        await settle();
        expect(rig.adapter.stage, OpenPortStage.closed);
        expect(rig.adapter.isChannelOpen, isFalse);
        await expectLater(
          rig.adapter.exchange(
            requestId: 0x7DF,
            data: const [0x01, 0x00],
            responderIds: const {0x7E8},
            responseWindow: const Duration(milliseconds: 200),
          ),
          closedBy(cause, possiblySent: false),
        );
        await expectLater(rig.adapter.readBatteryMillivolts(), closedBy(cause));
        expect(await rig.adapter.close(), OpenPortCloseOutcome.commandsSkipped);
        expect(rig.pipe.writesAfterClose, 0);
      });
    }

    test('an error on the incoming stream ends the session as an I/O failure',
        () async {
      final pipe = _ErroringPipe();
      final adapter = OpenPortAdapter(pipe: pipe, scheduler: ManualScheduler());
      pipe.controller.addError(StateError('read failed'));
      await expectLater(
        adapter.open(),
        closedBy(PipeClosureCause.ioFailure),
      );
      expect(pipe.writes, 0);
    });
  });

  group('loss of sync', () {
    test('an ary line ends the session instead of guessing its length',
        () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      final future = await _start(rig);
      rig.pipe.inject(cat([
        ascii('ary3 2\r\n'),
        [0x55, 0x08],
        _single(0x7E8, [0x41, 0x00, 0x01]),
      ]));
      await expectLater(
        future,
        throwsA(
          isA<OpenPortException>()
              .having((e) => e.kind, 'kind', OpenPortFailureKind.syncLost)
              .having((e) => e.possiblySent, 'possiblySent', isTrue),
        ),
      );
      expect(rig.adapter.counters.rawTailReplies, 1);
      final before = rig.pipe.writes.length;
      await expectLater(
        rig.adapter.readBatteryMillivolts(),
        _fails(OpenPortFailureKind.syncLost, 'raw_tail_reply'),
      );
      expect(rig.pipe.writes.length, before);
      expect(await rig.adapter.close(), OpenPortCloseOutcome.commandsSkipped);
      expect(rig.pipe.writes.length, before);
    });
  });

  group('close', () {
    test('closes the channel, resets, then releases the pipe', () async {
      // PROTOCOL section 4: "atk6 0 11 / atc6 12 / atz 13".
      final rig = OpenPortRig();
      await rig.bringUp(
        pairs: [OpenPortFlowControlPair(requestId: 0x7E0, responseId: 0x7E8)],
      );
      final before = rig.pipe.writes.length;
      expect(await rig.adapter.close(), OpenPortCloseOutcome.clean);
      expect(rig.pipe.writes.sublist(before), [
        ascii('atc6 260\r\n'),
        ascii('atz 261\r\n'),
      ]);
      expect(rig.pipe.closeCalls, 1);
      expect(rig.adapter.stage, OpenPortStage.closed);
      await expectLater(
        rig.adapter.readBatteryMillivolts(),
        _fails(OpenPortFailureKind.pipeClosed),
      );
      // Idempotent.
      expect(await rig.adapter.close(), OpenPortCloseOutcome.commandsSkipped);
      expect(rig.pipe.writes.length, before + 2);
    });

    test('without a channel only the reset is sent', () async {
      final rig = OpenPortRig();
      await rig.adapter.open();
      final before = rig.pipe.writes.length;
      expect(await rig.adapter.close(), OpenPortCloseOutcome.clean);
      expect(rig.pipe.lines.sublist(before), ['atz 258']);
      expect(rig.pipe.closeCalls, 1);
    });

    test('a cable that never identified is sent nothing at close', () async {
      final rig = OpenPortRig();
      expect(await rig.adapter.close(), OpenPortCloseOutcome.commandsSkipped);
      expect(rig.pipe.writes, isEmpty);
      expect(rig.pipe.closeCalls, 1);
    });

    test('an unanswered close command is not followed by more', () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.cable.silent.add('c');
      final before = rig.pipe.writes.length;
      final future = rig.adapter.close();
      await settle();
      rig.clock.elapse(const Duration(seconds: 1));
      expect(await future, OpenPortCloseOutcome.commandFailed);
      expect(rig.pipe.lines.sublist(before), ['atc6 263']);
      expect(rig.pipe.closeCalls, 1);
    });

    test('closing during a call fails that call and skips the commands',
        () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.cable.silent.add('t');
      final exchange = rig.adapter.exchange(
        requestId: 0x7DF,
        data: const [0x01, 0x00],
        responderIds: const {0x7E8},
        responseWindow: const Duration(milliseconds: 200),
      );
      final expectation = expectLater(
        exchange,
        throwsA(
          isA<OpenPortException>()
              .having((e) => e.kind, 'kind', OpenPortFailureKind.pipeClosed)
              .having(
                (e) => e.closureCause,
                'cause',
                PipeClosureCause.closedByOwner,
              )
              .having((e) => e.possiblySent, 'possiblySent', isTrue),
        ),
      );
      await settle();
      final before = rig.pipe.writes.length;
      expect(await rig.adapter.close(), OpenPortCloseOutcome.commandsSkipped);
      await expectation;
      expect(rig.pipe.writes.length, before);
      expect(rig.pipe.closeCalls, 1);
    });
  });
}

/// A pipe whose incoming stream can be made to fail.
final class _ErroringPipe implements AdapterBytePipe {
  final StreamController<Uint8List> controller =
      StreamController<Uint8List>(sync: true);
  final Completer<PipeClosure> _closed = Completer<PipeClosure>();
  int writes = 0;

  @override
  int get generation => 1;

  @override
  bool get isOpen => true;

  @override
  Stream<Uint8List> get incoming => controller.stream;

  @override
  Future<PipeClosure> get closed => _closed.future;

  @override
  Future<PipeWriteResult> write(
    Uint8List bytes, {
    required Duration timeout,
  }) async {
    writes += 1;
    return PipeWriteResult(
      disposition: PipeWriteDisposition.written,
      bytesAccepted: bytes.length,
    );
  }

  @override
  Future<void> close() async {}
}
