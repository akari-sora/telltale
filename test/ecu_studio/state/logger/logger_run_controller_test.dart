import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/diagnostics/diagnostic_link.dart';
import 'package:torque_obd/ecu_studio/core/ecu_operation.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_profile_registry.dart';
import 'package:torque_obd/ecu_studio/identity/operation_eligibility.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_identity.dart';
import 'package:torque_obd/ecu_studio/ssm/ssm_logger.dart';
import 'package:torque_obd/state/ecu_studio/logger_ecu_controller.dart';
import 'package:torque_obd/state/ecu_studio/logger_run_controller.dart';

import 'support/logger_harness.dart';
import '../../identity/support/identity_fixtures.dart'
    show profileDocument, seal;

const _interval = Duration(milliseconds: 100);

/// The reference init answer with a different ECU id.
List<int> _otherEcuInit() {
  final bytes = List<int>.of(romRaiderInitVector);
  bytes[8] = 0x08;
  return bytes;
}

void main() {
  late LoggerHarness h;

  Future<void> setUpRun({
    int maxConsecutiveFailures = 5,
    int sampleBufferCap = 5000,
    List<String> ids = const ['P1', 'P2'],
  }) async {
    h = LoggerHarness(
      profile: testProfile(
        maxConsecutiveFailures: maxConsecutiveFailures,
        sampleBufferCap: sampleBufferCap,
      ),
    );
    await h.ready();
    h.select(ids);
  }

  tearDown(() {
    expect(h.link.unscripted, 0);
    h.dispose();
  });

  test('start sends one init, then reads the selected addresses', () async {
    await setUpRun();
    await h.start();
    expect(h.run.phase, LoggerRunPhase.running);
    expect(h.run.ecuId, '5B125A4007');
    expect([for (final p in h.run.parameters) p.id], ['P1', 'P2']);
    expect(h.run.requestsPerCycle, 1);
    h.link.script.add(LinkStep.reply([0xE8, 0x80, 0x3C]));
    await h.time.advance(Duration.zero);
    // Probe init, start init, one read of 0x000007 and 0x000008.
    expect(h.link.sentBytes, [
      [0xAA],
      [0xAA],
      [0xA8, 0x00, 0x00, 0x00, 0x07, 0x00, 0x00, 0x08],
    ]);
    final latest = h.run.latest!;
    expect(latest.values['P1']!.status, SsmValueStatus.ok);
    // 0x80 * 100 / 255
    expect(latest.values['P1']!.scaled, closeTo(50.196, 0.001));
    // 0x3C - 40
    expect(latest.values['P2']!.scaled, 20);
    expect(h.run.bufferedCount, 1);
    expect(h.run.droppedCount, 0);
    h.runController.stop();
    expect(h.run.phase, LoggerRunPhase.stopped);
    expect(h.run.stopCause, LoggerStopCause.requested);
    await h.time.advance(const Duration(seconds: 5));
    expect(h.link.requests, hasLength(3));
    expect(h.time.pendingCount, 0);
  });

  test('a stop is reported once the link has withdrawn what it still held', () async {
    // r11 row 6: the run is shown stopped only after the link has confirmed
    // that none of its reads can still go out, or has released the cable.
    await setUpRun();
    await h.start();
    final withdrawal = Completer<void>();
    h.gate.revokeResult = withdrawal.future;
    h.runController.stop();
    expect(h.run.phase, LoggerRunPhase.running);
    withdrawal.complete();
    await h.time.advance(Duration.zero);
    expect(h.run.phase, LoggerRunPhase.stopped);
    expect(h.run.stopCause, LoggerStopCause.requested);
  });

  test('a stop during the start\'s init withdraws that init first', () async {
    // r13 item 7. The init AA may still be queued in the pipe when the run
    // is stopped. No address was announced yet; it is withdrawn all the same,
    // and the stop is reported once that is confirmed.
    await setUpRun();
    final init = HeldRequest();
    h.link.script.add(LinkStep.hold(init));
    final starting = h.runController.start();
    await h.time.flush();
    expect(h.run.phase, LoggerRunPhase.starting);
    final withdrawal = Completer<void>();
    h.gate.revokeResult = withdrawal.future;
    final before = h.gate.calls.length;
    h.runController.stop();
    expect(h.run.phase, LoggerRunPhase.starting);
    expect(h.gate.calls.skip(before).map((c) => c.kind), ['revoke']);
    withdrawal.complete();
    await h.time.advance(Duration.zero);
    expect(h.run.phase, LoggerRunPhase.stopped);
    init.answer(romRaiderInitVector);
    await starting;
  });

  test('a second stop or a retired link waits for the same withdrawal', () async {
    // r13 item 7: one confirmation holds the report through repeated stops
    // and the link's retirement.
    await setUpRun();
    await h.start();
    final withdrawal = Completer<void>();
    h.gate.revokeResult = withdrawal.future;
    h.runController.stop();
    h.runController.stop();
    expect(h.run.phase, LoggerRunPhase.running);
    h.retireLink();
    await h.time.advance(Duration.zero);
    expect(h.run.phase, LoggerRunPhase.running);
    withdrawal.complete();
    await h.time.advance(Duration.zero);
    expect(h.run.phase, LoggerRunPhase.stopped);
  });

  test('an unknown current identity has the same logging grant at the hub and at start', () async {
    await setUpRun();
    final hub = h.container.read(ecuStudioIdentityProvider);
    expect(hub.match, isA<ProfileUnknown>());
    expect(
      hub.operations[EcuStudioOperation.enhancedLogging]!.blockers,
      isEmpty,
    );
    await h.start();
    expect(h.run.phase, LoggerRunPhase.running);
    expect(h.gate.calls.last.addresses, {7, 8});
  });

  for (final revoked in [false, true]) {
    test(
      'a matched profile veto reaches the logger before ECU init (revoked=$revoked)',
      () async {
        final document = seal(profileDocument(tier: null, revoked: revoked));
        final hash =
            (jsonDecode(document) as Map<String, Object?>)['canonical_hash']
                as String;
        final registry = EcuProfileRegistry.fromJsonStrings(
          [document],
          trustedHashes: {hash},
        );
        h = LoggerHarness(registry: registry);
        await h.ready();
        h.select(['P1']);
        final hub = h.container.read(ecuStudioIdentityProvider);
        final reason = revoked
            ? EligibilityBlocker.profileRevoked
            : EligibilityBlocker.operationNotGranted;
        expect(
          hub.operations[EcuStudioOperation.enhancedLogging]!.blockers,
          contains(reason),
        );
        await h.runController.start();
        expect(h.link.sentBytes, isEmpty);
        expect(h.ecu.isReady, isFalse);
        expect(h.ecu.eligibilityBlockers, [reason]);
        expect(h.run.isActive, isFalse);
        expect(h.gate.calls.where((call) => call.kind == 'authorize'), isEmpty);
      },
    );
  }

  test('start rechecks the live generation after an eligible probe', () async {
    await setUpRun();
    h.link.connectionGeneration++;
    final decision = h.container.read(ecuStudioIdentityProvider)
        .eligibility(EcuStudioOperation.enhancedLogging);
    expect(decision.allowed, isFalse);
    await h.runController.start();
    expect(h.run.eligibilityBlockers, decision.blockers);
    expect(h.gate.calls.where((call) => call.kind == 'authorize'), isEmpty);
    expect(h.link.sentBytes, [[0xAA]]);
  });

  for (final replaceRegistry in [false, true]) {
    test(
      'a changed identity or registry stops the run and revokes its addresses (registry=$replaceRegistry)',
      () async {
        await setUpRun();
        await h.start();
        if (replaceRegistry) {
          h.registry = EcuProfileRegistry.fromJsonStrings([
            seal(profileDocument(revoked: true)),
          ]);
          h.container.invalidate(ecuStudioProfilesProvider);
          await h.container.pump();
        } else {
          await h.container.read(ecuStudioIdentityProvider.notifier).read();
        }
        expect(h.run.phase, LoggerRunPhase.stopped);
        expect(h.run.stopCause, LoggerStopCause.ecuNeedsProbe);
        expect(h.gate.calls.last.kind, 'revoke');
        await h.time.advance(const Duration(seconds: 1));
        expect(h.link.sentBytes, [
          [0xAA],
          [0xAA],
        ]);
      },
    );
  }

  test(
    'start without a selection is refused before anything is sent',
    () async {
      await setUpRun(ids: const []);
      await h.runController.start();
      expect(h.run.phase, LoggerRunPhase.idle);
      expect(h.run.startFailure, SsmStartFailure.noSelection);
      expect(h.link.requests, hasLength(1));
    },
  );

  test('start before the ECU init does nothing', () async {
    h = LoggerHarness();
    h.publishLink();
    await h.importDefinition();
    await h.runController.start();
    expect(h.run.phase, LoggerRunPhase.idle);
    expect(h.link.requests, isEmpty);
  });

  test('a start whose init is not answered reports why', () async {
    await setUpRun();
    h.link.script.add(LinkStep.status(DiagnosticResponseStatus.noData));
    final done = h.runController.start();
    await h.time.flush();
    await done;
    expect(h.run.phase, LoggerRunPhase.idle);
    expect(h.run.startFailure, SsmStartFailure.initNoAnswer);
    expect(h.wake.calls, isEmpty);
  });

  test('a failed read shows its status and no value', () async {
    await setUpRun();
    await h.start();
    h.link.script
      ..add(LinkStep.reply([0xE8, 0x80, 0x3C]))
      ..add(LinkStep.status(DiagnosticResponseStatus.noData))
      ..add(LinkStep.reply([0x7F, 0xA8, 0x22]))
      ..add(LinkStep.reply([0xE8, 0x01]));
    await h.time.advance(Duration.zero);
    expect(h.run.ageOf('P1'), Duration.zero);

    await h.time.advance(_interval);
    var value = h.run.latest!.values['P1']!;
    expect(value.status, SsmValueStatus.noAnswer);
    expect(value.scaled, isNull);
    // The last good reading is 100 ms old; the number itself is gone.
    expect(h.run.ageOf('P1'), _interval);

    await h.time.advance(_interval);
    value = h.run.latest!.values['P2']!;
    expect(value.status, SsmValueStatus.negative);
    expect(value.scaled, isNull);

    await h.time.advance(_interval);
    value = h.run.latest!.values['P1']!;
    expect(value.status, SsmValueStatus.malformed);
    expect(value.scaled, isNull);
    expect(h.run.ageOf('P1'), _interval * 3);
    expect(h.run.stats!.errorCount, 3);
    expect(h.run.bufferedCount, 4);
    h.runController.stop();
  });

  test('a parameter never read successfully has no age', () async {
    await setUpRun();
    await h.start();
    h.link.script.add(LinkStep.status(DiagnosticResponseStatus.noData));
    await h.time.advance(Duration.zero);
    expect(h.run.ageOf('P1'), isNull);
    h.runController.stop();
  });

  test('a later request of a failed cycle is marked stale', () async {
    h = LoggerHarness(profile: testProfile(maxAddressesPerRequest: 4));
    await h.ready();
    // Two requests per cycle: [P_U32] then [P1].
    h.select(['P1', 'P_U32']);
    await h.start();
    h.link.script.add(LinkStep.status(DiagnosticResponseStatus.noData));
    await h.time.advance(Duration.zero);
    expect(h.run.latest!.values['P_U32']!.status, SsmValueStatus.noAnswer);
    expect(h.run.latest!.values['P1']!.status, SsmValueStatus.stale);
    expect(h.run.latest!.values['P1']!.scaled, isNull);
    h.runController.stop();
  });

  test('the engine statistics and elapsed time are exposed', () async {
    await setUpRun();
    await h.start();
    h.link.script
      ..add(
        LinkStep.reply([
          0xE8,
          0x80,
          0x3C,
        ], delay: const Duration(milliseconds: 20)),
      )
      ..add(
        LinkStep.reply([
          0xE8,
          0x80,
          0x3C,
        ], delay: const Duration(milliseconds: 40)),
      );
    await h.time.advance(const Duration(milliseconds: 150));
    final stats = h.run.stats!;
    // Two good samples inside the five second window.
    expect(stats.samplesPerSecond, 0.4);
    expect(stats.latencyP50Micros, 20000);
    expect(stats.latencyP95Micros, 40000);
    expect(stats.errorCount, 0);
    expect(stats.skippedCycles, 0);
    // Second sample finished at 100 ms + 40 ms.
    expect(h.run.elapsed, const Duration(milliseconds: 140));
    h.runController.stop();
    expect(h.run.elapsed, const Duration(milliseconds: 150));
  });

  test('age and elapsed time advance between samples', () async {
    await setUpRun();
    await h.start();
    final held = HeldRequest();
    h.link.script
      ..add(LinkStep.reply([0xE8, 0x80, 0x3C]))
      ..add(LinkStep.hold(held));
    await h.time.advance(Duration.zero);
    // The second read is outstanding; only the one second tick moves time.
    await h.time.advance(const Duration(milliseconds: 1050));
    expect(h.run.elapsed, const Duration(seconds: 1));
    expect(h.run.ageOf('P1'), const Duration(seconds: 1));
    h.runController.stop();
    held.fail(DiagnosticFailureKind.cancelled);
    await h.time.flush();
  });

  test('too many consecutive failures stop the run and say so', () async {
    await setUpRun(maxConsecutiveFailures: 2);
    await h.start();
    h.link.script
      ..add(LinkStep.status(DiagnosticResponseStatus.noData))
      ..add(LinkStep.status(DiagnosticResponseStatus.noData));
    await h.time.advance(const Duration(milliseconds: 250));
    expect(h.run.phase, LoggerRunPhase.stopped);
    expect(h.run.stopCause, LoggerStopCause.tooManyFailures);
    expect(h.run.bufferedCount, 2);
    await h.time.advance(const Duration(seconds: 5));
    expect(h.link.requests, hasLength(4));
  });

  test('retiring the link mid-run stops it as adapter closed', () async {
    await setUpRun();
    await h.start();
    h.link.script.add(LinkStep.reply([0xE8, 0x80, 0x3C]));
    await h.time.advance(Duration.zero);
    h.retireLink();
    expect(h.run.phase, LoggerRunPhase.stopped);
    expect(h.run.stopCause, LoggerStopCause.adapterClosed);
    // The samples taken so far stay available for export.
    expect(h.run.bufferedCount, 1);
    expect(h.runController.bufferedSamples(), hasLength(1));
    expect(h.ecu.phase, LoggerEcuPhase.idle);
    await h.time.advance(const Duration(seconds: 5));
    expect(h.link.requests, hasLength(3));
  });

  test('a replaced link mid-run stops it as a generation change', () async {
    await setUpRun();
    await h.start();
    h.link.connectionGeneration = 8;
    h.publishLink();
    expect(h.run.phase, LoggerRunPhase.stopped);
    expect(h.run.stopCause, LoggerStopCause.generationChanged);
  });

  test('a generation change seen by the engine stops the run', () async {
    await setUpRun();
    await h.start();
    h.link.script.add(LinkStep.reply([0xE8, 0x80, 0x3C]));
    await h.time.advance(Duration.zero);
    h.link.connectionGeneration = 8;
    await h.time.advance(_interval);
    expect(h.run.phase, LoggerRunPhase.stopped);
    expect(h.run.stopCause, LoggerStopCause.generationChanged);
    expect(h.link.requests, hasLength(3));
  });

  test('a link that reports a retired generation stops the run', () async {
    await setUpRun();
    await h.start();
    h.link.script.add(LinkStep.fail(DiagnosticFailureKind.retiredGeneration));
    await h.time.advance(Duration.zero);
    expect(h.run.stopCause, LoggerStopCause.generationChanged);
  });

  test('leaving the screen and backgrounding are named as such', () async {
    await setUpRun();
    await h.start();
    h.runController.stop(LoggerStopCause.screenLeft);
    expect(h.run.stopCause, LoggerStopCause.screenLeft);
    await h.start();
    h.runController.stop(LoggerStopCause.appBackgrounded);
    expect(h.run.stopCause, LoggerStopCause.appBackgrounded);
  });

  test('a link retired while starting ends the start as stopped', () async {
    await setUpRun();
    final held = HeldRequest();
    h.link.script.add(LinkStep.hold(held));
    final done = h.runController.start();
    await h.time.flush();
    expect(h.run.phase, LoggerRunPhase.starting);
    h.retireLink();
    held.answer(romRaiderInitVector);
    await h.time.flush();
    await done;
    expect(h.run.phase, LoggerRunPhase.stopped);
    expect(h.run.stopCause, LoggerStopCause.adapterClosed);
    expect(h.wake.calls, isEmpty);
  });

  test('a different ECU at start ends the run before any read', () async {
    await setUpRun();
    await h.start(_otherEcuInit());
    expect(h.run.phase, LoggerRunPhase.stopped);
    expect(h.run.stopCause, LoggerStopCause.ecuChanged);
    expect(h.ecu.phase, LoggerEcuPhase.idle);
    expect(h.selection.ids, isEmpty);
    await h.time.advance(const Duration(seconds: 2));
    expect(h.link.sentBytes, [
      [0xAA],
      [0xAA],
    ]);
    expect(h.wake.calls, isEmpty);
  });

  test('the buffer is bounded and counts what it dropped', () async {
    await setUpRun(sampleBufferCap: 3);
    await h.start();
    for (var i = 0; i < 5; i++) {
      h.link.script.add(LinkStep.reply([0xE8, i, 0x3C]));
    }
    await h.time.advance(const Duration(milliseconds: 450));
    expect(h.run.bufferedCount, 3);
    expect(h.run.droppedCount, 2);
    final kept = h.runController.bufferedSamples();
    expect([for (final s in kept) s.sequence], [2, 3, 4]);
    h.runController.stop();
    expect(h.run.droppedCount, 2);
  });

  test('a new run starts with an empty buffer', () async {
    await setUpRun();
    await h.start();
    h.link.script.add(LinkStep.reply([0xE8, 0x80, 0x3C]));
    await h.time.advance(Duration.zero);
    h.runController.stop();
    expect(h.run.bufferedCount, 1);
    await h.start();
    expect(h.run.bufferedCount, 0);
    expect(h.run.latest, isNull);
    expect(h.runController.bufferedSamples(), isEmpty);
    h.runController.stop();
  });

  test('only one run exists at a time', () async {
    await setUpRun();
    await h.start();
    await h.runController.start();
    expect(h.run.phase, LoggerRunPhase.running);
    // Probe init and one start init; the second start sent nothing.
    expect(h.link.requests, hasLength(2));
    await h.container.read(ecuStudioLoggerEcuProvider.notifier).connect();
    expect(h.ecu.failure, SsmStartFailure.alreadyActive);
    expect(h.link.requests, hasLength(2));
    h.runController.stop();
  });

  test(
    'the display is held while running and released on every stop',
    () async {
      await setUpRun(maxConsecutiveFailures: 1);
      await h.start();
      await h.time.flush();
      expect(h.wake.calls, ['hold']);
      h.runController.stop();
      await h.time.flush();
      expect(h.wake.calls, ['hold', 'release']);

      await h.start();
      h.link.script.add(LinkStep.status(DiagnosticResponseStatus.noData));
      await h.time.advance(Duration.zero);
      expect(h.run.stopCause, LoggerStopCause.tooManyFailures);
      expect(h.wake.calls, ['hold', 'release', 'hold', 'release']);

      await h.start();
      h.retireLink();
      await h.time.flush();
      expect(h.wake.calls, [
        'hold',
        'release',
        'hold',
        'release',
        'hold',
        'release',
      ]);
    },
  );

  test(
    'disposing the providers releases the display and stops reads',
    () async {
      await setUpRun();
      await h.start();
      await h.time.flush();
      h.container.dispose();
      await h.time.flush();
      expect(h.wake.calls, ['hold', 'release']);
      await h.time.advance(const Duration(seconds: 5));
      expect(h.link.requests, hasLength(2));
    },
  );
}
