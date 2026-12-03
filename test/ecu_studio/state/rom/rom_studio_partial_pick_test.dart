// A pick the platform could not hand over in full. android_file_picker 1.0.1
// copies every chosen file into <cache>/file_picker/<time>/ and, when one
// copy fails, leaves the half-written copy there and answers with the others
// (FileUtils.openFileStream returns null, addFile skips the member). Such a
// pick is reported, never imported as a subset. The copies it returned go;
// the half-written one it did not return is left to the system, which clears
// its cache, because nothing proves which pick wrote it. On iOS the save
// dialog stages the bytes in the temporary folder; that staging must never
// replace or remove a file of another operation.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_seams.dart';

import 'support/fake_file_picker_platform.dart';
import 'support/rom_studio_harness.dart';

void main() {
  late Directory base;
  late Directory root;
  late FilePickerPlatform original;
  late FakeFilePickerPlatform platform;

  setUp(() {
    base = Directory.systemTemp.createTempSync('partial_pick_test');
    root = Directory('${base.path}/cache/file_picker')
      ..createSync(recursive: true);
    original = FilePickerPlatform.instance;
    platform = FakeFilePickerPlatform(copyRoot: root);
    FilePickerPlatform.instance = platform;
  });
  tearDown(() {
    FilePickerPlatform.instance = original;
    expect(platform.clearCalls, 0);
    base.deleteSync(recursive: true);
  });

  List<String> filesUnder(Directory directory) => [
    for (final entity in directory.listSync(recursive: true))
      if (entity is File) entity.path.substring(directory.path.length + 1),
  ]..sort();

  final child = utf8.encode(
    '<roms><rom base="TTWS1"><romid><xmlid>TTWS2</xmlid>'
    '$matchingRomId</romid></rom></roms>',
  );

  group('an Android pick with a member the platform dropped', () {
    late RomHarness h;

    setUp(() {
      h = RomHarness(
        filePicker: SystemRomStudioFilePicker(
          FilePickerCopyRemover(() async => root),
        ),
      );
    });
    tearDown(() => h.dispose());

    test('imports none of the definition files and says so', () async {
      platform
        ..nextPick = {'base.xml': definitionBytes(), 'child.xml': child}
        ..dropMembers = {'child.xml'};
      await h.definitionController.importFiles();
      expect(h.definition.files, isEmpty);
      expect(h.definition.romIds, isEmpty);
      expect(h.definition.problem?.failure, isNotNull);
      // The returned copy goes; the half-written one was never returned.
      expect(filesUnder(root), ['1000/child.xml']);
    });

    test(
      'with every member dropped is reported, not taken as closed',
      () async {
        platform
          ..nextPick = {'base.xml': definitionBytes()}
          ..dropMembers = {'base.xml'};
        await h.definitionController.importFiles();
        expect(h.definition.problem?.failure, isNotNull);
        expect(filesUnder(root), ['1000/base.xml']);
      },
    );

    test('keeps copies another feature made before', () async {
      final earlier = File('${root.path}/0500/other-feature.csv')
        ..createSync(recursive: true);
      platform
        ..nextPick = {'base.xml': definitionBytes(), 'child.xml': child}
        ..dropMembers = {'child.xml'};
      await h.definitionController.importFiles();
      expect(earlier.existsSync(), isTrue);
      expect(filesUnder(root), ['0500/other-feature.csv', '1000/child.xml']);
    });

    test('a complete pick of several files still imports them all', () async {
      platform.nextPick = {'base.xml': definitionBytes(), 'child.xml': child};
      await h.definitionController.importFiles();
      expect(h.definition.problem, isNull);
      expect(
        [for (final file in h.definition.files) file.name],
        ['base.xml', 'child.xml'],
      );
      expect(filesUnder(root), isEmpty);
    });

    test('a single image whose copy failed is reported, its partial copy '
        'left to the system', () async {
      platform
        ..nextPick = {'stock.bin': baselineBytes()}
        ..dropMembers = {'stock.bin'};
      await h.imageController.openImage();
      expect(h.image.image, isNull);
      expect(h.image.imageProblem?.failure, isNotNull);
      expect(filesUnder(root), ['1000/stock.bin']);
    });
  });

  group('the iOS save dialog staging', () {
    late Directory temp;

    setUp(() {
      temp = Directory('${base.path}/tmp')..createSync();
      // file_picker_darwin 1.0.1 writes the bytes to
      // NSTemporaryDirectory()/<fileName> before the export dialog.
      platform.onSave = (name, bytes) =>
          File('${temp.path}/$name').writeAsBytesSync(bytes);
    });

    SystemEcuStudioFileSaver saver() => SystemEcuStudioFileSaver(
      os: () => EcuStudioHostOs.iOS,
      temporaryDirectory: () => temp,
    );

    test('neither replaces nor removes a same-named file of another '
        'operation', () async {
      final other = File('${temp.path}/x.bin')..writeAsBytesSync([9, 9, 9]);
      await saver().saveCopy(
        fileName: 'x.bin',
        bytes: Uint8List.fromList([1, 2]),
        mimeType: 'application/octet-stream',
      );
      expect(other.readAsBytesSync(), [9, 9, 9]);
      expect(platform.saves.single.bytes, [1, 2]);
      // This save's own staging is gone; the other file is all that is left.
      expect(filesUnder(temp), ['x.bin']);
      expect(temp.listSync(), hasLength(1));
    });

    test('a dismissed or failed dialog removes only its own staging', () async {
      final other = File('${temp.path}/x.bin')..writeAsBytesSync([9, 9, 9]);
      platform.saveAnswer = null;
      await saver().saveCopy(
        fileName: 'x.bin',
        bytes: Uint8List.fromList([1, 2]),
        mimeType: 'application/octet-stream',
      );
      platform.saveFails = true;
      try {
        await saver().saveCopy(
          fileName: 'x.bin',
          bytes: Uint8List.fromList([1, 2]),
          mimeType: 'application/octet-stream',
        );
      } on Object {
        // A failed dialog may report itself either way; the files decide.
      }
      expect(other.readAsBytesSync(), [9, 9, 9]);
      expect(temp.listSync(), hasLength(1));
    });
  });
}
