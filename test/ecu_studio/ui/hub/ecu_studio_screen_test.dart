import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:torque_obd/diagnostics/diagnostic_link.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_identity_reader.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_profile_registry.dart';
import 'package:torque_obd/ecu_studio/identity/mode09_codec.dart';
import 'package:torque_obd/ecu_studio/platform/openport_usb_platform.dart';
import 'package:torque_obd/ecu_studio/platform/ecu_studio_usb.dart'
    show SimulatedAdapterPipe;
import 'package:torque_obd/state/ecu_studio/ecu_studio_access.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_active_link.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_identity.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_session.dart';
import 'package:torque_obd/state/obd_session.dart';
import 'package:torque_obd/state/pid_registry.dart';
import 'package:torque_obd/ui/screens/ecu_studio/ecu_studio_routes.dart';
import 'package:torque_obd/ui/screens/ecu_studio/ecu_studio_screen.dart';
import 'package:torque_obd/ui/screens/ecu_studio/logger/ecu_studio_logger_screen.dart';
import 'package:torque_obd/ui/screens/ecu_studio/rom/ecu_studio_rom_screen.dart';
import 'package:torque_obd/ui/screens/ecu_studio/simulator/ecu_studio_simulator_screen.dart';
import 'package:torque_obd/ui/screens/settings/settings_screen.dart';

import '../../../support/localized_app.dart';
import '../../identity/support/identity_fixtures.dart';
import '../../state/hub/hub_fakes.dart';
import '../../state/logger/support/logger_harness.dart' show LoggerHarness;

const _tools = {
  EcuStudioRoutes.rom: EcuStudioRomScreen(),
  EcuStudioRoutes.simulator: EcuStudioSimulatorScreen(),
  EcuStudioRoutes.logger: EcuStudioLoggerScreen(),
};

class _Stages extends EcuStudioSession {
  @override
  EcuStudioSessionState build() =>
      const EcuStudioSessionState(StudioSessionStage.idle);
  void show(EcuStudioSessionState next) => state = next;
}

class _Results extends EcuStudioIdentity {
  int requests = 0;
  @override
  Future<void> read() async {
    requests++;
  }

  @override
  EcuStudioIdentityState build() => EcuStudioIdentityState();
  void show(EcuStudioIdentityState next) => state = next;
}

Future<ProviderContainer> _container({
  bool enabled = true,
  bool host = true,
}) async {
  SharedPreferences.setMockInitialValues({'ecu_studio_enabled_v1': enabled});
  final prefs = await SharedPreferences.getInstance();
  final c = ProviderContainer(
    overrides: [
      ecuStudioHostPlatformProvider.overrideWithValue(host),
      sharedPreferencesProvider.overrideWithValue(prefs),
      obdSessionProvider.overrideWith(HubElm.new),
      ecuStudioSessionProvider.overrideWith(_Stages.new),
      ecuStudioIdentityProvider.overrideWith(_Results.new),
      ecuStudioClockProvider.overrideWithValue(() => HubRig.now),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

Future<GoRouter> _pump(
  WidgetTester tester,
  ProviderContainer c, {
  String location = EcuStudioRoutes.hub,
  bool settings = false,
  double width = 390,
  double height = 900,
  double scale = 1,
  Locale locale = const Locale('en'),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, height);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final router = GoRouter(
    initialLocation: location,
    routes: [
      GoRoute(
        path: EcuStudioRoutes.hub,
        builder: (_, _) => const EcuStudioScreen(),
      ),
      GoRoute(
        path: SettingsScreen.path,
        builder: (_, _) => settings
            ? const SettingsScreen()
            : const Scaffold(body: Text('settings stub')),
      ),
      for (final entry in _tools.entries)
        GoRoute(
          path: entry.key,
          builder: (_, _) => EcuStudioScreen(tool: entry.value),
        ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: localizedMaterialAppRouter(
        routerConfig: router,
        locale: locale,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

Finder key(String value) => find.byKey(ValueKey(value));

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

VehicleIdentitySnapshot _snapshot({int generation = 1}) =>
    VehicleIdentitySnapshot(
      origin: IdentityOrigin.demo,
      backendId: 'fake',
      connectionGeneration: generation,
      capturedAt: Duration.zero,
      readStates: const {},
      supportKnown: true,
      requestsSent: 5,
      responders: [
        ResponderIdentity(
          sourceAddress: DiagnosticSourceAddress('7EA'),
          vin: Mode09Codec.decodeVin(ApplicationPdu(vin1Pdu)),
          calibrationIds: Mode09Codec.decodeCalibrationIds(
            ApplicationPdu(calibrationSynthPdu),
          ),
          cvns: Mode09Codec.decodeCvns(ApplicationPdu(cvnPdu)),
          ecuName: Mode09Codec.decodeEcuName(ApplicationPdu(ecuNamePdu)),
        ),
        ResponderIdentity(
          sourceAddress: DiagnosticSourceAddress('7EC'),
          vin: Mode09Codec.decodeVin(ApplicationPdu(bmsNotAVinPdu)),
          calibrationIds: IdentityField.malformed(
            Mode09MalformedReason.wrongLength,
            [0x49, 4, 1, 0xfe],
          ),
          cvns: const IdentityField.unsupported(),
          ecuName: IdentityField.negative(0x31, [0x7f, 9, 0x31]),
        ),
      ],
    );

void main() {
  testWidgets(
    'locked deep link renders only the explanation and returns to settings at 320 dp / 2x',
    (tester) async {
      final c = await _container(enabled: false);
      await _pump(tester, c, width: 320, scale: 2, locale: testUiLocale);
      expect(key('ecu_studio_locked'), findsOneWidget);
      expect(key('ecu_studio_hub'), findsNothing);
      expect(c.exists(ecuStudioSessionProvider), isFalse);
      expect(tester.takeException(), isNull);
      await _tap(tester, find.byType(TextButton));
      expect(find.text('settings stub'), findsOneWidget);
    },
  );

  testWidgets(
    'settings asks for consent, respects cancellation, opens hub and hides tile after disabling',
    (tester) async {
      final c = await _container(enabled: false);
      final router = await _pump(
        tester,
        c,
        location: SettingsScreen.path,
        settings: true,
      );
      final toggle = key('ecu_studio_access_switch');
      await tester.scrollUntilVisible(
        toggle,
        350,
        scrollable: find.byType(Scrollable).first,
      );
      await _tap(tester, toggle);
      expect(
        find.textContaining('not been verified with a physical adapter or ECU'),
        findsOneWidget,
      );
      expect(
        find.textContaining('ECU programming is unavailable'),
        findsOneWidget,
      );
      expect(key('ecu_studio_consent_offline_notice'), findsNothing);
      await _tap(tester, find.widgetWithText(TextButton, 'Cancel'));
      expect(c.read(ecuStudioAccessProvider), isFalse);
      expect(key('ecu_studio_entry'), findsNothing);
      await _tap(tester, toggle);
      await _tap(tester, key('ecu_studio_consent'));
      expect(c.read(ecuStudioAccessProvider), isTrue);
      await _tap(tester, key('ecu_studio_entry'));
      expect(key('ecu_studio_hub'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      await _tap(tester, toggle);
      expect(key('ecu_studio_entry'), findsNothing);
    },
  );

  testWidgets(
    'settings consent on a host without USB host states the Android requirement',
    (tester) async {
      final c = await _container(enabled: false, host: false);
      await _pump(tester, c, location: SettingsScreen.path, settings: true);
      final toggle = key('ecu_studio_access_switch');
      await tester.scrollUntilVisible(
        toggle,
        350,
        scrollable: find.byType(Scrollable).first,
      );
      await _tap(tester, toggle);
      expect(
        find.textContaining('not been verified with a physical adapter or ECU'),
        findsOneWidget,
      );
      expect(key('ecu_studio_consent_offline_notice'), findsOneWidget);
      expect(
        find.text(
          'The adapter link requires an Android phone with USB host support. '
          'You can use the ROM workspace and the simulator offline.',
        ),
        findsOneWidget,
      );
      await _tap(tester, find.widgetWithText(TextButton, 'Cancel'));
      expect(c.read(ecuStudioAccessProvider), isFalse);
    },
  );

  testWidgets('every adapter stage shows exactly its valid actions', (
    tester,
  ) async {
    final c = await _container();
    await _pump(tester, c, height: 1500);
    final controller = c.read(ecuStudioSessionProvider.notifier) as _Stages;
    final scenarios = <(EcuStudioSessionState, String, List<String>)>[
      (
        const EcuStudioSessionState(StudioSessionStage.unavailable),
        'USB host unavailable.',
        [],
      ),
      (
        const EcuStudioSessionState(StudioSessionStage.idle),
        'No adapter session',
        ['ecu_list'],
      ),
      (
        const EcuStudioSessionState(StudioSessionStage.listing),
        'Looking for USB adapters',
        ['ecu_close'],
      ),
      (
        EcuStudioSessionState.candidates(const []),
        'No OpenPort devices found.',
        ['ecu_list'],
      ),
      (
        EcuStudioSessionState.candidates(const [
          deviceOne,
          deviceTwo,
          UsbCandidate(
            deviceName: 'card',
            vendorId: 0x403,
            productId: 0xcc4c,
            verdict: UsbCandidateVerdict.storageModeRemoveSdCard,
          ),
        ]),
        'Remove the microSD card',
        ['ecu_select_usb/one', 'ecu_select_usb/two', 'ecu_list'],
      ),
      (
        const EcuStudioSessionState(
          StudioSessionStage.requestingPermission,
          device: deviceTwo,
        ),
        'Waiting for USB permission',
        ['ecu_close'],
      ),
      (
        const EcuStudioSessionState(StudioSessionStage.permissionDenied),
        'USB permission denied.',
        ['ecu_list'],
      ),
      (
        const EcuStudioSessionState(StudioSessionStage.opening),
        'Opening and identifying',
        ['ecu_close'],
      ),
      (
        const EcuStudioSessionState(
          StudioSessionStage.adapterIdentified,
          firmware: '1.17.4877',
        ),
        'Adapter identified',
        ['ecu_channel', 'ecu_pin16', 'ecu_close'],
      ),
      (
        const EcuStudioSessionState(StudioSessionStage.openingChannel),
        'Opening the CAN channel',
        ['ecu_close'],
      ),
      (
        const EcuStudioSessionState(StudioSessionStage.channelOpen),
        'CAN channel open',
        ['ecu_pin16', 'ecu_close'],
      ),
      (
        const EcuStudioSessionState(
          StudioSessionStage.closed,
          cause: StudioCloseCause.writeOutcomeUnknown,
        ),
        'A command may have been sent.',
        ['ecu_list'],
      ),
    ];
    for (final (state, text, actions) in scenarios) {
      controller.show(state);
      await tester.pumpAndSettle();
      final panel = key('ecu_studio_adapter');
      expect(
        find.descendant(of: panel, matching: find.textContaining(text)),
        findsOneWidget,
      );
      final buttons = tester.widgetList<OutlinedButton>(
        find.descendant(of: panel, matching: find.byType(OutlinedButton)),
      );
      expect(buttons.map((b) => (b.key! as ValueKey<String>).value), actions);
      for (final action in actions) {
        final finder = key(action);
        expect(tester.getSemantics(finder).label, isNotEmpty);
        expect(tester.getSize(finder).height, greaterThanOrEqualTo(48));
      }
      if (state.firmware != null) {
        expect(find.text('Adapter firmware 1.17.4877'), findsOneWidget);
      }
      expect(
        tester.widget<OutlinedButton>(key('ecu_read_identity')).onPressed !=
            null,
        state.stage == StudioSessionStage.channelOpen,
      );
      expect(
        tester.widget<ListTile>(key(EcuStudioRoutes.logger)).enabled,
        state.stage == StudioSessionStage.channelOpen,
      );
    }
  });

  testWidgets('a locked offline tool explains its platform before opt-in', (
    tester,
  ) async {
    final container = await _container(enabled: false, host: false);
    await _pump(tester, container, location: EcuStudioRoutes.rom);
    expect(key('ecu_studio_locked'), findsOneWidget);
    expect(
      find.textContaining('requires an Android phone with USB host support'),
      findsOneWidget,
    );
    expect(key('ecu_studio_adapter'), findsNothing);
  });

  testWidgets(
    'an unsupported host offers both offline tools and explains USB host',
    (tester) async {
      final c = await _container(host: false);
      final router = await _pump(tester, c, width: 320, scale: 2);
      expect(
        find.textContaining('requires an Android phone with USB host support'),
        findsOneWidget,
      );
      expect(key(EcuStudioRoutes.rom), findsOneWidget);
      expect(key(EcuStudioRoutes.simulator), findsOneWidget);
      expect(key(EcuStudioRoutes.logger), findsNothing);
      expect(key('ecu_studio_adapter'), findsNothing);
      expect(key('ecu_read_identity'), findsNothing);
      router.go(EcuStudioRoutes.logger);
      await tester.pumpAndSettle();
      expect(find.byType(EcuStudioLoggerScreen), findsNothing);
      expect(key(EcuStudioRoutes.rom), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('the rig adapter is labelled beside its simulated readings', (
    tester,
  ) async {
    final c = await _container();
    await _pump(tester, c);
    (c.read(ecuStudioSessionProvider.notifier) as _Stages).show(
      const EcuStudioSessionState(
        StudioSessionStage.adapterIdentified,
        device: SimulatedAdapterPipe.candidate,
        firmware: '1.2.3',
      ),
    );
    await tester.pump();
    final panel = key('ecu_studio_adapter');
    expect(
      find.descendant(
        of: panel,
        matching: find.text('Simulated adapter (rig build)'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: panel,
        matching: find.text('Simulated OpenPort (network)'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Start explains the same profile revocation as the hub', (
    tester,
  ) async {
    final h = LoggerHarness(
      registry: EcuProfileRegistry.fromJsonStrings([
        seal(profileDocument(revoked: true)),
      ]),
    );
    addTearDown(h.dispose);
    await h.ready();
    h.select(['P1']);
    tester.view.physicalSize = const Size(480, 5500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: h.container,
        child: localizedMaterialApp(
          locale: const Locale('en'),
          home: const EcuStudioLoggerScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _tap(tester, key('ecu_studio_logger_start'));
    expect(
      find.text('Logging did not start. The profile has been withdrawn.'),
      findsOneWidget,
    );
    // A vetoed run sends nothing, not even the SSM capability probe (UI
    // review U1).
    expect(h.link.sentBytes, isEmpty);
  });

  testWidgets(
    'unknown profile table, offline navigation and wide two-column layout',
    (tester) async {
      final c = await _container();
      final router = await _pump(tester, c, width: 840);
      expect(
        tester.getTopLeft(key('ecu_studio_notice')).dy,
        tester.getTopLeft(key('ecu_studio_adapter')).dy,
      );
      expect(
        tester.getTopLeft(key('ecu_studio_adapter')).dx,
        greaterThan(tester.getTopLeft(key('ecu_studio_notice')).dx),
      );
      expect(find.text('Profile unknown'), findsOneWidget);
      expect(find.text('Allowed by profile rules'), findsOneWidget);
      expect(find.text('Blocked by profile rules'), findsNWidgets(5));
      final operations = c.read(ecuStudioIdentityProvider).operations;
      expect(
        operations.entries
            .where((e) => e.value.allowed)
            .map((e) => e.key.stableId),
        ['offline_edit'],
      );
      expect(
        find.text('No ECU profile has been identified.'),
        findsNWidgets(3),
      );
      expect(
        find.text('A live vehicle identity is required.'),
        findsNWidgets(3),
      );
      expect(
        find.text('Read the ECU identity for this connection in the hub.'),
        findsNWidgets(2),
      );
      for (final id in [
        'generic_obd_read',
        'enhanced_logging',
        'rom_backup',
        'offline_edit',
        'bench_program',
        'live_program',
      ]) {
        expect(key('ecu_operation_$id'), findsOneWidget);
      }
      final logger = key(EcuStudioRoutes.logger);
      await _tap(tester, logger);
      expect(key('ecu_studio_hub'), findsOneWidget);
      for (final entry in _tools.entries) {
        final path = entry.key;
        if (path == EcuStudioRoutes.logger) {
          (c.read(ecuStudioSessionProvider.notifier) as _Stages).show(
            const EcuStudioSessionState(StudioSessionStage.channelOpen),
          );
          await tester.pumpAndSettle();
        }
        await _tap(tester, key(path));
        expect(find.byType(entry.value.runtimeType), findsOneWidget);
        router.pop();
        await tester.pumpAndSettle();
      }
    },
  );

  testWidgets(
    'per-responder data, raw disclosure and VIN privacy at 320 dp / 2x',
    (tester) async {
      final c = await _container();
      await _pump(tester, c, width: 320, scale: 2);
      final controller = c.read(ecuStudioIdentityProvider.notifier) as _Results;
      final snapshot = _snapshot();
      final registry = EcuProfileRegistry.fromJsonStrings([
        seal(profileDocument()),
      ]);
      final session = c.read(ecuStudioSessionProvider.notifier) as _Stages;
      session.show(
        EcuStudioSessionState(
          StudioSessionStage.channelOpen,
          firmware: '1.17.4877',
          pin16: Pin16Observation(
            12480,
            HubRig.now.subtract(const Duration(seconds: 37)),
          ),
        ),
      );
      controller.show(
        EcuStudioIdentityState(
          snapshot: snapshot,
          match: registry.match(snapshot),
        ),
      );
      await tester.pumpAndSettle();
      expect(controller.requests, 0);
      await _tap(tester, key('ecu_read_identity'));
      expect(controller.requests, 1);
      expect(tester.takeException(), isNull);
      expect(
        find.textContaining('Adapter pin 16 measured 12480 mV on '),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(key('ecu_studio_notice')).dx,
        tester.getTopLeft(key('ecu_studio_adapter')).dx,
      );
      for (final text in [
        'Measured 37 s ago',
        'Responding ECU 7EA',
        'Responding ECU 7EC',
        'TEL••••••••••0001',
        'SYNTHCAL00000001',
        '1A2B3C4D',
        'One distinct VIN reported',
        'Demo identity (simulated)',
        'Hardware part number',
        'Vehicle market',
        'Vehicle model year',
        'Transmission type',
        'Evidence claims: 0 confirmed, 0 inferred, 1 unverified.',
        'Unsupported by this ECU',
        'Negative ECU response',
        'Candidate profile. Still unconfirmed:',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(find.text('Malformed reply'), findsNWidgets(2));
      expect(find.textContaining(syntheticVin1), findsNothing);
      await tester.ensureVisible(find.text('TEL••••••••••0001'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel(RegExp(syntheticVin1)), findsNothing);
      expect(
        find.text('Show raw bytes for Vehicle identification number (VIN)'),
        findsNothing,
      );
      final raw = find.text('Show raw bytes for Calibration IDs');
      await _tap(tester, raw);
      expect(find.text('490401FE'), findsOneWidget);
      await _tap(tester, key('ecu_reveal_vin'));
      expect(find.text(syntheticVin1), findsOneWidget);
      await tester.ensureVisible(find.text(syntheticVin1));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel(RegExp(syntheticVin1)), findsWidgets);
      await _tap(
        tester,
        find.text('Show raw bytes for Vehicle identification number (VIN)'),
      );
      expect(find.text(Mode09Codec.hexOf(bmsNotAVinPdu)), findsOneWidget);
      controller.show(
        EcuStudioIdentityState(snapshot: _snapshot(generation: 2)),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining(syntheticVin1), findsNothing);
      expect(find.text(Mode09Codec.hexOf(bmsNotAVinPdu)), findsNothing);
      expect(find.bySemanticsLabel(RegExp(syntheticVin1)), findsNothing);
      for (final target in [
        key('ecu_reveal_vin'),
        key('ecu_read_identity'),
        key(EcuStudioRoutes.simulator),
      ]) {
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        expect(tester.getSemantics(target).label, isNotEmpty);
        expect(tester.getSize(target).height, greaterThanOrEqualTo(48));
      }
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );

  testWidgets(
    'pushed logger retains the session and ELM exclusion; leaving the hub releases USB',
    (tester) async {
      final r = await HubRig.create();
      addTearDown(r.container.dispose);
      final router = await _pump(tester, r.container);
      await _tap(tester, key('ecu_list'));
      await _tap(tester, key('ecu_select_usb/two'));
      await _tap(tester, key('ecu_channel'));
      await _tap(tester, key(EcuStudioRoutes.logger));
      expect(r.container.read(ecuStudioActiveLinkProvider), isNotNull);
      r.elm.connected(true);
      await tester.pumpAndSettle();
      expect(r.state.cause, StudioCloseCause.elmConnected);
      expect(r.container.read(ecuStudioActiveLinkProvider), isNull);
      // Stream cancellation can complete on the host event loop.
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
      expect(r.usb.pipes.single.isOpen, isFalse);
      router.pop();
      r.elm.connected(false);
      await tester.pumpAndSettle();
      await _tap(tester, key('ecu_list'));
      expect(r.state.stage, StudioSessionStage.candidates);
      await _tap(tester, key('ecu_select_usb/two'));
      await _tap(tester, key('ecu_channel'));
      final extraListener = r.listen();
      addTearDown(extraListener.close);
      router.go(SettingsScreen.path);
      await tester.pumpAndSettle();
      expect(r.usb.pipes.last.isOpen, isFalse);
      expect(r.container.read(ecuStudioActiveLinkProvider), isNull);
    },
  );
}
