// A "Discard your edits?" answer that arrives after the ROM screen has left
// the navigator. The steps that asked must drop the answer instead of using
// the screen's ref or context, which belong to a widget that is gone.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_seams.dart';
import 'package:torque_obd/ui/screens/ecu_studio/rom/ecu_studio_rom_screen.dart';

import '../../../support/localized_app.dart';
import '../../state/rom/support/rom_studio_harness.dart';
import 'support/rom_screen_pump.dart';

void main() {
  late RomHarness h;

  setUp(() => h = RomHarness());
  tearDown(() {
    expect(h.picker.answers, isEmpty, reason: 'unused dialog answers');
    h.dispose();
  });

  void editOneCell() => h.workspaceController.editCell(
    table: 'Fuel Map',
    row: 0,
    column: 0,
    value: 9,
  );

  /// The ROM screen pushed as a plain page over a stub, so a test can take
  /// it off the navigator while a dialog above it stays open.
  Future<(NavigatorState, Route<Object?>)> pushScreen(
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(420, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('below')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: h.container,
        child: localizedMaterialAppRouter(
          routerConfig: router,
          locale: const Locale('en'),
        ),
      ),
    );
    final navigator = router.routerDelegate.navigatorKey.currentState!;
    unawaited(
      navigator.push(
        MaterialPageRoute<void>(builder: (_) => const EcuStudioRomScreen()),
      ),
    );
    await tester.pumpAndSettle();
    final route = ModalRoute.of(
      tester.element(find.byType(EcuStudioRomScreen)),
    );
    return (navigator, route!);
  }

  Future<void> leaveAndConfirm(
    WidgetTester tester,
    NavigatorState navigator,
    Route<Object?> route,
  ) async {
    expect(find.byKey(romKey('discard_dialog')), findsOneWidget);
    navigator.removeRoute(route);
    await tester.pumpAndSettle();
    expect(find.byType(EcuStudioRomScreen), findsNothing);
    await tapVisible(tester, find.byKey(romKey('discard_confirm')));
    expect(tester.takeException(), isNull);
  }

  testWidgets('a profile change confirmed after the screen left is dropped', (
    tester,
  ) async {
    await h.ready();
    editOneCell();
    final (navigator, route) = await pushScreen(tester);
    await tapVisible(tester, find.byKey(romKey('choose_profile')));
    await tapVisible(tester, find.byKey(romKey('profile_option_none')));
    await leaveAndConfirm(tester, navigator, route);
    // The statement and the edits stay: the step was dropped, not half done.
    expect(h.image.profile, isNotNull);
    expect(h.workspace.hasChanges, isTrue);
  });

  testWidgets(
    'a definition change confirmed after the screen left is dropped',
    (tester) async {
      await h.openImage();
      h.picker.willReturnMany([
        pickedFile('base.xml', definitionBytes()),
        pickedFile(
          'child.xml',
          utf8.encode(
            '<roms><rom base="TTWS1"><romid><xmlid>TTWS2</xmlid>'
            '$matchingRomId</romid></rom></roms>',
          ),
        ),
      ]);
      await h.definitionController.importFiles();
      await h.definitionController.select('TTWS1');
      h.chooseProfile();
      editOneCell();
      expect(h.workspace.hasChanges, isTrue);
      final (navigator, route) = await pushScreen(tester);
      await tapVisible(tester, find.byKey(romKey('choose_definition')));
      await tapVisible(tester, find.byKey(romKey('definition_id_1')));
      await leaveAndConfirm(tester, navigator, route);
      expect(h.definition.selectedId, 'TTWS1');
      expect(h.workspace.hasChanges, isTrue);
    },
  );

  testWidgets(
    'opening another file confirmed after the screen left is dropped',
    (tester) async {
      await h.ready();
      editOneCell();
      final (navigator, route) = await pushScreen(tester);
      final asked = h.picker.asked.length;
      await tapVisible(tester, find.byKey(romKey('open_another_file')));
      await leaveAndConfirm(tester, navigator, route);
      expect(
        h.picker.asked.where((kind) => kind == RomStudioPickKind.romImage),
        hasLength(1),
      );
      expect(h.picker.asked, hasLength(asked));
      expect(h.workspace.hasChanges, isTrue);
    },
  );
}
