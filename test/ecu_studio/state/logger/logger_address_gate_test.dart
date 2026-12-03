import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/diagnostics/diagnostic_link.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_active_link.dart';
import 'package:torque_obd/state/ecu_studio/logger_profile.dart';
import 'package:torque_obd/state/ecu_studio/logger_run_controller.dart';

import 'support/logger_harness.dart';

void main() {
  late LoggerHarness h;
  late RecordingGate gate;

  setUp(() {
    h = LoggerHarness();
    gate = h.gate;
  });

  tearDown(() {
    expect(h.link.unscripted, 0);
    h.dispose();
  });

  test(
    'the default gate refuses a published link from outside the session',
    () {
      final plain = LoggerHarness(useSessionGate: true);
      addTearDown(plain.dispose);
      plain.publishLink();
      final gate = plain.container.read(ecuStudioLoggerAddressGateProvider);
      final active = plain.container.read(ecuStudioActiveLinkProvider)!;
      expect(
        () => gate.authorize(active, testProfile().targets.first.target, {7}),
        throwsStateError,
      );
      gate.revoke(active);
      expect(plain.link.requests, isEmpty);
    },
  );

  test('the probe opens nothing', () async {
    await h.ready();
    expect(gate.calls.where((call) => call.kind == 'authorize'), isEmpty);
  });

  test('a cancelled init cannot clear the next run’s gate callbacks', () async {
    await h.ready();
    h.select(['P1']);
    final held = HeldRequest();
    h.link.script.add(LinkStep.hold(held));
    final oldStart = h.runController.start();
    await h.time.flush();
    h.runController.stop();
    h.select(['P1', 'P2']); // Replace P1 with P2.
    h.link.script.add(LinkStep.reply(romRaiderInitVector));
    final newStart = h.runController.start();
    held.answer(romRaiderInitVector);
    await Future.wait([oldStart, newStart]);
    expect(h.run.phase, LoggerRunPhase.running);
    expect(
      gate.calls.where((c) => c.kind == 'authorize').map((c) => c.addresses),
      [
        {8},
      ],
    );
    h.runController.stop();
    expect(gate.calls.last.kind, 'revoke');
  });

  test('a run opens exactly its addresses before the first read', () async {
    await h.ready();
    h.select(['P1', 'P2']);
    await h.start();
    final opened = gate.calls.where((c) => c.kind == 'authorize').single;
    // P1 reads 0x000007 and P2 reads 0x000008 (synthetic definition).
    expect(opened.addresses, {0x000007, 0x000008});
    expect(opened.requestId, 0x7E0);
    expect(
      identical(opened.active, h.container.read(ecuStudioActiveLinkProvider)),
      isTrue,
    );
    // Probe init and start init only: no read had been sent yet.
    expect(opened.requestsSentBefore, 2);
    h.link.script.add(LinkStep.reply([0xE8, 0x80, 0x3C]));
    await h.time.advance(Duration.zero);
    expect(h.link.sentBytes.last.first, 0xA8);
    h.runController.stop();
    expect(gate.calls.last.kind, 'revoke');
    expect(identical(gate.calls.last.active, opened.active), isTrue);
  });

  test('every way a run ends closes the gate', () async {
    await h.ready();
    h.select(['P1']);

    Future<void> runThenEnd(void Function() end) async {
      await h.start();
      final before = gate.calls.length;
      end();
      expect(gate.calls.skip(before).map((c) => c.kind), contains('revoke'));
    }

    await runThenEnd(() => h.runController.stop());
    await runThenEnd(
      () => h.runController.stop(LoggerStopCause.appBackgrounded),
    );
    // Failures: maxConsecutiveFailures of the test profile is 5.
    await h.start();
    final before = gate.calls.length;
    for (var i = 0; i < 5; i++) {
      h.link.script.add(LinkStep.status(DiagnosticResponseStatus.noData));
    }
    await h.time.advance(const Duration(seconds: 5));
    expect(h.run.stopCause, LoggerStopCause.tooManyFailures);
    expect(gate.calls.skip(before).map((c) => c.kind), contains('revoke'));
  });

  test('a retired link is closed on that link', () async {
    await h.ready();
    h.select(['P1']);
    await h.start();
    final active = h.container.read(ecuStudioActiveLinkProvider)!;
    h.retireLink();
    expect(h.run.stopCause, LoggerStopCause.adapterClosed);
    final last = gate.calls.last;
    expect(last.kind, 'revoke');
    expect(identical(last.active, active), isTrue);
  });

  test('disposing the providers mid-run closes the gate', () async {
    await h.ready();
    h.select(['P1']);
    await h.start();
    final before = gate.calls.length;
    h.dispose();
    expect(gate.calls.skip(before).map((c) => c.kind), contains('revoke'));
    // A fresh harness for tearDown.
    h = LoggerHarness();
  });

  test('a refused gate ends the run before any read and says why', () async {
    await h.ready();
    h.select(['P1']);
    gate.refuse = true;
    await h.start();
    expect(h.run.phase, LoggerRunPhase.stopped);
    expect(h.run.stopCause, LoggerStopCause.addressGateRefused);
    await h.time.advance(const Duration(seconds: 2));
    // Probe init and start init only.
    expect(h.link.requests, hasLength(2));
    expect(gate.calls.last.kind, 'revoke');
  });
}
