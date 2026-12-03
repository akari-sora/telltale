library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/flash/programming_backend.dart';
import 'package:torque_obd/ecu_studio/flash/programming_journal.dart';
import 'package:torque_obd/ecu_studio/flash/programming_requirements.dart';
import 'package:torque_obd/ecu_studio/flash/programming_session.dart';
import 'package:torque_obd/ecu_studio/flash/programming_state.dart';
import 'package:torque_obd/ecu_studio/flash/simulation/file_journal_store.dart';
import 'package:torque_obd/ecu_studio/flash/simulation/simulated_history_archive.dart';
import 'package:torque_obd/ecu_studio/flash/simulation/simulated_backend.dart';
import 'package:torque_obd/state/ecu_studio/simulator_world.dart';

import 'package:torque_obd/ui/screens/ecu_studio/simulator/ecu_studio_simulator_screen.dart';

import '../../../support/localized_app.dart';
import 'support/simulator_harness.dart';

class _AuditFlushFailure extends Fake implements File {
  _AuditFlushFailure(this.file);
  final File file;
  @override
  String get path => file.path;
  @override
  Future<RandomAccessFile> open({FileMode mode = FileMode.read}) async {
    final handle = await file.open(mode: mode);
    return mode == FileMode.append ? _UnflushedAudit(handle) : handle;
  }
}

class _UnflushedAudit extends Fake implements RandomAccessFile {
  _UnflushedAudit(this.handle);
  final RandomAccessFile handle;
  @override
  Future<int> length() => handle.length();
  @override
  Future<RandomAccessFile> setPosition(int position) => handle.setPosition(position);
  @override
  Future<int> readByte() => handle.readByte();
  @override
  Future<RandomAccessFile> writeFrom(List<int> buffer, [int start = 0, int? end]) =>
      handle.writeFrom(buffer, start, end);
  @override
  Future<RandomAccessFile> flush() => throw const FileSystemException('operator record fsync failed');
  @override
  Future<void> close() => handle.close();
}

void main() {
  late Directory support;
  setUp(
    () async =>
        support = await Directory.systemTemp.createTemp('simulator-relaunch-'),
  );
  tearDown(() => support.delete(recursive: true));

  test(
    'prepared is durable before the in-memory transition can finish',
    () async {
      final h = SimulatorHarness(store: FileJournalStore(support));
      addTearDown(h.dispose);
      await h.ready();
      await h.controller.runPreflight(SimulatorRunKind.backup);
      RestartAssessment? atCrash;
      h.onLine = () async {
        expect(h.state.sessionState, ProgrammingState.awaitingAuthorization);
        expect(h.state.displayState, ProgrammingState.prepared);
        atCrash = await ProgrammingJournal(FileJournalStore(support))
            .assessRestart();
      };
      await h.controller.giveConsent(
        granted: true,
        shownBinding: h.controller.consentBinding,
      );
      expect(atCrash?.kind, RestartKind.outcomeUnknown);
      expect(atCrash?.lastRecord?.state, ProgrammingState.prepared);
      expect(h.state.oracle!.backendMutatingCalls, 0);
    },
  );

  test('pausing during the first block write leaves its journal unresolved', () async {
    final lifecycle = TestWidgetsFlutterBinding.ensureInitialized().handleAppLifecycleStateChanged;
    var pauseOnCheckpoint = false;
    final store = FileJournalStore(support, renameFile: (staged, path) async {
      final file = await staged.rename(path);
      if (pauseOnCheckpoint && path.endsWith('/model.json')) {
        pauseOnCheckpoint = false;
        lifecycle(AppLifecycleState.inactive);
        lifecycle(AppLifecycleState.hidden);
        lifecycle(AppLifecycleState.paused);
      }
      return file;
    });
    final h = SimulatorHarness(store: store);
    addTearDown(h.dispose);
    await h.ready();
    await h.run(SimulatorRunKind.backup);
    late int callsBeforeWrites;
    late RestartAssessment openWrite;
    h.onLine = () async {
      if (h.state.displayState != ProgrammingState.writing) return;
      h.onLine = null;
      callsBeforeWrites = h.state.oracle!.backendCalls;
      openWrite = await ProgrammingJournal(store).assessRestart();
      pauseOnCheckpoint = true;
    };
    await h.run(SimulatorRunKind.programming);
    final stopped = h.state;
    final lines = (await store.readAll()).lines;
    final journal = await ProgrammingJournal(FileJournalStore(support)).assessRestart();

    lifecycle(AppLifecycleState.hidden);
    lifecycle(AppLifecycleState.inactive);
    lifecycle(AppLifecycleState.resumed);
    await h.container.pump();

    expect(stopped.snapshot!.stopReason, SessionStopReason.lifecycleEpochChanged);
    expect(stopped.oracle!.counters.writes, 1);
    expect(stopped.oracle!.backendCalls, callsBeforeWrites + 1);
    expect(openWrite.kind, RestartKind.outcomeUnknown);
    expect(openWrite.lastRecord!.state, ProgrammingState.writing);
    expect(journal.lastRecord!.sessionId, stopped.sessionId);
    expect(journal.lastRecord!.state, ProgrammingState.recoveryRequired);
    expect(journal.lastRecord!.interruption, InterruptionClass.programmingInProgress);
    expect(journal.lastRecord!.resolution, isNull);
    expect(journal.needsObservation, isTrue);
    expect(h.state.running, isFalse);
    expect(h.state.canStart, isFalse);
    expect(h.state.oracle!.backendCalls, callsBeforeWrites + 1);
    expect((await store.readAll()).lines, lines);
  });

  Future<String> interruptWrite() async {
    final process = SimulatorHarness(store: FileJournalStore(support));
    try {
      await process.ready();
      await process.run(SimulatorRunKind.backup);
      process.controller.selectFault(FaultKind.processDeath);
      process.controller.selectFaultStep(BackendStep.writeBlock);
      await process.run(SimulatorRunKind.programming);
      expect(process.state.processStopped, isTrue);
      final ecu = process.state.oracle!;
      expect(ecu.counters.writes, 5);
      expect(ecu.inProgrammingMode, isTrue);
      expect(ecu.flashHoldsOriginal, isFalse);
      expect(process.state.journal.last.record!.state, ProgrammingState.writing);
      return ecu.flashSha256;
    } finally {
      process.dispose();
    }
  }

  Future<void> strandSession(SimulatorHarness h) async {
    await h.ready();
    await h.run(SimulatorRunKind.backup);
    h.controller
      ..selectFault(FaultKind.linkLossBeforeBytes)
      ..selectFaultStep(BackendStep.eraseRegion);
    await h.run(SimulatorRunKind.programming);
    await h.controller.observe();
    expect(h.state.recovery!.resolved, isFalse);
    expect(h.state.canApplyRecipe, isFalse);
  }

  test('no archive entry or checkpoint move precedes the operator record flush', () async {
    final store = FileJournalStore(support);
    final h = SimulatorHarness(store: store);
    addTearDown(h.dispose);
    await strandSession(h);
    final boundary = h.state.archiveBoundary!;
    final lines = (await store.readAll()).lines;
    final model = await store.readModel();
    final receipt = SimulatedHistoryArchive(boundary.sessionId, boundary.sequence, DateTime.utc(2026));
    final dir = Directory.fromUri(support.uri.resolve('ecu-studio-simulator/'));
    final journal = File.fromUri(dir.uri.resolve('journal.jsonl'));
    final parent = Zone.current;
    await IOOverrides.runZoned(() async {
      await expectLater(store.archiveSimulator(lines, model, receipt), throwsA(isA<FileSystemException>()));
      // Even if the flush failure left a readable line, replay has to flush it too.
      await expectLater(store.readSnapshot(), throwsA(isA<FileSystemException>()));
    }, createFile: (path) {
      final file = parent.run(() => File(path));
      return path == journal.path ? _AuditFlushFailure(file) : file;
    });
    expect(await store.readModel(), model);
    expect(await journal.exists(), isTrue);
    expect(dir.listSync().whereType<Directory>(), isEmpty);
  });

  for (final checkpoint in [true, false]) {
    test('a targetless legacy session uses its available recovery (checkpoint=$checkpoint)', () async {
      final store = FileJournalStore(support);
      final first = SimulatorHarness(store: store);
      await first.ready();
      await first.controller.runPreflight(SimulatorRunKind.backup);
      await first.controller.giveConsent(granted: true, shownBinding: first.controller.consentBinding);
      first.dispose();
      final current = await store.readAll();
      final legacy = current.lines.map((line) {
        final fields = jsonDecode(line) as Map<String, Object?>;
        fields['schema_version'] = 1;
        fields.remove('target');
        fields.remove('interruption');
        fields.remove('resolution');
        return jsonEncode(fields);
      }).toList();
      expect(await store.replace(current, legacy), isTrue);
      if (!checkpoint) {
        await File.fromUri(support.uri.resolve('ecu-studio-simulator/model.json')).delete();
      }
      final fresh = SimulatorHarness(store: FileJournalStore(support));
      addTearDown(fresh.dispose);
      await fresh.ready();
      final shown = fresh.state;
      expect(shown.canRecoverJournal, checkpoint);
      expect(shown.archiveBoundary != null, !checkpoint);
      await fresh.controller.archiveSimulatedHistory(shown);
      if (checkpoint) {
        expect((await store.readAll()).lines, legacy);
        await fresh.controller.observe();
        expect(fresh.state.recovery?.observation?.status, BackendQueryStatus.answered);
        expect(fresh.state.canRecoverJournal, isTrue);
        expect(fresh.state.archiveBoundary, isNull);
        await fresh.controller.recoverJournal();
        expect(fresh.state.journal.single.record!.resolution, RecoveryResolution.storeLoss);
      } else {
        expect((await store.readAll()).lines, isEmpty);
        expect(fresh.state.canRunPreflight, isTrue);
      }
    });
  }

  for (final changed in ['journal', 'checkpoint']) {
    test('an archive confirmation loses to an intervening $changed write', () async {
      final store = FileJournalStore(support);
      final h = SimulatorHarness(store: store);
      addTearDown(h.dispose);
      await strandSession(h);
      final shown = h.state;
      expect(shown.archiveBoundary, isNotNull);
      final other = FileJournalStore(support);
      if (changed == 'journal') {
        await other.append('later evidence');
      } else {
        await other.saveModel(await other.readModel(), 'later checkpoint');
      }
      final expected = await other.readAll();
      final model = await other.readModel();
      await h.controller.archiveSimulatedHistory(shown);
      expect(h.state.archiveFailed, isTrue);
      expect(h.state.sessionId, shown.sessionId);
      expect(h.state.oracle!.counters, shown.oracle!.counters);
      expect((await other.readAll()).lines, expected.lines);
      expect(await other.readModel(), model);
      final dir = Directory.fromUri(support.uri.resolve('ecu-studio-simulator/'));
      expect(dir.listSync().whereType<Directory>(), isEmpty);
    });
  }

  for (final stopAt in ['before checkpoint move', 'after journal move', 'before final rename', 'finish']) {
    test('operator archive survives a stop $stopAt and keeps unrelated files', () async {
      final active = Directory.fromUri(support.uri.resolve('ecu-studio-simulator/'));
      final liveJournal = File.fromUri(active.uri.resolve('journal.jsonl'));
      var archiving = false;
      var witnessedReceipt = false;
      var stopped = false;
      final first = SimulatorHarness(store: FileJournalStore(support, renameFile: (from, to) async {
        if (stopped) throw const FileSystemException('process stopped');
        if (archiving && to.contains('/archive-')) {
          if (from.path.endsWith('/model.json')) {
            final record = jsonDecode((await liveJournal.readAsLines()).last) as Map;
            expect(record['event'], 'operator_archived_simulated_history');
            expect(record['simulated'], isTrue);
            witnessedReceipt = true;
            if (stopAt == 'before checkpoint move') {
              stopped = true;
              throw const FileSystemException('process stopped');
            }
          }
          if (stopAt == 'after journal move' && to.endsWith('/journal.pending')) {
            await from.rename(to);
            stopped = true;
            throw const FileSystemException('process stopped');
          }
          if (stopAt == 'before final rename' && to.endsWith('/journal.jsonl')) {
            stopped = true;
            throw const FileSystemException('process stopped');
          }
        }
        return from.rename(to);
      }));
      await strandSession(first);
      final shown = first.state;
      final before = await liveJournal.readAsLines();
      final boundary = shown.journal.last.record!;
      final checkpoint = await File.fromUri(active.uri.resolve('model.json')).readAsBytes();
      final outsider = File.fromUri(support.uri.resolve('unrelated-telltale-data'))..writeAsStringSync('keep me');
      final neighbour = File.fromUri(active.uri.resolve('other.data'))..writeAsStringSync('also keep me');
      final recipes = File.fromUri(active.uri.resolve('recipes.jsonl'))..writeAsStringSync('previous simulated recipe\n');
      archiving = true;
      try {
        await first.controller.archiveSimulatedHistory(shown);
      } finally {
        first.dispose();
      }
      expect(witnessedReceipt, isTrue);
      expect(stopped, stopAt != 'finish');
      final fresh = SimulatorHarness(store: FileJournalStore(support));
      addTearDown(fresh.dispose);
      await fresh.ready();
      expect(fresh.state.canRunPreflight, isTrue);
      expect(fresh.state.journal, isEmpty);
      expect(fresh.state.oracle!.flashHoldsOriginal, isTrue);
      expect(await File.fromUri(active.uri.resolve('model.json')).exists(), isFalse);
      expect(await recipes.exists(), isFalse);
      final archive = active.listSync().whereType<Directory>().single;
      expect(archive.path.split('/').last, startsWith('archive-2026-01-01'));
      final archived = await File.fromUri(archive.uri.resolve('journal.jsonl')).readAsLines();
      expect(archived.take(before.length), before);
      expect(archived, hasLength(before.length + 1));
      expect(jsonDecode(archived.last), {
        'event': 'operator_archived_simulated_history', 'simulated': true,
        'session_id': boundary.sessionId, 'after_sequence': boundary.sequence,
        'archived_at': '2026-01-01T12:00:00.000Z',
      });
      expect(await File.fromUri(archive.uri.resolve('model.json')).readAsBytes(), checkpoint);
      expect(await File.fromUri(archive.uri.resolve('recipes.jsonl')).readAsString(), 'previous simulated recipe\n');
      expect(await outsider.readAsString(), 'keep me');
      expect(await neighbour.readAsString(), 'also keep me');
      await fresh.run(SimulatorRunKind.backup);
      expect(fresh.state.sessionState, ProgrammingState.completedSimulated);
      await fresh.controller.reset();
      expect(await File.fromUri(archive.uri.resolve('journal.jsonl')).readAsLines(), archived);
      await liveJournal.delete();
      final lost = await FileJournalStore(support).readAll();
      expect(lost.exists, isFalse, reason: 'a finished archive cannot reprovision a later loss');
    });
  }

  test('RV1–RV3 keep interrupted flash unresolved across observations and relaunches', () async {
    final interrupted = await interruptWrite();
    final fresh = SimulatorHarness(store: FileJournalStore(support));
    addTearDown(fresh.dispose);
    await fresh.ready();
    expect(fresh.state.reentry!.assessment.kind, RestartKind.outcomeUnknown);
    expect(fresh.state.sessionState, ProgrammingState.outcomeUnknown);
    expect(fresh.state.journal.last.record!.state, ProgrammingState.writing);
    expect(fresh.state.archiveBoundary, isNull);
    await fresh.controller.archiveSimulatedHistory(fresh.state);
    expect(fresh.controller.consentBinding, isNull);
    expect(fresh.state.backup, isNull);
    expect(fresh.state.canStart, isFalse);
    await fresh.controller.start();
    await fresh.controller.reset();
    expect(fresh.state.sessionState, ProgrammingState.outcomeUnknown);
    expect(fresh.state.oracle!.backendCalls, 0);
    expect(fresh.state.oracle!.flashSha256, interrupted);
    expect(fresh.state.oracle!.inProgrammingMode, isTrue);
    await fresh.controller.observe();
    expect(fresh.state.archiveBoundary, isNull);
    expect(fresh.state.recovery!.resolved, isFalse,
        reason: 'RV2 observed the five-write model');
    expect(fresh.state.oracle!.flashSha256, interrupted);
    expect(fresh.state.recovery!.observation!.inProgrammingMode, isTrue);
    expect(fresh.state.journal.last.record!.resolution, isNull);
    expect(fresh.state.canRunPreflight, isFalse);

    final next = SimulatorHarness(store: FileJournalStore(support));
    try {
      await next.ready();
      expect(next.state.reentry!.assessment.needsObservation, isTrue);
      expect(next.state.oracle!.backendCalls, 0);
      expect(next.state.oracle!.flashSha256, interrupted);
      expect(next.state.canReset, isFalse);
      await next.controller.observe();
      expect(next.state.recovery!.resolved, isFalse);
      await next.controller.applySimulatedRecipe();
      expect(next.state.oracle!.flashHoldsOriginal, isTrue);
      expect(next.state.oracle!.inProgrammingMode, isFalse);
      expect(next.state.journal.last.record!.resolution, isNull);
    } finally {
      next.dispose();
    }

    final applied = SimulatorHarness(store: FileJournalStore(support));
    addTearDown(applied.dispose);
    await applied.ready();
    expect(applied.state.reentry!.assessment.needsObservation, isTrue);
    expect(applied.state.oracle!.flashHoldsOriginal, isTrue);
    expect(applied.state.oracle!.backendCalls, 0);
    expect(applied.state.archiveBoundary, isNull);
    await applied.controller.observe();
    expect(applied.state.recovery!.resolved, isTrue);
    expect(applied.state.journal.last.record!.resolution, RecoveryResolution.observed);

    final closed = SimulatorHarness(store: FileJournalStore(support));
    addTearDown(closed.dispose);
    await closed.ready();
    expect(closed.state.reentry!.assessment.kind, RestartKind.priorSessionClosed);
    expect(closed.state.oracle!.backendCalls, 0);
    expect(closed.state.archiveBoundary, isNull);
  });


  testWidgets('a lost journal folder blocks the simulator until explicit restoration', (tester) async {
    final dir = Directory.fromUri(support.uri.resolve('ecu-studio-simulator/'));
    late Directory saved;
    late SimulatorHarness fresh;
    late String digest;
    await tester.runAsync(() async {
      digest = await interruptWrite();
      saved = await dir.rename('${support.path}/saved');
      fresh = SimulatorHarness(store: FileJournalStore(support));
      await fresh.ready();
    });
    addTearDown(fresh.dispose);
    tester.view.physicalSize = const Size(480, 30000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: fresh.container,
      child: localizedMaterialApp(home: const EcuStudioSimulatorScreen(), locale: const Locale('en')),
    ));
    await tester.pumpAndSettle();
    expect(find.textContaining('simulation journal folder is missing'), findsOneWidget);
    expect(find.byKey(const Key('ecu_studio_sim_journal_empty')), findsNothing);
    expect(fresh.state.canRunPreflight, isFalse);
    expect(fresh.state.canReset, isFalse);
    expect(fresh.state.oracle, isNull);
    await tester.runAsync(() async {
      await saved.rename(dir.path);
      expect(fresh.state.canRunPreflight, isFalse);
      await fresh.controller.restartFromJournal();
    });
    await tester.pumpAndSettle();
    expect(fresh.state.oracle!.flashSha256, digest);
    expect(fresh.state.reentry!.assessment.needsObservation, isTrue);
    expect(fresh.state.oracle!.backendCalls, 0);
    expect(fresh.state.canRunPreflight, isFalse);
  });

  test('missing file recovery requires an explicit observation of the saved model', () async {
    final first = SimulatorHarness(store: FileJournalStore(support));
    await first.ready();
    await first.run(SimulatorRunKind.backup);
    first.dispose();
    await File.fromUri(support.uri.resolve('ecu-studio-simulator/journal.jsonl')).delete();
    final fresh = SimulatorHarness(store: FileJournalStore(support));
    addTearDown(fresh.dispose);
    await fresh.ready();
    expect(fresh.state.canRunPreflight, isFalse);
    expect(fresh.state.canReset, isFalse);
    expect(fresh.state.canRecoverJournal, isTrue);
    expect(fresh.state.oracle!.backendCalls, 0);
    await fresh.controller.recoverJournal();
    expect(fresh.state.journal.single.record!.resolution, RecoveryResolution.storeLoss);
    expect(fresh.state.canRunPreflight, isTrue);
  });

  test('the simulated recipe is journaled before its model change and never replayed', () async {
    final interrupted = await interruptWrite();
    var applying = false;
    var sawReceipt = false;
    late JournalRecord boundary;
    final fresh = SimulatorHarness(store: FileJournalStore(support,
      renameFile: (staged, path) async {
        if (applying && File(path).uri.pathSegments.last == 'model.json') {
          final audit = File.fromUri(support.uri.resolve('ecu-studio-simulator/recipes.jsonl'));
          expect(jsonDecode((await audit.readAsLines()).single), {
            'simulated': true,
            'session_id': boundary.sessionId,
            'after_sequence': boundary.sequence,
            'requested_recipe': SimulatorWorld.simulatedRecipeId,
          });
          sawReceipt = true;
          throw FileSystemException('interrupted before installing model', path);
        }
        return staged.rename(path);
      },
    ));
    addTearDown(fresh.dispose);
    await fresh.ready();
    await fresh.controller.observe();
    boundary = fresh.state.journal.last.record!;
    applying = true;
    await fresh.controller.applySimulatedRecipe();
    expect(sawReceipt, isTrue);
    expect(fresh.state.oracle!.flashSha256, interrupted);
    final next = SimulatorHarness(store: FileJournalStore(support));
    addTearDown(next.dispose);
    await next.ready();
    expect(next.state.oracle!.backendCalls, 0);
    await next.controller.observe();
    expect(next.state.oracle!.flashSha256, interrupted);
    expect(next.state.recovery!.resolved, isFalse);
  });

  for (final damage in ['missing', 'corrupt', 'oversized', 'missing after torn append']) {
    test('checkpoint damage ($damage) requires explicit reconstruction', () async {
      await interruptWrite();
      final saved = File.fromUri(support.uri.resolve('ecu-studio-simulator/model.json'));
      if (damage.startsWith('missing')) {
        await saved.delete();
        if (damage == 'missing after torn append') {
          final history = File.fromUri(support.uri.resolve('ecu-studio-simulator/journal.jsonl'));
          await history.writeAsString('{"torn":', mode: FileMode.append, flush: true);
        }
      } else if (damage == 'oversized') {
        await saved.writeAsBytes(List.filled(260 * 1024, 0), flush: true);
      } else {
        await saved.writeAsString('{"torn":', flush: true);
      }
      final h = SimulatorHarness(store: FileJournalStore(support));
      addTearDown(h.dispose);
      await h.ready();
      expect(h.state.sessionState, ProgrammingState.outcomeUnknown);
      expect(h.state.oracle, isNull);
      expect(h.state.canObserve, isFalse);
      await h.controller.observe();
      final lastKnown = h.state.reentry!.assessment.lastRecord!;
      expect(lastKnown.state, ProgrammingState.writing);
      expect(lastKnown.resolution, isNull);
      expect(h.state.canApplyRecipe, isTrue);
      expect(h.state.archiveBoundary, isNull);
      await h.controller.applySimulatedRecipe();
      expect(h.state.oracle!.flashHoldsOriginal, isTrue);
      expect(h.state.reentry!.assessment.needsObservation, isTrue);
      await h.controller.observe();
      expect(h.state.recovery!.resolved, isTrue);
    });
  }

  test('a clean prepared model still requires the explicit recipe after relaunch', () async {
    final h = SimulatorHarness(store: FileJournalStore(support));
    await h.ready();
    await h.controller.runPreflight(SimulatorRunKind.backup);
    await h.controller.giveConsent(granted: true, shownBinding: h.controller.consentBinding);
    h.dispose();
    final next = SimulatorHarness(store: FileJournalStore(support));
    addTearDown(next.dispose);
    await next.ready();
    expect(next.state.oracle!.flashHoldsOriginal, isTrue);
    await next.controller.observe();
    expect(next.state.recovery!.observation!.inProgrammingMode, isFalse);
    expect(next.state.recovery!.resolved, isFalse);
    expect(next.state.journal.last.record!.resolution, isNull);
    await next.controller.applySimulatedRecipe();
    await next.controller.observe();
    expect(next.state.recovery!.resolved, isTrue);
  });
}
