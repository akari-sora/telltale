library;

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/core/address_interval.dart';
import 'package:torque_obd/ecu_studio/core/content_hash.dart';
import 'package:torque_obd/ecu_studio/flash/programming_backend.dart';
import 'package:torque_obd/ecu_studio/flash/simulation/simulated_backend.dart';
import 'package:torque_obd/ecu_studio/flash/simulation/simulated_ecu.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_profile.dart';

import 'support/flash_fixtures.dart';

SimulatedEcu newEcu({int supply = 13200, int watchdog = 50}) => SimulatedEcu(
  geometry: EcuProfile.fromJsonString(assetProfileJson()).romGeometry,
  initialFlash: originalBytes(),
  fingerprintField: fingerprintField,
  instanceId: 'unit-a',
  supplyMillivolts: supply,
  minOperatingMillivolts: 9000,
  watchdogBudgetTicks: watchdog,
);

/// 16 bytes inside the calibration region.
final AddressInterval block = AddressInterval(start: 0x3000, length: 16);
final Uint8List pattern = Uint8List.fromList(const [
  0x00, 0x01, 0x02, 0x03, 0x04, 0x05, 0x06, 0x07, //
  0x08, 0x09, 0x0A, 0x0B, 0x0C, 0x0D, 0x0E, 0x0F,
]);

void main() {
  group('model ECU', () {
    test('reads its calibration text from flash', () {
      final ecu = newEcu();
      expect(ecu.calibrationFingerprint, 'SYNTHCAL00000001');
      expect(ecu.instanceId, 'unit-a');
      expect(ecu.inProgrammingMode, isFalse);
      expect(ecu.counters, counters());
    });

    test('refuses every flash step outside programming mode', () {
      final ecu = newEcu();
      expect(ecu.erase(block).refusal, SimRefusal.notInProgrammingMode);
      expect(
        ecu.write(block, pattern).refusal,
        SimRefusal.notInProgrammingMode,
      );
      expect(ecu.read(block).$1.refusal, SimRefusal.notInProgrammingMode);
      expect(ecu.read(block).$2, isNull);
      expect(ecu.leaveProgramming().refusal, SimRefusal.notInProgrammingMode);
      expect(ecu.counters, counters(refusals: 5));
      expect(ecu.snapshotFlash(), originalBytes());
    });

    test('erase sets 0xFF and write needs erased bytes', () {
      final ecu = newEcu();
      expect(ecu.enterProgramming().kind, SimAnswerKind.accepted);
      expect(
        ecu.enterProgramming().refusal,
        SimRefusal.alreadyInProgrammingMode,
      );
      // Not erased yet: the write is refused and nothing changes.
      expect(ecu.write(block, pattern).refusal, SimRefusal.notErased);
      expect(ecu.snapshotFlash(), originalBytes());

      expect(ecu.erase(block).kind, SimAnswerKind.accepted);
      expect(
        ecu.snapshotFlash().sublist(0x3000, 0x3010),
        List<int>.filled(16, 0xFF),
      );
      expect(ecu.snapshotFlash()[0x2FFF], 0x5A);
      expect(ecu.snapshotFlash()[0x3010], 0x5A);

      expect(
        ecu.write(block, pattern.sublist(0, 8)).refusal,
        SimRefusal.lengthMismatch,
      );
      expect(ecu.write(block, pattern).kind, SimAnswerKind.accepted);
      expect(ecu.snapshotFlash().sublist(0x3000, 0x3010), pattern);
      // A second write into the same, now programmed, bytes is refused.
      expect(ecu.write(block, pattern).refusal, SimRefusal.notErased);
      expect(
        ecu.counters,
        counters(
          enters: 1,
          erases: 1,
          writes: 1,
          bytesErased: 16,
          bytesWritten: 16,
          // already-in-mode, not-erased, length, not-erased again.
          refusals: 4,
        ),
      );
    });

    test('protects the protected region and the space past the flash', () {
      final ecu = newEcu()..enterProgramming();
      final protected = AddressInterval(start: 0, length: 16);
      final straddling = AddressInterval(start: 4088, length: 16);
      final past = AddressInterval(start: 65528, length: 16);
      expect(ecu.erase(protected).refusal, SimRefusal.protectedRegion);
      expect(ecu.erase(straddling).refusal, SimRefusal.protectedRegion);
      expect(ecu.erase(past).refusal, SimRefusal.outsideFlash);
      expect(ecu.write(protected, pattern).refusal, SimRefusal.protectedRegion);
      // Reading the protected region is allowed in this model.
      expect(ecu.read(protected).$2, List<int>.filled(16, 0x5A));
      expect(ecu.snapshotFlash(), originalBytes());
      expect(ecu.counters.erases, 0);
    });

    test('the watchdog drops programming mode silently', () {
      final ecu = newEcu(watchdog: 3)..enterProgramming();
      ecu.advance(3);
      expect(ecu.inProgrammingMode, isTrue);
      // Serviced by an accepted step: the budget starts again.
      expect(ecu.erase(block).kind, SimAnswerKind.accepted);
      ecu.advance(3);
      expect(ecu.inProgrammingMode, isTrue);
      ecu.advance(1);
      expect(ecu.inProgrammingMode, isFalse);
      expect(ecu.counters.watchdogResets, 1);
      expect(
        ecu.write(block, pattern).refusal,
        SimRefusal.notInProgrammingMode,
      );
    });

    test('below its operating voltage it neither answers nor acts', () {
      final ecu = newEcu()..enterProgramming();
      ecu.supplyMillivolts = 8999;
      expect(ecu.powered, isFalse);
      expect(ecu.erase(block).kind, SimAnswerKind.silent);
      expect(ecu.leaveProgramming().kind, SimAnswerKind.silent);
      expect(ecu.snapshotFlash(), originalBytes());
      expect(ecu.counters, counters(enters: 1));
      ecu.supplyMillivolts = 9000;
      expect(ecu.powered, isTrue);
    });

    test('an erased or half-written calibration field has no fingerprint', () {
      final ecu = newEcu()..enterProgramming();
      ecu.erase(calibrationRegion);
      expect(ecu.calibrationFingerprint, isNull);
    });

    test('verifies a region against a digest it is given', () {
      final ecu = newEcu()..enterProgramming();
      // Independent expectation: the digest of the bytes the fixture put
      // there, computed by the shared hash helper, not by the model.
      final expected = sha256Hex(originalBytes().sublist(0x3000, 0x3010));
      expect(ecu.regionMatches(block, expected).$2, isTrue);
      expect(ecu.regionMatches(block, sha256Hex(pattern)).$2, isFalse);
    });

    test('rejects a flash image of the wrong size', () {
      expect(
        () => SimulatedEcu(
          geometry: EcuProfile.fromJsonString(assetProfileJson()).romGeometry,
          initialFlash: Uint8List(1024),
          fingerprintField: fingerprintField,
          instanceId: 'unit-a',
          supplyMillivolts: 13200,
          minOperatingMillivolts: 9000,
          watchdogBudgetTicks: 50,
        ),
        throwsArgumentError,
      );
    });
  });

  group('simulated backend', () {
    SimulatedBackend backendFor(SimulatedEcu ecu, [FaultPlan? plan]) =>
        SimulatedBackend(
          ecu: ecu,
          monotonicClock: () => const Duration(seconds: 100),
          ticksPerCall: 1,
          plan: plan,
        );

    FaultPlan one(
      FaultKind kind,
      BackendStep step, {
      int occurrence = 0,
      int? partialBytes,
      int? millivolts,
    }) => FaultPlan([
      FaultInjection(
        kind: kind,
        step: step,
        occurrence: occurrence,
        partialBytes: partialBytes,
        millivolts: millivolts,
      ),
    ]);

    test('reports the model truthfully when no fault is planned', () async {
      final ecu = newEcu();
      final backend = backendFor(ecu);
      expect(backend.kind, BackendKind.simulated);
      expect(
        (await backend.identify()).calibrationFingerprint,
        'SYNTHCAL00000001',
      );
      final supply = await backend.measureSupply();
      expect(supply.millivolts, 13200);
      expect(supply.measuredAt, const Duration(seconds: 100));
      expect(
        (await backend.enterProgramming()).certainty,
        DispatchCertainty.sentAndAcknowledged,
      );
      expect(
        (await backend.eraseRegion(block)).certainty,
        DispatchCertainty.sentAndAcknowledged,
      );
      expect(
        (await backend.writeBlock(block, pattern)).certainty,
        DispatchCertainty.sentAndAcknowledged,
      );
      expect((await backend.readRegion(block)).bytes, pattern);
      expect(
        (await backend.verifyRegion(block, sha256Hex(pattern))).matches,
        isTrue,
      );
      final refused = await backend.writeBlock(block, pattern);
      expect(refused.certainty, DispatchCertainty.refusedByEcu);
      expect(refused.refusalCode, 5);
      expect(
        (await backend.leaveProgramming()).certainty,
        DispatchCertainty.sentAndAcknowledged,
      );
      final observation = await backend.observe();
      expect(observation.inProgrammingMode, isFalse);
      expect(observation.ecuInstanceId, 'unit-a');
      expect(backend.totalCalls, 10);
      expect(backend.mutatingCalls, 5);
      expect(backend.mutatingSteps, [
        BackendStep.enterProgramming,
        BackendStep.eraseRegion,
        BackendStep.writeBlock,
        BackendStep.writeBlock,
        BackendStep.leaveProgramming,
      ]);
    });

    test('acknowledgement and physical effect can diverge both ways', () async {
      // Acknowledged, nothing done.
      final unchanged = newEcu();
      final lying = backendFor(
        unchanged,
        one(FaultKind.acknowledgedWithoutEffect, BackendStep.eraseRegion),
      );
      await lying.enterProgramming();
      expect(
        (await lying.eraseRegion(block)).certainty,
        DispatchCertainty.sentAndAcknowledged,
      );
      expect(unchanged.counters.erases, 0);
      expect(unchanged.snapshotFlash(), originalBytes());

      // Done, no acknowledgement seen.
      final changed = newEcu();
      final late = backendFor(
        changed,
        one(FaultKind.timeout, BackendStep.eraseRegion),
      );
      await late.enterProgramming();
      final result = await late.eraseRegion(block);
      expect(result.certainty, DispatchCertainty.sentNoAnswer);
      expect(result.linkState, BackendLinkState.unknown);
      expect(changed.counters.erases, 1);

      // Not done, no acknowledgement seen: the same certainty as above.
      final lostOnTheWay = newEcu();
      final silent = backendFor(
        lostOnTheWay,
        one(FaultKind.missingResponse, BackendStep.eraseRegion),
      );
      await silent.enterProgramming();
      expect(
        (await silent.eraseRegion(block)).certainty,
        DispatchCertainty.sentNoAnswer,
      );
      expect(lostOnTheWay.counters.erases, 0);
    });

    test(
      'a lost link stays lost and nothing is resent on its return',
      () async {
        final ecu = newEcu();
        final backend = backendFor(
          ecu,
          one(FaultKind.linkLossBeforeBytes, BackendStep.eraseRegion),
        );
        await backend.enterProgramming();
        final lost = await backend.eraseRegion(block);
        expect(lost.certainty, DispatchCertainty.provenNotSent);
        expect(lost.linkState, BackendLinkState.lost);
        expect(backend.linkLost, isTrue);
        expect(
          (await backend.writeBlock(block, pattern)).certainty,
          DispatchCertainty.provenNotSent,
        );
        expect((await backend.observe()).status, BackendQueryStatus.notSent);
        expect(
          (await backend.readRegion(block)).status,
          BackendQueryStatus.notSent,
        );
        backend.restoreLink();
        // Restoring the link performs no step by itself.
        expect(ecu.counters, counters(enters: 1));
        expect((await backend.observe()).inProgrammingMode, isTrue);
      },
    );

    test('a partial write reaches only part of the block', () async {
      final ecu = newEcu();
      final backend = backendFor(
        ecu,
        one(
          FaultKind.linkLossAfterPartialBytes,
          BackendStep.writeBlock,
          partialBytes: 5,
        ),
      );
      await backend.enterProgramming();
      await backend.eraseRegion(block);
      final result = await backend.writeBlock(block, pattern);
      expect(result.certainty, DispatchCertainty.partiallySentOrUnknown);
      expect(ecu.snapshotFlash().sublist(0x3000, 0x3010), const [
        0x00, 0x01, 0x02, 0x03, 0x04, 0xFF, 0xFF, 0xFF, //
        0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF,
      ]);
      expect(ecu.counters.bytesWritten, 5);
    });

    test('corrupts one bit of a written or read block when told to', () async {
      final ecu = newEcu();
      final backend = backendFor(
        ecu,
        FaultPlan([
          FaultInjection(
            kind: FaultKind.corruptedImageBlock,
            step: BackendStep.writeBlock,
            occurrence: 0,
          ),
          FaultInjection(
            kind: FaultKind.corruptedReadBlock,
            step: BackendStep.readRegion,
            occurrence: 1,
          ),
        ]),
      );
      await backend.enterProgramming();
      await backend.eraseRegion(block);
      expect(
        (await backend.writeBlock(block, pattern)).certainty,
        DispatchCertainty.sentAndAcknowledged,
      );
      // 0x00 with bit 0 flipped is 0x01; the rest is as sent.
      expect(ecu.snapshotFlash()[0x3000], 0x01);
      expect(ecu.snapshotFlash().sublist(0x3001, 0x3010), pattern.sublist(1));
      // The caller's buffer is untouched.
      expect(pattern[0], 0x00);
      expect((await backend.readRegion(block)).bytes![0], 0x01);
      // Second read: 0x01 with bit 0 flipped comes back as 0x00, while the
      // flash still holds 0x01.
      expect((await backend.readRegion(block)).bytes![0], 0x00);
      expect(ecu.snapshotFlash()[0x3000], 0x01);
    });

    test('the remaining fault kinds do what their names say', () async {
      Future<(BackendStepResult, SimulatedEcu)> eraseWith(
        FaultKind kind, {
        int? millivolts,
      }) async {
        final ecu = newEcu();
        final backend = backendFor(
          ecu,
          one(kind, BackendStep.eraseRegion, millivolts: millivolts),
        );
        await backend.enterProgramming();
        return (await backend.eraseRegion(block), ecu);
      }

      final (negative, negativeEcu) = await eraseWith(
        FaultKind.negativeResponse,
      );
      expect(negative.certainty, DispatchCertainty.refusedByEcu);
      expect(negative.refusalCode, 7);
      expect(negativeEcu.counters.erases, 0);

      final (bus, busEcu) = await eraseWith(FaultKind.busError);
      expect(bus.certainty, DispatchCertainty.partiallySentOrUnknown);
      expect(bus.linkState, BackendLinkState.unknown);
      expect(busEcu.counters.erases, 0);

      final (competing, _) = await eraseWith(FaultKind.competingRequest);
      expect(competing.certainty, DispatchCertainty.provenNotSent);
      expect(competing.linkState, BackendLinkState.up);

      final (accepted, acceptedEcu) = await eraseWith(
        FaultKind.linkLossAfterAcceptanceBeforeReply,
      );
      expect(accepted.certainty, DispatchCertainty.sentNoAnswer);
      expect(accepted.linkState, BackendLinkState.lost);
      expect(acceptedEcu.counters.erases, 1);

      final (watchdog, watchdogEcu) = await eraseWith(FaultKind.watchdogExpiry);
      expect(watchdog.certainty, DispatchCertainty.refusedByEcu);
      expect(watchdog.refusalCode, 1);
      expect(watchdogEcu.counters.watchdogResets, 1);

      final (brownout, brownoutEcu) = await eraseWith(
        FaultKind.supplyDrop,
        millivolts: 5000,
      );
      expect(brownout.certainty, DispatchCertainty.sentNoAnswer);
      expect(brownoutEcu.counters.erases, 0);
    });

    test('a fault plan accepts backend faults only', () {
      for (final kind in const [
        FaultKind.journalStorageFailure,
        FaultKind.processDeath,
        FaultKind.duplicateConfirmTap,
      ]) {
        expect(kind.isBackendFault, isFalse);
        expect(
          () => FaultInjection(
            kind: kind,
            step: BackendStep.eraseRegion,
            occurrence: 0,
          ),
          throwsArgumentError,
        );
      }
      expect(
        () => FaultInjection(
          kind: FaultKind.supplyDrop,
          step: BackendStep.eraseRegion,
          occurrence: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => FaultInjection(
          kind: FaultKind.identityChanged,
          step: BackendStep.identify,
          occurrence: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => FaultPlan([
          for (var i = 0; i <= FaultPlan.maxInjections; i++)
            FaultInjection(
              kind: FaultKind.timeout,
              step: BackendStep.writeBlock,
              occurrence: i,
            ),
        ]),
        throwsArgumentError,
      );
    });

    test('there are eighteen fault kinds', () {
      expect(
        [for (final kind in FaultKind.values) kind.name],
        [
          'linkLossBeforeBytes',
          'linkLossAfterPartialBytes',
          'linkLossAfterAcceptanceBeforeReply',
          'negativeResponse',
          'missingResponse',
          'timeout',
          'watchdogExpiry',
          'busError',
          'identityChanged',
          'competingRequest',
          'supplyDrop',
          'corruptedImageBlock',
          'verificationMismatch',
          'corruptedReadBlock',
          'acknowledgedWithoutEffect',
          'journalStorageFailure',
          'processDeath',
          'duplicateConfirmTap',
        ],
      );
    });
  });
}
