// An export is shown in a summary and confirmed later. Whatever is written
// must be what the summary showed: an export prepared before the working
// copy changed (an edit, an undo, a reopen) is refused and nothing is
// written.
import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/rom/workspace/rom_workspace.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_seams.dart';

import 'support/rom_studio_harness.dart';

void main() {
  late RomHarness h;

  setUp(() async {
    h = RomHarness();
    await h.ready();
    h.workspaceController.editCell(
      table: 'Fuel Map',
      row: 1,
      column: 2,
      value: 47.3,
    );
  });
  tearDown(() {
    expect(h.picker.answers, isEmpty, reason: 'unused dialog answers');
    h.dispose();
  });

  FakeExportSink sink() => h.sink as FakeExportSink;

  RomExported prepare() =>
      h.workspaceController.prepareExport()! as RomExported;

  void expectRefusedUnwritten() {
    expect(sink().saves, isEmpty);
    expect(h.workspace.lastSave, isA<RomStudioSaveFailed>());
    expect(h.workspace.savedExport, isNull);
  }

  test('an export prepared before a further edit is refused', () async {
    final prepared = prepare();
    h.workspaceController.editCell(
      table: 'Fuel Map',
      row: 0,
      column: 0,
      value: 9,
    );
    await h.workspaceController.save(prepared);
    expectRefusedUnwritten();
  });

  test('an export prepared before an undo is refused', () async {
    final prepared = prepare();
    h.workspaceController.undo();
    await h.workspaceController.save(prepared);
    expectRefusedUnwritten();
  });

  test('an export prepared before the workspace reopened is refused', () async {
    final prepared = prepare();
    // A new profile statement reopens the workspace on the same file.
    h.imageController.chooseProfile(null);
    await h.workspaceController.save(prepared);
    expectRefusedUnwritten();
  });

  test(
    'an export confirmed on the revision it was prepared on is written',
    () async {
      final prepared = prepare();
      await h.workspaceController.save(prepared);
      expect(sink().saves, hasLength(1));
      expect(sink().saves.single.imageBytes, prepared.image.toBytes());
      expect(h.workspace.lastSave, isA<RomStudioSaved>());
    },
  );
}
