// Switching ECU Studio off in Settings withdraws the ROM workspace at once.
// An edit, undo or export that arrives afterwards does nothing, and an
// export already being written stops before it creates, writes or publishes
// anything more, keeping nothing of what it had staged or published. A copy
// out of the app or a deletion holds access the same way: once withdrawn it
// stays withdrawn for that action, even if ECU Studio is switched on again.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/rom/workspace/rom_workspace.dart';
import 'package:torque_obd/state/artifact_operation_gate.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_access.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_exports.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_seams.dart';

import 'support/rom_studio_harness.dart';

void main() {
  void edit(RomHarness h) => h.workspaceController.editCell(
    table: 'Fuel Map',
    row: 1,
    column: 2,
    value: 47.3,
  );

  group('the workspace after ECU Studio is switched off', () {
    late RomHarness h;

    setUp(() async {
      h = RomHarness();
      await h.ready();
    });
    tearDown(() => h.dispose());

    test('takes no edit', () async {
      final revision = h.workspace.revision;
      await h.switchStudioOff();
      edit(h);
      expect(h.workspace.hasChanges, isFalse);
      expect(h.workspace.revision, revision);
    });

    test('takes no undo or redo', () async {
      edit(h);
      await h.switchStudioOff();
      h.workspaceController.undo();
      expect(h.workspace.hasChanges, isTrue);
      h.workspaceController.redo();
      expect(h.workspace.hasChanges, isTrue);
    });

    test('prepares no export', () async {
      edit(h);
      await h.switchStudioOff();
      expect(h.workspaceController.prepareExport(), isNull);
    });
  });

  group('an export being written when ECU Studio is switched off', () {
    late Directory root;

    setUp(() => root = Directory.systemTemp.createTempSync('rom_withdrawal'));
    tearDown(() => root.deleteSync(recursive: true));

    for (final step in RomStudioSaveStep.values) {
      test('at ${step.name} stops and keeps nothing', () async {
        late RomHarness h;
        h = RomHarness(
          sink: DocumentsRomStudioExportSink(
            documentsDirectory: () async => root,
            gate: ArtifactOperationGate(),
            onStep: (reached) async {
              if (reached == step) await h.switchStudioOff();
            },
          ),
        );
        addTearDown(h.dispose);
        await h.ready();
        edit(h);
        final prepared = h.workspaceController.prepareExport()! as RomExported;
        await h.workspaceController.save(prepared);

        final exports = Directory('${root.path}/$romStudioExportFolder');
        expect(exports.listSync().whereType<File>(), isEmpty);
        expect(
          Directory('${exports.path}/$romStudioExportStagingFolder').listSync(),
          isEmpty,
        );
        expect(h.workspace.lastSave, isNot(isA<RomStudioSaved>()));
      });
    }
  });

  group('a copy or a deletion of an exported file', () {
    const image = 'stock-edited-0123abcd.bin';
    late RomHarness h;
    late ProviderSubscription<AsyncValue<EcuStudioExportFiles>> files;

    setUp(() async {
      h = RomHarness();
      h.exportStore.addPair('stock-edited-0123abcd', [1, 2], [3]);
      files = h.container.listen(romStudioExportFilesProvider, (_, _) {});
      await h.container.read(romStudioExportFilesProvider.future);
    });
    tearDown(() {
      files.close();
      h.dispose();
    });

    EcuStudioExportFilesController controller() =>
        h.container.read(romStudioExportFilesProvider.notifier);

    test('may not go on once switched off while its dialog is open', () async {
      h.saver.whileOpen = h.switchStudioOff;
      await controller().saveCopy(image);
      expect(h.saver.allowedAfterwards, [false]);
    });

    test('stays withdrawn when switched off and on again meanwhile', () async {
      h.saver.whileOpen = () async {
        await h.switchStudioOff();
        await h.container
            .read(ecuStudioAccessProvider.notifier)
            .setEnabled(true);
      };
      await controller().saveCopy(image);
      expect(h.saver.allowedAfterwards, [false]);
    });

    test('does not start once switched off', () async {
      await h.switchStudioOff();
      await controller().saveCopy(image);
      await controller().delete(image);
      expect(h.saver.saved, isEmpty);
      expect(h.exportStore.deleted, isEmpty);
    });
  });
}
