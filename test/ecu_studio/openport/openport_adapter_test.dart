library;

import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/diagnostics/diagnostic_link.dart';
import 'package:torque_obd/ecu_studio/core/adapter_byte_pipe.dart';
import 'package:torque_obd/ecu_studio/openport/openport_adapter.dart';
import 'package:torque_obd/ecu_studio/openport/openport_diagnostic_link.dart';
import 'package:torque_obd/ecu_studio/openport/openport_wire.dart';

import 'support/openport_test_support.dart';

// Fixture sources as in openport_wire_test.dart: "PROTOCOL" is
// bisak/openport-j2534@343fc1b5 docs/PROTOCOL.md, test_golden.c and the
// corpus are that repository's tests.
//
// The default rig installs the eight legislated-OBD filters, so numbers run:
// atz 256, ata 257, ato 258, atf 259..266, first att 267.
//
// After an unanswered 300 ms window, a separate 250 ms guard starts.

const Duration _window = Duration(milliseconds: 300);

/// Matches an [OpenPortException] of [kind], optionally with [reason].
Matcher _fails(OpenPortFailureKind kind, [String? reason]) => throwsA(
  isA<OpenPortException>()
      .having((e) => e.kind, 'kind', kind)
      .having((e) => e.reason, 'reason', reason ?? anything),
);

/// Synthetic answer in the shape the cable gives it, including its final
/// timestamp: announced by a START when it is eight bytes or more (a
/// segmented message, PROTOCOL.md section 7.3), one END frame otherwise.
Uint8List _announced(int id, List<int> data, {int timestamp = 0x6000}) => cat([
  if (data.length >= 8) canFrame(6, 0x80, timestamp, canId(id)),
  canFrame(6, 0x40, timestamp, [...canId(id), ...data]),
]);

/// Starts an exchange and lets the write and the cable's answer happen.
Future<Future<OpenPortExchangeResult>> _start(
  OpenPortRig rig, {
  OpenPortAdmittedRequest? request,
  Duration window = _window,
  Duration? maxDuration,
}) async {
  final future = rig.exchange(
    request ?? physicalRequest(),
    responseWindow: window,
    maxDuration: maxDuration,
  );
  // Observed here so that a failure is reported by the test's own expect.
  unawaited(future.then<void>((_) {}, onError: (Object _) {}));
  await settle();
  return future;
}

/// Runs an exchange to the end of its window.
/// A clock on which every reading takes [step] of time.
final class _SlowReadingClock implements OpenPortScheduler {
  _SlowReadingClock(this.inner);

  final ManualScheduler inner;
  Duration step = Duration.zero;

  @override
  int nowMicros() {
    final now = inner.nowMicros();
    inner.jump(step);
    return now;
  }

  @override
  OpenPortTimer schedule(Duration delay, void Function() callback) =>
      inner.schedule(delay, callback);
}

Future<OpenPortExchangeResult> _run(
  OpenPortRig rig, {
  OpenPortAdmittedRequest? request,
  Duration window = _window,
}) async {
  final future = await _start(rig, request: request, window: window);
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
      await settle();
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
      expect(silent.wasSilent, isTrue);
      expect(rig.adapter.stage, OpenPortStage.channelOpen);
      rig.cable.onTransmit = (_) => _announced(0x7E8, didAnswer([0x42]));
      // The silent request holds its reply forms for five seconds.
      rig.clock.elapse(OpenPortAdapter.replyLifetime);
      final answered = await rig.exchange(
        physicalRequest(),
        responseWindow: _window,
      );
      expect(answered.messages, hasLength(1));
      expect(rig.adapter.stage, OpenPortStage.ecuAnswered);
      await settle();
      expect(stages, [
        OpenPortStage.adapterIdentified,
        OpenPortStage.channelOpen,
        OpenPortStage.ecuAnswered,
      ]);
    });

    test(
      'a message that does not answer the request is not an ECU answer',
      () async {
        // Finding 12: the stage must not be promoted by an unrelated message.
        final rig = OpenPortRig();
        await rig.bringUp();
        rig.cable.onTransmit = (_) =>
            _announced(0x7E8, [0x41, 0x0C, 0x1A, 0xF8]);
        final result = await _run(rig);
        expect(result.messages, isEmpty);
        expect(result.mismatchedMessages, 1);
        expect(result.wasSilent, isFalse);
        expect(rig.adapter.stage, OpenPortStage.channelOpen);
        expect(rig.adapter.counters.messagesMismatched, 1);
      },
    );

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

    test(
      'an identity line that is not the known one is not accepted',
      () async {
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
      },
    );

    test(
      'the owner may run the handshake again; the session never does',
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
        await expectLater(
          rig.adapter.open(),
          _fails(
            OpenPortFailureKind.adapterDidNotIdentify,
            'identify_boundary_unproven',
          ),
        );
        rig.pipe.inject(ascii('ari main code version : 0.1\r\n'));
        await rig.adapter.open();
        expect(rig.adapter.stage, OpenPortStage.adapterIdentified);
        expect(rig.pipe.lines, [
          '',
          'atz 256',
          'ata 257',
          'ati',
          '',
          'atz 258',
          'ata 259',
          '',
          'atz 260',
          'ata 261',
          'ati',
        ]);
      },
    );

    test(
      'an ari still owed from an earlier identification is not taken',
      () async {
        // Finding 02. The first ati goes unanswered. During the second
        // handshake the cable delivers that old ari while atz is waiting: it
        // must be dropped, and only the ari that follows the new ata counts.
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
        rig.cable.identity = 'main code version : 2.0.1';
        rig.cable.overrides['z'] = (line, seq) => cat([
          ascii('ari main code version : 0.0.1\r\n'),
          ascii('aro $seq\r\n'),
        ]);
        await rig.adapter.open();
        expect(rig.adapter.firmwareVersion, '2.0.1');
        expect(rig.adapter.counters.repliesWrongSequence, 1);
      },
    );

    // N1. An opening whose ati went unanswered and that has since ended
    // (owner close or unplug) holds the pool's identify lease. The next
    // opening's numbered atz and ata are answered by number: whatever the
    // cable still owed that ati came before those answers (PROTOCOL.md
    // sections 3 and 9.2; op_device.c sync_device), so it may identify.
    Future<OpenPortRig> endedSilentIdentify(
      OpenPortSequencer sequencer, {
      required bool unplug,
    }) async {
      final first = OpenPortRig(sequencer: sequencer);
      first.cable.silent.add('i');
      final failed = expectLater(
        first.adapter.open(),
        _fails(OpenPortFailureKind.adapterDidNotIdentify, 'identify_no_reply'),
      );
      await settle();
      first.clock.elapse(const Duration(seconds: 1));
      await failed;
      if (unplug) {
        first.pipe.closeWith(PipeClosureCause.detached);
      } else {
        expect(await first.adapter.close(), OpenPortCloseOutcome.commandsSkipped);
      }
      await settle();
      return first;
    }

    test(
      'an unanswered ati of an ended opening does not block the next one',
      () async {
        for (final unplug in [false, true]) {
          final sequencer = OpenPortSequencer(first: 300);
          await endedSilentIdentify(sequencer, unplug: unplug);
          final next = OpenPortRig(sequencer: sequencer);
          await next.adapter.open();
          expect(next.adapter.stage, OpenPortStage.adapterIdentified);
          expect(next.adapter.firmwareVersion, '1.17.4877');
          expect(next.pipe.lines, ['', 'atz 302', 'ata 303', 'ati']);
        }
      },
    );

    test(
      'the old ari arrives before the new boundary and is never the identity',
      () async {
        final sequencer = OpenPortSequencer(first: 300);
        await endedSilentIdentify(sequencer, unplug: true);
        final next = OpenPortRig(sequencer: sequencer);
        next.cable.identity = 'main code version : 2.0.1';
        next.cable.overrides['z'] = (line, seq) => cat([
          ascii('ari main code version : 0.0.1\r\n'),
          ascii('aro $seq\r\n'),
        ]);
        next.cable.overrides['a'] = (line, seq) => cat([
          ascii('ari main code version : 0.0.2\r\n'),
          ascii('aro $seq\r\n'),
        ]);
        await next.adapter.open();
        expect(next.adapter.firmwareVersion, '2.0.1');
        expect(next.adapter.counters.repliesWrongSequence, 2);
      },
    );

    // DEV-1 P1. The link died while 0x7E8's answer was arriving: its START
    // was in, its END was not. A new opening answers `atz` and `ata` by
    // number, and both close every channel (PROTOCOL.md sections 3 and 4),
    // so nothing of the old message can follow that boundary.
    Future<(OpenPortSequencer, ManualScheduler)> diedMidAnswer() async {
      final sequencer = OpenPortSequencer(first: 300);
      final clock = ManualScheduler();
      final first = OpenPortRig(sequencer: sequencer, clock: clock);
      await first.bringUp();
      first.cable.onTransmit = (_) => canFrame(6, 0x80, 0, canId(0x7E8));
      final cut = expectLater(
        first.exchange(physicalRequest(), responseWindow: _window),
        throwsA(isA<OpenPortException>()),
      );
      await settle();
      first.pipe.closeWith(PipeClosureCause.detached);
      await cut;
      return (sequencer, clock);
    }

    Future<OpenPortExchangeResult> firstAnswerOfNextOpening(
      OpenPortSequencer sequencer,
      ManualScheduler clock,
    ) async {
      final next = OpenPortRig(sequencer: sequencer, clock: clock);
      await next.bringUp();
      next.cable.onTransmit = (_) => singleFrame(0x7E8, didAnswer([0x42]));
      final future = next.exchange(physicalRequest(), responseWindow: _window);
      await settle();
      clock.elapse(_window);
      return future;
    }

    test('a new opening keeps nothing of the last one\'s unfinished message', () async {
      final (sequencer, clock) = await diedMidAnswer();
      // Past every guard and every reserved reply.
      clock.elapse(const Duration(seconds: 6));
      final result = await firstAnswerOfNextOpening(sequencer, clock);
      expect(result.messages.single.data, didAnswer([0x42]));
    });

    test('a responder whose answer had begun still owes it', () async {
      // r13 item 1 reverses the round-4 exemption: a START is not proof of
      // this request's final answer, so the responder holds the request's
      // reply forms like any other that was not credited.
      final (sequencer, clock) = await diedMidAnswer();
      final next = OpenPortRig(sequencer: sequencer, clock: clock);
      await next.bringUp();
      final held = await _run(next);
      expect(held.transmit, OpenPortTransmitOutcome.quarantined);
      expect(held.reason, anyOf('responder_quarantined', 'reply_reserved'));
      expect(next.cable.transmits, isEmpty);
    });

    test('an unrelated START does not stand for a one-frame answer', () async {
      // r13 item 1. A one-address A8 is answered by a two-byte E8, which
      // never needs a START. A START from that ECU is some other message, so
      // the A8 is still owed and its reply forms stay held.
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.authorizeEngine({8});
      final read = OpenPortRequestPolicy.admitPhysical(
        const [0xA8, 0x00, 0x00, 0x00, 0x08],
        requestId: 0x7E0,
        responderId: 0x7E8,
        authorizedSsmAddresses: const {8},
      )!;
      rig.cable.onTransmit = (_) => canFrame(6, 0x80, 0, canId(0x7E8));
      final first = await _run(rig, request: read);
      expect(first.messages, isEmpty);
      rig.clock.elapse(const Duration(seconds: 1));
      final next = await rig.exchange(read, responseWindow: _window);
      expect(next.reason, 'reply_reserved');
    });

    test('a START that reached a new opening before its boundary hides nothing', () async {
      // r11 row 5. The old START arrives before this opening's numbered atz
      // and ata are answered. Both close every channel, so that message can
      // never end here, and the first genuine single-frame answer counts.
      final rig = OpenPortRig();
      rig.pipe.inject(canFrame(6, 0x80, 0, canId(0x7E8)));
      await rig.bringUp();
      rig.cable.onTransmit = (_) => singleFrame(0x7E8, didAnswer([0x01]));
      final result = await _run(rig);
      expect(result.messages.single.data, didAnswer([0x01]));
    });

    test('an opening after another engine held the cable waits out a reply lifetime', () async {
      // r13 item 5. Another engine of this process held the cable last, and
      // its reply history is in another isolate. Like a first opening, this
      // one discards one reply lifetime of input before any read.
      final rig = OpenPortRig();
      rig.pipe.afterOtherOwner = true;
      await rig.adapter.open();
      var open = false;
      final opening = rig.adapter
          .openIso15765Channel(pairs: OpenPortRig.defaultPairs())
          .then((_) => open = true);
      await settle();
      expect(open, isFalse);
      rig.clock.elapse(OpenPortAdapter.replyLifetime);
      await opening;
      expect(rig.adapter.stage, OpenPortStage.channelOpen);
    });

    test('the first opening of a process discards a reply lifetime before any read', () async {
      // r11 row 4. A new process starts with no reply history, so what an
      // ECU still owes from before it is unknown. After the numbered
      // boundary, the first opening of the process's number pool discards
      // what the channel delivers for one reply lifetime, and only then is
      // the channel open for reads.
      final rig = OpenPortRig.processPool();
      await rig.adapter.open();
      var open = false;
      final opening = rig.adapter
          .openIso15765Channel(pairs: OpenPortRig.defaultPairs())
          .then((_) => open = true);
      await settle();
      expect(open, isFalse);
      expect(rig.adapter.stage, OpenPortStage.adapterIdentified);
      // An answer owed from before the process started arrives meanwhile;
      // its message is cut short, so its START would hide the next answer.
      rig.pipe.inject(singleFrame(0x7E8, didAnswer([0x5A])));
      rig.pipe.inject(canFrame(6, 0x80, 0, canId(0x7E8)));
      rig.clock.elapse(OpenPortAdapter.replyLifetime);
      await opening;
      expect(rig.adapter.stage, OpenPortStage.channelOpen);
      rig.cable.onTransmit = (_) => singleFrame(0x7E8, didAnswer([0x11]));
      expect((await _run(rig)).messages.single.data, didAnswer([0x11]));
    });

    test(
      'an ended opening whose ati write settles late keeps its hands off a newer lease',
      () async {
        // P3. The first opening's ati write is still in progress when the
        // opening ends. The next opening takes the lease and its own ati goes
        // unanswered. The old write then reports that nothing left; the
        // lease it would release is no longer its own.
        final sequencer = OpenPortSequencer(first: 300);
        final first = OpenPortRig(sequencer: sequencer);
        final release = Completer<void>();
        first.pipe.holdRefusal = release.future;
        first.pipe.dispositionFor = (bytes, _) =>
            String.fromCharCodes(bytes).startsWith('ati')
            ? PipeWriteDisposition.provenNotWritten
            : null;
        final firstOpen = first.adapter.open();
        unawaited(firstOpen.then<void>((_) {}, onError: (Object _) {}));
        await settle();
        expect(first.pipe.lines.last, 'ati');
        expect(
          await first.adapter.close(),
          OpenPortCloseOutcome.commandsSkipped,
        );
        final second = OpenPortRig(sequencer: sequencer);
        second.cable.silent.add('i');
        final secondFails = expectLater(
          second.adapter.open(),
          _fails(OpenPortFailureKind.adapterDidNotIdentify, 'identify_no_reply'),
        );
        await settle();
        expect(second.pipe.lines.last, 'ati');
        release.complete();
        await settle();
        final third = OpenPortRig(sequencer: sequencer);
        await expectLater(
          third.adapter.open(),
          _fails(
            OpenPortFailureKind.adapterDidNotIdentify,
            'identify_boundary_unproven',
          ),
        );
        expect(third.pipe.lines.where((line) => line == 'ati'), isEmpty);
        second.clock.elapse(const Duration(seconds: 1));
        await secondFails;
      },
    );

    test(
      'while the opening that sent the unanswered ati lives, no other identifies',
      () async {
        final sequencer = OpenPortSequencer(first: 300);
        final first = OpenPortRig(sequencer: sequencer);
        first.cable.silent.add('i');
        final failed = expectLater(
          first.adapter.open(),
          _fails(OpenPortFailureKind.adapterDidNotIdentify),
        );
        await settle();
        first.clock.elapse(const Duration(seconds: 1));
        await failed;
        final other = OpenPortRig(sequencer: sequencer);
        await expectLater(
          other.adapter.open(),
          _fails(
            OpenPortFailureKind.adapterDidNotIdentify,
            'identify_boundary_unproven',
          ),
        );
        expect(other.pipe.lines, ['', 'atz 302', 'ata 303']);
      },
    );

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
        rig.exchange(physicalRequest(), responseWindow: _window),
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
        rig.exchange(physicalRequest(), responseWindow: _window),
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
      final firstFails = expectLater(
        first,
        _fails(OpenPortFailureKind.noReply),
      );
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
      OpenPortAdapter build(OpenPortLimits limits) =>
          OpenPortAdapter.forTesting(
            pipe: FakeAdapterBytePipe(),
            scheduler: ManualScheduler(),
            limits: limits,
            sequencer: OpenPortSequencer(),
          );
      expect(
        () => build(const OpenPortLimits(maxMessageBytes: 4096)),
        throwsRangeError,
      );
      expect(
        () => build(const OpenPortLimits(maxBufferedAssemblyBytes: 0)),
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
      expect(
        () => build(
          const OpenPortLimits(staleAnswerGuard: Duration(milliseconds: -1)),
        ),
        throwsArgumentError,
      );
    });

    test(
      'a loss of sync in the same chunk as a reply stops the handshake',
      () async {
        // Finding 11: the aro for atz matches, and the ary right behind it
        // ends the session before the continuation runs. No further command
        // may be written and no stage reported.
        final rig = OpenPortRig();
        rig.cable.overrides['z'] = (line, seq) => cat([
          ascii('aro $seq\r\n'),
          ascii('ary3 2\r\n'),
          [0x55, 0x08],
        ]);
        await expectLater(
          rig.adapter.open(),
          _fails(OpenPortFailureKind.syncLost, 'raw_tail_reply'),
        );
        expect(rig.pipe.lines, ['', 'atz 256']);
        expect(rig.adapter.stage, OpenPortStage.pipeOpen);
        expect(rig.clock.activeTimers, 0);
      },
    );

    test(
      'a loss of sync behind the last filter reply does not open a channel',
      () async {
        final rig = OpenPortRig();
        await rig.adapter.open();
        var filters = 0;
        rig.cable.overrides['f'] = (line, seq) {
          filters += 1;
          return cat([
            ascii('arf6 ${filters - 1} $seq\r\n'),
            if (filters == 8) ascii('arp 5 4\r\n'),
          ]);
        };
        await expectLater(
          rig.adapter.openIso15765Channel(pairs: OpenPortRig.defaultPairs()),
          _fails(OpenPortFailureKind.syncLost),
        );
        expect(rig.adapter.stage, OpenPortStage.adapterIdentified);
        expect(rig.adapter.isChannelOpen, isFalse);
        expect(rig.adapter.responderIds, isEmpty);
      },
    );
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

    test('the legislated-OBD pairs are 7E0..7E7 answered from 7E8..7EF', () {
      final pairs = OpenPortFlowControlPair.legislatedObd();
      expect(pairs.map((p) => p.requestId), [
        0x7E0, 0x7E1, 0x7E2, 0x7E3, 0x7E4, 0x7E5, 0x7E6, 0x7E7, //
      ]);
      expect(pairs.map((p) => p.responseId), [
        0x7E8, 0x7E9, 0x7EA, 0x7EB, 0x7EC, 0x7ED, 0x7EE, 0x7EF, //
      ]);
    });

    test(
      'pairs changed during the call change nothing that was installed',
      () async {
        // Finding 08: the caller's list is emptied while ato is waiting. The
        // filters of the list as it was when the call was made must still be
        // sent, and only those are published.
        final rig = OpenPortRig();
        await rig.adapter.open();
        final pairs = [
          OpenPortFlowControlPair(requestId: 0x7E0, responseId: 0x7E8),
          OpenPortFlowControlPair(requestId: 0x7E2, responseId: 0x7EA),
        ];
        rig.cable.overrides['o'] = (line, seq) {
          pairs.clear();
          return ascii('aro $seq\r\n');
        };
        await rig.adapter.openIso15765Channel(pairs: pairs);
        expect(pairs, isEmpty);
        expect(rig.pipe.lines.where((l) => l.startsWith('atf')), [
          'atf6 3 64 4 259',
          'atf6 3 64 4 260',
        ]);
        expect(rig.adapter.responderIds, {0x7E8, 0x7EA});
        expect(rig.adapter.flowControlPairs, hasLength(2));
      },
    );

    test(
      'pairs are bounded and validated before anything is written',
      () async {
        final rig = OpenPortRig();
        await rig.adapter.open();
        final before = rig.pipe.writes.length;
        // The cable refuses an eleventh live filter (PROTOCOL section 6).
        final eleven = [
          for (var i = 0; i < 11; i++)
            OpenPortFlowControlPair(
              requestId: 0x700 + i,
              responseId: 0x780 + i,
            ),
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
          () =>
              OpenPortFlowControlPair(requestId: 0x7E0, responseId: 0x18DAF110),
          throwsRangeError,
        );
        expect(
          () => OpenPortFlowControlPair(requestId: 0x7E0, responseId: 0x7E0),
          throwsArgumentError,
        );
      },
    );

    test('the functional id is never part of a flow-control pair', () {
      // Finding 09; PROTOCOL section 11: flow control goes to the ECU's own
      // id. Sent to 0x7DF it reaches no ECU and a segmented answer stalls.
      expect(
        () => OpenPortFlowControlPair(requestId: 0x7DF, responseId: 0x7E8),
        throwsArgumentError,
      );
      expect(
        () => OpenPortFlowControlPair(requestId: 0x7E0, responseId: 0x7DF),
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
              .having(
                (e) => e.kind,
                'kind',
                OpenPortFailureKind.adapterRejected,
              )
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

    test(
      'a failed filter leaves the channel half open and is not retried',
      () async {
        final rig = OpenPortRig();
        await rig.adapter.open();
        rig.cable.errors['f'] = 12;
        await expectLater(
          rig.adapter.openIso15765Channel(pairs: OpenPortRig.defaultPairs()),
          throwsA(
            isA<OpenPortException>()
                .having(
                  (e) => e.kind,
                  'kind',
                  OpenPortFailureKind.adapterRejected,
                )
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
        expect(rig.pipe.lines.sublist(4), [
          'ato6 0 500000 0 258',
          'atf6 3 64 4 259',
        ]);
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
      },
    );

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
        rig.exchange(
          physicalRequest(requestId: 0x7E1, responderId: 0x7E9),
          responseWindow: _window,
        ),
        _fails(OpenPortFailureKind.invalidState, 'exchange_no_filter_for_7e9'),
      );
      // A functional request needs every id it may be answered from.
      await expectLater(
        rig.exchange(functionalRequest(), responseWindow: _window),
        _fails(OpenPortFailureKind.invalidState),
      );
      expect(rig.pipe.writes.length, before);
    });
  });

  group('only an admitted request can be transmitted', () {
    test('the bytes on the wire are the admitted snapshot', () async {
      // Finding 05: the list handed to the allowlist is changed afterwards.
      // What was admitted is what is sent.
      final rig = OpenPortRig();
      await rig.bringUp();
      final pdu = [0x22, 0xF1, 0x90];
      final request = OpenPortRequestPolicy.admitPhysical(
        pdu,
        requestId: 0x7E0,
        responderId: 0x7E8,
      )!;
      pdu[0] = 0x2E; // WriteDataByIdentifier
      pdu.add(0xFF);
      await _run(rig, request: request);
      expect(
        rig.pipe.writes.last,
        cat([ascii('att6 7 64 1000000 267\r\n'), hex('00 00 07 e0 22 f1 90')]),
      );
      expect(() => request.bytes[0] = 0x2E, throwsUnsupportedError);
      expect(() => request.responderIds.add(0x7E9), throwsUnsupportedError);
    });

    test('nothing outside the allowlist can become a request', () {
      // The services the work packet names. With no public constructor, a
      // null here means there is no object to hand to exchange() at all.
      const forbidden = <List<int>>[
        [0x04],
        [0x08, 0x01],
        [0x10, 0x02],
        [0x11, 0x01],
        [0x14, 0xFF, 0xFF, 0xFF],
        [0x27, 0x01],
        [0x28, 0x03, 0x01],
        [0x2E, 0xF1, 0x90, 0x00],
        [0x2F, 0x01, 0x00, 0x03],
        [0x31, 0x01, 0xFF, 0x00],
        [0x34, 0x00, 0x44, 0, 0, 0, 0, 0, 0, 0, 1],
        [0x36, 0x01, 0x00],
        [0x37],
        [0x3D, 0x14, 0, 0, 0, 0, 1, 0],
        [0x3E, 0x00],
        [0xB0, 0x00, 0x00, 0x00, 0x08, 0x00],
        [0xB8, 0x00, 0x00, 0x08, 0x00],
        [],
        [0x22, 0xF1, 0x90, 0x100],
        [0x22, -1, 0x90],
      ];
      for (final pdu in forbidden) {
        expect(
          OpenPortRequestPolicy.admitFunctional(pdu),
          isNull,
          reason: '$pdu',
        );
        expect(
          OpenPortRequestPolicy.admitPhysical(
            pdu,
            requestId: 0x7E0,
            responderId: 0x7E8,
          ),
          isNull,
          reason: '$pdu',
        );
      }
    });

    test('the functional id is not a physical target, nor are bad ids', () {
      // Finding 09.
      OpenPortAdmittedRequest? admit(int requestId, int responderId) =>
          OpenPortRequestPolicy.admitPhysical(
            const [0x22, 0xF1, 0x90],
            requestId: requestId,
            responderId: responderId,
          );
      expect(admit(0x7E0, 0x7E8), isNotNull);
      expect(admit(0x7DF, 0x7E8), isNull);
      expect(admit(0x7E0, 0x7DF), isNull);
      expect(admit(0x7E0, 0x7E0), isNull);
      expect(admit(0x800, 0x7E8), isNull);
      expect(admit(-1, 0x7E8), isNull);
      expect(admit(0x7E0, 0x18DAF110), isNull);
    });

    test('a functional request addresses 0x7DF and all of 7E8..7EF', () {
      final request = functionalRequest(const [0x01, 0x00]);
      expect(request.requestId, 0x7DF);
      expect(request.isFunctional, isTrue);
      expect(request.responderIds, {
        0x7E8, 0x7E9, 0x7EA, 0x7EB, 0x7EC, 0x7ED, 0x7EE, 0x7EF, //
      });
      // SSM addresses one ECU; it is never sent to everyone.
      expect(OpenPortRequestPolicy.admitFunctional(const [0xAA]), isNull);
    });

    test('an SSM address read needs every address authorised', () {
      // Finding S1: the shape alone admits nothing.
      OpenPortAdmittedRequest? admit(Set<int> authorised) =>
          OpenPortRequestPolicy.admitPhysical(
            const [0xA8, 0x00, 0x00, 0x00, 0x08, 0xFF, 0x53, 0x10],
            requestId: 0x7E0,
            responderId: 0x7E8,
            authorizedSsmAddresses: authorised,
          );
      expect(
        OpenPortRequestPolicy.admitPhysical(
          const [0xA8, 0x00, 0x00, 0x00, 0x08],
          requestId: 0x7E0,
          responderId: 0x7E8,
        ),
        isNull,
      );
      expect(admit(const {}), isNull);
      expect(admit(const {0x000008}), isNull);
      expect(admit(const {0xFF5310}), isNull);
      expect(admit(const {0x000008, 0xFF5310}), isNotNull);
      expect(
        OpenPortRequestPolicy.ssmAddresses(const [
          0xA8,
          0x00,
          0x00,
          0x00,
          0x08,
          0xFF,
          0x53,
          0x10,
        ]),
        [0x000008, 0xFF5310],
      );
      // ECU init names no address.
      expect(
        OpenPortRequestPolicy.admitPhysical(
          const [0xAA],
          requestId: 0x7E0,
          responderId: 0x7E8,
        ),
        isNotNull,
      );
    });
  });

  test(
    'every selector and known width must match, including later records',
    () {
      for (final (asked, answer) in [
        ([1, 12, 13], [0x41, 12, 0x0A, 0, 5, 1]),
        ([1, 12, 13], [0x41, 13, 2, 13, 3]),
        ([2, 12, 0, 13, 0], [0x42, 12, 0, 0, 0, 13, 1, 2]),
        ([1, 12], [0x41, 12, 1]),
        ([9, 4], [0x49, 4, 1, 0x58]),
        ([9, 6], [0x49, 6, 2, 1, 2, 3, 4]),
        ([9, 10], [0x49, 10, 1, 1]),
        ([0xAA], [0xEA, 1, 2, 3, 4, 5, 6, 7]),
      ]) {
        expect(
          OpenPortRequestPolicy.judge(asked, answer),
          OpenPortResponseVerdict.mismatch,
          reason: '$asked $answer',
        );
      }
      expect(
        OpenPortRequestPolicy.judge([1, 12, 13], [0x41, 13, 42, 12, 0, 4]),
        OpenPortResponseVerdict.answer,
      );
    },
  );

  group('transmit outcome', () {
    test('the request leaves as one padded att with id and data', () async {
      // PROTOCOL section 4: "att6 6 64 1000000 8 + payload".
      final rig = OpenPortRig();
      await rig.bringUp();
      final before = rig.pipe.writes.length;
      await _run(rig, request: functionalRequest(const [0x01, 0x00]));
      expect(rig.pipe.writes.sublist(before), [
        cat([ascii('att6 6 64 1000000 267\r\n'), hex('00 00 07 df 01 00')]),
      ]);
    });

    test('aro with the 0x10 indication', () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      final result = await _run(rig);
      expect(result.transmit, OpenPortTransmitOutcome.acceptedWithIndication);
      expect(result.wasAccepted, isTrue);
      expect(result.end, OpenPortExchangeEnd.windowClosed);
      expect(result.messages, isEmpty);
      expect(rig.adapter.counters.transmitIndications, 1);
    });

    test('aro without the indication is a different outcome', () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.cable.sendTransmitIndication = false;
      final result = await _run(rig);
      expect(
        result.transmit,
        OpenPortTransmitOutcome.acceptedWithoutIndication,
      );
      expect(result.wasAccepted, isTrue);
    });

    test(
      'an indication for another id does not confirm this transmit',
      () async {
        final rig = OpenPortRig();
        await rig.bringUp();
        rig.cable.sendTransmitIndication = false;
        rig.cable.onTransmit = (_) => cat([
          canFrame(6, 0x10, 1, canId(0x7E1)), // not 0x7E0
          canFrame(6, 0x12, 2, canId(0x7E0)), // 29-bit marker
          canFrame(6, 0x10, 3, [0x07, 0xE0]), // not an id
        ]);
        final result = await _run(rig);
        expect(
          result.transmit,
          OpenPortTransmitOutcome.acceptedWithoutIndication,
        );
        expect(result.messages, isEmpty);
        expect(rig.adapter.counters.transmitIndications, 3);
      },
    );

    test(
      'are 9: the cable rejected it, nothing acknowledged on the bus',
      () async {
        // PROTOCOL sections 4 and 6: "are 9 <number>" after about a second.
        final rig = OpenPortRig();
        await rig.bringUp();
        rig.cable.errors['t'] = 9;
        final before = rig.pipe.writes.length;
        final result = await rig.exchange(
          physicalRequest(),
          responseWindow: _window,
        );
        expect(result.transmit, OpenPortTransmitOutcome.adapterRejected);
        expect(result.adapterErrorCode, 9);
        expect(result.adapterError, OpenPortAdapterError.timeout);
        expect(result.wasAccepted, isFalse);
        expect(rig.pipe.writes.length, before + 1);
        expect(rig.clock.activeTimers, 0);
        // No ECU received anything, so nobody is barred.
        expect(rig.adapter.quarantineRemaining(0x7E8), Duration.zero);
      },
    );

    test(
      'no reply at all: outcome unknown, possibly sent, not repeated',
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
        expect(result.end, OpenPortExchangeEnd.notStarted);
        rig.clock.elapse(const Duration(seconds: 60));
        await settle();
        expect(rig.pipe.writes.length, before + 1);
        // The session is still usable: the cable is merely slow or deaf.
        expect(rig.adapter.fault, isNull);
      },
    );

    test(
      'a reply of the wrong kind with the right number is not an accept',
      () async {
        final rig = OpenPortRig();
        await rig.bringUp();
        rig.cable.overrides['t'] = (line, seq) => ascii('arf6 0 $seq\r\n');
        final result = await rig.exchange(
          physicalRequest(),
          responseWindow: _window,
        );
        expect(result.transmit, OpenPortTransmitOutcome.unknownPossiblySent);
        expect(result.reason, 'transmit_unexpected_filterInstalled');
      },
    );

    test(
      'exchange arguments are validated before anything is written',
      () async {
        final rig = OpenPortRig();
        await rig.bringUp();
        final before = rig.pipe.writes.length;
        await expectLater(
          rig.exchange(physicalRequest(), responseWindow: Duration.zero),
          throwsArgumentError,
        );
        await expectLater(
          rig.exchange(
            physicalRequest(),
            responseWindow: _window,
            maxDuration: Duration.zero,
          ),
          throwsArgumentError,
        );
        expect(rig.pipe.writes.length, before);
      },
    );

    test('a refused write stays refused whatever arrives meanwhile', () async {
      // Finding 10: an aro carrying this command's number shows up while the
      // write is in progress, and the write then reports that no byte left.
      // The reply cannot be this command's; nothing was sent.
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.pipe.onAttempt = (bytes) {
        if (!String.fromCharCodes(bytes).startsWith('att')) return;
        rig.pipe.inject(
          cat([
            ascii('aro 267\r\n'),
            canFrame(6, 0x10, 1, canId(0x7E0)),
            _announced(0x7E8, didAnswer([0x42])),
          ]),
        );
      };
      rig.pipe.dispositionFor = (bytes, index) =>
          String.fromCharCodes(bytes).startsWith('att')
          ? PipeWriteDisposition.provenNotWritten
          : null;
      final result = await rig.exchange(
        physicalRequest(),
        responseWindow: _window,
      );
      expect(result.transmit, OpenPortTransmitOutcome.refusedNotWritten);
      expect(result.messages, isEmpty);
      expect(result.wasAccepted, isFalse);
      expect(rig.adapter.counters.repliesWrongSequence, 1);
      expect(rig.clock.activeTimers, 0);
      expect(rig.adapter.fault, isNull);
    });

    test(
      'a refused write is not "possibly sent" when the pipe closes too',
      () async {
        // Finding 10.
        final rig = OpenPortRig();
        await rig.bringUp();
        rig.pipe.onAttempt = (bytes) {
          if (String.fromCharCodes(bytes).startsWith('att')) {
            rig.pipe.closeWith(PipeClosureCause.detached);
          }
        };
        rig.pipe.dispositionFor = (bytes, index) =>
            String.fromCharCodes(bytes).startsWith('att')
            ? PipeWriteDisposition.provenNotWritten
            : null;
        await expectLater(
          rig.exchange(physicalRequest(), responseWindow: _window),
          throwsA(
            isA<OpenPortException>()
                .having((e) => e.kind, 'kind', OpenPortFailureKind.pipeClosed)
                .having(
                  (e) => e.closureCause,
                  'cause',
                  PipeClosureCause.detached,
                )
                .having(
                  (e) => e.transmit,
                  'transmit',
                  OpenPortTransmitOutcome.refusedNotWritten,
                )
                .having((e) => e.possiblySent, 'possiblySent', isFalse),
          ),
        );
      },
    );

    test(
      'a closure after the aro keeps what was known about the transmit',
      () async {
        // Finding 10.
        for (final indicated in [true, false]) {
          final rig = OpenPortRig();
          await rig.bringUp();
          rig.cable.sendTransmitIndication = indicated;
          final future = rig.exchange(
            physicalRequest(),
            responseWindow: _window,
          );
          final expectation = expectLater(
            future,
            throwsA(
              isA<OpenPortException>()
                  .having((e) => e.kind, 'kind', OpenPortFailureKind.pipeClosed)
                  .having(
                    (e) => e.transmit,
                    'transmit',
                    indicated
                        ? OpenPortTransmitOutcome.acceptedWithIndication
                        : OpenPortTransmitOutcome.acceptedWithoutIndication,
                  )
                  .having((e) => e.possiblySent, 'possiblySent', isTrue),
            ),
          );
          await settle();
          rig.pipe.closeWith(PipeClosureCause.ioFailure);
          await expectation;
        }
      },
    );
  });

  group('receive', () {
    test(
      'an announced END delivers the complete bytes and timestamp',
      () async {
        // PROTOCOL section 7.3, announced message.
        final rig = OpenPortRig();
        await rig.bringUp();
        // A START announces a segmented message: eight bytes or more.
        rig.cable.onTransmit = (_) => _announced(
          0x7E8,
          didAnswer([0x98, 0x3B, 0xA0, 0x11, 0x22]),
          timestamp: 0x77,
        );
        final result = await rig.exchange(
          physicalRequest(),
          responseWindow: _window,
        );
        expect(result.end, OpenPortExchangeEnd.answered);
        expect(result.messages, hasLength(1));
        expect(result.messages.single.sourceId, 0x7E8);
        expect(result.messages.single.data, [
          0x62,
          0xF1,
          0x90,
          0x98,
          0x3B,
          0xA0,
          0x11,
          0x22,
        ]);
        expect(result.messages.single.cableTimestampMicros, 0x77);
        expect(
          () => result.messages.single.data[0] = 0,
          throwsUnsupportedError,
        );
      },
    );

    test('an announced message cut to one short chunk is incomplete', () async {
      // r13 item 2. A START announces eight bytes or more (PROTOCOL.md
      // section 7.6: a one-chunk message is 8..69 bytes), so an END of 1..7
      // bytes after it is not the whole message.
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.cable.onTransmit = (_) => cat([
        canFrame(6, 0x80, 1, canId(0x7E8)),
        canFrame(6, 0x40, 2, [...canId(0x7E8), ...didAnswer([0x01])]),
      ]);
      final result = await _run(rig);
      expect(result.messages, isEmpty);
      expect(result.incompleteMessages, 1);
    });

    test('a frame without its source id makes the exchange incomplete', () async {
      // r13 item 2. Whose END it was cannot be told; it may have been the
      // answer.
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.cable.onTransmit = (_) => canFrame(6, 0x40, 1, [0x00, 0x07]);
      final result = await _run(rig);
      expect(result.messages, isEmpty);
      expect(result.incompleteMessages, 1);
      expect(result.wasSilent, isFalse);
    });

    test(
      'Caddy VIN: id-only START then id + data END, id present once',
      () async {
        // test_golden.c lines 61-119, VIN replaced by TELLTALE0TEST0001.
        final rig = OpenPortRig();
        await rig.bringUp();
        rig.cable.onTransmit = (_) => cat([
          hex('61 72 36 09 80 00 00 10 00 00 00 07 e8'),
          hex('61 72 36 1d 40 00 00 10 00 00 00 07 e8 62 f1 90'),
          ascii('TELLTALE0TEST0001'),
        ]);
        final result = await rig.exchange(
          physicalRequest(),
          responseWindow: _window,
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
        expect(result.incompleteMessages, 0);
        expect(rig.adapter.counters.incompleteMessages, 0);
      },
    );

    test('133 = 73 + 64 and 259 = 73 + 74 + 74 + 50 reassemble', () async {
      // PROTOCOL section 7.6. The id is stripped from every chunk.
      for (final size in [129, 255]) {
        final rig = OpenPortRig();
        await rig.bringUp();
        final data = didAnswer(pattern(size - 3));
        expect(data.length, size);
        rig.cable.onTransmit = (_) => cat(segmentedFrames(0x7E8, data));
        final result = await rig.exchange(
          physicalRequest(),
          responseWindow: _window,
        );
        expect(result.messages, hasLength(1), reason: '$size');
        expect(result.messages.single.data, data, reason: '$size');
      }
    });

    test(
      'the same answer under every fragmentation of the byte stream',
      () async {
        final long = infoAnswer(pattern(253));
        final short = infoAnswer([0x01, 0x02, 0x03]);
        final stream = cat([
          ...segmentedFrames(0x7E8, long),
          _announced(0x7E9, short),
        ]);
        Future<void> check(void Function(OpenPortRig rig) deliver) async {
          final rig = OpenPortRig();
          await rig.bringUp();
          final future = await _start(rig, request: functionalRequest());
          deliver(rig);
          rig.clock.elapse(_window);
          final result = await future;
          expect(result.messages.map((m) => m.sourceId), [0x7E8, 0x7E9]);
          expect(result.messages[0].data, long);
          expect(result.messages[1].data, short);
        }

        await check((rig) => rig.pipe.inject(stream));
        await check((rig) => rig.pipe.injectByteAtATime(stream));
        for (var seed = 0; seed < 60; seed++) {
          await check(
            (rig) => rig.pipe.injectPieces(fragment(stream, Random(seed))),
          );
        }
      },
    );

    test('two sources whose segmented answers interleave stay apart', () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      final a = infoAnswer(pattern(127));
      final b = infoAnswer(pattern(253, offset: 100));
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
      final result = await _run(rig, request: functionalRequest());
      expect(result.messages.map((m) => m.sourceId), [0x7EA, 0x7EC]);
      expect(result.messages[0].data, a);
      expect(result.messages[1].data, b);
    });

    test('a chunk without an announcement is dropped up to its END', () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      final frames = segmentedFrames(0x7E8, didAnswer(pattern(252)));
      // The announcement and the first chunk are missing. The tail is two
      // middle chunks and a 46-byte END; then a real single-frame answer.
      rig.cable.onTransmit = (_) => cat([
        frames[2],
        frames[3],
        frames[4],
        _announced(0x7E8, didAnswer([0x01])),
      ]);
      final result = await rig.exchange(
        physicalRequest(),
        responseWindow: _window,
      );
      expect(result.messages, hasLength(1));
      expect(result.messages.single.data, [0x62, 0xF1, 0x90, 0x01]);
      expect(result.incompleteMessages, 1);
      // The orphan chunk and the two frames discarded after it.
      expect(rig.adapter.counters.chunksWithoutAnnouncement, 3);
    });

    test(
      'a short END after orphan chunks is not taken for a message',
      () async {
        // The tail of a segmented message can be seven bytes or fewer, which
        // is exactly what a single-frame message looks like, and here it is
        // even a well-formed answer. Once a middle chunk without announcement
        // was seen, the END that follows belongs to the same lost message.
        final rig = OpenPortRig();
        await rig.bringUp();
        rig.cable.onTransmit = (_) => cat([
          canFrame(6, 0x00, 1, [...canId(0x7E8), ...pattern(70)]),
          canFrame(6, 0x40, 2, [
            ...canId(0x7E8),
            ...didAnswer([0xCC]),
          ]),
        ]);
        final result = await _run(rig);
        expect(result.messages, isEmpty);
        expect(result.incompleteMessages, 1);
        expect(result.wasSilent, isFalse);
      },
    );

    test(
      'an unannounced END longer than one CAN frame is not a message',
      () async {
        final rig = OpenPortRig();
        await rig.bringUp();
        rig.cable.onTransmit = (_) => cat([
          // Eight data bytes: one more than a single frame can hold.
          canFrame(6, 0x40, 1, [
            ...canId(0x7E8),
            ...didAnswer([1, 2, 3, 4, 5]),
          ]),
          canFrame(6, 0x40, 2, [
            ...canId(0x7E8),
            ...didAnswer([1, 2, 3, 4]),
          ]),
        ]);
        final result = await _run(rig);
        expect(result.messages.single.data, didAnswer([1, 2, 3, 4]));
        expect(result.incompleteMessages, 1);
        expect(rig.adapter.counters.chunksWithoutAnnouncement, 1);
      },
    );

    test(
      'chunk sizes the cable does not produce are not reassembled',
      () async {
        // Finding 07; PROTOCOL section 7.6: a first chunk of 69 data bytes,
        // further chunks of 70, the last one 1..70; a one-chunk message holds
        // 8..69. Each damaged shape below is followed by a good answer, which
        // must be the only thing delivered.
        Uint8List chunk(int status, int length, {int offset = 0}) => canFrame(
          6,
          status,
          offset,
          [...canId(0x7E8), ...didAnswer(pattern(length - 3, offset: offset))],
        );
        final announce = canFrame(6, 0x80, 0, canId(0x7E8));
        final damaged = <String, List<Uint8List>>{
          'first chunk of 100': [announce, chunk(0x00, 100), chunk(0x40, 10)],
          'first chunk of 68': [announce, chunk(0x00, 68), chunk(0x40, 10)],
          'first chunk of 70': [announce, chunk(0x00, 70), chunk(0x40, 10)],
          'only chunk of 70': [announce, chunk(0x40, 70)],
          'empty final chunk': [announce, canFrame(6, 0x40, 2, canId(0x7E8))],
          'middle chunk of 69': [
            announce,
            chunk(0x00, 69),
            chunk(0x00, 69),
            chunk(0x40, 10),
          ],
          'middle chunk of 71': [
            announce,
            chunk(0x00, 69),
            chunk(0x00, 71),
            chunk(0x40, 10),
          ],
          'last chunk of 71': [announce, chunk(0x00, 69), chunk(0x40, 71)],
        };
        for (final entry in damaged.entries) {
          final rig = OpenPortRig();
          await rig.bringUp();
          final good = didAnswer(pattern(126, offset: 9));
          rig.cable.onTransmit = (_) =>
              cat([...entry.value, ...segmentedFrames(0x7E8, good)]);
          final result = await rig.exchange(
            physicalRequest(),
            responseWindow: _window,
          );
          expect(result.messages, hasLength(1), reason: entry.key);
          expect(result.messages.single.data, good, reason: entry.key);
          expect(result.incompleteMessages, 1, reason: entry.key);
          expect(rig.adapter.counters.framesMalformed, 1, reason: entry.key);
        }
        // The boundary sizes that are valid: one chunk of 8 and of 69.
        for (final size in [8, 69]) {
          final rig = OpenPortRig();
          await rig.bringUp();
          rig.cable.onTransmit = (_) => cat([announce, chunk(0x40, size)]);
          final result = await rig.exchange(
            physicalRequest(),
            responseWindow: _window,
          );
          expect(result.messages.single.data.length, size);
          expect(rig.adapter.counters.framesMalformed, 0);
        }
      },
    );

    test('an overflowing assembly quarantines its source for the rest of the exchange', () async {
      final rig = OpenPortRig(
        limits: const OpenPortLimits(maxMessageBytes: 128),
      );
      await rig.bringUp();
      final atCap = didAnswer(pattern(125, offset: 7));
      rig.cable.onTransmit = (_) => cat([
        ...segmentedFrames(0x7E8, didAnswer(pattern(126))), // 129 bytes
        ...segmentedFrames(0x7E8, atCap), // 128 bytes
      ]);
      final result = await _run(rig);
      expect(result.messages, isEmpty);
      expect(result.incompleteMessages, 1);
      expect(rig.adapter.counters.messagesOverCap, 1);
      final guard = rig.adapter.limits.staleAnswerGuard;
      expect(rig.adapter.quarantineRemaining(0x7E8), guard);
      final blocked = await rig.exchange(
        physicalRequest(),
        responseWindow: _window,
      );
      expect(blocked.transmit, OpenPortTransmitOutcome.quarantined);
      // No answer was kept, so the request holds its reply forms.
      rig.clock.elapse(OpenPortAdapter.replyLifetime);
      rig.cable.onTransmit = (_) => cat(segmentedFrames(0x7E8, atCap));
      expect((await _run(rig)).messages.single.data, atCap);
    });

    test('the cap applies to a single-frame message too', () async {
      // Finding 07: with a cap below seven, an unannounced END must not
      // slip past it.
      final rig = OpenPortRig(limits: const OpenPortLimits(maxMessageBytes: 4));
      await rig.bringUp();
      rig.cable.onTransmit = (_) => cat([
        singleFrame(0x7E8, didAnswer([1, 2])), // five bytes
        singleFrame(0x7E8, didAnswer([3])), // same quarantined source
      ]);
      final result = await _run(rig);
      expect(result.messages, isEmpty);
      expect(result.incompleteMessages, 1);
      expect(rig.adapter.counters.messagesOverCap, 1);
      rig.clock.elapse(OpenPortAdapter.replyLifetime);
      rig.cable.onTransmit = (_) => singleFrame(0x7E8, didAnswer([3]));
      expect((await _run(rig)).messages.single.data, didAnswer([3]));
    });

    test(
      'the total assembly byte cap quarantines only the overflowing source',
      () async {
        final rig = OpenPortRig(
          limits: const OpenPortLimits(maxBufferedAssemblyBytes: 100),
        );
        await rig.bringUp();
        final data = infoAnswer(pattern(80));
        final a = segmentedFrames(0x7E8, data);
        final b = segmentedFrames(0x7E9, data);
        rig.cable.onTransmit = (_) => cat([
          a.first,
          b.first,
          a[1],
          b[1], // two 69-byte chunks exceed 100 together
          a.last,
          ...segmentedFrames(0x7EA, data),
        ]);
        final result = await _run(rig, request: functionalRequest());
        expect(result.messages.map((m) => m.sourceId), [0x7E8, 0x7EA]);
        expect(result.messages.map((m) => m.data), [data, data]);
        expect(result.incompleteMessages, 1);
        expect(rig.adapter.counters.messagesOverCap, 1);
        expect(rig.adapter.quarantineRemaining(0x7E8), Duration.zero);
        final guard = rig.adapter.limits.staleAnswerGuard;
        expect(rig.adapter.quarantineRemaining(0x7E9), guard);

        // The overflow freed B's bytes. Its outstanding END still belongs to B's old transfer.
        rig.clock.elapse(guard);
        rig.cable.onTransmit = (_) => cat([
          singleFrame(0x7E9, didAnswer([1])),
          singleFrame(0x7E9, didAnswer([2])),
        ]);
        final next = await _run(
          rig,
          request: physicalRequest(requestId: 0x7E1, responderId: 0x7E9),
        );
        expect(next.messages.single.data, didAnswer([2]));
      },
    );

    test('the 4095-byte limit itself: 4095 delivered, 4096 dropped', () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      final most = didAnswer(pattern(4092));
      rig.cable.onTransmit = (_) => cat(segmentedFrames(0x7E8, most));
      final result = await rig.exchange(
        physicalRequest(),
        responseWindow: _window,
      );
      expect(result.messages, hasLength(1));
      expect(result.messages.single.data.length, 4095);
      expect(result.messages.single.data, most);
      rig.cable.onTransmit = (_) =>
          cat(segmentedFrames(0x7E8, didAnswer(pattern(4093, offset: 3))));
      final over = await _run(rig);
      expect(over.messages, isEmpty);
      expect(over.incompleteMessages, 1);
      expect(rig.adapter.counters.messagesOverCap, 1);
    });

    test(
      'over-cap chunks of a dropped message cannot leak into the next',
      () async {
        final rig = OpenPortRig(
          limits: const OpenPortLimits(maxMessageBytes: 100),
        );
        await rig.bringUp();
        rig.cable.onTransmit = (_) =>
            cat(segmentedFrames(0x7E8, didAnswer(pattern(252))));
        final result = await _run(rig);
        expect(result.messages, isEmpty);
        expect(result.incompleteMessages, 1);
        expect(rig.adapter.counters.messagesOverCap, 1);
        expect(rig.adapter.counters.incompleteMessages, 0);
      },
    );

    test(
      'loopback and transmit-indication frames are never ECU data',
      () async {
        // PROTOCOL sections 7.5 and 7.7. Each carries a responder id and a
        // well-formed answer; none may be delivered.
        final rig = OpenPortRig();
        await rig.bringUp();
        final body = [
          ...canId(0x7E8),
          ...didAnswer([0x01]),
        ];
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
        // The cable's own indication for 0x7E0 plus the two crafted ones.
        expect(rig.adapter.counters.transmitIndications, 3);
        expect(rig.adapter.stage, OpenPortStage.channelOpen);
      },
    );

    test(
      'frames with status bits this driver does not handle are dropped',
      () async {
        final rig = OpenPortRig();
        await rig.bringUp();
        final body = [
          ...canId(0x7E8),
          ...didAnswer([0x01]),
        ];
        rig.cable.onTransmit = (_) => cat([
          canFrame(6, 0x42, 1, body), // 29-bit id
          canFrame(6, 0x44, 2, body), // extended addressing
          canFrame(6, 0x48, 3, body), // the unknown 0x08
          canFrame(6, 0x41, 4, body), // the unassigned 0x01
        ]);
        final result = await _run(rig);
        expect(result.messages, isEmpty);
        expect(rig.adapter.counters.framesUnsupportedStatus, 4);
      },
    );

    test(
      'corpus oddities are counted, never delivered and never thrown',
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
          // An announcement that carries data, and the END after it.
          canFrame(6, 0x80, 9, [...canId(0x7E8), 0x10]),
          canFrame(6, 0x40, 10, [
            ...canId(0x7E8),
            ...didAnswer([0x01]),
          ]),
          // An END with no data at all.
          canFrame(6, 0x40, 11, canId(0x7E8)),
          // A CAN frame too short for a timestamp (test_frames.c bounds).
          hex('61 72 36 03 40 11 22'),
        ]);
        final result = await _run(rig);
        expect(result.messages, isEmpty);
        // cc dd, 0xC0, START with data, empty END, no timestamp.
        expect(rig.adapter.counters.framesMalformed, 5);
        // The END after the damaged announcement was discarded with it.
        expect(rig.adapter.counters.chunksWithoutAnnouncement, 1);
        expect(result.wasSilent, isFalse);
      },
    );

    test('frames from an id that was not asked are dropped', () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.cable.onTransmit = (_) => cat([
        _announced(0x7E9, didAnswer([0x02])), // has a filter, not asked
        _announced(0x123, didAnswer([0x03])), // no filter at all
        ...segmentedFrames(0x7EA, didAnswer(pattern(126))), // not asked
        _announced(0x7E8, didAnswer([0x01])),
      ]);
      final result = await rig.exchange(
        physicalRequest(),
        responseWindow: _window,
      );
      expect(result.messages.map((m) => m.sourceId), [0x7E8]);
      // One frame each from 0x7E9 and 0x123 (short answers are single
      // frames), three from 0x7EA.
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

    test('answers per exchange are bounded, after matching', () async {
      // Finding 12: unrelated messages must not use up the slots. Twenty of
      // them arrive first; the two answers that follow are both kept, and
      // only a third answer is over the limit.
      final rig = OpenPortRig(
        limits: const OpenPortLimits(maxMessagesPerExchange: 2),
      );
      await rig.bringUp();
      rig.cable.onTransmit = (_) => cat([
        for (var i = 0; i < 20; i++) _announced(0x7E8, [0x41, 0x0C, i, 0]),
        _announced(0x7E8, infoAnswer([0x01, 0x01])),
        _announced(0x7E9, infoAnswer([0x01, 0x02])),
        _announced(0x7EA, infoAnswer([0x01, 0x03])),
      ]);
      final result = await _run(rig, request: functionalRequest());
      expect(result.messages.map((m) => m.sourceId), [0x7E8, 0x7E9]);
      expect(result.mismatchedMessages, 20);
      expect(result.messagesOverLimit, 1);
      expect(result.wasSilent, isFalse);
      expect(rig.adapter.counters.messagesOverLimit, 1);
    });

    test(
      'junk in the stream is counted and does not end the session',
      () async {
        final rig = OpenPortRig();
        await rig.bringUp();
        rig.cable.onTransmit = (_) => cat([
          [0xDE, 0xAD, 0xBE],
          _announced(0x7E8, didAnswer([0x01])),
        ]);
        final result = await rig.exchange(
          physicalRequest(),
          responseWindow: _window,
        );
        expect(result.messages, hasLength(1));
        expect(rig.adapter.counters.junkEvents, 1);
        expect(rig.adapter.counters.junkBytes, 3);
        expect(rig.adapter.fault, isNull);
      },
    );
  });

  group('an answer is never credited to another request', () {
    test('frames outside an exchange are never kept for a later one', () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      // Arrives with no request outstanding.
      rig.pipe.inject(_announced(0x7E8, didAnswer([0x11, 0x22])));
      rig.pipe.inject(cat(segmentedFrames(0x7E8, didAnswer(pattern(126)))));
      // One single frame, then a START and two chunks.
      expect(rig.adapter.counters.framesOutsideExchange, 4);
      final result = await _run(rig);
      expect(result.messages, isEmpty);
      expect(rig.adapter.stage, OpenPortStage.channelOpen);
    });

    test(
      'an answer before the new request is acknowledged does not count',
      () async {
        final rig = OpenPortRig();
        await rig.bringUp();
        final first = await _run(rig);
        expect(first.messages, isEmpty);
        // The late answer arrives between the two requests ...
        rig.pipe.inject(singleFrame(0x7E8, didAnswer([0x11, 0x22])));
        // ... and one more is still in the cable's queue when the next att is
        // written: it reaches the host before that request's aro.
        rig.cable.overrides['t'] = (line, seq) => cat([
          singleFrame(0x7E8, didAnswer([0x33, 0x44])),
          ascii('aro $seq\r\n'),
          canFrame(6, 0x10, 9, canId(0x7E0)),
        ]);
        rig.clock.elapse(OpenPortAdapter.replyLifetime);
        final second = await _run(rig);
        expect(second.transmit, OpenPortTransmitOutcome.acceptedWithIndication);
        expect(second.messages, isEmpty);
        expect(rig.adapter.counters.framesOutsideExchange, 2);
      },
    );

    test('a message begun in one exchange is discarded through its END '
        'in the next', () async {
      // Finding 01(a). The first exchange ends after the announcement and
      // the first chunk. The rest arrives after the next request's aro: a
      // middle chunk and then an END that is seven bytes or fewer and a
      // well-formed answer. Neither may count.
      final rig = OpenPortRig();
      await rig.bringUp();
      final frames = segmentedFrames(0x7E8, didAnswer(pattern(140)));
      expect(frames, hasLength(4)); // START, 69, 70, END of 4
      rig.cable.onTransmit = (_) => cat([frames[0], frames[1]]);
      final first = await _run(rig);
      expect(first.messages, isEmpty);
      expect(first.incompleteMessages, 1);

      // Its begun message was not credited: held for a reply lifetime
      // (r13 item 1).
      rig.clock.elapse(OpenPortAdapter.replyLifetime);
      rig.cable.onTransmit = (_) => cat([
        frames[2],
        canFrame(6, 0x40, 5, [
          ...canId(0x7E8),
          ...didAnswer([0xEE]),
        ]),
        singleFrame(0x7E8, didAnswer([0x01]), timestamp: 6),
      ]);
      final second = await _run(rig);
      expect(second.messages.single.data, didAnswer([0x01]));
      expect(second.messages.single.cableTimestampMicros, 6);
      // The short END consumed as the old message's end could have been the
      // answer: the exchange says so (r11 follow-up to row 5).
      expect(second.incompleteMessages, 1);
      expect(rig.adapter.counters.chunksWithoutAnnouncement, 2);
    });

    test('an END that may close an earlier message or answer this one is not silence', () async {
      // Within one opening: 0x7E8's earlier message never ended. The next
      // request draws one short END from it, which is either that message's
      // END or this request's whole answer. Nothing tells which, so the
      // exchange is incomplete, not silent (r11 follow-up to row 5).
      final rig = OpenPortRig();
      await rig.bringUp();
      final frames = segmentedFrames(0x7E8, didAnswer(pattern(140)));
      rig.cable.onTransmit = (_) => cat([frames[0], frames[1]]);
      expect((await _run(rig)).incompleteMessages, 1);
      rig.clock.elapse(OpenPortAdapter.replyLifetime); // r13 item 1
      rig.cable.onTransmit = (_) => singleFrame(0x7E8, didAnswer([0x01]));
      final second = await _run(rig);
      expect(second.messages, isEmpty);
      expect(second.incompleteMessages, 1);
      expect(second.wasSilent, isFalse);
    });

    test(
      'a message announced between requests is discarded through its END',
      () async {
        // Finding 01(a): the START arrives with no request outstanding, the
        // one-chunk END after the next aro. Without the announcement being
        // remembered, that END would look like nothing at all (it is longer
        // than a single frame); with a short one it would look like an answer.
        final rig = OpenPortRig();
        await rig.bringUp();
        rig.pipe.inject(canFrame(6, 0x80, 1, canId(0x7E8)));
        rig.cable.onTransmit = (_) => cat([
          canFrame(6, 0x00, 2, [...canId(0x7E8), ...pattern(69)]),
          canFrame(6, 0x40, 3, [
            ...canId(0x7E8),
            ...didAnswer([0xEE]),
          ]),
        ]);
        final result = await _run(rig);
        expect(result.messages, isEmpty);
        expect(rig.adapter.counters.chunksWithoutAnnouncement, 2);
      },
    );

    test(
      'a late answer to a different request is refused by its echo',
      () async {
        // Finding 01(b): after the aro of 22 F1 91, the answer to 22 F1 90
        // arrives. Same service, same ECU, different identifier.
        final rig = OpenPortRig();
        await rig.bringUp();
        rig.cable.onTransmit = (_) => _announced(0x7E8, didAnswer([0x42]));
        final result = await _run(
          rig,
          request: physicalRequest(pdu: const [0x22, 0xF1, 0x91]),
        );
        expect(result.messages, isEmpty);
        expect(result.mismatchedMessages, 1);
      },
    );
  });

  group('quarantine of a responder that did not answer', () {
    // Finding 01(c). Where the bytes cannot tell a late answer from a fresh
    // one, the responder is not asked again until the guard time has passed.
    const guard = Duration(milliseconds: 250);
    const shortWindow = Duration(milliseconds: 100);

    test(
      'an unanswered request bars the next one until the guard has passed',
      () async {
        final rig = OpenPortRig();
        await rig.bringUp();
        final first = await _run(rig, window: shortWindow);
        expect(first.messages, isEmpty);
        // The full guard starts when the response window closes.
        expect(
          rig.adapter.quarantineRemaining(0x7E8),
          const Duration(milliseconds: 250),
        );
        final before = rig.pipe.writes.length;

        // The late answer to the first request arrives now. An identical
        // second request would have accepted it.
        rig.pipe.inject(singleFrame(0x7E8, didAnswer([0x99])));
        final refused = await rig.exchange(
          physicalRequest(),
          responseWindow: shortWindow,
        );
        expect(refused.transmit, OpenPortTransmitOutcome.quarantined);
        expect(refused.reason, 'responder_quarantined');
        expect(refused.retryAfter, const Duration(milliseconds: 250));
        expect(refused.wasAccepted, isFalse);
        expect(refused.messages, isEmpty);
        expect(rig.pipe.writes.length, before);
        expect(rig.adapter.counters.exchangesQuarantined, 1);

        // One microsecond short of the guard it is still refused.
        rig.clock.elapse(const Duration(microseconds: 249999));
        final stillRefused = await rig.exchange(
          physicalRequest(),
          responseWindow: shortWindow,
        );
        expect(stillRefused.transmit, OpenPortTransmitOutcome.quarantined);
        expect(stillRefused.retryAfter, const Duration(microseconds: 1));
        expect(rig.pipe.writes.length, before);

        rig.clock.elapse(const Duration(microseconds: 1));
        // Past the guard, the same request still waits for its reply forms
        // (OpenPortAdapter.replyLifetime); another service does not.
        final reserved = await rig.exchange(
          physicalRequest(),
          responseWindow: shortWindow,
        );
        expect(reserved.reason, 'reply_reserved');
        rig.cable.onTransmit = (_) =>
            singleFrame(0x7E8, const [0x41, 0x0C, 0x1A, 0xF8]);
        final allowed = await rig.exchange(
          physicalRequest(pdu: const [0x01, 0x0C]),
          responseWindow: shortWindow,
        );
        expect(allowed.messages.single.data, const [0x41, 0x0C, 0x1A, 0xF8]);
        expect(rig.pipe.writes.length, before + 1);
      },
    );

    test('an answered request bars nothing', () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.cable.onTransmit = (_) => _announced(0x7E8, didAnswer([0x01]));
      for (var i = 0; i < 3; i++) {
        final result = await rig.exchange(
          physicalRequest(),
          responseWindow: shortWindow,
        );
        expect(result.end, OpenPortExchangeEnd.answered);
        expect(rig.adapter.quarantineRemaining(0x7E8), Duration.zero);
      }
    });

    test('a long response window still quarantines silence', () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      await _run(rig, window: guard);
      expect(rig.adapter.quarantineRemaining(0x7E8), guard);
      rig.clock.elapse(guard);
      final next = await _run(
        rig,
        request: physicalRequest(pdu: const [0x01, 0x0C]),
        window: guard,
      );
      expect(next.wasAccepted, isTrue);
    });

    test('only the responders that were asked are barred', () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      await _run(rig, window: shortWindow);
      rig.cable.onTransmit = (_) => _announced(0x7E9, didAnswer([0x01]));
      final other = await rig.exchange(
        physicalRequest(requestId: 0x7E1, responderId: 0x7E9),
        responseWindow: shortWindow,
      );
      expect(other.wasAccepted, isTrue);
      // A functional request addresses the barred responder too.
      final functional = await rig.exchange(
        functionalRequest(),
        responseWindow: shortWindow,
      );
      expect(functional.transmit, OpenPortTransmitOutcome.quarantined);
    });

    test(
      'an SSM address read cannot take the late answer of another',
      () async {
        // The E8 answer echoes no address. Two reads of one address each have
        // answers of the same shape; only the quarantine keeps them apart.
        final rig = OpenPortRig();
        await rig.bringUp();
        rig.authorizeEngine({8, 14});
        OpenPortAdmittedRequest read(int address) =>
            OpenPortRequestPolicy.admitPhysical(
              [
                0xA8,
                0x00,
                (address >> 16) & 0xFF,
                (address >> 8) & 0xFF,
                address & 0xFF,
              ],
              requestId: 0x7E0,
              responderId: 0x7E8,
              authorizedSsmAddresses: {address},
            )!;
        final first = await _run(
          rig,
          request: read(0x000008),
          window: shortWindow,
        );
        expect(first.messages, isEmpty);
        rig.pipe.inject(singleFrame(0x7E8, [0xE8, 0x5A]));
        final second = await rig.exchange(
          read(0x00000E),
          responseWindow: shortWindow,
        );
        expect(second.transmit, OpenPortTransmitOutcome.quarantined);
        expect(second.messages, isEmpty);
      },
    );

    test(
      'a pending response bars the responder for the pending window',
      () async {
        final rig = OpenPortRig(
          limits: const OpenPortLimits(
            pendingResponseWindow: Duration(seconds: 5),
            maxWindowExtensions: 0,
          ),
        );
        await rig.bringUp();
        rig.cable.onTransmit = (_) => _announced(0x7E8, [0x7F, 0x22, 0x78]);
        final result = await _run(rig);
        expect(result.pendingMessages, hasLength(1));
        expect(result.messages, isEmpty);
        // The pending arrived at the aro; 300 ms of its five seconds are gone.
        expect(
          rig.adapter.quarantineRemaining(0x7E8),
          const Duration(milliseconds: 4700),
        );
        final refused = await rig.exchange(
          physicalRequest(),
          responseWindow: _window,
        );
        expect(refused.transmit, OpenPortTransmitOutcome.quarantined);
      },
    );

    test(
      'a transmit of unknown outcome bars its responders from then on',
      () async {
        final rig = OpenPortRig();
        await rig.bringUp();
        rig.cable.silent.add('t');
        final future = await _start(rig);
        rig.clock.elapse(const Duration(seconds: 2));
        expect(
          (await future).transmit,
          OpenPortTransmitOutcome.unknownPossiblySent,
        );
        expect(rig.adapter.quarantineRemaining(0x7E8), guard);
      },
    );

    test('a zero guard cannot disable quarantine', () {
      expect(
        () => OpenPortRig(
          limits: const OpenPortLimits(staleAnswerGuard: Duration.zero),
        ),
        throwsArgumentError,
      );
    });

    // P2. SSM answers carry no tag: E8 echoes no address and EA answers any
    // AA. After an unanswered SSM request, the guard alone cannot keep its
    // answer from a later request of the same service.
    const ea = [0xEA, 0xA2, 0x10, 0x11, 0x5B, 0x12, 0x5A, 0x40, 0x07, 0xF3];
    OpenPortAdmittedRequest ssmRead(int address) =>
        OpenPortRequestPolicy.admitPhysical(
          [
            0xA8,
            0x00,
            (address >> 16) & 0xFF,
            (address >> 8) & 0xFF,
            address & 0xFF,
          ],
          requestId: 0x7E0,
          responderId: 0x7E8,
          authorizedSsmAddresses: {address},
        )!;
    final ssmInit = OpenPortRequestPolicy.admitPhysical(
      const [0xAA],
      requestId: 0x7E0,
      responderId: 0x7E8,
    )!;

    test(
      'an unanswered A8 holds every A8 for five seconds; no other answer releases it',
      () async {
        final rig = OpenPortRig();
        await rig.bringUp();
        rig.authorizeEngine({8, 14});
        final first = await _run(rig, request: ssmRead(8), window: shortWindow);
        expect(first.messages, isEmpty);
        rig.clock.elapse(guard);
        // The first read's answer, 5A, would arrive behind the next aro.
        rig.cable.onTransmit = (_) => cat([
          singleFrame(0x7E8, [0xE8, 0x5A]),
          singleFrame(0x7E8, [0xE8, 0x11]),
        ]);
        final held = await rig.exchange(
          ssmRead(14),
          responseWindow: shortWindow,
        );
        expect(held.transmit, OpenPortTransmitOutcome.quarantined);
        expect(held.reason, 'reply_reserved');
        // Five seconds from the first read's end, less the guard.
        expect(held.retryAfter, const Duration(milliseconds: 4750));
        expect(rig.cable.transmits, hasLength(1));
        // Q1: an EA proves nothing about where the old E8 is, unless the ECU
        // answers in request order, which is not measured.
        rig.cable.onTransmit = (tx) => tx.data.first == 0xAA
            ? cat(segmentedFrames(0x7E8, ea))
            : singleFrame(0x7E8, [0xE8, 0x11]);
        final init = await rig.exchange(ssmInit, responseWindow: shortWindow);
        expect(init.messages, hasLength(1));
        final stillHeld = await rig.exchange(
          ssmRead(14),
          responseWindow: shortWindow,
        );
        expect(stillHeld.transmit, OpenPortTransmitOutcome.quarantined);
        expect(stillHeld.reason, 'reply_reserved');
        rig.clock.elapse(const Duration(milliseconds: 4750));
        final fresh = await rig.exchange(
          ssmRead(14),
          responseWindow: shortWindow,
        );
        expect(fresh.messages.single.data, [0xE8, 0x11]);
      },
    );

    test(
      'an unanswered request holds its reply forms whatever the service',
      () async {
        // Q1. A PID read and an A8 both go unanswered. Their answers may
        // still come, in request order, within five seconds.
        final rig = OpenPortRig();
        await rig.bringUp();
        rig.authorizeEngine({8});
        final pid = physicalRequest(pdu: const [0x01, 0x0C]);
        for (final request in [pid, ssmRead(8)]) {
          final silent = await _run(rig, request: request, window: shortWindow);
          expect(silent.messages, isEmpty);
          rig.clock.elapse(guard);
        }
        rig.cable.onTransmit = (_) => cat([
          singleFrame(0x7E8, const [0x41, 0x0C, 0x1A, 0xF8]),
          singleFrame(0x7E8, const [0xE8, 0x5A]),
        ]);
        for (final request in [pid, ssmRead(8)]) {
          final held = await rig.exchange(request, responseWindow: shortWindow);
          expect(held.transmit, OpenPortTransmitOutcome.quarantined);
          expect(held.reason, 'reply_reserved');
        }
        expect(rig.cable.transmits, hasLength(2));
        // `62 F1 90` cannot be the answer to either, so this request goes.
        rig.cable.onTransmit = (_) => singleFrame(0x7E8, didAnswer([0x42]));
        final other = await rig.exchange(
          physicalRequest(),
          responseWindow: shortWindow,
        );
        expect(other.messages.single.data, didAnswer([0x42]));
        final after = await rig.exchange(pid, responseWindow: shortWindow);
        expect(after.reason, 'reply_reserved');
      },
    );

    test('a revoked grant withdraws its A8 from the pipe\'s queue', () async {
      // Q4. The A8 was admitted and handed to the pipe, whose writer has not
      // begun its transfer when the logger stops and the grant is revoked.
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.authorizeEngine({8});
      final release = Completer<void>();
      rig.pipe.holdQueued = release.future;
      final read = expectLater(
        rig.exchange(ssmRead(8), responseWindow: shortWindow),
        throwsA(
          isA<DiagnosticLinkException>()
              .having(
                (e) => e.kind,
                'kind',
                DiagnosticFailureKind.retiredOperation,
              )
              .having(
                (e) => e.message,
                'message',
                'openport_ssm_authority_retired',
              ),
        ),
      );
      await settle();
      // The revocation is complete once the pipe has confirmed it.
      await rig.gate.revokeSsmAddresses();
      expect(rig.pipe.withdrawals, 1);
      await read;
      release.complete();
      await settle();
      expect(rig.cable.transmits, isEmpty);
      expect(rig.adapter.fault, isNull);
      expect(rig.adapter.isChannelOpen, isTrue);
    });

    test('a revoked grant withdraws whatever read the pipe still holds', () async {
      // r11 row 6: queued writes are withdrawn whatever they carry, a read
      // that is not SSM included.
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.authorizeEngine({8});
      final release = Completer<void>();
      rig.pipe.holdQueued = release.future;
      final read = expectLater(
        rig.exchange(
          physicalRequest(pdu: const [0x01, 0x0C]),
          responseWindow: shortWindow,
        ),
        throwsA(
          isA<DiagnosticLinkException>().having(
            (e) => e.kind,
            'kind',
            DiagnosticFailureKind.retiredOperation,
          ),
        ),
      );
      await settle();
      await rig.gate.revokeSsmAddresses();
      expect(rig.pipe.withdrawals, 1);
      release.complete();
      await read;
      await settle();
      expect(rig.cable.transmits, isEmpty);
      expect(rig.adapter.fault, isNull);
    });

    test(
      'a reply held at a broadcast\'s admission stays held for the whole broadcast',
      () async {
        // r11 row 2. Whether a message may be an earlier request's late
        // reply is decided by the reservations live when the broadcast was
        // admitted, the five-second endpoint included, not by the clock when
        // its bytes are read.
        final rig = OpenPortRig();
        await rig.bringUp();
        rig.cable.onTransmit = (_) =>
            singleFrame(0x7E8, const [0x41, 0x00, 0xBE, 0x1F, 0xA8, 0x13]);
        final first = await _run(
          rig,
          request: functionalRequest(const [0x01, 0x00]),
          window: shortWindow,
        );
        expect(first.messages.single.sourceId, 0x7E8);
        // 0x7E9 holds the reply forms of 01 00 for five seconds from now.
        rig.clock.elapse(const Duration(milliseconds: 4900));
        final second = await _start(
          rig,
          request: functionalRequest(const [0x01, 0x00]),
          window: const Duration(milliseconds: 300),
        );
        const late = [0x41, 0x00, 0x80, 0x00, 0x00, 0x01];
        // Read exactly at the endpoint ...
        rig.clock.elapse(const Duration(milliseconds: 100));
        rig.pipe.inject(singleFrame(0x7E9, late));
        // ... and after it, as a slice of a chunk read late would be.
        rig.clock.elapse(const Duration(milliseconds: 50));
        rig.pipe.inject(singleFrame(0x7E9, late));
        rig.clock.elapse(const Duration(milliseconds: 150));
        final result = await second;
        expect(result.messages.map((m) => m.sourceId), [0x7E8]);
        expect(result.withheldMessages, 2);
      },
    );

    test('an answer on another bus releases nothing', () async {
      // Q2. Two adapters share the process's responder history.
      final sequencer = OpenPortSequencer(first: 300);
      final clock = ManualScheduler();
      final busA = OpenPortRig(sequencer: sequencer, clock: clock);
      final busB = OpenPortRig(sequencer: sequencer, clock: clock);
      await busA.bringUp();
      await busB.bringUp();
      busA.authorizeEngine({8});
      final silent = await _run(busA, request: ssmRead(8), window: shortWindow);
      expect(silent.messages, isEmpty);
      clock.elapse(guard);
      busB.cable.onTransmit = (_) => singleFrame(0x7E8, didAnswer([0x42]));
      final answered = await busB.exchange(
        physicalRequest(),
        responseWindow: shortWindow,
      );
      expect(answered.messages, hasLength(1));
      busA.cable.onTransmit = (_) => cat([
        singleFrame(0x7E8, const [0xE8, 0x5A]),
        singleFrame(0x7E8, const [0xE8, 0x11]),
      ]);
      final again = await busA.exchange(
        ssmRead(8),
        responseWindow: shortWindow,
      );
      expect(again.transmit, OpenPortTransmitOutcome.quarantined);
      expect(busA.cable.transmits, hasLength(1));
    });

    test('no tunable window shortens how long a reply is held', () async {
      // Q3. Five seconds is a floor, not a default.
      final rig = OpenPortRig(
        limits: const OpenPortLimits(pendingResponseWindow: Duration.zero),
      );
      await rig.bringUp();
      rig.authorizeEngine({8});
      final silent = await _run(rig, request: ssmRead(8), window: shortWindow);
      expect(silent.messages, isEmpty);
      rig.clock.elapse(guard);
      rig.cable.onTransmit = (_) => singleFrame(0x7E8, const [0xE8, 0x5A]);
      final held = await rig.exchange(ssmRead(8), responseWindow: shortWindow);
      expect(held.transmit, OpenPortTransmitOutcome.quarantined);
      expect(held.retryAfter, const Duration(milliseconds: 4750));
    });

    test(
      'a functional request never takes a reply an earlier one may be owed',
      () async {
        // A functional request cannot be withheld from one responder, so a
        // message that an unanswered earlier request would also accept is
        // not credited to the new one.
        final rig = OpenPortRig();
        await rig.bringUp();
        rig.cable.onTransmit = (_) =>
            singleFrame(0x7E8, const [0x41, 0x00, 0xBE, 0x1F, 0xA8, 0x13]);
        final first = await _run(
          rig,
          request: functionalRequest(const [0x01, 0x00]),
          window: shortWindow,
        );
        expect(first.messages.single.sourceId, 0x7E8);
        rig.clock.elapse(guard);
        // 0x7E9 now answers the first request, late; 0x7E8 the second.
        rig.cable.onTransmit = (_) => cat([
          singleFrame(0x7E9, const [0x7F, 0x01, 0x31]),
          singleFrame(0x7E8, const [0x41, 0x20, 0x80, 0x01, 0xA0, 0x01]),
        ]);
        final second = await _run(
          rig,
          request: functionalRequest(const [0x01, 0x20]),
          window: shortWindow,
        );
        expect(second.messages.map((m) => m.sourceId), [0x7E8]);
        expect(second.unresolvedResponderIds, contains(0x7E9));
      },
    );

    test(
      'an AA whose EA is still owed waits for that answer\'s lifetime',
      () async {
        final rig = OpenPortRig();
        await rig.bringUp();
        final first = await _run(rig, request: ssmInit, window: shortWindow);
        expect(first.messages, isEmpty);
        rig.clock.elapse(guard);
        rig.cable.onTransmit = (_) => cat(segmentedFrames(0x7E8, ea));
        final held = await rig.exchange(ssmInit, responseWindow: shortWindow);
        expect(held.transmit, OpenPortTransmitOutcome.quarantined);
        expect(rig.cable.transmits, hasLength(1));
        rig.clock.elapse(const Duration(milliseconds: 4749));
        final stillHeld = await rig.exchange(
          ssmInit,
          responseWindow: shortWindow,
        );
        expect(stillHeld.retryAfter, const Duration(milliseconds: 1));
        rig.clock.elapse(const Duration(milliseconds: 1));
        final next = await rig.exchange(ssmInit, responseWindow: shortWindow);
        expect(next.messages, hasLength(1));
        expect(rig.cable.transmits, hasLength(2));
      },
    );
  });

  test(
    'a pre-ACK START consumes only its own channel and source END',
    () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.cable.overrides['t'] = (_, seq) => cat([
        canFrame(6, 0x80, 0, canId(0x7E8)),
        ascii('aro $seq\r\n'),
        canFrame(5, 0x40, 1, [...canId(0x7E8), 0x41, 0x0D, 0]),
        singleFrame(0x7E9, [0x41, 0x0D, 9]),
        singleFrame(0x7E8, [0x41, 0x0D, 1]),
        singleFrame(0x7E8, [0x41, 0x0D, 8]),
      ]);
      final result = await _run(rig, request: functionalRequest([1, 0x0D]));
      expect(result.messages.map((m) => m.sourceId), [0x7E9, 0x7E8]);
      expect(result.messages.map((m) => m.data.last), [9, 8]);
      // r13 item 3: the END that START consumed may have been 0x7E8's answer.
      expect(result.incompleteMessages, 1);
      expect(rig.adapter.counters.framesOutsideExchange, 1);
      expect(rig.adapter.counters.framesOnOtherChannel, 1);
      expect(rig.adapter.counters.chunksWithoutAnnouncement, 1);
    },
  );

  test(
    'a START coalesced with a filter ACK survives until the first read',
    () async {
      final rig = OpenPortRig();
      await rig.adapter.open();
      rig.cable.overrides['f'] = (_, seq) =>
          cat([ascii('arf6 0 $seq\r\n'), canFrame(6, 0x80, 0, canId(0x7E8))]);
      await rig.adapter.openIso15765Channel(
        pairs: [OpenPortRig.defaultPairs().first],
      );
      rig.cable.onTransmit = (_) => cat([
        singleFrame(0x7E8, didAnswer([1])),
        singleFrame(0x7E8, didAnswer([2])),
      ]);
      expect((await _run(rig)).messages.single.data, didAnswer([2]));
      expect(rig.adapter.counters.chunksWithoutAnnouncement, 1);
    },
  );

  test(
    'a START already in the pipe before the boundary consumes no later END',
    () async {
      // r11 row 5 reverses what this test used to pin. The numbered atz and
      // ata close every channel (PROTOCOL.md section 4), so an END after
      // them cannot belong to a START before them: the first END here is
      // the answer. An old END arriving there anyway would break the
      // opening-boundary assumption (B-137-2, B-137-3).
      final rig = OpenPortRig();
      rig.pipe.inject(canFrame(6, 0x80, 0, canId(0x7E8)));
      await rig.bringUp();
      rig.cable.onTransmit = (_) => cat([
        singleFrame(0x7E8, didAnswer([1])),
        singleFrame(0x7E8, didAnswer([2])),
      ]);
      expect((await _run(rig)).messages.single.data, didAnswer([1]));
    },
  );

  test('abandoning a refused write preserves an observed START', () async {
    final rig = OpenPortRig();
    await rig.bringUp();
    rig.pipe.onAttempt = (_) => rig.pipe.inject(
      cat([ascii('aro 267\r\n'), canFrame(6, 0x80, 0, canId(0x7E8))]),
    );
    rig.pipe.dispositionFor = (_, _) => PipeWriteDisposition.provenNotWritten;
    final refused = await _run(rig);
    expect(refused.transmit, OpenPortTransmitOutcome.refusedNotWritten);
    rig.pipe.onAttempt = null;
    rig.pipe.dispositionFor = null;
    rig.cable.onTransmit = (_) => cat([
      singleFrame(0x7E8, didAnswer([1])),
      singleFrame(0x7E8, didAnswer([2])),
    ]);
    expect((await _run(rig)).messages.single.data, didAnswer([2]));
  });

  test(
    'an END on another live pipe cannot discharge a stale assembly',
    () async {
      final first = OpenPortRig();
      await first.bringUp();
      first.cable.onTransmit = (_) => canFrame(6, 0x80, 0, canId(0x7E8));
      expect((await _run(first)).incompleteMessages, 1);
      final other = OpenPortRig(sequencer: first.sequencer);
      await other.bringUp();
      other.pipe.inject(singleFrame(0x7E8, didAnswer([9])));
      // 0x7E8's begun message was not credited, so it is held for a reply
      // lifetime (r13 item 1).
      first.clock.elapse(OpenPortAdapter.replyLifetime);
      first.cable.onTransmit = (_) => cat([
        singleFrame(0x7E8, didAnswer([1])),
        singleFrame(0x7E8, didAnswer([2])),
      ]);
      expect((await _run(first)).messages.single.data, didAnswer([2]));
    },
  );

  test(
    'an unanswered long window still starts a full guard at its end',
    () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      await _run(rig);
      expect(
        rig.adapter.quarantineRemaining(0x7E8),
        const Duration(milliseconds: 250),
      );
    },
  );

  test(
    'a new opening inherits what the ECUs owe, on the clock that set it',
    () async {
      // The bus may be the same, so a silent responder's guard and held
      // reply forms carry over. The old cable's unfinished tail does not
      // (see "a new opening keeps nothing of the last one's unfinished
      // message").
      final first = OpenPortRig();
      await first.bringUp();
      expect((await _run(first)).messages, isEmpty);
      await first.adapter.close();

      final next = OpenPortRig(sequencer: first.sequencer);
      await next.bringUp();
      final blocked = await _run(next);
      expect(blocked.reason, 'responder_quarantined');
      expect(next.cable.transmits, isEmpty);
      first.clock.elapse(const Duration(milliseconds: 250));
      final held = await _run(next);
      expect(held.reason, 'reply_reserved');
      first.clock.elapse(const Duration(milliseconds: 4750));
      next.cable.onTransmit = (_) =>
          cat(segmentedFrames(0x7E8, [0x62, 0xF1, 0x90, 0x22]));
      expect((await _run(next)).messages.single.data, [0x62, 0xF1, 0x90, 0x22]);
    },
  );

  test('a stale END drained before filter setup leaves the next bare reply eligible', () async {
    final first = OpenPortRig();
    await first.bringUp();
    first.cable.onTransmit = (_) => canFrame(6, 0x80, 0, canId(0x7E8));
    expect((await _run(first)).incompleteMessages, 1);
    await first.adapter.close();
    final next = OpenPortRig(sequencer: first.sequencer);
    next.pipe.inject(singleFrame(0x7E8, didAnswer([1])));
    await next.bringUp();
    // 0x7E8's answer had begun and was not credited, so it is held for a
    // reply lifetime (r13 item 1). The stale END ahead of the new opening's
    // `aro` belongs to nobody.
    expect(
      next.adapter.quarantineRemaining(0x7E8),
      const Duration(milliseconds: 250),
    );
    first.clock.elapse(OpenPortAdapter.replyLifetime);
    next.cable.onTransmit = (_) => singleFrame(0x7E8, didAnswer([2]));
    expect((await _run(next)).messages.single.data, didAnswer([2]));
  });

  test('functional evidence distinguishes silent and pending ECUs', () async {
    final rig = OpenPortRig();
    await rig.bringUp();
    rig.cable.onTransmit = (_) => cat([
      ...segmentedFrames(0x7E8, [0x49, 2, 1, ...'TELLTALE0TEST0001'.codeUnits]),
      ...segmentedFrames(0x7EA, [0x7F, 9, 0x78]),
    ]);
    final read = OpenPortRequestPolicy.admitFunctional([9, 2])!;
    final reply = await _start(rig, request: read);
    rig.clock.elapse(const Duration(seconds: 5));
    final evidence = await reply;
    expect(evidence.pendingResponderIds, {0x7EA});
    expect(evidence.unresolvedResponderIds, {
      0x7E9,
      0x7EA,
      0x7EB,
      0x7EC,
      0x7ED,
      0x7EE,
      0x7EF,
    });
    expect(evidence.unresolvedResponderIds.clear, throwsUnsupportedError);
    expect(evidence.wasSilent, isFalse);
  });

  test('another live pipe cannot discharge an unresolved number', () async {
    final first = OpenPortRig();
    await first.bringUp();
    first.cable.silent.add('r');
    final timedOut = expectLater(
      first.adapter.readBatteryMillivolts(),
      _fails(OpenPortFailureKind.noReply),
    );
    await settle();
    first.clock.elapse(const Duration(seconds: 1));
    await timedOut;
    final second = OpenPortRig(sequencer: first.sequencer);
    await second.bringUp();
    second.cable.silent.add('r');
    final read = second.adapter.readBatteryMillivolts();
    await settle();
    second.pipe.inject(ascii('arr 16 10000 267\r\n'));
    expect(first.sequencer.isUnresolved(267), isTrue);
    first.pipe.inject(ascii('arr 16 12000 267\r\n'));
    expect(first.sequencer.isUnresolved(267), isFalse);
    second.pipe.inject(ascii('arr 16 12345 279\r\n'));
    expect(await read, 12345);
  });

  test('the number pool never evicts an unanswered command', () {
    final numbers = OpenPortSequencer();
    for (var n = 256; n <= 65535; n++) {
      numbers.markUnresolved(n);
    }
    expect(numbers.unresolvedCount, 65280);
    expect(numbers.next, throwsStateError);
    numbers.resolve(4096);
    expect(numbers.next(), 4096);
  });

  test(
    'large USB chunks yield before the end and preserve stream ordering',
    () async {
      final rig = OpenPortRig();
      await rig.adapter.open();
      final bytes = cat([for (var i = 0; i < 4000; i++) ascii('aro 300\r\n')]);
      rig.pipe.inject(bytes);
      expect(rig.adapter.counters.repliesWithoutWaiter, lessThan(4000));
      rig.pipe.inject(ascii('aro 301\r\n'));
      for (
        var i = 0;
        i < 20 && rig.adapter.counters.repliesWithoutWaiter < 4001;
        i++
      ) {
        await settle();
      }
      expect(rig.adapter.counters.repliesWithoutWaiter, 4001);
    },
  );

  group('an exchange behind a large inbound chunk', () {
    // N6. A chunk over 4,096 bytes is dispatched in slices that yield to the
    // event loop; the native side merges reads of up to 64 KiB.
    Uint8List largeChunk() =>
        cat([for (var i = 0; i < 1000; i++) ascii('aro 300\r\n')]);

    test('waits for the slicing to end, then transmits', () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.cable.onTransmit = (_) => _announced(0x7E8, didAnswer([0x01]));
      rig.pipe.inject(largeChunk());
      expect(rig.adapter.counters.repliesWithoutWaiter, lessThan(1000));
      final result = await rig.exchange(
        physicalRequest(),
        responseWindow: _window,
      );
      expect(rig.adapter.counters.repliesWithoutWaiter, 1000);
      expect(result.transmit, OpenPortTransmitOutcome.acceptedWithIndication);
      expect(result.messages.single.data, didAnswer([0x01]));
      expect(rig.cable.transmits, hasLength(1));
    });

    test('past its own bound the wait is a response timeout', () async {
      // P1: an elapsed internal bound is reported as a response timeout,
      // never as a busy adapter or a transport failure. Nothing is sent.
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.pipe.inject(largeChunk());
      final future = rig.exchange(
        physicalRequest(),
        responseWindow: _window,
        maxDuration: const Duration(milliseconds: 5),
      );
      final expectation = expectLater(
        future,
        throwsA(
          isA<DiagnosticLinkException>()
              .having(
                (e) => e.kind,
                'kind',
                DiagnosticFailureKind.responseTimeout,
              )
              .having(
                (e) => e.message,
                'message',
                'openport_time_limit_before_transmission',
              ),
        ),
      );
      rig.clock.elapse(const Duration(milliseconds: 5));
      await expectation;
      await settle();
      expect(rig.cable.transmits, isEmpty);
      expect(rig.adapter.fault, isNull);
    });

    test('a window that closes while its input is still being sliced is incomplete', () async {
      // r13 item 4. Two answers arrive in one large chunk inside the window,
      // and the window closes between its slices. The second answer came in
      // time and can no longer be placed, so the exchange is incomplete.
      final rig = OpenPortRig();
      await rig.bringUp();
      final reply = await _start(
        rig,
        request: functionalRequest(const [0x01, 0x00]),
      );
      rig.pipe.inject(
        cat([
          singleFrame(0x7E8, const [0x41, 0x00, 0xBE, 0x1F, 0xA8, 0x13]),
          for (var i = 0; i < 600; i++) ascii('aro 300\r\n'),
          singleFrame(0x7E9, const [0x41, 0x00, 0x80, 0x00, 0x00, 0x01]),
        ]),
      );
      rig.clock.elapse(_window);
      final result = await reply;
      expect(result.messages.map((m) => m.sourceId), [0x7E8]);
      expect(result.incompleteMessages, 1);
    });

    test('a write that reports success after its cutoff is an unknown outcome', () async {
      // r13 item 6. The pipe answers "written" only once the exchange's
      // cutoff has passed, before the cutoff's own timer has run. A success
      // read after the cutoff is not taken as one.
      final rig = OpenPortRig();
      await rig.bringUp();
      final release = Completer<void>();
      rig.pipe.holdWrite = release.future;
      final reply = await _start(
        rig,
        maxDuration: const Duration(milliseconds: 50),
      );
      rig.clock.jump(const Duration(milliseconds: 60));
      release.complete();
      await settle();
      rig.clock.elapse(Duration.zero);
      await expectLater(
        reply,
        _fails(
          OpenPortFailureKind.writeOutcomeUnknown,
          'write_partial_or_unknown',
        ),
      );
    });

    test('a write the pipe let expire before its transfer is a no-write timeout', () async {
      // r11 row 7. The native writer's own cutoff passed before the first
      // transfer: nothing left. That keeps its typed reason; it is not a
      // refused write, which would end the session.
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.pipe.refusalReason = 'deadline_before_first_transfer';
      rig.pipe.dispositionFor = (bytes, _) =>
          String.fromCharCodes(bytes).startsWith('att')
          ? PipeWriteDisposition.provenNotWritten
          : null;
      await expectLater(
        rig.exchange(physicalRequest(), responseWindow: _window),
        throwsA(
          isA<DiagnosticLinkException>()
              .having(
                (e) => e.kind,
                'kind',
                DiagnosticFailureKind.responseTimeout,
              )
              .having(
                (e) => e.message,
                'message',
                'openport_time_limit_before_transmission',
              ),
        ),
      );
      expect(rig.adapter.fault, isNull);
      expect(rig.cable.transmits, isEmpty);
    });

    test('less than a millisecond left at the write means no write', () async {
      // Q5. Every reading of this clock takes 600 microseconds, as
      // preparing a command on a loaded phone can. The link admits the read
      // with 1.5 ms left; by the write less than 1 ms is left.
      final clock = _SlowReadingClock(ManualScheduler());
      final pipe = FakeAdapterBytePipe();
      final cable = ScriptedCable(pipe);
      final adapter = OpenPortAdapter.forTesting(
        pipe: pipe,
        scheduler: clock,
        sequencer: OpenPortSequencer(first: 256),
      );
      final link = OpenPortDiagnosticLink(
        adapter: adapter,
        mayTransmit: (claim) => identical(claim.token, OpenPortRig.owner.token),
      );
      await adapter.open();
      await adapter.openIso15765Channel(pairs: OpenPortRig.defaultPairs());
      cable.onTransmit = (_) => singleFrame(0x7E8, didAnswer([0x42]));
      clock.step = const Duration(microseconds: 600);
      await expectLater(
        link.exchangeRead(
          physicalRequest(),
          ownership: OpenPortRig.owner,
          generation: pipe.generation,
          responseWindow: _window,
          maxDuration: const Duration(microseconds: 1500),
        ),
        throwsA(
          isA<DiagnosticLinkException>()
              .having(
                (e) => e.kind,
                'kind',
                DiagnosticFailureKind.responseTimeout,
              )
              .having(
                (e) => e.message,
                'message',
                'openport_time_limit_before_transmission',
              ),
        ),
      );
      expect(cable.transmits, isEmpty);
      expect(adapter.fault, isNull);
    });

    test('a session that failed meanwhile is not waited on', () async {
      // close() fails the session at once, while the slicer clears its flag
      // only on its next event-loop turn. A link waiting for the slicing
      // would then spin on microtasks; it gets the session's failure instead.
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.pipe.inject(largeChunk());
      expect(rig.adapter.inputPending, isTrue);
      final closing = rig.adapter.close();
      expect(rig.adapter.inputPending, isFalse);
      await expectLater(
        rig.exchange(physicalRequest(), responseWindow: _window),
        throwsA(
          isA<OpenPortException>().having(
            (e) => e.reason,
            'reason',
            'closed_by_owner',
          ),
        ),
      );
      expect(await closing, OpenPortCloseOutcome.commandsSkipped);
      expect(rig.cable.transmits, isEmpty);
    });

    test('a write is never granted less than a millisecond', () async {
      // P1: both pipes refuse a write timeout below one millisecond
      // (openport_usb_platform.dart, network_openport.dart).
      for (final drain in [false, true]) {
        final rig = OpenPortRig();
        await rig.bringUp();
        final timeouts = <Duration>[];
        rig.pipe.onWriteTimeout = timeouts.add;
        rig.cable.onTransmit = (_) => _announced(0x7E8, didAnswer([0x01]));
        if (drain) rig.pipe.inject(largeChunk());
        final expectation = expectLater(
          rig.exchange(
            physicalRequest(),
            responseWindow: _window,
            maxDuration: drain
                ? const Duration(milliseconds: 5)
                : const Duration(microseconds: 999),
          ),
          throwsA(
            isA<DiagnosticLinkException>().having(
              (e) => e.kind,
              'kind',
              DiagnosticFailureKind.responseTimeout,
            ),
          ),
        );
        // The slicing ends with 999 microseconds of the bound left.
        if (drain) rig.clock.jump(const Duration(microseconds: 4001));
        await expectation;
        expect(rig.cable.transmits, isEmpty, reason: 'drain: $drain');
        expect(timeouts, isEmpty, reason: 'drain: $drain');
      }
    });

    test('a read whose address grant is withdrawn meanwhile is not sent', () async {
      // P1: a logger stop withdraws the grant while the slicer yields. The
      // admitted A8 must not reach the ECU afterwards.
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.authorizeEngine({8});
      rig.cable.onTransmit = (_) => singleFrame(0x7E8, [0xE8, 0x5A]);
      final read = OpenPortRequestPolicy.admitPhysical(
        const [0xA8, 0x00, 0x00, 0x00, 0x08],
        requestId: 0x7E0,
        responderId: 0x7E8,
        authorizedSsmAddresses: {8},
      )!;
      rig.pipe.inject(largeChunk());
      final future = rig.exchange(read, responseWindow: _window);
      unawaited(rig.gate.revokeSsmAddresses());
      await expectLater(
        future,
        throwsA(
          isA<DiagnosticLinkException>()
              .having(
                (e) => e.kind,
                'kind',
                DiagnosticFailureKind.retiredOperation,
              )
              .having(
                (e) => e.message,
                'message',
                'openport_ssm_authority_retired',
              ),
        ),
      );
      expect(rig.cable.transmits, isEmpty);
    });
  });

  group('response window and deadline', () {
    test('the window opens at the aro and closes on time', () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      final future = await _start(
        rig,
        request: functionalRequest(),
        window: const Duration(milliseconds: 50),
      );
      rig.clock.elapse(const Duration(milliseconds: 49));
      rig.pipe.inject(_announced(0x7E8, infoAnswer([0x01, 0x01])));
      rig.clock.elapse(const Duration(milliseconds: 1));
      // One microsecond too late.
      rig.pipe.inject(_announced(0x7E9, infoAnswer([0x01, 0x02])));
      final result = await future;
      expect(result.messages.map((m) => m.sourceId), [0x7E8]);
      expect(result.end, OpenPortExchangeEnd.windowClosed);
      expect(rig.adapter.counters.framesOutsideExchange, 2);
    });

    test('a request to one ECU ends when that ECU answers', () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.cable.onTransmit = (_) => cat([
        _announced(0x7E8, didAnswer([0x01])),
        _announced(0x7E8, didAnswer([0x02])),
      ]);
      final result = await rig.exchange(
        physicalRequest(),
        responseWindow: const Duration(seconds: 5),
      );
      // No clock movement was needed, and the second message was outside.
      expect(result.messages.map((m) => m.data[3]), [1]);
      expect(result.end, OpenPortExchangeEnd.answered);
      expect(rig.adapter.counters.framesOutsideExchange, 1);
      expect(rig.clock.activeTimers, 0);
    });

    test(
      'response pending restarts the window, a bounded number of times',
      () async {
        final rig = OpenPortRig(
          limits: const OpenPortLimits(
            pendingResponseWindow: Duration(seconds: 5),
            maxWindowExtensions: 2,
          ),
        );
        await rig.bringUp();
        final future = await _start(
          rig,
          window: const Duration(milliseconds: 100),
        );
        rig.clock.elapse(const Duration(milliseconds: 90));
        rig.pipe.inject(_announced(0x7E8, [0x7F, 0x22, 0x78]));
        // Past the original window, inside the extension.
        rig.clock.elapse(const Duration(seconds: 4));
        rig.pipe.inject(_announced(0x7E8, [0x7F, 0x22, 0x78]));
        rig.clock.elapse(const Duration(seconds: 4));
        // The third pending is not allowed to extend again.
        rig.pipe.inject(_announced(0x7E8, [0x7F, 0x22, 0x78]));
        rig.clock.elapse(const Duration(milliseconds: 999));
        await settle();
        expect(rig.clock.activeTimers, 1);
        rig.clock.elapse(const Duration(milliseconds: 1));
        final result = await future;
        expect(result.pendingMessages, hasLength(3));
        expect(result.messages, isEmpty);
        expect(result.end, OpenPortExchangeEnd.windowClosed);
      },
    );

    test(
      'the deadline cuts the window and is reported as the deadline',
      () async {
        // Finding 06.
        final rig = OpenPortRig();
        await rig.bringUp();
        final future = await _start(
          rig,
          request: functionalRequest(),
          window: const Duration(seconds: 10),
          maxDuration: const Duration(milliseconds: 300),
        );
        rig.clock.elapse(const Duration(milliseconds: 200));
        rig.pipe.inject(_announced(0x7E8, infoAnswer([0x01, 0x01])));
        rig.clock.elapse(const Duration(milliseconds: 99));
        await settle();
        expect(rig.clock.activeTimers, 1);
        rig.clock.elapse(const Duration(milliseconds: 1));
        final result = await future;
        expect(result.end, OpenPortExchangeEnd.deadlineExpired);
        expect(result.messages, hasLength(1));
        expect(result.wasSilent, isFalse);
        rig.pipe.inject(_announced(0x7E9, infoAnswer([0x01, 0x02])));
        expect(rig.adapter.counters.framesOutsideExchange, 2);
      },
    );

    test(
      'a frame after the deadline does not count even before the timer',
      () async {
        // Finding 06: the clock is past the deadline but the timer callback
        // has not run. The frame that arrives now must not become an answer.
        final rig = OpenPortRig();
        await rig.bringUp();
        final future = await _start(
          rig,
          window: const Duration(seconds: 10),
          maxDuration: const Duration(milliseconds: 300),
        );
        rig.clock.jump(const Duration(milliseconds: 300));
        rig.pipe.inject(_announced(0x7E8, didAnswer([0x01])));
        final result = await future;
        expect(result.end, OpenPortExchangeEnd.deadlineExpired);
        expect(result.messages, isEmpty);
      },
    );

    test('an aro after the deadline does not open a window', () async {
      // Finding 06: the acknowledgement arrives late, with an answer right
      // behind it.
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.cable.silent.add('t');
      final future = await _start(
        rig,
        maxDuration: const Duration(milliseconds: 300),
      );
      rig.clock.jump(const Duration(milliseconds: 300));
      rig.pipe.inject(
        cat([
          ascii('aro 267\r\n'),
          _announced(0x7E8, didAnswer([0x01])),
        ]),
      );
      final result = await future;
      expect(result.end, OpenPortExchangeEnd.deadlineExpired);
      expect(result.messages, isEmpty);
      expect(result.wasSilent, isFalse);
    });

    test('the deadline also bounds the wait for the aro', () async {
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
      expect(result.end, OpenPortExchangeEnd.deadlineExpired);
    });

    test('the deadline bounds the write as well', () async {
      // Finding 06: the pipe is given no more than what is left, and a write
      // that returns after the deadline is not followed by a full wait.
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.cable.silent.add('t');
      Duration? given;
      rig.pipe.onWriteTimeout = (timeout) => given = timeout;
      rig.pipe.onAttempt = (bytes) {
        if (String.fromCharCodes(bytes).startsWith('att')) {
          rig.clock.jump(const Duration(milliseconds: 400));
        }
      };
      final result = await rig.exchange(
        physicalRequest(),
        responseWindow: _window,
        maxDuration: const Duration(milliseconds: 300),
      );
      expect(given, const Duration(milliseconds: 300));
      expect(result.transmit, OpenPortTransmitOutcome.unknownPossiblySent);
      expect(result.end, OpenPortExchangeEnd.deadlineExpired);
      expect(rig.clock.activeTimers, 0);
    });
  });

  test(
    'the measured are <code> <number> rejects the transmit it numbers',
    () async {
      // N2. PROTOCOL.md lines 230-232: "With a number, the same transmit
      // answers are 9 <number> after 1.0 s." A lone tail equal to the waiting
      // command's own number (never below 256) is that number, as in
      // op_device.c stash_reply (lines 313-331).
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.cable.overrides['t'] = (_, seq) => ascii('are 9 $seq\r\n');
      final reply = await _start(rig);
      rig.clock.elapse(const Duration(seconds: 2));
      final result = await reply;
      expect(result.transmit, OpenPortTransmitOutcome.adapterRejected);
      expect(result.reason, 'transmit_rejected');
      expect(result.adapterErrorCode, 9);
      expect(result.adapterError, OpenPortAdapterError.timeout);
      expect(rig.sequencer.isUnresolved(267), isFalse);
      expect(rig.adapter.fault, isNull);
      // Nothing acknowledged the frame, so no answer can be on its way.
      expect(rig.adapter.quarantineRemaining(0x7E8), Duration.zero);
      // The session goes on with the next request.
      rig.cable.overrides.remove('t');
      rig.cable.onTransmit = (_) => _announced(0x7E8, didAnswer([0x01]));
      final next = await rig.exchange(physicalRequest(), responseWindow: _window);
      expect(next.messages.single.data, didAnswer([0x01]));
      expect(rig.pipe.lines.last, 'att6 7 64 1000000 268');
    },
  );

  test(
    'a lone are tail that is not the waiting number stays evidence only',
    () async {
      // Round-1 finding 15: "are 9 <n>" for another n may be a detail or a
      // reply owed to an earlier command. It neither settles the waiting
      // transmit nor frees a number.
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.cable.overrides['t'] = (_, seq) => ascii('are 9 ${seq! + 1}\r\n');
      final reply = await _start(rig);
      rig.clock.elapse(const Duration(seconds: 2));
      final result = await reply;
      expect(result.transmit, OpenPortTransmitOutcome.unknownPossiblySent);
      expect(result.reason, 'transmit_no_reply');
      expect(result.adapterErrorCode, isNull);
      expect(rig.sequencer.isUnresolved(267), isTrue);
      expect(rig.adapter.counters.repliesWrongSequence, 1);
    },
  );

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

    test('a second opening continues the numbers of the first', () async {
      // Finding 02: two adapters, one after the other, on one sequencer, as
      // two openings in one process are. The second must not start at the
      // number the first started at.
      final sequencer = OpenPortSequencer(first: 300);
      final first = OpenPortRig(sequencer: sequencer);
      await first.adapter.open();
      expect(first.pipe.lines, ['', 'atz 300', 'ata 301', 'ati']);
      await first.adapter.close();
      final second = OpenPortRig(sequencer: sequencer);
      await second.adapter.open();
      // 302 was the first adapter's closing atz.
      expect(second.pipe.lines, ['', 'atz 303', 'ata 304', 'ati']);
    });

    test('adapters share the process-wide sequencer by default', () async {
      Future<int> firstNumber() async {
        final pipe = FakeAdapterBytePipe();
        ScriptedCable(pipe);
        final adapter = OpenPortAdapter(
          pipe: pipe,
          scheduler: ManualScheduler(),
        );
        await adapter.open();
        return int.parse(pipe.lines[1].split(' ').last);
      }

      final a = await firstNumber();
      final b = await firstNumber();
      // atz and ata of the first opening lie between them.
      final expected = a + 2 > 65535 ? a + 2 - 65280 : a + 2;
      expect(b, expected);
      expect(a, inInclusiveRange(256, 65535));
    });

    test(
      'a number whose command went unanswered is not handed out again',
      () async {
        // Finding 02: the reset times out at number 65535. After the wrap, the
        // sequencer comes round to it again and must step over it, so the
        // answer still owed for it cannot complete a later command.
        final sequencer = OpenPortSequencer(first: 65535);
        final rig = OpenPortRig(sequencer: sequencer);
        rig.cable.silent.add('z');
        final first = rig.adapter.open();
        final expectation = expectLater(
          first,
          _fails(OpenPortFailureKind.adapterDidNotIdentify),
        );
        await settle();
        rig.clock.elapse(const Duration(seconds: 1));
        await expectation;
        expect(sequencer.isUnresolved(65535), isTrue);

        // Bring the sequencer round to just before the withheld number.
        for (var n = sequencer.next(); n != 65534; n = sequencer.next()) {}
        rig.cable.silent.clear();
        final second = rig.adapter.open();
        await settle();
        // 65535 was skipped: the reset carries 256.
        expect(rig.pipe.lines.sublist(2), ['', 'atz 256', 'ata 257', 'ati']);
        await second;

        // The stale answer for 65535 arrives now. Nobody takes it, and its
        // number becomes free again.
        rig.pipe.inject(ascii('aro 65535\r\n'));
        expect(rig.adapter.counters.repliesWithoutWaiter, 1);
        expect(sequencer.isUnresolved(65535), isFalse);
      },
    );

    test('the sequencer itself: skip, release, bound', () {
      final s = OpenPortSequencer(first: 256);
      s.markUnresolved(257);
      s.markUnresolved(258);
      expect([s.next(), s.next(), s.next()], [256, 259, 260]);
      expect(s.unresolvedCount, 2);
      s.resolve(257);
      expect(s.isUnresolved(257), isFalse);
      expect(s.isUnresolved(258), isTrue);
      expect(() => s.markUnresolved(255), throwsRangeError);
      final bounded = OpenPortSequencer();
      for (var n = 1000; n < 3000; n++) {
        bounded.markUnresolved(n);
      }
      expect(bounded.unresolvedCount, 2000);
      expect(bounded.isUnresolved(1000), isTrue);
      expect(bounded.isUnresolved(2999), isTrue);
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

    test(
      'an are detail equal to nothing of ours is not a number match',
      () async {
        // "are 10 6": 6 is a detail. With numbers starting at 256 it can
        // never be mistaken for the command's number.
        final rig = OpenPortRig();
        await rig.adapter.open();
        rig.cable.overrides['r'] = (line, seq) => ascii('are 10 6\r\n');
        final future = rig.adapter.readBatteryMillivolts();
        final expectation = expectLater(
          future,
          _fails(OpenPortFailureKind.noReply),
        );
        await settle();
        rig.clock.elapse(const Duration(seconds: 1));
        await expectation;
        expect(rig.adapter.counters.repliesWrongSequence, 1);
      },
    );

    test(
      'an arw or arm line never completes a command, numbered or not',
      () async {
        // Finding 15: replies to verbs this driver cannot send. Even carrying
        // the waiting command's number they are nobody's answer here.
        final rig = OpenPortRig();
        await rig.adapter.open();
        rig.cable.overrides['r'] = (line, seq) => cat([
          ascii('arw3 85 8 $seq\r\n'),
          ascii('arm6 1 $seq\r\n'),
          ascii('arr 16 12480 $seq\r\n'),
        ]);
        expect(await rig.adapter.readBatteryMillivolts(), 12480);
        expect(rig.adapter.counters.repliesWrongSequence, 2);
      },
    );

    test(
      'a late reply of a timed-out command is not given to the next',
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
        expect(rig.sequencer.isUnresolved(258), isTrue);

        // The next command is waiting when the stale answer shows up.
        final second = rig.adapter.readBatteryMillivolts();
        await settle();
        expect(rig.pipe.lines.last, 'atr 16 259');
        rig.pipe.inject(ascii('arr 16 9999 258\r\n'));
        await settle();
        expect(rig.adapter.counters.repliesWrongSequence, 1);
        expect(rig.sequencer.isUnresolved(258), isFalse);
        rig.pipe.inject(ascii('arr 16 12480 259\r\n'));
        expect(await second, 12480);
      },
    );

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
      rig.cable.overrides['z'] = (line, seq) =>
          ascii('ari main code version : 0.0.1\r\n');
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

    test(
      'a frame between the command and its reply does not disturb it',
      () async {
        final rig = OpenPortRig();
        await rig.bringUp();
        rig.cable.overrides['r'] = (line, seq) => cat([
          hex('61 72 36 09 40 19 50 b8 0c 00 00 07 e8'),
          ascii('arr 16 12480 $seq\r\n'),
        ]);
        expect(await rig.adapter.readBatteryMillivolts(), 12480);
        expect(rig.adapter.counters.framesOutsideExchange, 1);
      },
    );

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
              .having(
                (e) => e.kind,
                'kind',
                OpenPortFailureKind.adapterRejected,
              )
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
        _fails(
          OpenPortFailureKind.unexpectedReply,
          'read_battery_unexpected_ok',
        ),
      );
    });

    test('an unknown are code keeps its raw value', () {
      expect(OpenPortAdapterError.fromCode(9), OpenPortAdapterError.timeout);
      expect(
        OpenPortAdapterError.fromCode(120),
        OpenPortAdapterError.oemVoltageTooLow,
      );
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
    /// Fails the first write whose line starts with [prefix].
    PipeWriteDisposition? Function(Uint8List, int) failing(
      String prefix,
      PipeWriteDisposition disposition,
    ) => (bytes, index) {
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
      rig.pipe.dispositionFor = failing(
        '\r\n',
        PipeWriteDisposition.provenNotWritten,
      );
      await expectLater(
        rig.adapter.open(),
        _fails(OpenPortFailureKind.writeRefused, 'line_flush_not_written'),
      );
      expect(rig.adapter.fault, isNull);
      await expectNoMoreWrites(rig, 1);
    });

    test('handshake: flush outcome unknown ends the session', () async {
      final rig = OpenPortRig();
      rig.pipe.dispositionFor = failing(
        '\r\n',
        PipeWriteDisposition.partialOrUnknown,
      );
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
      rig.pipe.dispositionFor = failing(
        'atz',
        PipeWriteDisposition.provenNotWritten,
      );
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
      rig.pipe.dispositionFor = failing(
        'atz',
        PipeWriteDisposition.partialOrUnknown,
      );
      await expectLater(
        rig.adapter.open(),
        _fails(OpenPortFailureKind.writeOutcomeUnknown),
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
      rig.pipe.dispositionFor = failing(
        'atf',
        PipeWriteDisposition.provenNotWritten,
      );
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
      rig.pipe.dispositionFor = failing(
        'atf',
        PipeWriteDisposition.partialOrUnknown,
      );
      await expectLater(
        rig.adapter.openIso15765Channel(pairs: OpenPortRig.defaultPairs()),
        _fails(OpenPortFailureKind.writeOutcomeUnknown),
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
      rig.pipe.dispositionFor = failing(
        'ato',
        PipeWriteDisposition.provenNotWritten,
      );
      await expectLater(
        rig.adapter.openIso15765Channel(pairs: OpenPortRig.defaultPairs()),
        _fails(OpenPortFailureKind.writeRefused, 'open_channel_not_written'),
      );
      // The owner may try again: nothing reached the cable.
      rig.pipe.dispositionFor = null;
      await rig.adapter.openIso15765Channel(pairs: OpenPortRig.defaultPairs());
      expect(rig.adapter.stage, OpenPortStage.channelOpen);
    });

    test(
      'transmit: refused before any byte left is reported, not retried',
      () async {
        final rig = OpenPortRig();
        await rig.bringUp();
        final before = rig.pipe.writes.length;
        rig.pipe.dispositionFor = failing(
          'att',
          PipeWriteDisposition.provenNotWritten,
        );
        final result = await rig.exchange(
          physicalRequest(),
          responseWindow: _window,
        );
        expect(result.transmit, OpenPortTransmitOutcome.refusedNotWritten);
        expect(result.reason, 'transmit_not_written');
        expect(result.messages, isEmpty);
        await expectNoMoreWrites(rig, before + 1);
        // Proven not written: the session is intact and nobody is barred.
        expect(rig.adapter.fault, isNull);
        expect(rig.adapter.quarantineRemaining(0x7E8), Duration.zero);
        rig.pipe.dispositionFor = null;
        final next = await _run(rig);
        expect(next.transmit, OpenPortTransmitOutcome.acceptedWithIndication);
      },
    );

    test(
      'transmit: partial or unknown is possibly sent and ends the session',
      () async {
        final rig = OpenPortRig();
        await rig.bringUp();
        final before = rig.pipe.writes.length;
        rig.pipe.dispositionFor = failing(
          'att',
          PipeWriteDisposition.partialOrUnknown,
        );
        final result = await rig.exchange(
          physicalRequest(),
          responseWindow: _window,
        );
        expect(result.transmit, OpenPortTransmitOutcome.unknownPossiblySent);
        expect(result.reason, 'transmit_write_unknown');
        // An answer that does arrive is not picked up by anyone.
        rig.pipe.inject(_announced(0x7E8, didAnswer([0x01])));
        rig.pipe.dispositionFor = null;
        await expectLater(
          rig.exchange(physicalRequest(), responseWindow: _window),
          _fails(OpenPortFailureKind.writeOutcomeUnknown),
        );
        await expectNoMoreWrites(rig, before + 1);
      },
    );

    test('transmit: a write that throws is possibly sent', () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      final before = rig.pipe.writes.length;
      rig.pipe.throwOnNextWrite = StateError('usb');
      final result = await rig.exchange(
        physicalRequest(),
        responseWindow: _window,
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
        final future = rig.adapter.openIso15765Channel(
          pairs: OpenPortRig.defaultPairs(),
        );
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
        final future = rig.exchange(physicalRequest(), responseWindow: _window);
        final expectation = expectLater(
          future,
          closedBy(cause, possiblySent: true),
        );
        await settle();
        rig.pipe.closeWith(cause);
        await expectation;
        expect(rig.pipe.writesAfterClose, 0);
        expect(rig.clock.activeTimers, 0);
      });

      test('$cause while collecting answers', () async {
        final rig = OpenPortRig();
        await rig.bringUp();
        final frames = segmentedFrames(0x7E8, didAnswer(pattern(126)));
        rig.cable.onTransmit = (_) => cat([frames[0], frames[1]]);
        final future = rig.exchange(physicalRequest(), responseWindow: _window);
        final expectation = expectLater(
          future,
          closedBy(cause, possiblySent: true),
        );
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
          rig.exchange(physicalRequest(), responseWindow: _window),
          closedBy(cause, possiblySent: false),
        );
        await expectLater(rig.adapter.readBatteryMillivolts(), closedBy(cause));
        expect(await rig.adapter.close(), OpenPortCloseOutcome.commandsSkipped);
        expect(rig.pipe.writesAfterClose, 0);
      });
    }

    test('a stream error ends the session without naming a cause', () async {
      final pipe = _ErroringPipe();
      final adapter = OpenPortAdapter.forTesting(
        pipe: pipe,
        scheduler: ManualScheduler(),
        sequencer: OpenPortSequencer(),
      );
      pipe.controller.addError(StateError('read failed'));
      await expectLater(
        adapter.open(),
        throwsA(
          isA<OpenPortException>()
              .having((e) => e.kind, 'kind', OpenPortFailureKind.pipeClosed)
              .having((e) => e.reason, 'reason', 'incoming_stream_error')
              .having((e) => e.closureCause, 'cause', isNull),
        ),
      );
      expect(pipe.writes, 0);
    });

    test('the cause the pipe reports replaces a stream error', () async {
      // Finding 17: the stream fails first, then the pipe says why it
      // closed. The pipe's word is the one later calls report.
      for (final cause in [
        PipeClosureCause.detached,
        PipeClosureCause.permissionRevoked,
      ]) {
        final pipe = _ErroringPipe();
        final adapter = OpenPortAdapter.forTesting(
          pipe: pipe,
          scheduler: ManualScheduler(),
          sequencer: OpenPortSequencer(),
        );
        pipe.controller.addError(StateError('read failed'));
        await settle();
        expect(adapter.fault?.closureCause, isNull);
        pipe.closeWith(cause);
        await settle();
        expect(adapter.fault?.closureCause, cause);
        expect(adapter.stage, OpenPortStage.closed);
        await expectLater(adapter.open(), closedBy(cause));
      }
    });
  });

  group('loss of sync', () {
    test(
      'an ary line ends the session instead of guessing its length',
      () async {
        final rig = OpenPortRig();
        await rig.bringUp();
        final future = await _start(rig);
        rig.pipe.inject(
          cat([
            ascii('ary3 2\r\n'),
            [0x55, 0x08],
            _announced(0x7E8, didAnswer([0x01])),
          ]),
        );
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
      },
    );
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
      // Idempotent: the same outcome, nothing more written or released.
      expect(await rig.adapter.close(), OpenPortCloseOutcome.clean);
      expect(rig.pipe.writes.length, before + 2);
      expect(rig.pipe.closeCalls, 1);
    });

    test(
      'a synchronous close during the cleanup write shares the first future',
      () async {
        final rig = OpenPortRig();
        await rig.bringUp();
        Future<OpenPortCloseOutcome>? nested;
        rig.pipe.onAttempt = (_) {
          rig.pipe.onAttempt = null;
          nested = rig.adapter.close();
        };
        final close = rig.adapter.close();
        expect(identical(close, nested), isTrue);
        expect(await close, OpenPortCloseOutcome.clean);
        expect(rig.pipe.closeCalls, 1);
      },
    );

    test('a second close during the first shares it', () async {
      // Finding 16: the second call must not release the pipe under the
      // first one's commands.
      final rig = OpenPortRig();
      await rig.bringUp();
      rig.cable.silent.add('c');
      final first = rig.adapter.close();
      await settle();
      final second = rig.adapter.close();
      expect(identical(first, second), isTrue);
      await settle();
      expect(rig.pipe.closeCalls, 0);
      expect(rig.pipe.isOpen, isTrue);
      rig.clock.elapse(const Duration(seconds: 1));
      expect(await first, OpenPortCloseOutcome.commandFailed);
      expect(await second, OpenPortCloseOutcome.commandFailed);
      expect(rig.pipe.closeCalls, 1);
      expect(rig.clock.activeTimers, 0);
    });

    test('closing from a stage listener is safe', () async {
      // Finding 16: stage changes are delivered asynchronously, so a
      // listener that closes does not re-enter the transition.
      final rig = OpenPortRig();
      Future<OpenPortCloseOutcome>? closing;
      rig.adapter.stageChanges.listen((stage) {
        if (stage == OpenPortStage.channelOpen) closing = rig.adapter.close();
      });
      await rig.bringUp();
      expect(rig.adapter.stage, OpenPortStage.channelOpen);
      await settle();
      expect(closing, isNotNull);
      expect(await closing, OpenPortCloseOutcome.clean);
      expect(rig.pipe.closeCalls, 1);
      expect(rig.adapter.stage, OpenPortStage.closed);
    });

    test('the pipe is released even when releasing it throws', () async {
      final rig = OpenPortRig();
      await rig.adapter.open();
      rig.pipe.throwOnClose = StateError('close failed');
      await expectLater(rig.adapter.close(), throwsStateError);
      expect(rig.pipe.closeCalls, 1);
      expect(rig.adapter.stage, OpenPortStage.closed);
      expect(rig.clock.activeTimers, 0);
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
      expect(rig.pipe.lines.sublist(before), ['atc6 267']);
      expect(rig.pipe.closeCalls, 1);
    });

    test(
      'closing during a call fails that call and skips the commands',
      () async {
        final rig = OpenPortRig();
        await rig.bringUp();
        rig.cable.silent.add('t');
        final exchange = rig.exchange(
          physicalRequest(),
          responseWindow: _window,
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
        expect(rig.clock.activeTimers, 0);
      },
    );
  });
}

/// A pipe whose incoming stream can be made to fail.
final class _ErroringPipe implements AdapterBytePipe {
  final StreamController<Uint8List> controller = StreamController<Uint8List>(
    sync: true,
  );
  final Completer<PipeClosure> _closed = Completer<PipeClosure>();
  int writes = 0;

  void closeWith(PipeClosureCause cause) =>
      _closed.complete(PipeClosure(cause));

  @override
  int get generation => 1;

  @override
  bool get isOpen => !_closed.isCompleted;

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
