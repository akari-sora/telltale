// The way out of the app's storage for ECU Studio exports: the folder
// listing, a copy handed to the system "save as" dialog, and deletion.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/rom/workspace/rom_workspace.dart';
import 'package:torque_obd/state/artifact_operation_gate.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_exports.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_seams.dart';

import 'support/fake_file_picker_platform.dart';
import 'support/rom_studio_harness.dart';

void main() {
  late Directory root;
  late Directory folder;
  late ArtifactOperationGate gate;
  late DirectoryEcuStudioExportStore store;

  setUp(() {
    root = Directory.systemTemp.createTempSync('rom_exports_test');
    folder = Directory('${root.path}/ecu_studio/exports');
    gate = ArtifactOperationGate();
    store = DirectoryEcuStudioExportStore(
      directory: () async => folder,
      gate: gate,
      ownerId: 'test',
    );
  });
  tearDown(() => root.deleteSync(recursive: true));

  File write(String name, List<int> bytes, {DateTime? modified}) {
    final file = File('${folder.path}/$name')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes);
    if (modified != null) file.setLastModifiedSync(modified);
    return file;
  }

  group('the folder', () {
    test('a folder never written to lists nothing', () async {
      final listing = await store.list();
      expect(listing.files, isEmpty);
      expect(listing.total, 0);
    });

    test('lists regular files only, newest first, with their sizes', () async {
      write('old.bin', [1], modified: DateTime(2026, 1, 1));
      write('new.bin', [1, 2, 3], modified: DateTime(2026, 6, 1));
      Directory('${folder.path}/sub').createSync();
      Link('${folder.path}/link.bin').createSync('${root.path}/elsewhere');
      final listing = await store.list();
      expect(
        [for (final file in listing.files) file.name],
        ['new.bin', 'old.bin'],
      );
      expect(listing.files.first.length, 3);
      expect(listing.total, 2);
    });

    test('lists at most the newest 200 and counts the rest', () async {
      for (var i = 0; i < 203; i++) {
        write('f$i.csv', [
          i % 256,
        ], modified: DateTime(2026, 1, 1).add(Duration(minutes: i)));
      }
      final listing = await store.list();
      expect(listing.files, hasLength(200));
      expect(listing.total, 203);
      expect(listing.files.first.name, 'f202.csv');
    });
  });

  group('reading for a copy', () {
    test('returns the bytes and leaves the gate free', () async {
      write('a.bin', [9, 8]);
      final read = await store.read('a.bin');
      expect(read.bytes, [9, 8]);
      expect(read.refusal, isNull);
      expect(gate.snapshot.isIdle, isTrue);
    });

    test('reads nothing while the gate is taken', () async {
      write('a.bin', [9, 8]);
      final other = gate.tryAcquire('recorder', ArtifactOperation.record);
      final read = await store.read('a.bin');
      expect(read.bytes, isNull);
      expect(read.refusal, EcuStudioExportFileOutcome.busy);
      gate.release(other.token!);
    });

    test('a name that is not a plain file name reads nothing', () async {
      final outside = File('${root.path}/ecu_studio/secret.bin')
        ..createSync(recursive: true);
      outside.writeAsBytesSync([1]);
      for (final name in ['../secret.bin', '..', '', 'a/b.bin']) {
        final read = await store.read(name);
        expect(read.refusal, EcuStudioExportFileOutcome.missing, reason: name);
      }
    });

    test('a link in the folder is not followed', () async {
      final target = File('${root.path}/target.bin')..writeAsBytesSync([5]);
      folder.createSync(recursive: true);
      Link('${folder.path}/l.bin').createSync(target.path);
      final read = await store.read('l.bin');
      expect(read.refusal, EcuStudioExportFileOutcome.missing);
    });

    test('a file above the copy cap is refused unread', () async {
      final big = write('big.bin', const []);
      final handle = big.openSync(mode: FileMode.append)
        ..truncateSync(DirectoryEcuStudioExportStore.maxCopyBytes + 1);
      handle.closeSync();
      final read = await store.read('big.bin');
      expect(read.refusal, EcuStudioExportFileOutcome.unreadable);
    });
  });

  group('deleting', () {
    test('removes the file and leaves the gate free', () async {
      final file = write('a.bin', [1]);
      expect(await store.delete('a.bin'), EcuStudioExportFileOutcome.deleted);
      expect(file.existsSync(), isFalse);
      expect(gate.snapshot.isIdle, isTrue);
    });

    test('a file already gone is reported as such', () async {
      expect(await store.delete('a.bin'), EcuStudioExportFileOutcome.missing);
    });

    test('nothing is deleted while the gate is taken', () async {
      final file = write('a.bin', [1]);
      final other = gate.tryAcquire('share', ArtifactOperation.export);
      expect(await store.delete('a.bin'), EcuStudioExportFileOutcome.busy);
      expect(file.existsSync(), isTrue);
      gate.release(other.token!);
    });

    test('a link is never followed to its target', () async {
      final target = File('${root.path}/target.bin')..writeAsBytesSync([5]);
      folder.createSync(recursive: true);
      Link('${folder.path}/l.bin').createSync(target.path);
      expect(await store.delete('l.bin'), EcuStudioExportFileOutcome.missing);
      expect(target.existsSync(), isTrue);
      expect(
        await store.delete('../target.bin'),
        EcuStudioExportFileOutcome.missing,
      );
      expect(target.existsSync(), isTrue);
    });
  });

  test('the dialog is told what kind of file it receives', () {
    expect(ecuStudioExportMimeType('x.CSV'), 'text/csv');
    expect(ecuStudioExportMimeType('x.manifest.json'), 'application/json');
    expect(ecuStudioExportMimeType('x.bin'), 'application/octet-stream');
  });

  group('an export taken out of the app', () {
    late RomHarness h;
    late ProviderSubscription<AsyncValue<EcuStudioExportFiles>> files;

    setUp(() {
      h = RomHarness(
        sink: DocumentsRomStudioExportSink(
          documentsDirectory: () async => root,
          gate: gate,
        ),
        // The ROM folder as the app opens it: image and manifest pairs.
        store: DirectoryEcuStudioExportStore(
          directory: () async => folder,
          gate: gate,
          ownerId: 'test',
          romPairs: true,
        ),
      );
      files = h.container.listen(romStudioExportFilesProvider, (_, _) {});
    });
    tearDown(() {
      files.close();
      h.dispose();
    });

    Future<EcuStudioExportFiles> settled() =>
        h.container.read(romStudioExportFilesProvider.future);

    EcuStudioExportFilesController controller() =>
        h.container.read(romStudioExportFilesProvider.notifier);

    Future<RomExported> saveOne() async {
      await h.ready();
      h.workspaceController.editCell(
        table: 'Fuel Map',
        row: 1,
        column: 2,
        value: 47.3,
      );
      final exported = h.workspaceController.prepareExport()! as RomExported;
      await h.workspaceController.save(exported);
      return exported;
    }

    test(
      'a saved export is listed, copied out byte for byte, then deleted',
      () async {
        final exported = await saveOne();
        final base =
            'stock-edited-${exported.report.exportSha256.substring(0, 8)}';
        final listing = await settled();
        expect(
          {for (final file in listing.files) file.name},
          {'$base.bin', '$base.manifest.json'},
        );

        await controller().saveCopy('$base.bin');
        final copy = h.saver.saved.single;
        expect(copy.fileName, '$base.bin');
        expect(copy.bytes, exported.image.toBytes());
        expect(copy.mimeType, 'application/octet-stream');
        expect(
          files.read().value!.outcome,
          EcuStudioExportFileOutcome.copySaved,
        );
        expect(files.read().value!.subject, '$base.bin');

        await controller().saveCopy('$base.manifest.json');
        expect(
          utf8.decode(h.saver.saved.last.bytes),
          exported.manifest.encode(),
        );
        expect(h.saver.saved.last.mimeType, 'application/json');

        // An export goes as one: deleting its image takes its manifest too.
        await controller().delete('$base.bin');
        expect(File('${folder.path}/$base.bin').existsSync(), isFalse);
        expect(
          File('${folder.path}/$base.manifest.json').existsSync(),
          isFalse,
        );
        final after = files.read().value!;
        expect(after.outcome, EcuStudioExportFileOutcome.pairDeleted);
        expect(after.files, isEmpty);
      },
    );

    test('a dismissed dialog and a failed dialog say so', () async {
      final exported = await saveOne();
      final name =
          'stock-edited-${exported.report.exportSha256.substring(0, 8)}.bin';
      await settled();
      h.saver.answer = false;
      await controller().saveCopy(name);
      expect(
        files.read().value!.outcome,
        EcuStudioExportFileOutcome.copyCancelled,
      );
      h.saver.fails = true;
      await controller().saveCopy(name);
      expect(
        files.read().value!.outcome,
        EcuStudioExportFileOutcome.copyFailed,
      );
      // Neither touched the app's copy.
      expect(File('${folder.path}/$name').existsSync(), isTrue);
    });

    test('a busy gate hands nothing to the dialog', () async {
      final exported = await saveOne();
      final name =
          'stock-edited-${exported.report.exportSha256.substring(0, 8)}.bin';
      await settled();
      final other = gate.tryAcquire('recorder', ArtifactOperation.record);
      await controller().saveCopy(name);
      expect(h.saver.saved, isEmpty);
      expect(files.read().value!.outcome, EcuStudioExportFileOutcome.busy);
      await controller().delete(name);
      expect(File('${folder.path}/$name').existsSync(), isTrue);
      gate.release(other.token!);
    });

    test('a folder that cannot be listed is a state, not an error', () async {
      files.close();
      h.dispose();
      h = RomHarness();
      h.exportStore.failListing = true;
      files = h.container.listen(romStudioExportFilesProvider, (_, _) {});
      final listing = await settled();
      // Not "no files": the panel names the failure instead.
      expect(listing.listFailed, isTrue);
      expect(listing.files, isEmpty);
    });
  });

  group('the system save dialog', () {
    late FilePickerPlatform original;
    late FakeFilePickerPlatform platform;
    late Directory temp;

    setUp(() {
      original = FilePickerPlatform.instance;
      platform = FakeFilePickerPlatform();
      FilePickerPlatform.instance = platform;
      temp = Directory('${root.path}/tmp')..createSync();
      // iOS stages the bytes in its temporary folder for the export dialog.
      platform.onSave = (name, bytes) =>
          File('${temp.path}/$name').writeAsBytesSync(bytes);
    });
    tearDown(() => FilePickerPlatform.instance = original);

    SystemEcuStudioFileSaver saver({required bool iOS}) =>
        SystemEcuStudioFileSaver(
          os: () => iOS ? EcuStudioHostOs.iOS : EcuStudioHostOs.macOS,
          temporaryDirectory: () => temp,
        );

    test('hands over the bytes and, on iOS, removes the staged copy', () async {
      final saved = await saver(iOS: true).saveCopy(
        fileName: 'x.bin',
        bytes: Uint8List.fromList([1, 2]),
        mimeType: 'application/octet-stream',
      );
      expect(saved, EcuStudioCopyResult.saved);
      expect(platform.saves.single.bytes, [1, 2]);
      // Staged in a folder of this copy's own; the dialog shows the name.
      expect(platform.saves.single.fileName, endsWith('/x.bin'));
      expect(temp.listSync(), isEmpty);
    });

    test('a dismissed or failed dialog leaves no staged copy either', () async {
      platform.saveAnswer = null;
      expect(
        await saver(iOS: true).saveCopy(
          fileName: 'x.bin',
          bytes: Uint8List(1),
          mimeType: 'application/octet-stream',
        ),
        EcuStudioCopyResult.cancelled,
      );
      expect(temp.listSync(), isEmpty);
      platform.saveFails = true;
      await expectLater(
        saver(iOS: true).saveCopy(
          fileName: 'x.bin',
          bytes: Uint8List(1),
          mimeType: 'application/octet-stream',
        ),
        throwsStateError,
      );
      expect(temp.listSync(), isEmpty);
    });

    test('switched off before the dialog: nothing is handed over', () async {
      for (final iOS in [true, false]) {
        expect(
          await saver(iOS: iOS).saveCopy(
            fileName: 'x.bin',
            bytes: Uint8List(1),
            mimeType: 'application/octet-stream',
            allowed: () => false,
          ),
          EcuStudioCopyResult.cancelled,
        );
      }
      expect(platform.saves, isEmpty);
      expect(temp.listSync(), isEmpty);
    });

    test('outside iOS nothing in the temporary folder is touched', () async {
      await saver(iOS: false).saveCopy(
        fileName: 'x.bin',
        bytes: Uint8List(1),
        mimeType: 'application/octet-stream',
      );
      expect(File('${temp.path}/x.bin').existsSync(), isTrue);
    });
  });
}
