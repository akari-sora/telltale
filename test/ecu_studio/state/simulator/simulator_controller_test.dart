// Every expectation below is hand-typed. Counts come from the synthetic
// geometry (65536 bytes, reads of 4096, writes of 256: 16 reads per pass,
// 2 erases of 61184 + 256 bytes, 239 + 1 = 240 writes) and image digests
// were computed separately with Python's hashlib from the documented
// layout (0x5A fill, words 1..4 at 0x1000, "SYNTHCAL0000000" + digit at
// 0x1100, marker at 0x2000, checksum entry at 0xFF00).
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/flash/programming_backend.dart';
import 'package:torque_obd/ecu_studio/flash/programming_journal.dart';
import 'package:torque_obd/ecu_studio/flash/programming_preflight.dart';
import 'package:torque_obd/ecu_studio/flash/programming_requirements.dart';
import 'package:torque_obd/ecu_studio/flash/programming_session.dart';
import 'package:torque_obd/ecu_studio/flash/programming_state.dart';
import 'package:torque_obd/ecu_studio/flash/simulation/simulated_backend.dart';
import 'package:torque_obd/ecu_studio/flash/simulation/simulated_ecu.dart';
import 'package:torque_obd/state/ecu_studio/simulator_controller.dart';
import 'package:torque_obd/state/ecu_studio/simulator_world.dart';

import 'support/simulator_harness.dart';

const String originalSha =
    '4ee431ac5263ec416c43c9ad4d9537f11b86570e5654c3d29f18b725df534cd6';
const String editedSha =
    'b4b508e715d1e1ce4aaea16c1ff29f2dd7d5df16ad9db8b8206a0c71763fee9b';

const DispatchCertainty ack = DispatchCertainty.sentAndAcknowledged;

List<String> journalStates(SimulatorState state) => [
  for (final entry in state.journal)
    entry.record?.state.stableId ?? '<damaged>',
];

void main() {
  late SimulatorHarness h;

  setUp(() => h = SimulatorHarness());
  tearDown(() => h.dispose());

  test('loads the synthetic reference profile and nothing else', () async {
    await h.ready();
    expect(h.state.profileId, 'synthetic_reference_ecu');
    expect(h.state.imageSha256, editedSha);
    expect(h.state.oracle!.originalSha256, originalSha);
    expect(h.state.oracle!.flashSha256, originalSha);
    expect(h.state.snapshot, isNull);
    expect(h.state.canRunPreflight, isTrue);
    expect(h.state.canConsent, isFalse);
    expect(h.state.canStart, isFalse);
  });

  test('the reference policy matches the independently pinned simulation requirements', () {
    final world = SimulatorWorld.fromProfileJson(
      File(simulatorProfileAsset).readAsStringSync(),
    );
    // Python hashlib.sha256 over the versioned compact JSON tuple.
    expect(
      world.requirements.digest,
      '34e59bf43ac02cc9fbdeb7e60461fded406ec677a195c5589fe190e7750e13e3',
    );
    expect(SimulatedBackend.trustedRequirements, {
      '34e59bf43ac02cc9fbdeb7e60461fded406ec677a195c5589fe190e7750e13e3',
    });
  });

  test('a profile that is not a synthetic fixture is refused', () {
    // The Subaru candidate profile grants no synthetic fixture tier.
    expect(
      () => SimulatorWorld.fromProfileJson(
        File(
          'assets/ecu_studio/profiles/subaru_zn6_fa20_denso_sh72531_candidate.json',
        ).readAsStringSync(),
      ),
      throwsStateError,
    );
  });

  test(
    'the full happy path ends simulation-completed, never verified',
    () async {
      await h.ready();
      await h.run(SimulatorRunKind.backup);
      expect(h.state.sessionState, ProgrammingState.completedSimulated);
      expect(h.state.backup, isA<VerifiedBackupRead>());
      // identify, supply, enter, 2 x 16 reads, leave.
      expect(h.state.oracle!.backendCalls, 37);
      expect(h.state.oracle!.backendMutatingCalls, 2);

      await h.run(SimulatorRunKind.programming);
      final state = h.state;
      expect(state.sessionState, ProgrammingState.completedSimulated);
      expect(state.snapshot!.simulated, isTrue);
      expect(state.confirmStatuses, [ConfirmStatus.accepted]);
      expect(state.startStatuses, [StartStatus.ran]);
      // identify, supply, enter, 16 reads, supply, identify, 2 erases,
      // 240 writes, 2 verifies, leave, observe.
      expect(state.oracle!.backendCalls, 268);
      expect(state.oracle!.backendMutatingCalls, 244);
      expect(
        state.oracle!.counters,
        const SimulatedEcuCounters(
          enters: 2,
          leaves: 2,
          erases: 2,
          writes: 240,
          bytesErased: 61440,
          bytesWritten: 61440,
          refusals: 0,
          watchdogResets: 0,
        ),
      );
      expect(state.oracle!.flashSha256, editedSha);
      expect(state.oracle!.flashHoldsImage, isTrue);
      expect(state.oracle!.inProgrammingMode, isFalse);

      expect(
        [
          for (final row in state.steps)
            (row.step, row.requests, row.lastCertainty),
        ],
        [
          (BackendStep.identify, 2, null),
          (BackendStep.measureSupply, 3, null),
          (BackendStep.enterProgramming, 1, ack),
          (BackendStep.readRegion, 16, null),
          (BackendStep.eraseRegion, 2, ack),
          (BackendStep.writeBlock, 240, ack),
          (BackendStep.verifyRegion, 2, null),
          (BackendStep.leaveProgramming, 1, ack),
          (BackendStep.observe, 1, null),
        ],
      );

      expect(journalStates(state), [
        'awaiting_authorization',
        'prepared',
        'backing_up',
        'backup_verified',
        'completed_simulated',
        'awaiting_authorization',
        'prepared',
        'backing_up',
        'backup_verified',
        'erasing',
        'writing',
        'verifying',
        'verifying',
        'verifying',
        'completed_simulated',
      ]);
      for (final entry in state.journal) {
        expect(entry.record!.simulated, isTrue);
      }
      // No state the screen was ever given is the device-verified one.
      for (final seen in h.seen) {
        expect(seen.displayState, isNot(ProgrammingState.verified));
        expect(seen.sessionState, isNot(ProgrammingState.verified));
      }
      // Phases were shown one after another while the run was in flight.
      final shown = {
        for (final seen in h.seen)
          if (seen.running && seen.runKind == SimulatorRunKind.programming)
            seen.displayState,
      };
      expect(
        shown,
        containsAll(const [
          ProgrammingState.backingUp,
          ProgrammingState.erasing,
          ProgrammingState.writing,
          ProgrammingState.verifying,
        ]),
      );
    },
  );

  test('each preflight toggle alone blocks with its own reason', () async {
    // Hand-typed: toggle -> the one blocker the engine must raise.
    const expected = <SimulatorInput, PreflightBlocker>{
      SimulatorInput.supplyStale: PreflightBlocker.supplyStale,
      SimulatorInput.supplyOutOfRange: PreflightBlocker.supplyOutOfRange,
      SimulatorInput.storageLow: PreflightBlocker.storageInsufficient,
      SimulatorInput.vehicleMoving:
          PreflightBlocker.vehicleStationaryNotConfirmed,
      SimulatorInput.linkNotOwned: PreflightBlocker.linkOwnershipNotHeld,
      SimulatorInput.adapterNotAllowed: PreflightBlocker.adapterNotAllowed,
      SimulatorInput.backupMissing: PreflightBlocker.backupAbsent,
      SimulatorInput.checksumMismatch: PreflightBlocker.checksumNotOk,
      SimulatorInput.imageNotReviewed: PreflightBlocker.imageHashMismatch,
    };
    expect(expected.keys.toSet(), SimulatorInput.values.toSet());
    for (final entry in expected.entries) {
      final harness = SimulatorHarness();
      await harness.ready();
      await harness.run(SimulatorRunKind.backup);
      harness.controller.setInput(entry.key, failing: true);
      await harness.controller.runPreflight(SimulatorRunKind.programming);
      final state = harness.state;
      expect(state.preflight!.blockers, [entry.value], reason: '${entry.key}');
      expect(state.sessionState, ProgrammingState.refused);
      // Only the backup run's two mutating requests ever reached the
      // model: enter and leave.
      expect(state.oracle!.counters.enters, 1, reason: '${entry.key}');
      expect(state.oracle!.counters.erases, 0, reason: '${entry.key}');
      expect(state.oracle!.backendMutatingCalls, 0, reason: '${entry.key}');
      expect(state.canConsent, isFalse);
      harness.dispose();
    }
  });

  test('without a backup run the programming preflight is blocked', () async {
    await h.ready();
    await h.controller.runPreflight(SimulatorRunKind.programming);
    expect(h.state.preflight!.blockers, const [PreflightBlocker.backupAbsent]);
    expect(h.state.oracle!.backendMutatingCalls, 0);
  });

  group(
    'each fault leads to the engine state and no further mutating step',
    () {
      // Hand-typed from the engine's rules (see F-flash report): the step's
      // fixed occurrence (enter 0, read 3, erase 0, write 5, verify 0,
      // leave 0, observe 0, identify 1, supply 1) and where the run stops.
      const rows = <(FaultKind, BackendStep, ProgrammingState)>[
        (
          FaultKind.linkLossBeforeBytes,
          BackendStep.enterProgramming,
          ProgrammingState.interrupted,
        ),
        (
          FaultKind.linkLossBeforeBytes,
          BackendStep.eraseRegion,
          ProgrammingState.recoveryRequired,
        ),
        (
          FaultKind.linkLossBeforeBytes,
          BackendStep.writeBlock,
          ProgrammingState.recoveryRequired,
        ),
        (
          FaultKind.linkLossAfterPartialBytes,
          BackendStep.eraseRegion,
          ProgrammingState.outcomeUnknown,
        ),
        (
          FaultKind.linkLossAfterPartialBytes,
          BackendStep.writeBlock,
          ProgrammingState.outcomeUnknown,
        ),
        (
          FaultKind.linkLossAfterAcceptanceBeforeReply,
          BackendStep.enterProgramming,
          ProgrammingState.outcomeUnknown,
        ),
        (
          FaultKind.linkLossAfterAcceptanceBeforeReply,
          BackendStep.eraseRegion,
          ProgrammingState.outcomeUnknown,
        ),
        (
          FaultKind.linkLossAfterAcceptanceBeforeReply,
          BackendStep.writeBlock,
          ProgrammingState.outcomeUnknown,
        ),
        (
          FaultKind.negativeResponse,
          BackendStep.enterProgramming,
          ProgrammingState.outcomeUnknown,
        ),
        (
          FaultKind.negativeResponse,
          BackendStep.eraseRegion,
          ProgrammingState.outcomeUnknown,
        ),
        (
          FaultKind.negativeResponse,
          BackendStep.writeBlock,
          ProgrammingState.outcomeUnknown,
        ),
        (
          FaultKind.negativeResponse,
          BackendStep.leaveProgramming,
          ProgrammingState.outcomeUnknown,
        ),
        (
          FaultKind.missingResponse,
          BackendStep.enterProgramming,
          ProgrammingState.outcomeUnknown,
        ),
        (
          FaultKind.missingResponse,
          BackendStep.eraseRegion,
          ProgrammingState.outcomeUnknown,
        ),
        (
          FaultKind.missingResponse,
          BackendStep.writeBlock,
          ProgrammingState.outcomeUnknown,
        ),
        (
          FaultKind.missingResponse,
          BackendStep.verifyRegion,
          ProgrammingState.outcomeUnknown,
        ),
        (
          FaultKind.missingResponse,
          BackendStep.leaveProgramming,
          ProgrammingState.outcomeUnknown,
        ),
        (
          FaultKind.missingResponse,
          BackendStep.observe,
          ProgrammingState.outcomeUnknown,
        ),
        (
          FaultKind.timeout,
          BackendStep.enterProgramming,
          ProgrammingState.outcomeUnknown,
        ),
        (
          FaultKind.timeout,
          BackendStep.eraseRegion,
          ProgrammingState.outcomeUnknown,
        ),
        (
          FaultKind.timeout,
          BackendStep.writeBlock,
          ProgrammingState.outcomeUnknown,
        ),
        (
          FaultKind.timeout,
          BackendStep.leaveProgramming,
          ProgrammingState.outcomeUnknown,
        ),
        (
          FaultKind.watchdogExpiry,
          BackendStep.eraseRegion,
          ProgrammingState.outcomeUnknown,
        ),
        (
          FaultKind.watchdogExpiry,
          BackendStep.writeBlock,
          ProgrammingState.outcomeUnknown,
        ),
        (
          FaultKind.busError,
          BackendStep.readRegion,
          ProgrammingState.interrupted,
        ),
        (
          FaultKind.busError,
          BackendStep.eraseRegion,
          ProgrammingState.outcomeUnknown,
        ),
        (
          FaultKind.busError,
          BackendStep.writeBlock,
          ProgrammingState.outcomeUnknown,
        ),
        (
          FaultKind.identityChanged,
          BackendStep.identify,
          ProgrammingState.interrupted,
        ),
        (
          FaultKind.identityChanged,
          BackendStep.observe,
          ProgrammingState.recoveryRequired,
        ),
        (
          FaultKind.competingRequest,
          BackendStep.enterProgramming,
          ProgrammingState.interrupted,
        ),
        (
          FaultKind.competingRequest,
          BackendStep.eraseRegion,
          ProgrammingState.recoveryRequired,
        ),
        (
          FaultKind.competingRequest,
          BackendStep.writeBlock,
          ProgrammingState.recoveryRequired,
        ),
        (
          FaultKind.supplyDrop,
          BackendStep.measureSupply,
          ProgrammingState.refused,
        ),
        (
          FaultKind.supplyDrop,
          BackendStep.writeBlock,
          ProgrammingState.outcomeUnknown,
        ),
        (
          FaultKind.corruptedImageBlock,
          BackendStep.writeBlock,
          ProgrammingState.recoveryRequired,
        ),
        (
          FaultKind.verificationMismatch,
          BackendStep.verifyRegion,
          ProgrammingState.recoveryRequired,
        ),
        (
          FaultKind.corruptedReadBlock,
          BackendStep.readRegion,
          ProgrammingState.refused,
        ),
        (
          FaultKind.acknowledgedWithoutEffect,
          BackendStep.eraseRegion,
          ProgrammingState.outcomeUnknown,
        ),
        (
          FaultKind.acknowledgedWithoutEffect,
          BackendStep.writeBlock,
          ProgrammingState.recoveryRequired,
        ),
        // Journal lines: before the backup check, the write-ahead line of the
        // erase, the line after the erase, the line after the write.
        (
          FaultKind.journalStorageFailure,
          BackendStep.enterProgramming,
          ProgrammingState.outcomeUnknown,
        ),
        (
          FaultKind.journalStorageFailure,
          BackendStep.eraseRegion,
          ProgrammingState.outcomeUnknown,
        ),
        (
          FaultKind.journalStorageFailure,
          BackendStep.writeBlock,
          ProgrammingState.outcomeUnknown,
        ),
        (
          FaultKind.journalStorageFailure,
          BackendStep.verifyRegion,
          ProgrammingState.outcomeUnknown,
        ),
      ];

      test('the table offers every fault step the screen offers', () {
        final offered = {
          for (final entry in simulatorFaultSteps.entries)
            for (final step in entry.value) (entry.key, step),
        };
        final tabled = {for (final row in rows) (row.$1, row.$2)};
        final elsewhere = {
          for (final step in simulatorFaultSteps[FaultKind.processDeath]!)
            (FaultKind.processDeath, step),
        };
        expect(offered, {...tabled, ...elsewhere});
      });

      for (final (kind, step, stopped) in rows) {
        test('${kind.name} at ${step.name}', () async {
          await h.ready();
          await h.run(SimulatorRunKind.backup);
          h.controller
            ..selectFault(kind)
            ..selectFaultStep(step);
          expect(h.state.faultKind, kind);
          expect(h.state.faultStep, step);
          await h.run(SimulatorRunKind.programming);
          final state = h.state;
          expect(state.sessionState, stopped);
          expect(
            state.sessionState,
            isNot(ProgrammingState.completedSimulated),
          );
          expect(state.processStopped, isFalse);

          // Nothing more can be made to happen by the screen's controls.
          final mutating = state.oracle!.backendMutatingCalls;
          final counters = state.oracle!.counters;
          await h.controller.start();
          await h.controller.cancel();
          await h.controller.giveConsent(
            granted: true,
            shownBinding: h.controller.consentBinding,
          );
          expect(h.state.oracle!.backendMutatingCalls, mutating);
          expect(h.state.oracle!.counters, counters);

          // Recovery is observation only.
          if (h.state.canObserve) {
            final calls = h.state.oracle!.backendCalls;
            await h.controller.observe();
            expect(h.state.recovery!.status, RecoveryStatus.observed);
            expect(h.state.oracle!.backendCalls, calls + 1);
            expect(h.state.oracle!.backendMutatingCalls, mutating);
            expect(h.state.oracle!.counters, counters);
          }
        });
      }
    },
  );

  test(
    'a process death mid-run leaves only the journal; restart observes',
    () async {
      await h.ready();
      await h.run(SimulatorRunKind.backup);
      h.controller
        ..selectFault(FaultKind.processDeath)
        ..selectFaultStep(BackendStep.writeBlock);
      await h.run(SimulatorRunKind.programming);
      expect(h.state.processStopped, isTrue);
      expect(h.state.snapshot, isNull);
      expect(h.state.canStart, isFalse);
      expect(h.state.canRunPreflight, isFalse);
      expect(h.state.canRestart, isTrue);
      // Five writes of 256 bytes reached the model before the stop.
      expect(h.state.oracle!.counters.writes, 5);
      expect(h.state.oracle!.counters.bytesWritten, 1280);
      expect(journalStates(h.state).last, 'writing');
      final physical = h.state.oracle!.counters;

      await h.controller.restartFromJournal();
      final reentry = h.state.reentry!;
      expect(reentry.status, ReentryStatus.reentered);
      expect(reentry.assessment.kind, RestartKind.outcomeUnknown);
      expect(h.state.sessionState, ProgrammingState.outcomeUnknown);
      expect(
        h.state.snapshot!.stopReason,
        SessionStopReason.restoredFromJournal,
      );
      // Rebuilding sent nothing, and the rebuilt session cannot continue.
      expect(h.state.oracle!.backendCalls, 0);
      expect(h.state.canStart, isFalse);
      expect(h.state.canConsent, isFalse);
      await h.controller.start();
      expect(h.state.oracle!.backendCalls, 0);

      await h.controller.observe();
      expect(h.state.oracle!.backendCalls, 1);
      expect(h.state.oracle!.backendMutatingCalls, 0);
      expect(
        h.state.steps.firstWhere((r) => r.step == BackendStep.observe).requests,
        1,
      );
      expect(h.state.oracle!.counters, physical);
      final recovery = h.state.recovery!;
      expect(recovery.stateAfter, ProgrammingState.recoveryRequired);
      expect(recovery.interruption, InterruptionClass.unknownOutcome);
      // The simulation declares one recipe, for exactly this class.
      expect(
        recovery.guidance!.kind,
        RecoveryGuidanceKind.validatedRecipeAvailable,
      );
      expect(recovery.guidance!.recipeIds, [
        'simulated_recipe_unknown_outcome',
      ]);
      expect(journalStates(h.state).last, 'recovery_required');

      // The backup read before the stop was held in memory and died with
      // the process.
      expect(h.state.backup, isNull);
    },
  );

  test('a restart after a completed run finds nothing to recover', () async {
    await h.ready();
    await h.backupThenProgram();
    expect(h.state.backup, isA<VerifiedBackupRead>());
    await h.controller.restartFromJournal();
    expect(h.state.reentry!.status, ReentryStatus.nothingToRecover);
    expect(h.state.snapshot, isNull);
    expect(h.state.oracle!.backendCalls, 0);
    expect(h.state.backup, isNull);
  });

  test('guidance for a class the profile declares no recipe for', () async {
    await h.ready();
    await h.run(SimulatorRunKind.backup);
    h.controller
      ..selectFault(FaultKind.competingRequest)
      ..selectFaultStep(BackendStep.writeBlock);
    await h.run(SimulatorRunKind.programming);
    await h.controller.observe();
    expect(
      h.state.recovery!.interruption,
      InterruptionClass.programmingInProgress,
    );
    expect(
      h.state.recovery!.guidance!.kind,
      RecoveryGuidanceKind.externalServiceRequired,
    );
    expect(h.state.recovery!.guidance!.recipeIds, isEmpty);
  });

  test(
    'a double confirm and a double start are rejected by the engine',
    () async {
      await h.ready();
      await h.run(SimulatorRunKind.backup);
      h.controller.selectFault(FaultKind.duplicateConfirmTap);
      expect(h.state.faultStep, isNull);
      await h.run(SimulatorRunKind.programming);
      expect(h.state.confirmStatuses, [
        ConfirmStatus.accepted,
        ConfirmStatus.alreadyInFlight,
      ]);
      expect(h.state.startStatuses, [
        StartStatus.ran,
        StartStatus.alreadyInFlight,
      ]);
      expect(h.state.sessionState, ProgrammingState.completedSimulated);
      // One run's worth of requests, exactly.
      expect(h.state.oracle!.backendMutatingCalls, 244);
    },
  );

  group('cancel', () {
    test('before the run it is a clean stop', () async {
      await h.ready();
      await h.controller.runPreflight(SimulatorRunKind.backup);
      expect(h.state.canCancel, isTrue);
      await h.controller.cancel();
      expect(h.state.cancelResult, CancelResult.stopped);
      expect(h.state.sessionState, ProgrammingState.refused);
      expect(h.state.oracle!.backendMutatingCalls, 0);
    });

    test('during the backup check it stops at the next safe point', () async {
      await h.ready();
      await h.run(SimulatorRunKind.backup);
      await h.controller.runPreflight(SimulatorRunKind.programming);
      await h.controller.giveConsent(
        granted: true,
        shownBinding: h.controller.consentBinding,
      );
      h.onLine = () async {
        if (h.state.displayState == ProgrammingState.backingUp) {
          h.onLine = null;
          expect(h.state.canCancel, isTrue);
          await h.controller.cancel();
        }
      };
      await h.controller.start();
      expect(h.state.cancelResult, CancelResult.stopRequested);
      expect(h.state.sessionState, ProgrammingState.refused);
      expect(
        h.state.snapshot!.stopReason,
        SessionStopReason.cancelledByOperator,
      );
      expect(h.state.oracle!.counters.erases, 0);
    });

    test('from the erase on it is refused and changes nothing', () async {
      await h.ready();
      await h.run(SimulatorRunKind.backup);
      await h.controller.runPreflight(SimulatorRunKind.programming);
      await h.controller.giveConsent(
        granted: true,
        shownBinding: h.controller.consentBinding,
      );
      final seenCancelable = <bool>[];
      h.onLine = () async {
        if (h.state.displayState == ProgrammingState.writing) {
          h.onLine = null;
          seenCancelable.add(h.state.canCancel);
          // The screen disables the button; called anyway, the engine
          // refuses.
          await h.controller.cancel();
        }
      };
      await h.controller.start();
      expect(seenCancelable, [false]);
      expect(
        h.state.cancelResult,
        CancelResult.cancelNotAvailableInDestructivePhase,
      );
      expect(h.state.sessionState, ProgrammingState.completedSimulated);
      expect(h.state.oracle!.backendMutatingCalls, 244);
      expect(h.state.canCancel, isFalse);
    });
  });

  for (final prepared in [false, true]) {
    test('editing a preflighted image retires consent (prepared=$prepared)', () async {
      await h.ready();
      await h.run(SimulatorRunKind.backup);
      await h.controller.runPreflight(SimulatorRunKind.programming);
      final shown = h.controller.consentBinding!;
      expect(shown.imageSha256, editedSha);
      if (prepared) {
        await h.controller.giveConsent(granted: true, shownBinding: shown);
      }
      h.controller.setInput(SimulatorInput.checksumMismatch, failing: true);
      expect(h.state.inputs, contains(SimulatorInput.checksumMismatch));
      expect(h.state.preflight, isNull);
      expect(h.state.canConsent, isFalse);
      expect(h.state.canStart, isFalse);
      expect(h.controller.consentBinding, isNull);
      await h.controller.giveConsent(granted: true, shownBinding: shown);
      await h.controller.start();
      await pumpEventQueue();
      expect(h.state.oracle!.backendMutatingCalls, 0);
      expect(h.state.canRunPreflight, isTrue);
      await h.controller.runPreflight(SimulatorRunKind.programming);
      expect(h.state.preflight!.blockers, contains(PreflightBlocker.checksumNotOk));
    });
  }

  test('consent requires the binding captured for this dialog', () async {
    await h.ready();
    await h.controller.runPreflight(SimulatorRunKind.backup);
    final previous = h.controller.consentBinding!;
    await h.controller.cancel();
    await h.controller.runPreflight(SimulatorRunKind.backup);
    await h.controller.giveConsent(granted: true, shownBinding: previous);
    await h.controller.giveConsent(granted: true, shownBinding: null);
    expect(h.state.sessionState, ProgrammingState.awaitingAuthorization);
    expect(h.state.oracle!.backendMutatingCalls, 0);
  });

  test('declined consent issues nothing and sends nothing', () async {
    await h.ready();
    await h.controller.runPreflight(SimulatorRunKind.backup);
    await h.controller.giveConsent(
      granted: false,
      shownBinding: h.controller.consentBinding,
    );
    expect(h.state.confirmStatuses, [ConfirmStatus.stoppedByOperator]);
    expect(h.state.sessionState, ProgrammingState.refused);
    expect(h.state.snapshot!.stopReason, SessionStopReason.consentDenied);
    expect(h.state.oracle!.backendMutatingCalls, 0);
  });

  test('reset starts over with an untouched model ECU', () async {
    await h.ready();
    await h.backupThenProgram();
    h.controller.setInput(SimulatorInput.storageLow, failing: true);
    await h.controller.reset();
    expect(h.state.journal, isEmpty);
    expect(h.state.inputs, isEmpty);
    expect(h.state.backup, isNull);
    expect(h.state.snapshot, isNull);
    expect(h.state.oracle!.flashSha256, originalSha);
    expect(h.state.oracle!.counters.writes, 0);
  });

  test('setup cannot change while a run is open', () async {
    await h.ready();
    await h.controller.runPreflight(SimulatorRunKind.backup);
    await h.controller.giveConsent(
      granted: true,
      shownBinding: h.controller.consentBinding,
    );
    expect(h.state.sessionState, ProgrammingState.prepared);
    h.onLine = () async {
      h.onLine = null;
      expect(h.state.canEditSetup, isFalse);
      h.controller.setInput(SimulatorInput.storageLow, failing: true);
      h.controller.selectFault(FaultKind.timeout);
    };
    await h.controller.start();
    expect(h.state.inputs, isEmpty);
    expect(h.state.faultKind, isNull);
  });

  test('the pacer is awaited between phases', () async {
    await h.ready();
    final release = Completer<void>();
    var paused = 0;
    h.onLine = () async {
      paused++;
      if (paused == 1) await release.future;
    };
    final run = h.controller.runPreflight(SimulatorRunKind.backup);
    await pumpEventQueue();
    // Held at the first journal line: the screen shows the run in flight.
    expect(h.state.running, isTrue);
    expect(h.state.displayState, ProgrammingState.awaitingAuthorization);
    release.complete();
    await run;
    expect(h.state.running, isFalse);
  });
}
