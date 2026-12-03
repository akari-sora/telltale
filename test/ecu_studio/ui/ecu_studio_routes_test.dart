// The hub pushes these three paths (lib/ui/screens/ecu_studio/
// ecu_studio_screen.dart). This drives the app's own router, not a copy of
// its table, so a path the router does not know fails here instead of on a
// device.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_access.dart';
import 'package:torque_obd/ui/screens/connect/connect_screen.dart';
import 'package:torque_obd/ui/screens/ecu_studio/ecu_studio_routes.dart';
import 'package:torque_obd/ui/screens/ecu_studio/logger/ecu_studio_logger_screen.dart';
import 'package:torque_obd/ui/screens/ecu_studio/rom/ecu_studio_rom_screen.dart';
import 'package:torque_obd/ui/screens/ecu_studio/simulator/ecu_studio_simulator_screen.dart';

import '../../support/l10n_root_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late L10nRootHarness harness;

  setUp(() async {
    harness = L10nRootHarness();
    await harness.initialize();
  });

  tearDown(() async {
    await harness.dispose();
  });

  Future<void> expectRoute(
    WidgetTester tester,
    String path,
    Type screen,
  ) async {
    await harness.pumpApp(tester);
    final router = tester
        .widget<InheritedGoRouter>(find.byType(InheritedGoRouter).first)
        .goRouter;
    expect(find.byType(screen), findsNothing);
    // As the hub tile does it: pushed on top of the current page.
    unawaited(router.push<void>(path));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('ecu_studio_locked')), findsOneWidget);
    expect(find.byType(screen), findsNothing);

    final access = harness.appRef.read(ecuStudioAccessProvider.notifier);
    await access.setEnabled(true);
    await tester.pump();
    expect(find.byType(screen), findsOneWidget);
    expect(router.state.uri.path, path);
    await access.setEnabled(false);
    await tester.pump();
    expect(find.byKey(const Key('ecu_studio_locked')), findsOneWidget);
    expect(find.byType(screen), findsNothing);
    // The router is one object for the whole file; leave it on Connect.
    router.go(ConnectScreen.path);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(screen), findsNothing);
  }

  testWidgets('the ROM path opens the ROM workspace', (tester) async {
    await expectRoute(tester, EcuStudioRoutes.rom, EcuStudioRomScreen);
  });

  testWidgets('the logger path opens the logger', (tester) async {
    await expectRoute(tester, EcuStudioRoutes.logger, EcuStudioLoggerScreen);
  });

  testWidgets('the simulator path opens the simulator', (tester) async {
    await expectRoute(
      tester,
      EcuStudioRoutes.simulator,
      EcuStudioSimulatorScreen,
    );
  });
}
