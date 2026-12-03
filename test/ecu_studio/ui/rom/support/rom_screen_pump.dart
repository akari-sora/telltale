/// Pumps the ROM workspace for widget tests, either bare or behind the same
/// Settings switch `lib/app.dart` puts in front of the route.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:torque_obd/ui/screens/ecu_studio/ecu_studio_routes.dart';
import 'package:torque_obd/ui/screens/ecu_studio/ecu_studio_screen.dart';
import 'package:torque_obd/ui/screens/ecu_studio/rom/ecu_studio_rom_screen.dart';

import '../../../../support/localized_app.dart';
import '../../../state/rom/support/rom_studio_harness.dart';

Key romKey(String name) => Key('ecu_studio_rom_$name');

/// The hub's panel for a tool route while ECU Studio is off.
const Key studioLockedPanel = Key('ecu_studio_locked');

/// Pumps the ROM route over [h]'s providers. With [guarded] the route is
/// built as the app builds it, `EcuStudioScreen(tool: EcuStudioRomScreen())`.
Future<GoRouter> pumpRomRoute(
  WidgetTester tester,
  RomHarness h, {
  bool guarded = false,
  Locale locale = const Locale('en'),
  // Tall enough that the lazy list builds every section at once.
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
    initialLocation: EcuStudioRoutes.rom,
    routes: [
      GoRoute(
        path: EcuStudioRoutes.rom,
        builder: (_, _) => guarded
            ? const EcuStudioScreen(tool: EcuStudioRomScreen())
            : const EcuStudioRomScreen(),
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
  // Duration.zero also runs the zero-delay timers Riverpod schedules for
  // state changed before the scope was mounted; a bare pump() would not.
  await tester.pump(Duration.zero);
  await tester.pump(Duration.zero);
  return router;
}

/// Taps [finder] after scrolling it into view.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
