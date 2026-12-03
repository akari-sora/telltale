import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:torque_obd/ecu_studio/flash/programming_journal.dart';
import 'package:torque_obd/ecu_studio/flash/programming_session.dart';
import 'package:torque_obd/ecu_studio/flash/programming_state.dart';
import 'package:torque_obd/ecu_studio/flash/simulation/model_checkpoint.dart';
import 'package:torque_obd/ecu_studio/flash/simulation/in_memory_journal_store.dart';
import 'package:torque_obd/state/ecu_studio/simulator_controller.dart';
import 'package:torque_obd/state/ecu_studio/simulator_world.dart';
import 'package:torque_obd/ui/screens/ecu_studio/ecu_studio_routes.dart';
import 'package:torque_obd/ui/screens/ecu_studio/simulator/ecu_studio_simulator_screen.dart';

import '../../../support/localized_app.dart';

const _en = Locale('en');

Key _k(String name) => Key('ecu_studio_sim_$name');

const String _banner =
    'Simulation. No adapter or vehicle is involved. Nothing here programs a '
    'real ECU.';

/// The screen over a container whose seams are all replaced. [pause], when
/// set, is awaited after every journal line, with the state of that moment.
final class _Rig {
  _Rig(SimulatorJournalStore? store) {
    container = ProviderContainer(
      overrides: [
        simulatorJournalStoreProvider.overrideWithValue(
          () async => store ?? InMemoryJournalStore.unprovisioned(),
        ),
        simulatorProfileSourceProvider.overrideWithValue(
          () async => File(simulatorProfileAsset).readAsStringSync(),
        ),
        simulatorPacerProvider.overrideWithValue(() async {
          final hook = pause;
          if (hook != null) await hook(container.read(simulatorProvider));
        }),
        simulatorMonotonicClockProvider.overrideWithValue(
          () => now,
        ),
        simulatorWallClockProvider.overrideWithValue(
          () => DateTime.utc(2026, 1, 1, 12),
        ),
      ],
    );
  }

  late final ProviderContainer container;
  Duration now = const Duration(seconds: 100);
  Future<void> Function(SimulatorState state)? pause;

  SimulatorController get controller =>
      container.read(simulatorProvider.notifier);

  SimulatorState get state => container.read(simulatorProvider);
}

Future<_Rig> _pump(
  WidgetTester tester, {
  SimulatorJournalStore? store,
  bool startAtHub = false,
  Locale locale = _en,
  Size size = const Size(480, 30000),
  double textScale = 1.0,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final rig = _Rig(store);
  addTearDown(rig.container.dispose);
  final router = GoRouter(
    initialLocation: startAtHub ? EcuStudioRoutes.hub : EcuStudioRoutes.simulator,
    routes: [
      GoRoute(path: EcuStudioRoutes.hub, builder: (_, _) => const Scaffold()),
      GoRoute(
        path: EcuStudioRoutes.simulator,
        builder: (_, _) => const EcuStudioSimulatorScreen(),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: rig.container,
      child: localizedMaterialAppRouter(routerConfig: router, locale: locale),
    ),
  );
  await tester.pumpAndSettle();
  return rig;
}

Future<void> _tap(WidgetTester tester, String name) async {
  final target = find.byKey(_k(name));
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

/// Preflight, the consent dialog answered yes, and the run.
Future<void> _run(WidgetTester tester, String preflight) async {
  await _tap(tester, preflight);
  await _tap(tester, 'consent');
  expect(find.byKey(_k('consent_dialog')), findsOneWidget);
  await _tap(tester, 'consent_confirm');
  await _tap(tester, 'start');
}

String _stateLabel(WidgetTester tester) => tester
    .widget<Text>(
      find.descendant(of: find.byKey(_k('state')), matching: find.byType(Text)),
    )
    .data!;

void _expectBanner() {
  expect(find.text(_banner), findsOneWidget);
  expect(find.byKey(_k('banner')), findsOneWidget);
}

bool _enabled(WidgetTester tester, String name) =>
    tester.widget<ButtonStyleButton>(find.byKey(_k(name))).onPressed != null;

void main() {
  testWidgets('the banner is on every state of the happy path, which ends '
      'simulation-completed', (tester) async {
    await _pump(tester);
    _expectBanner();
    expect(
      find.text(
        'Programming a real ECU is not available in this app. It stays '
        'disabled until it has passed bench qualification and human '
        'approval.',
      ),
      findsOneWidget,
    );
    expect(_stateLabel(tester), 'No simulated session yet');
    expect(
      find.text(
        'No simulated backup yet. Run the simulated backup read first.',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'Simulated image to write, SHA-256: '
        'b4b508e715d1e1ce4aaea16c1ff29f2dd7d5df16ad9db8b8206a0c71763fee9b',
      ),
      findsOneWidget,
    );
    expect(_enabled(tester, 'consent'), isFalse);
    expect(_enabled(tester, 'start'), isFalse);

    await _tap(tester, 'preflight_backup');
    _expectBanner();
    expect(_stateLabel(tester), 'Waiting for consent (simulated)');
    // Backup evaluates the common checks and skips the flash-only checks.
    for (final check in ['backupNotVerified', 'checksumNotOk', 'noValidatedRecovery',
        'programmableRegionsNotPermitted', 'imageHashMismatch', 'imageLengthMismatch',
        'checksumLayoutNotDeclared', 'editOutsidePermittedRegions', 'backupAbsent',
        'backupManifestInvalid']) {
      expect(find.descendant(of: find.byKey(_k('check_$check')),
          matching: find.text('Not confirmed (simulated)')), findsOneWidget,
          reason: check);
    }
    expect(find.text('Passed (simulated)'), findsNWidgets(22));

    await _tap(tester, 'consent');
    _expectBanner();
    expect(
      find.text(
        'The simulation will put the simulated ECU into programming mode and '
        'read all of its memory twice. Nothing is erased or written. No '
        'adapter or vehicle is involved.',
      ),
      findsOneWidget,
    );
    await _tap(tester, 'consent_confirm');
    _expectBanner();
    expect(_stateLabel(tester), 'Ready to start (simulated)');

    await _tap(tester, 'start');
    _expectBanner();
    expect(_stateLabel(tester), 'Simulation completed');
    expect(find.textContaining('Simulated backup: read twice'), findsOneWidget);

    await _tap(tester, 'preflight_program');
    for (final check in ['backupNotVerified', 'checksumNotOk']) {
      expect(find.descendant(of: find.byKey(_k('check_$check')),
          matching: find.text('Passed (simulated)')), findsOneWidget);
    }
    expect(find.descendant(of: find.byKey(_k('check_noValidatedRecovery')),
        matching: find.text('Not confirmed (simulated)')), findsOneWidget);
    await _tap(tester, 'consent');
    // The dialog names what would be erased and written.
    expect(
      find.text(
        'The simulation will read the simulated ECU to check it against the '
        'simulated backup, then erase and write these simulated regions: '
        '0x1000..0xFF00, 0xFF00..0x10000, with the simulated image (SHA-256 '
        'b4b508e715d1e1ce4aaea16c1ff29f2dd7d5df16ad9db8b8206a0c71763fee9b), '
        'and verify them. No adapter or vehicle is involved.',
      ),
      findsOneWidget,
    );
    await _tap(tester, 'consent_confirm');
    await _tap(tester, 'start');
    _expectBanner();
    expect(_stateLabel(tester), 'Simulation completed');
    expect(find.textContaining('Verified on a device'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a refused start explains why and how to retry', (tester) async {
    final rig = await _pump(tester);
    await _tap(tester, 'preflight_backup');
    expect(rig.state.preflight?.blockers, isEmpty);
    await _tap(tester, 'consent');
    await _tap(tester, 'consent_confirm');
    expect(_enabled(tester, 'start'), isTrue);

    rig.now += const Duration(minutes: 3);
    await _tap(tester, 'start');
    expect(
      rig.state.snapshot!.stopReason,
      SessionStopReason.authorizationInvalid,
    );
    expect(_stateLabel(tester), 'Preflight (simulated)');
    final explanation = find.text(
      'Consent for this simulated run is no longer valid. Run preflight again.',
    );
    expect(explanation, findsOneWidget);

    await _tap(tester, 'preflight_backup');
    expect(_stateLabel(tester), 'Waiting for consent (simulated)');
    expect(explanation, findsNothing);
  });

  testWidgets('editing the image invalidates the open programming consent', (tester) async {
    final rig = await _pump(tester);
    await _run(tester, 'preflight_backup');
    await _tap(tester, 'preflight_program');
    final digest = rig.controller.consentBinding!.imageSha256!;
    await _tap(tester, 'consent');
    final dialog = find.byKey(_k('consent_dialog'));
    expect(find.descendant(of: dialog, matching: find.textContaining(digest)), findsOneWidget);
    rig.controller.setInput(SimulatorInput.checksumMismatch, failing: true);
    await tester.pumpAndSettle();
    expect(_enabled(tester, 'consent_confirm'), isFalse);
    await _tap(tester, 'consent_decline');
    expect(_enabled(tester, 'start'), isFalse);
  });

  testWidgets('a stale consent button displays the image bound by the current preflight', (tester) async {
    final rig = await _pump(tester);
    await _tap(tester, 'input_checksumMismatch');
    await _run(tester, 'preflight_backup');
    await _tap(tester, 'preflight_backup');
    // Keep the button built for the backup and its different image preview.
    final oldButton = tester.widget<FilledButton>(find.byKey(_k('consent'))).onPressed!;
    final stalePreview = rig.state.imageSha256!;
    await _tap(tester, 'input_checksumMismatch');
    await _tap(tester, 'preflight_program');
    final binding = rig.controller.consentBinding!;
    expect(binding.imageSha256, isNot(stalePreview));
    oldButton();
    await tester.pumpAndSettle();
    final dialog = find.byKey(_k('consent_dialog'));
    expect(find.descendant(of: dialog, matching: find.textContaining(binding.imageSha256!)), findsOneWidget);
    expect(find.descendant(of: dialog, matching: find.textContaining(stalePreview)), findsNothing);
    await _tap(tester, 'consent_decline');
  });

  testWidgets('removing the simulator route while confirming discards consent', (tester) async {
    final store = InMemoryJournalStore.unprovisioned();
    await _pump(tester, store: store, startAtHub: true);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    final route = MaterialPageRoute<void>(builder: (_) => const EcuStudioSimulatorScreen());
    unawaited(navigator.push(route));
    await tester.pumpAndSettle();
    await _tap(tester, 'preflight_backup');
    await _tap(tester, 'consent');
    navigator.removeRoute(route);
    await tester.pumpAndSettle();
    expect(find.byType(EcuStudioSimulatorScreen, skipOffstage: false), findsNothing);
    await _tap(tester, 'consent_confirm');
    expect(store.lines.any((line) => line.contains('"prepared"')), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('relaunch labels the count after five writes to the saved model', (tester) async {
    final store = InMemoryJournalStore.unprovisioned();
    final first = await _pump(tester, store: store);
    await _run(tester, 'preflight_backup');
    await _tap(tester, 'fault_processDeath');
    await _tap(tester, 'fault_step_writeBlock');
    await _run(tester, 'preflight_program');
    expect(first.state.oracle!.counters.writes, 5);
    final digest = first.state.oracle!.flashSha256;
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    final fresh = await _pump(tester, store: store);
    expect(fresh.state.oracle!.flashSha256, digest);
    expect(find.text('Model counters since simulator launch or reset'), findsOneWidget);
    expect(find.text('Writes carried out by the model: 0'), findsOneWidget);
    expect(fresh.state.oracle!.backendCalls, 0);
  });

  testWidgets('archiving an unresolved simulation requires confirmation and preserves cancellation', (tester) async {
    final store = InMemoryJournalStore.unprovisioned();
    final rig = await _pump(tester, store: store);
    final action = find.text('Archive simulated history and start over');
    expect(action, findsNothing);
    await _run(tester, 'preflight_backup');
    await _tap(tester, 'fault_linkLossBeforeBytes');
    await _tap(tester, 'fault_step_eraseRegion');
    await _run(tester, 'preflight_program');
    await _tap(tester, 'observe');
    expect(rig.state.recovery!.resolved, isFalse);
    expect(action, findsOneWidget);
    final before = store.lines;
    await _tap(tester, 'archive');
    expect(find.byKey(_k('archive_dialog')), findsOneWidget);
    await _tap(tester, 'archive_cancel');
    expect(store.lines, before);
    expect(action, findsOneWidget);
    await _tap(tester, 'archive');
    await rig.controller.restartFromJournal();
    await tester.pumpAndSettle();
    expect(_enabled(tester, 'archive_confirm'), isFalse);
    await _tap(tester, 'archive_cancel');
    await _tap(tester, 'archive');
    await _tap(tester, 'archive_confirm');
    expect(store.lines, isEmpty);
    expect(rig.state.canRunPreflight, isTrue);
    expect(action, findsNothing);
    await _run(tester, 'preflight_backup');
    expect(rig.state.sessionState, ProgrammingState.completedSimulated);
  });

  testWidgets('a pre-send failure counts as a backend attempt', (tester) async {
    final rig = await _pump(tester);
    await _run(tester, 'preflight_backup');
    await _tap(tester, 'fault_linkLossBeforeBytes');
    await _tap(tester, 'fault_step_eraseRegion');
    await _run(tester, 'preflight_program');
    final erase = find.byKey(_k('step_eraseRegion'));
    expect(find.descendant(of: erase, matching: find.text('Not sent (simulated)')), findsOneWidget);
    expect(find.descendant(of: erase, matching: find.text('Simulated backend attempts: 1')), findsOneWidget);
    expect(find.text('State-changing attempts by the simulated backend: 2'), findsOneWidget);
    expect(rig.state.oracle!.counters.erases, 0);
  });

  for (final unreadable in [false, true]) {
    testWidgets('journal loss stays distinct from empty (unreadable=$unreadable)', (tester) async {
      final store = InMemoryJournalStore();
      if (unreadable) {
        store.readThrows = true;
      } else {
        store.deleteFile();
      }
      await _pump(tester, store: store);
      expect(find.byKey(_k('journal_empty')), findsNothing);
      expect(find.textContaining(unreadable ? 'simulation journal could not be read'
          : 'simulation journal file is missing'), findsOneWidget);
      expect(find.textContaining('nothing to recover'), findsNothing);
      expect(_enabled(tester, 'preflight_backup'), isFalse);
      expect(_enabled(tester, 'reset'), isFalse);
      expect(_enabled(tester, 'restart'), isTrue);
      if (unreadable) {
        store.readThrows = false;
        await tester.pump();
        expect(_enabled(tester, 'preflight_backup'), isFalse);
        await _tap(tester, 'restart');
        expect(find.byKey(_k('journal_empty')), findsOneWidget);
        expect(_enabled(tester, 'preflight_backup'), isTrue);
      }
    });
  }

  testWidgets('the banner is there while loading and when loading fails', (
    tester,
  ) async {
    Future<void> pumpWith(Future<String> Function() source) async {
      final container = ProviderContainer(
        overrides: [
          simulatorProfileSourceProvider.overrideWithValue(source),
          simulatorPacerProvider.overrideWithValue(() async {}),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: localizedMaterialApp(
            home: const EcuStudioSimulatorScreen(),
            locale: _en,
          ),
        ),
      );
      await tester.pump();
    }

    final never = Completer<String>();
    await pumpWith(() => never.future);
    _expectBanner();
    expect(find.text('Loading the simulated ECU'), findsOneWidget);
    expect(find.byKey(_k('preflight_backup')), findsNothing);

    await pumpWith(() async => throw const FileSystemException('missing'));
    await tester.pump();
    _expectBanner();
    expect(
      find.text(
        'The synthetic reference profile could not be loaded, so the '
        'simulation cannot start.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(_k('preflight_backup')), findsNothing);
    // Let the scope that was replaced finish disposing its provider.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('the step list shows the certainty the engine reported', (
    tester,
  ) async {
    await _pump(tester);
    await _run(tester, 'preflight_backup');
    await _run(tester, 'preflight_program');
    final write = find.byKey(_k('step_writeBlock'));
    expect(
      find.descendant(of: write, matching: find.text('Write (simulated)')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: write,
        matching: find.text('Simulated backend attempts: 240'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: write,
        matching: find.text('Sent and acknowledged (simulated)'),
      ),
      findsOneWidget,
    );
    // A read is not a dispatch: no certainty line.
    final read = find.byKey(_k('step_readRegion'));
    expect(
      find.descendant(of: read, matching: find.textContaining('acknowledged')),
      findsNothing,
    );

    // Journal and oracle views.
    expect(find.text('Labelled simulated'), findsNWidgets(15));
    expect(
      find.descendant(
        of: find.byKey(_k('journal_14')),
        matching: find.textContaining(
          RegExp(
            r'^Simulation completed at 2026-01-01T12:00:00Z, session sim-session-[0-9a-f]{32}$',
          ),
        ),
      ),
      findsOneWidget,
    );
    expect(
      find.text('The model memory now holds the simulated image'),
      findsOneWidget,
    );
    expect(
      find.text('State-changing calls made by the simulated session: 244'),
      findsOneWidget,
    );
    expect(
      find.text('State-changing attempts by the simulated backend: 244'),
      findsOneWidget,
    );
    // The final memory digest, next to the image digest shown in the setup
    // (both computed separately with Python's hashlib).
    expect(
      find.text(
        'SHA-256 of the model memory now: '
        'b4b508e715d1e1ce4aaea16c1ff29f2dd7d5df16ad9db8b8206a0c71763fee9b',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a preflight toggle blocks with its reason in words', (
    tester,
  ) async {
    await _pump(tester);
    await _tap(tester, 'input_storageLow');
    await _tap(tester, 'preflight_backup');
    expect(
      _stateLabel(tester),
      'Stopped, nothing destructive done (simulated)',
    );
    final row = find.byKey(_k('check_storageInsufficient'));
    expect(
      find.descendant(of: row, matching: find.text('Enough free storage')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: row, matching: find.text('Blocked (simulated)')),
      findsOneWidget,
    );
    // The others are not claimed as passed.
    expect(find.text('Passed (simulated)'), findsNothing);
    expect(find.text('Blocked (simulated)'), findsOneWidget);
    expect(find.text('Not confirmed (simulated)'), findsNWidgets(31));
  });

  testWidgets('the fault picker drives the run; guidance is the engine one', (
    tester,
  ) async {
    await _pump(tester);
    await _run(tester, 'preflight_backup');
    await _tap(tester, 'fault_timeout');
    // Only the steps this fault can hit are offered.
    for (final step in const [
      'enterProgramming',
      'eraseRegion',
      'writeBlock',
      'leaveProgramming',
    ]) {
      expect(find.byKey(_k('fault_step_$step')), findsOneWidget);
    }
    expect(find.byKey(_k('fault_step_verifyRegion')), findsNothing);
    await _tap(tester, 'fault_step_eraseRegion');
    await _run(tester, 'preflight_program');
    expect(_stateLabel(tester), 'Outcome unknown (simulated)');
    expect(_enabled(tester, 'start'), isFalse);
    expect(_enabled(tester, 'consent'), isFalse);
    expect(_enabled(tester, 'observe'), isTrue);
    expect(
      find.text(
        'The simulator cannot tell whether the last request took effect. '
        'Observe the simulated ECU to check its current state.',
      ),
      findsOneWidget,
    );
    await _tap(tester, 'observe');
    expect(_stateLabel(tester), 'Recovery required (simulated)');
    expect(
      find.text(
        'The simulator cannot tell whether the last request took effect. '
        'Review the simulated result and journal for recovery details.',
      ),
      findsOneWidget,
    );
    expect(
      find.text('Interruption: outcome unknown (simulated)'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Recovery (simulated): the profile declares a recipe demonstrated for '
        'this kind of interruption: simulated_recipe_unknown_outcome',
      ),
      findsOneWidget,
    );
    _expectBanner();
  });

  testWidgets('cancel is disabled from the erase on; invoked anyway, the '
      'engine refusal is shown', (tester) async {
    final rig = await _pump(tester);
    await _run(tester, 'preflight_backup');
    await _tap(tester, 'preflight_program');
    await _tap(tester, 'consent');
    await _tap(tester, 'consent_confirm');
    expect(_enabled(tester, 'cancel'), isTrue);

    final atWriting = Completer<void>();
    final release = Completer<void>();
    rig.pause = (state) async {
      if (state.displayState == ProgrammingState.writing) {
        rig.pause = null;
        atWriting.complete();
        await release.future;
      }
    };
    await tester.tap(find.byKey(_k('start')));
    await tester.pump();
    await tester.pump();
    expect(atWriting.isCompleted, isTrue);
    expect(_stateLabel(tester), 'Writing (simulated)');
    expect(find.text('Simulated run in progress'), findsOneWidget);
    expect(_enabled(tester, 'cancel'), isFalse);
    _expectBanner();

    await rig.controller.cancel();
    await tester.pump();
    expect(
      find.text(
        'Cancel is not available in the destructive phase (simulated). '
        'Nothing was changed.',
      ),
      findsOneWidget,
    );
    release.complete();
    await tester.pumpAndSettle();
    expect(_stateLabel(tester), 'Simulation completed');
  });

  testWidgets('hiding during erase stops the run before the next backend call', (tester) async {
    final store = InMemoryJournalStore.unprovisioned();
    final rig = await _pump(tester, store: store);
    await _run(tester, 'preflight_backup');
    final lifecycle = tester.binding.handleAppLifecycleStateChanged;
    late int callsAtHide;
    rig.pause = (state) async {
      if (state.displayState != ProgrammingState.erasing) return;
      rig.pause = null;
      callsAtHide = state.oracle!.backendCalls;
      lifecycle(AppLifecycleState.inactive);
      lifecycle(AppLifecycleState.hidden);
    };
    await _run(tester, 'preflight_program');
    final stopped = rig.state;
    final lines = store.lines;
    final journal = await ProgrammingJournal(store).assessRestart();

    lifecycle(AppLifecycleState.inactive);
    lifecycle(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(stopped.snapshot!.stopReason, SessionStopReason.lifecycleEpochChanged);
    expect(stopped.oracle!.backendCalls, callsAtHide);
    expect(stopped.oracle!.counters.erases, 0);
    expect(journal.lastRecord!.sessionId, stopped.sessionId);
    expect(journal.lastRecord!.state, ProgrammingState.recoveryRequired);
    expect(journal.needsObservation, isTrue);
    expect(rig.state.running, isFalse);
    expect(rig.state.oracle!.backendCalls, callsAtHide);
    expect(store.lines, lines);
    expect(_enabled(tester, 'start'), isFalse);
    expect(
      find.text('The app changed state after simulated preflight. '
          'Observe the simulated ECU to check its current state.'),
      findsOneWidget,
    );
  });

  testWidgets('restart waits for observation and an explicit simulated recipe', (tester) async {
    final rig = await _pump(tester);
    await _run(tester, 'preflight_backup');
    await _tap(tester, 'fault_processDeath');
    await _tap(tester, 'fault_step_writeBlock');
    await _run(tester, 'preflight_program');
    expect(
      find.text(
        'The simulated app process was stopped. The session object is gone. '
        'Only a restart from the journal can go on, and it will only observe.',
      ),
      findsOneWidget,
    );
    expect(_enabled(tester, 'restart'), isTrue);
    expect(_enabled(tester, 'preflight_program'), isFalse);

    await _tap(tester, 'restart');
    expect(
      find.text(
        'Restart from the journal (simulated): the earlier session was '
        'rebuilt for observation only. It cannot continue.',
      ),
      findsOneWidget,
    );
    expect(_stateLabel(tester), 'Outcome unknown (simulated)');
    expect(
      find.text(
        'After restart, the simulated session is open for observation only. '
        'Observe the simulated ECU to check its current state.',
      ),
      findsOneWidget,
    );
    expect(_enabled(tester, 'start'), isFalse);
    expect(_enabled(tester, 'consent'), isFalse);
    await _tap(tester, 'observe');
    expect(_stateLabel(tester), 'Recovery required (simulated)');
    expect(
      find.text('Simulated backend attempts: 1'),
      findsOneWidget,
    );
    // The backup did not survive the stopped process.
    expect(
      find.text(
        'No simulated backup yet. Run the simulated backup read first.',
      ),
      findsOneWidget,
    );
    expect(find.text('Apply simulated recipe'), findsOneWidget);
    expect(rig.state.recovery!.resolved, isFalse);
    await _tap(tester, 'apply_recipe');
    expect(rig.state.oracle!.flashHoldsOriginal, isTrue);
    expect(rig.state.journal.last.record!.resolution, isNull);
    final result = find.byKey(_k('result_state'));
    expect(tester.widget<Text>(result).data, 'Recovery required (simulated)');
    await _tap(tester, 'observe');
    expect(rig.state.recovery!.resolved, isTrue);
    expect(tester.widget<Text>(result).data, 'Simulated recovery recorded');
    expect(_stateLabel(tester), 'Simulated recovery recorded');
    _expectBanner();
  });

  testWidgets('a double consent and a double start are shown as rejected', (
    tester,
  ) async {
    await _pump(tester);
    await _run(tester, 'preflight_backup');
    await _tap(tester, 'fault_duplicateConfirmTap');
    expect(find.byKey(_k('fault_step_enterProgramming')), findsNothing);
    await _run(tester, 'preflight_program');
    expect(
      find.text(
        'A second consent and a second start arrived while the first were in '
        'progress and were rejected (simulated).',
      ),
      findsOneWidget,
    );
    expect(_stateLabel(tester), 'Simulation completed');
  });

  testWidgets('declining consent stops the simulated session', (tester) async {
    await _pump(tester);
    await _tap(tester, 'preflight_backup');
    await _tap(tester, 'consent');
    await _tap(tester, 'consent_decline');
    expect(
      _stateLabel(tester),
      'Stopped, nothing destructive done (simulated)',
    );
  });

  testWidgets('Traditional Chinese labels', (tester) async {
    await _pump(tester, locale: testUiLocale);
    expect(find.text('模擬。不涉及任何轉接器或車輛。此處的任何操作都不會燒錄真實的 ECU。'), findsOneWidget);
    await _tap(tester, 'preflight_program');
    expect(
      find.text('模擬事前檢查有項目未通過，因此無法開始。請重新執行事前檢查。'),
      findsOneWidget,
    );
    await _run(tester, 'preflight_backup');
    expect(_stateLabel(tester), '模擬完成');
  });

  group('320 dp at 2.0x text, every section on screen, no overflow', () {
    for (final locale in const [_en, Locale('de'), testUiLocale]) {
      testWidgets('$locale', (tester) async {
        await _pump(
          tester,
          locale: locale,
          size: const Size(320, 60000),
          textScale: 2.0,
        );
        expect(tester.takeException(), isNull);
        await _run(tester, 'preflight_backup');
        await _tap(tester, 'fault_linkLossAfterAcceptanceBeforeReply');
        await _tap(tester, 'fault_step_writeBlock');
        await _tap(tester, 'input_storageLow');
        await _tap(tester, 'preflight_program');
        expect(tester.takeException(), isNull);
        await _tap(tester, 'input_storageLow');
        await _run(tester, 'preflight_program');
        await _tap(tester, 'cancel');
        await _tap(tester, 'observe');
        await _tap(tester, 'restart');
        expect(find.byKey(_k('guidance')), findsNothing);
        expect(tester.takeException(), isNull);
        expect(find.byKey(_k('oracle')), findsOneWidget);
      });
    }
  });

  testWidgets('every control is labelled and at least 48 dp', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester);
    await _run(tester, 'preflight_backup');
    await _tap(tester, 'fault_timeout');
    await _tap(tester, 'preflight_program');
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    // The banner is announced, as a live region.
    final banner = tester.getSemantics(find.byKey(_k('banner')));
    expect(banner.label, _banner);
    expect(banner.flagsCollection.isLiveRegion, isTrue);
    handle.dispose();
  });
}
