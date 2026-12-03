import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/flash/programming_backend.dart';
import 'package:torque_obd/ecu_studio/flash/programming_journal.dart';
import 'package:torque_obd/ecu_studio/flash/programming_session.dart';
import 'package:torque_obd/ecu_studio/flash/programming_state.dart';
import 'package:torque_obd/ecu_studio/flash/simulation/file_journal_store.dart';
import 'package:torque_obd/ecu_studio/flash/simulation/in_memory_journal_store.dart';
import 'package:torque_obd/ecu_studio/flash/simulation/simulated_backend.dart';
import 'package:torque_obd/state/ecu_studio/simulator_world.dart';

import 'support/simulator_harness.dart';

Future<void> _runFault(
  SimulatorHarness h,
  FaultKind kind,
  BackendStep? step,
) async {
  await h.ready();
  await h.run(SimulatorRunKind.backup);
  h.controller.selectFault(kind);
  if (step != null) h.controller.selectFaultStep(step);
  expect((h.state.faultKind, h.state.faultStep), (kind, step));
  await h.run(SimulatorRunKind.programming);
}

void main() {
  test(
    'supplyDrop at writeBlock offers archive after relaunch and Observe',
    () async {
      final support = await Directory.systemTemp.createTemp('simulator-supply-drop-');
      addTearDown(() => support.delete(recursive: true));
      final first = SimulatorHarness(store: FileJournalStore(support));
      late final String sessionId;
      try {
        await _runFault(first, FaultKind.supplyDrop, BackendStep.writeBlock);
        expect(first.state.sessionState, ProgrammingState.outcomeUnknown);
        sessionId = first.state.sessionId!;
      } finally {
        first.dispose();
      }

      final fresh = SimulatorHarness(store: FileJournalStore(support));
      addTearDown(fresh.dispose);
      await fresh.ready();
      expect(fresh.state.sessionId, sessionId);
      expect(fresh.state.canObserve, isTrue);
      expect(fresh.state.recovery, isNull);
      expect(fresh.state.archiveBoundary, isNull);
      await fresh.controller.observe();
      final after = fresh.state;
      final recovery = after.recovery!;
      expect(after.reentry!.status, ReentryStatus.reentered);
      expect(after.reentry!.assessment.needsObservation, isTrue);
      expect(recovery.status, RecoveryStatus.observed);
      expect(recovery.observation!.status, BackendQueryStatus.noAnswer);
      expect(recovery.guidance!.kind, RecoveryGuidanceKind.externalServiceRequired);
      expect(recovery.guidance!.recipeIds, isEmpty);
      expect(recovery.resolved, isFalse);
      expect(after.canApplyRecipe, isFalse);
      expect(after.canRecoverJournal, isFalse);
      expect(
        after.archiveBoundary,
        isNotNull,
        reason: 'the unanswered model needs an archive offer',
      );
      expect(after.archiveBoundary!.sessionId, sessionId);
    },
  );

  test(
    'every simulator fault has exactly one recovery outcome after restart',
    () async {
      final failures = <String>[];
      var checked = 0;

      Future<void> checkPath(
        FaultKind kind,
        BackendStep? step, {
        required bool cold,
        required bool observeFirst,
      }) async {
        final path = '${kind.name}@${step?.name ?? 'no step'} '
            '${observeFirst ? 'observe then ' : ''}${cold ? 'relaunch' : 'restart'}';
        final store = InMemoryJournalStore.unprovisioned();
        var h = SimulatorHarness(store: store);
        try {
          await _runFault(h, kind, step);
          if (observeFirst) {
            if (!h.state.canObserve) return;
            await h.controller.observe();
          }
          final before = h.state;
          if (cold) {
            h.dispose();
            h = SimulatorHarness(store: store);
            await h.ready();
          } else {
            expect(before.canRestart, isTrue, reason: path);
            await h.controller.restartFromJournal();
          }
          final reopened = h.state;
          if (reopened.canObserve) {
            await h.controller.observe();
            expect(h.state.recovery?.status, RecoveryStatus.observed, reason: path);
          } else {
            expect(
              reopened.reentry?.assessment.kind,
              RestartKind.priorSessionClosed,
              reason: path,
            );
          }

          final after = h.state;
          final journal = await ProgrammingJournal(store).assessRestart();
          final outcomes = [
            if (journal.kind == RestartKind.priorSessionClosed) 'resolved',
            if (after.canApplyRecipe) 'recipe',
            if (after.archiveBoundary != null) 'archive',
          ];
          checked++;
          if (outcomes.length != 1) failures.add('$path -> $outcomes');
          for (final view in [before, reopened, after]) {
            if (view.archiveBoundary == null) continue;
            expect(view.canRecoverJournal, isFalse, reason: path);
            expect(view.canApplyRecipe, isFalse, reason: path);
            expect(
              outcomes,
              ['archive'],
              reason: '$path offered archive ahead of recovery',
            );
          }
          if (after.canApplyRecipe) {
            await h.controller.applySimulatedRecipe();
            expect(h.state.recipeApplied, isTrue, reason: path);
            expect(h.state.archiveBoundary, isNull, reason: path);
            await h.controller.observe();
            expect(h.state.recovery?.resolved, isTrue, reason: path);
            expect(
              h.state.journal.last.record?.resolution,
              RecoveryResolution.observed,
              reason: path,
            );
            expect(h.state.archiveBoundary, isNull, reason: path);
          }
        } finally {
          h.dispose();
        }
      }

      for (final kind in FaultKind.values) {
        final steps = simulatorFaultSteps[kind]!;
        for (final step in steps.isEmpty ? const <BackendStep?>[null] : steps) {
          for (final cold in [false, true]) {
            for (final observeFirst in [false, true]) {
              await checkPath(kind, step, cold: cold, observeFirst: observeFirst);
            }
          }
        }
      }
      expect(
        failures,
        isEmpty,
        reason: 'Each of $checked restart paths must have one outcome.',
      );
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
