import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:torque_obd/diagnostics/diagnostic_link.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_identity_reader.dart'
    show IdentityOrigin;
import 'package:torque_obd/state/ecu_studio/ecu_studio_active_link.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_identity.dart';
import 'package:torque_obd/state/ecu_studio/logger_ecu_controller.dart';
import 'package:torque_obd/state/ecu_studio/logger_profile.dart';
import 'package:torque_obd/state/ecu_studio/logger_run_controller.dart';
import 'package:torque_obd/ui/screens/ecu_studio/ecu_studio_routes.dart';
import 'package:torque_obd/ui/screens/ecu_studio/logger/ecu_studio_logger_screen.dart';

import '../../../support/localized_app.dart';
import '../../state/logger/support/logger_harness.dart';

const _en = Locale('en');
const _interval = Duration(milliseconds: 100);

Key _k(String name) => Key('ecu_studio_logger_$name');

/// The exported logs panel, the last section of the screen in every state.
const _exportFiles = Key('ecu_studio_export_files');

/// Pumps the logger screen over the harness's providers, with a router that
/// also knows the hub route the empty state links to.
Future<void> _pump(
  WidgetTester tester,
  LoggerHarness h, {
  Locale locale = _en,
  // Tall enough that the lazy list builds every section at once: with the
  // availability list open the sections run past 2400 px.
  Size size = const Size(420, 6000),
  double textScale = 1.0,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final router = GoRouter(
    initialLocation: EcuStudioRoutes.logger,
    routes: [
      GoRoute(
        path: EcuStudioRoutes.hub,
        builder: (_, _) => const Scaffold(body: Text('hub-screen')),
      ),
      GoRoute(
        path: EcuStudioRoutes.logger,
        builder: (_, _) => const EcuStudioLoggerScreen(),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: h.container,
      child: localizedMaterialAppRouter(routerConfig: router, locale: locale),
    ),
  );
  await tester.pump();
}

/// Link open, definition imported, ECU answered, P1 and P2 selected, run
/// started. Nothing has been read yet.
Future<void> _running(LoggerHarness h) async {
  await h.ready();
  h.select(['P1', 'P2']);
  await h.start();
}

void main() {
  late LoggerHarness h;

  setUp(() => h = LoggerHarness());

  tearDown(() {
    expect(h.link.unscripted, 0);
    h.dispose();
  });

  testWidgets('without a link the screen explains where to open one', (
    tester,
  ) async {
    await _pump(tester, h);
    expect(find.text('SSM logger (read-only)'), findsOneWidget);
    expect(find.text('No adapter session is open'), findsOneWidget);
    expect(
      find.text(
        'Open an adapter session from the ECU Studio hub first. This screen '
        'has no demo data.',
      ),
      findsOneWidget,
    );
    // Nothing that needs a link is offered.
    expect(find.byKey(_k('definition')), findsNothing);
    expect(find.byKey(_k('connect')), findsNothing);
    expect(find.byKey(_k('start')), findsNothing);
    expect(find.byKey(_k('export')), findsNothing);

    await tester.tap(find.byKey(_k('back_to_hub')));
    await tester.pumpAndSettle();
    expect(find.text('hub-screen'), findsOneWidget);
  });

  testWidgets('the empty state is localized in Traditional Chinese', (
    tester,
  ) async {
    await _pump(tester, h, locale: testUiLocale);
    expect(find.text('尚未開啟轉接器工作階段'), findsOneWidget);
    expect(find.text('返回 ECU 工作室'), findsOneWidget);
    expect(find.text('僅限車輛靜止時使用。行駛中請勿操作此畫面。'), findsOneWidget);
  });

  testWidgets('both fixed notices are present with and without a link', (
    tester,
  ) async {
    await _pump(tester, h);
    const stationary =
        'Use only while the vehicle is stationary. Do not operate this '
        'screen while driving.';
    const screenOnly =
        'Logging runs only while this screen is open. It stops when you '
        'leave the screen or the app goes to the background.';
    expect(find.text(stationary), findsOneWidget);
    expect(find.text(screenOnly), findsOneWidget);
    h.publishLink();
    await tester.pump();
    expect(find.text(stationary), findsOneWidget);
    expect(find.text(screenOnly), findsOneWidget);
  });

  testWidgets('with a link and no definition the screen says none ships', (
    tester,
  ) async {
    h.publishLink();
    await _pump(tester, h);
    expect(
      find.text(
        'No logger definition is imported. The app ships none: import a '
        'RomRaider-style logger.xml file that you supply.',
      ),
      findsOneWidget,
    );
    expect(find.text('Import a logger definition first.'), findsOneWidget);
    expect(find.byKey(_k('connect')), findsNothing);
    expect(
      find.text(
        'Engine ECU address assumed by this profile: request 0x7E0, response '
        '0x7E8. It cannot be changed here.',
      ),
      findsOneWidget,
    );
    // No address entry of any kind.
    expect(find.byType(TextField), findsNothing);
    expect(find.byKey(_k('origin_notice')), findsNothing);
  });

  testWidgets('rig origin notice survives disconnect with buffered samples', (tester) async {
    await h.ready(origin: IdentityOrigin.rigNetwork);
    h.select(['P1']);
    await h.start();
    h.link.script.add(LinkStep.reply([0xE8, 0x80]));
    await h.time.advance(Duration.zero);
    await _pump(tester, h);
    expect(find.text('Simulated adapter (rig build)'), findsOneWidget);
    h.retireLink();
    await tester.pump();
    expect(find.text('Simulated adapter (rig build)'), findsOneWidget);
  });

  testWidgets('a session that is not a vehicle is labelled', (tester) async {
    h.container
        .read(ecuStudioActiveLinkProvider.notifier)
        .publish(
          EcuStudioActiveLink(
            link: h.link,
            connectionGeneration: h.link.connectionGeneration,
            ownership: const DiagnosticOwnership(
              mode: DiagnosticOwnershipMode.oneShot,
            ),
            origin: IdentityOrigin.demo,
          ),
        );
    await _pump(tester, h);
    expect(
      find.text(
        'The open session is not a live vehicle. Values come from demo or '
        'replayed data.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('importing shows the file, its hash prefix and the counts', (
    tester,
  ) async {
    h.publishLink();
    await _pump(tester, h);
    await tester.tap(find.byKey(_k('import')));
    await tester.pump();
    await tester.pump();
    expect(find.text('Imported file: logger.xml'), findsOneWidget);
    final sha = h.definition.loaded!.shortSha256;
    expect(find.text('SHA-256 (first 12 digits): $sha'), findsOneWidget);
    expect(
      find.text(
        'Parsed entries. Parameters: 25. Switches: 3. ECU-specific '
        'parameters: 3.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(_k('connect')), findsOneWidget);
  });

  testWidgets('a rejected file names the file and the reason', (tester) async {
    h.dispose();
    h = LoggerHarness(
      picker: (_) async => LoggerPickedFile(
        name: 'stock.xml',
        bytes: Uint8List.fromList(
          '<?xml version="1.0"?><!DOCTYPE logger [ %p; ]><logger/>'.codeUnits,
        ),
      ),
    );
    h.publishLink();
    await _pump(tester, h);
    await tester.tap(find.byKey(_k('import')));
    await tester.pump();
    await tester.pump();
    expect(
      find.text(
        'stock.xml was not imported. The file contains a DOCTYPE '
        'declaration that is refused: it is malformed or declares more than '
        'elements and attribute lists. A plain DOCTYPE line is accepted.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(_k('definition_empty')), findsOneWidget);
  });

  testWidgets('availability shows the ECU id, the count and every reason', (
    tester,
  ) async {
    h.publishLink();
    await h.container.read(ecuStudioIdentityProvider.notifier).read();
    await h.importDefinition();
    await _pump(tester, h);
    h.link.script.add(LinkStep.reply(romRaiderInitVector));
    await tester.tap(find.byKey(_k('connect')));
    await h.time.flush();
    await tester.pump();
    expect(find.text('ECU ID returned (hex): 5B125A4007'), findsOneWidget);
    expect(
      find.text('This ECU supports 11 of the 31 entries in the definition.'),
      findsOneWidget,
    );
    expect(find.text('Unavailable entries, by reason'), findsOneWidget);
    // The reasons are collapsed until asked for.
    expect(find.byKey(_k('unavailable_capabilityBitClear')), findsNothing);
    await tester.tap(find.byKey(_k('unavailable')));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'The capability bit for this entry is not set in the ECU answer.',
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(_k('unavailable_capabilityBitClear')),
        matching: find.text('Entries with this reason: 2. Tap to list them.'),
      ),
      findsOneWidget,
    );
    expect(
      find.text('The definition does not list this ECU ID for the entry.'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Derived parameter: it is calculated from other parameters, which '
        'this logger does not support.',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'The conversion of this entry is not supported (expression, number '
        'format, storage type or byte order).',
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(_k('unavailable_capabilityBitClear')));
    await tester.pumpAndSettle();
    expect(find.text('Gate Clear'), findsOneWidget);
    expect(find.text('P_OFF'), findsOneWidget);
    expect(find.text('Switch Clear'), findsOneWidget);
    await tester.tap(find.byKey(_k('list_close')));
    await tester.pumpAndSettle();
    expect(find.text('Gate Clear'), findsNothing);
  });

  testWidgets('a failed init says why and shows no ECU id', (tester) async {
    h.publishLink();
    await h.container.read(ecuStudioIdentityProvider.notifier).read();
    await h.importDefinition();
    await _pump(tester, h);
    h.link.script.add(LinkStep.reply([0x7F, 0xAA, 0x22]));
    await tester.tap(find.byKey(_k('connect')));
    await h.time.flush();
    await tester.pump();
    expect(
      find.text(
        'The ECU connection was not established. The ECU refused the init '
        'request.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(_k('ecu_id')), findsNothing);
    expect(find.byKey(_k('choose')), findsNothing);
  });

  testWidgets('an ECU that supports nothing shows its id as unknown', (
    tester,
  ) async {
    h.publishLink();
    await h.container.read(ecuStudioIdentityProvider.notifier).read();
    await h.importDefinition();
    await h.connect([
      0xEA, 0xA2, 0x10, 0x11, 0x00, 0x00, 0x00, 0x00, 0x09, //
      0x00, 0x00, 0x00,
    ]);
    await _pump(tester, h);
    expect(
      find.text(
        'ECU ID: unknown. The ECU answered, but it supports no entry of this '
        'definition, and the ID is not reported in that case.',
      ),
      findsOneWidget,
    );
    expect(
      find.text('This ECU supports 0 of the 31 entries in the definition.'),
      findsOneWidget,
    );
  });

  testWidgets('the picker searches, selects and shows the cap', (tester) async {
    h.dispose();
    h = LoggerHarness(profile: testProfile(maxSelectedParameters: 2));
    await h.ready();
    await _pump(tester, h);
    expect(find.text('Selected: 0 of at most 2'), findsOneWidget);
    expect(find.byKey(_k('selection_requests')), findsNothing);
    // Nothing selected: start is not available.
    expect(
      tester.widget<FilledButton>(find.byKey(_k('start'))).onPressed,
      isNull,
    );

    await tester.tap(find.byKey(_k('choose')));
    await tester.pumpAndSettle();
    expect(find.text('Test Load (%)'), findsOneWidget);
    // Unsupported entries are not offered at all.
    expect(find.text('Gate Clear (u)'), findsNothing);

    await tester.enterText(find.byKey(_k('picker_search')), 'test');
    await tester.pump();
    expect(find.byKey(_k('pick_P1')), findsOneWidget);
    expect(find.byKey(_k('pick_P2')), findsOneWidget);
    expect(find.byKey(_k('pick_P_S16')), findsNothing);

    await tester.tap(find.byKey(_k('pick_P1')));
    await tester.pump();
    await tester.tap(find.byKey(_k('pick_P8')));
    await tester.pump();
    expect(h.selection.ids, ['P1', 'P8']);
    expect(
      find.text(
        'The limit of 2 parameters is reached. Remove one to add another.',
      ),
      findsOneWidget,
    );
    expect(
      tester.widget<CheckboxListTile>(find.byKey(_k('pick_P2'))).enabled,
      isFalse,
    );

    await tester.enterText(find.byKey(_k('picker_search')), 'zzz');
    await tester.pump();
    expect(
      find.text('No supported parameter matches the search.'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(_k('list_close')));
    await tester.pumpAndSettle();
    expect(find.text('Selected: 2 of at most 2'), findsOneWidget);
    expect(
      find.text('Read requests per cycle for this selection: 1'),
      findsOneWidget,
    );
    expect(
      tester.widget<FilledButton>(find.byKey(_k('start'))).onPressed,
      isNotNull,
    );
  });

  testWidgets('a good reading shows its value, units and status', (
    tester,
  ) async {
    await _running(h);
    await _pump(tester, h);
    expect(find.text('Waiting for the first sample…'), findsOneWidget);
    h.link.script.add(LinkStep.reply([0xE8, 0x80, 0x3C]));
    await h.time.advance(Duration.zero);
    await tester.pump();
    // 0x80 * 100 / 255 with two decimals; 0x3C - 40 with none.
    expect(tester.widget<Text>(find.byKey(_k('value_P1'))).data, '50.20 %');
    expect(tester.widget<Text>(find.byKey(_k('value_P2'))).data, '20 C');
    expect(find.text('Read successfully'), findsNWidgets(2));
    expect(find.text('Last good reading: 0.0 s ago'), findsNWidgets(2));
    // The selection is locked while running.
    expect(find.byKey(_k('choose')), findsNothing);
    expect(
      find.text(
        'The selection cannot change while logging. Stop logging to change '
        'it.',
      ),
      findsOneWidget,
    );
    h.runController.stop();
    await tester.pump();
  });

  testWidgets('a failed reading shows its status and no number', (
    tester,
  ) async {
    await _running(h);
    await _pump(tester, h);
    h.link.script
      ..add(LinkStep.reply([0xE8, 0x80, 0x3C]))
      ..add(LinkStep.status(DiagnosticResponseStatus.noData));
    await h.time.advance(_interval);
    await tester.pump();
    expect(tester.widget<Text>(find.byKey(_k('value_P1'))).data, 'No value');
    expect(tester.widget<Text>(find.byKey(_k('value_P2'))).data, 'No value');
    expect(find.text('No answer from the ECU'), findsNWidgets(2));
    // The number read 100 ms earlier is nowhere on screen.
    expect(find.textContaining('50.20'), findsNothing);
    expect(find.text('Last good reading: 0.1 s ago'), findsNWidgets(2));

    h.link.script.add(LinkStep.reply([0x7F, 0xA8, 0x22]));
    await h.time.advance(_interval);
    await tester.pump();
    expect(find.text('Refused by the ECU'), findsNWidgets(2));
    expect(tester.widget<Text>(find.byKey(_k('value_P1'))).data, 'No value');

    h.link.script.add(LinkStep.reply([0xE8, 0x01]));
    await h.time.advance(_interval);
    await tester.pump();
    expect(find.text('Answer could not be used'), findsNWidgets(2));
    expect(tester.widget<Text>(find.byKey(_k('value_P2'))).data, 'No value');
    h.runController.stop();
    await tester.pump();
  });

  testWidgets('a value never read says so and a stale one is labelled', (
    tester,
  ) async {
    h.dispose();
    h = LoggerHarness(profile: testProfile(maxAddressesPerRequest: 4));
    await h.ready();
    h.select(['P1', 'P_U32']);
    await h.start();
    await _pump(tester, h);
    h.link.script.add(LinkStep.status(DiagnosticResponseStatus.noData));
    await h.time.advance(Duration.zero);
    await tester.pump();
    expect(find.text('Stale: not read in this cycle'), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(_k('value_P1'))).data, 'No value');
    expect(find.text('No good reading yet in this run'), findsNWidgets(2));
    h.runController.stop();
    await tester.pump();
  });

  testWidgets('the statistics are labelled as measured in this session', (
    tester,
  ) async {
    await _running(h);
    await _pump(tester, h);
    // Before any read only the start's ECU init was answered, after 0 ms of
    // fake time; the engine counts that exchange in its latency history.
    expect(find.text('MEASURED IN THIS SESSION'), findsOneWidget);
    expect(
      find.text('Request latency (measured): p50 0.0 ms, p95 0.0 ms'),
      findsOneWidget,
    );
    expect(find.text('Samples per second (measured): 0.0'), findsOneWidget);

    h.link.script
      ..add(
        LinkStep.reply([
          0xE8,
          0x80,
          0x3C,
        ], delay: const Duration(milliseconds: 20)),
      )
      ..add(LinkStep.status(DiagnosticResponseStatus.noData));
    await h.time.advance(const Duration(milliseconds: 150));
    await tester.pump();
    // One good sample in the five second window. Latencies answered so far:
    // 0 ms (init) and 20 ms (read); the refused read has none. Nearest rank:
    // p50 is the 1st of 2, p95 the 2nd.
    expect(find.text('Samples per second (measured): 0.2'), findsOneWidget);
    expect(
      find.text('Request latency (measured): p50 0.0 ms, p95 20.0 ms'),
      findsOneWidget,
    );
    expect(find.text('Failed reads: 1'), findsOneWidget);
    expect(find.text('Skipped cycles: 0'), findsOneWidget);
    expect(find.text('Elapsed time: 00:00'), findsOneWidget);
    h.runController.stop();
    await tester.pump();
  });

  testWidgets('a run that stops by itself says why', (tester) async {
    h.dispose();
    h = LoggerHarness(profile: testProfile(maxConsecutiveFailures: 1));
    await _running(h);
    await _pump(tester, h);
    h.link.script.add(LinkStep.status(DiagnosticResponseStatus.noData));
    await h.time.advance(Duration.zero);
    await tester.pump();
    expect(
      find.text('Logging stopped. Too many read requests failed in a row.'),
      findsOneWidget,
    );
    expect(find.byKey(_k('live_table')), findsNothing);
    expect(find.byKey(_k('start')), findsOneWidget);
    expect(find.text('MEASURED IN THIS SESSION'), findsOneWidget);
  });

  testWidgets('a closed adapter leaves the reason and the export on screen', (
    tester,
  ) async {
    await _running(h);
    await _pump(tester, h);
    h.link.script.add(LinkStep.reply([0xE8, 0x80, 0x3C]));
    await h.time.advance(Duration.zero);
    h.retireLink();
    await tester.pump();
    expect(find.text('No adapter session is open'), findsOneWidget);
    expect(
      find.text(
        'Logging stopped. The adapter session was closed or the adapter was '
        'disconnected.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(_k('start')), findsNothing);
    expect(find.text('Samples held in memory: 1'), findsOneWidget);
    expect(
      tester.widget<OutlinedButton>(find.byKey(_k('export_button'))).onPressed,
      isNotNull,
    );
  });

  testWidgets('pressing stop ends the run and says the user did it', (
    tester,
  ) async {
    await _running(h);
    await _pump(tester, h);
    await tester.tap(find.byKey(_k('stop')));
    await tester.pump();
    expect(h.run.stopCause, LoggerStopCause.requested);
    expect(find.text('Logging stopped. You stopped it.'), findsOneWidget);
  });

  testWidgets('pressing start begins a run', (tester) async {
    await h.ready();
    h.select(['P1']);
    await _pump(tester, h);
    h.link.script.add(LinkStep.reply(romRaiderInitVector));
    await tester.tap(find.byKey(_k('start')));
    await h.time.flush();
    await tester.pump();
    expect(h.run.phase, LoggerRunPhase.running);
    expect(find.byKey(_k('stop')), findsOneWidget);
    h.runController.stop();
    await tester.pump();
  });

  testWidgets('a start that fails says why', (tester) async {
    await h.ready();
    h.select(['P1']);
    await _pump(tester, h);
    h.link.script.add(LinkStep.status(DiagnosticResponseStatus.noData));
    await tester.tap(find.byKey(_k('start')));
    await h.time.flush();
    await tester.pump();
    expect(
      find.text(
        'Logging did not start. The ECU did not answer the init request.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('leaving the screen stops the run', (tester) async {
    await _running(h);
    await _pump(tester, h);
    String? gateAtEndOfFrame;
    tester.binding.addPostFrameCallback((_) {
      gateAtEndOfFrame = h.gate.calls.last.kind;
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: h.container,
        child: localizedMaterialApp(home: const SizedBox()),
      ),
    );
    expect(gateAtEndOfFrame, 'revoke');
    await tester.pump();
    expect(h.run.phase, LoggerRunPhase.stopped);
    expect(h.run.stopCause, LoggerStopCause.screenLeft);
    await h.time.advance(const Duration(seconds: 2));
    // Probe init and start init only: nothing was read after leaving.
    expect(h.link.requests, hasLength(2));
    expect(h.wake.calls, ['hold', 'release']);
  });

  for (final transition in ['hide', 'dispose']) {
    testWidgets('queued probe is cancelled on $transition', (tester) async {
      await _running(h);
      await _pump(tester, h);
      final held = HeldRequest();
      h.link.script.add(LinkStep.hold(held));
      await h.time.advance(Duration.zero);
      expect(held.request, isNotNull);
      h.runController.stop();
      final sent = h.link.requests.length;
      h.link.script.add(LinkStep.reply(romRaiderInitVector));
      final pending = h.container.read(ecuStudioLoggerEcuProvider.notifier).connect();
      await h.time.flush();
      expect(h.ecu.phase, LoggerEcuPhase.connecting);
      expect(h.link.requests, hasLength(sent));

      if (transition == 'hide') {
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      } else {
        await tester.pumpWidget(const SizedBox.shrink());
      }
      held.answer([0xE8, 0x80, 0x3C]);
      await h.time.flush();
      await pending;
      await tester.pump();
      expect(h.link.requests, hasLength(sent));
      expect(h.ecu.phase, LoggerEcuPhase.idle);
      expect(h.ecu.ecuId, isNull);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('sending the app to the background stops the run', (
    tester,
  ) async {
    await _running(h);
    await _pump(tester, h);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    // A system dialog over the app is not the background.
    expect(h.run.phase, LoggerRunPhase.running);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    expect(h.run.phase, LoggerRunPhase.stopped);
    expect(h.run.stopCause, LoggerStopCause.appBackgrounded);
    // No frame is drawn while hidden; the reason is there on return.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(
      find.text('Logging stopped. The app went to the background.'),
      findsOneWidget,
    );
  });

  testWidgets('the export section states its limits and defaults', (
    tester,
  ) async {
    h.dispose();
    h = LoggerHarness(profile: testProfile(sampleBufferCap: 2));
    await _running(h);
    await _pump(tester, h);
    expect(
      find.text(
        'Samples are kept in memory only. Nothing is saved unless you '
        'export.',
      ),
      findsOneWidget,
    );
    expect(find.text('Samples held in memory: 0'), findsOneWidget);
    expect(find.byKey(_k('export_dropped')), findsNothing);
    expect(
      tester.widget<OutlinedButton>(find.byKey(_k('export_button'))).onPressed,
      isNull,
    );
    // The ECU id is left out unless ticked.
    expect(
      tester
          .widget<CheckboxListTile>(find.byKey(_k('export_include_ecu_id')))
          .value,
      isFalse,
    );

    for (var i = 0; i < 3; i++) {
      h.link.script.add(LinkStep.reply([0xE8, i, 0x3C]));
    }
    await h.time.advance(_interval * 2);
    await tester.pump();
    expect(find.text('Samples held in memory: 2'), findsOneWidget);
    expect(
      find.text(
        'Older samples dropped: 1. Memory holds at most 2 samples, so the '
        'export will not contain them.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(_k('export_include_ecu_id')));
    await tester.pump();
    expect(h.export.includeEcuId, isTrue);
    h.runController.stop();
    await tester.pump();
  });

  testWidgets('exporting shows where the file went', (tester) async {
    final root = Directory.systemTemp.createTempSync('logger_screen_test');
    addTearDown(() => root.deleteSync(recursive: true));
    h.dispose();
    h = LoggerHarness(exportDirectory: Directory('${root.path}/logs'));
    await _running(h);
    await _pump(tester, h);
    h.link.script.add(LinkStep.reply([0xE8, 0x80, 0x3C]));
    await h.time.advance(Duration.zero);
    h.runController.stop();
    await tester.pump();
    await tester.runAsync(() async {
      await tester.tap(find.byKey(_k('export_button')));
      for (var i = 0; i < 50 && h.export.path == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    await tester.pump();
    final path = '${root.path}/logs/ssm-log-20261202T101530Z.csv';
    expect(find.text('Exported 1 samples to: $path'), findsOneWidget);
    expect(File(path).existsSync(), isTrue);
  });

  group('320 dp at 2.0x text', () {
    const narrow = Size(320, 640);

    Future<void> scrollThrough(WidgetTester tester, Key bottom) async {
      final list = find.byKey(_k('list'));
      for (var i = 0; i < 80; i++) {
        expect(tester.takeException(), isNull);
        final position = tester
            .state<ScrollableState>(
              find
                  .descendant(of: list, matching: find.byType(Scrollable))
                  .first,
            )
            .position;
        // The extent of a lazy list grows while it is scrolled, so the end is
        // reached only once the bottom section has been built as well.
        if (position.pixels >= position.maxScrollExtent &&
            find.byKey(bottom).evaluate().isNotEmpty) {
          break;
        }
        await tester.drag(list, const Offset(0, -400));
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
      // The bottom of the list was really reached and built.
      expect(find.byKey(bottom), findsOneWidget);
    }

    for (final locale in const [_en, Locale('de'), testUiLocale]) {
      testWidgets('no link ($locale)', (tester) async {
        await _pump(tester, h, locale: locale, size: narrow, textScale: 2.0);
        await scrollThrough(tester, _exportFiles);
      });

      testWidgets('running with a failed reading ($locale)', (tester) async {
        h.dispose();
        h = LoggerHarness(profile: testProfile(sampleBufferCap: 1));
        await _running(h);
        await _pump(tester, h, locale: locale, size: narrow, textScale: 2.0);
        h.link.script
          ..add(LinkStep.reply([0xE8, 0x80, 0x3C]))
          ..add(LinkStep.status(DiagnosticResponseStatus.noData));
        await h.time.advance(_interval);
        await tester.pump();
        await scrollThrough(tester, _exportFiles);
        h.runController.stop();
        await tester.pump();
        await scrollThrough(tester, _exportFiles);
      });

      testWidgets('rejected file and failed init ($locale)', (tester) async {
        var call = 0;
        h.dispose();
        h = LoggerHarness(
          picker: (_) async => call++ == 0
              ? LoggerPickedFile(
                  name: 'logger.xml',
                  bytes: Uint8List.fromList(syntheticLoggerBytes()),
                )
              : LoggerPickedFile(
                  name: 'a-rather-long-file-name-for-a-definition.xml',
                  bytes: Uint8List.fromList('<nope/>'.codeUnits),
                ),
        );
        h.publishLink();
        await h.container.read(ecuStudioIdentityProvider.notifier).read();
        await h.importDefinition();
        await h.importDefinition();
        h.link.script.add(LinkStep.status(DiagnosticResponseStatus.noData));
        final done = h.container
            .read(ecuStudioLoggerEcuProvider.notifier)
            .connect();
        await h.time.flush();
        await done;
        await _pump(tester, h, locale: locale, size: narrow, textScale: 2.0);
        await scrollThrough(tester, _exportFiles);
      });

      testWidgets('availability reasons expanded ($locale)', (tester) async {
        await h.ready();
        await _pump(tester, h, locale: locale, size: narrow, textScale: 2.0);
        final tile = find.byKey(_k('unavailable'));
        await tester.scrollUntilVisible(
          tile,
          300,
          scrollable: find
              .descendant(
                of: find.byKey(_k('list')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.ensureVisible(tile);
        await tester.pump();
        await tester.tap(tile);
        await tester.pumpAndSettle();
        expect(
          find.byKey(_k('unavailable_capabilityBitClear')),
          findsOneWidget,
        );
        await scrollThrough(tester, _exportFiles);
      });

      testWidgets('parameter picker at the cap ($locale)', (tester) async {
        h.dispose();
        h = LoggerHarness(profile: testProfile(maxSelectedParameters: 1));
        await h.ready();
        h.select(['P1']);
        await _pump(tester, h, locale: locale, size: narrow, textScale: 2.0);
        await tester.scrollUntilVisible(
          find.byKey(_k('choose')),
          300,
          scrollable: find
              .descendant(
                of: find.byKey(_k('list')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.ensureVisible(find.byKey(_k('choose')));
        await tester.pump();
        await tester.tap(find.byKey(_k('choose')));
        await tester.pumpAndSettle();
        expect(find.byKey(_k('picker_cap')), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('accessibility', () {
    Future<void> expectGuidelines(WidgetTester tester) async {
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    }

    testWidgets('controls without a link are labelled and large enough', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, h);
      await expectGuidelines(tester);
      handle.dispose();
    });

    testWidgets('controls before a run are labelled and large enough', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await h.ready();
      h.select(['P1']);
      await _pump(tester, h);
      await expectGuidelines(tester);
      expect(
        tester.getSemantics(find.byKey(_k('connect'))),
        isSemantics(
          label: 'Connect to the ECU for logging',
          isButton: true,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSemantics(find.byKey(_k('start'))),
        isSemantics(label: 'Start logging', isButton: true, hasTapAction: true),
      );
      handle.dispose();
    });

    testWidgets('controls while running are labelled and large enough', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _running(h);
      await _pump(tester, h);
      h.link.script.add(LinkStep.reply([0xE8, 0x80, 0x3C]));
      await h.time.advance(Duration.zero);
      await tester.pump();
      await expectGuidelines(tester);
      expect(
        tester.getSemantics(find.byKey(_k('stop'))),
        isSemantics(label: 'Stop logging', isButton: true, hasTapAction: true),
      );
      // A row reads as one sentence: name, value, status and age together.
      expect(
        tester.getSemantics(find.byKey(_k('row_P1'))).label,
        allOf(
          contains('Test Load'),
          contains('50.20 %'),
          contains('Read successfully'),
          contains('Last good reading'),
        ),
      );
      h.runController.stop();
      await tester.pump();
      handle.dispose();
    });

    testWidgets('the parameter picker is labelled and large enough', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await h.ready();
      await _pump(tester, h);
      await tester.tap(find.byKey(_k('choose')));
      await tester.pumpAndSettle();
      // The shared adaptive modal (lib/ui/adaptive, not this screen) puts an
      // unlabelled full-screen tap node behind the sheet, so the labelled
      // guideline is checked per control here instead of over the tree.
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      expect(
        tester.getSemantics(find.byKey(_k('pick_P1'))),
        isSemantics(
          label: 'Test Load (%)\nP1',
          hasCheckedState: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
          isFocusable: true,
        ),
      );
      expect(
        tester.getSemantics(find.byKey(_k('list_close'))),
        isSemantics(
          label: 'Close the list',
          isButton: true,
          hasTapAction: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
        ),
      );
      expect(
        find.bySemanticsLabel(RegExp('Search by name or id')),
        findsOneWidget,
      );
      handle.dispose();
    });
  });
}
