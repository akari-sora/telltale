// Turning ECU Studio off in Settings while a page the ROM workspace pushed
// is open. The table and review pages are pushed above the guarded route, so
// the route's own switch does not reach them: they must close, every sheet or
// dialog still waiting for an answer must go, and nothing may be written.
import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ui/screens/ecu_studio/rom/ecu_studio_rom_screen.dart';

import '../../state/rom/support/rom_studio_harness.dart';
import 'support/rom_screen_pump.dart';

void main() {
  late RomHarness h;

  setUp(() => h = RomHarness());
  tearDown(() {
    expect(h.picker.answers, isEmpty, reason: 'unused dialog answers');
    h.dispose();
  });

  FakeExportSink sink() => h.sink as FakeExportSink;

  void editOneCell() => h.workspaceController.editCell(
    table: 'Fuel Map',
    row: 0,
    column: 0,
    value: 9,
  );

  void expectLockedAndClosed() {
    expect(find.byKey(studioLockedPanel), findsOneWidget);
    expect(find.byType(EcuStudioRomScreen), findsNothing);
    expect(find.byKey(romKey('table_view')), findsNothing);
    expect(find.byKey(romKey('edit_field')), findsNothing);
    expect(find.byKey(romKey('review_view')), findsNothing);
    expect(find.byKey(romKey('export')), findsNothing);
  }

  testWidgets('the table page closes when ECU Studio is switched off', (
    tester,
  ) async {
    await h.ready();
    await pumpRomRoute(tester, h, guarded: true);
    await tapVisible(tester, find.text('Fuel Map'));
    await tapVisible(tester, find.byKey(romKey('cell_0_0')));
    expect(find.byKey(romKey('edit_field')), findsOneWidget);

    await h.switchStudioOff();
    await tester.pumpAndSettle();
    expectLockedAndClosed();
  });

  testWidgets('the review page closes when ECU Studio is switched off', (
    tester,
  ) async {
    await h.ready();
    editOneCell();
    await pumpRomRoute(tester, h, guarded: true);
    await tapVisible(tester, find.byKey(romKey('review')));
    expect(find.byKey(romKey('review_view')), findsOneWidget);

    await h.switchStudioOff();
    await tester.pumpAndSettle();
    expectLockedAndClosed();
    expect(sink().saves, isEmpty);
  });

  testWidgets('an open export summary is dismissed and writes nothing', (
    tester,
  ) async {
    await h.ready();
    editOneCell();
    await pumpRomRoute(tester, h, guarded: true);
    await tapVisible(tester, find.byKey(romKey('review')));
    await tapVisible(tester, find.byKey(romKey('export')));
    expect(find.byKey(romKey('export_summary')), findsOneWidget);

    await h.switchStudioOff();
    await tester.pumpAndSettle();
    expect(find.byKey(romKey('export_summary')), findsNothing);
    expect(find.byKey(romKey('export_confirm')), findsNothing);
    expectLockedAndClosed();
    expect(sink().saves, isEmpty);
    expect(h.workspace.lastSave, isNull);
  });

  testWidgets('a question open over the workspace itself is dismissed', (
    tester,
  ) async {
    await h.ready();
    editOneCell();
    await pumpRomRoute(tester, h, guarded: true);
    final asked = h.picker.asked.length;
    // With edits, opening another file asks first.
    await tapVisible(tester, find.byKey(romKey('open_another_file')));
    expect(find.byKey(romKey('discard_dialog')), findsOneWidget);

    await h.switchStudioOff();
    await tester.pumpAndSettle();
    expect(find.byKey(romKey('discard_dialog')), findsNothing);
    expect(find.byKey(romKey('discard_confirm')), findsNothing);
    expectLockedAndClosed();
    // No file dialog was opened behind the switch.
    expect(h.picker.asked, hasLength(asked));
  });
}
