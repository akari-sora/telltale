// The picker's copy of a chosen file. On Android file_picker 12 copies every
// pick into <cache>/file_picker/<time>/<name> (FileUtils.openFileStream) and
// never removes it. ECU Studio removes exactly the copies a pick returned, on
// every path, and nothing else: not the per-pick folder, not what a failed
// pick left behind (the system clears its cache), and never a file the
// operator owns.
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_image.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_seams.dart';

import 'support/fake_file_picker_platform.dart';
import 'support/rom_studio_harness.dart';

void main() {
  late Directory base;
  late Directory root;
  late FilePickerPlatform original;
  late FakeFilePickerPlatform platform;

  setUp(() {
    base = Directory.systemTemp.createTempSync('picker_copy_test');
    root = Directory('${base.path}/cache/file_picker')
      ..createSync(recursive: true);
    original = FilePickerPlatform.instance;
    platform = FakeFilePickerPlatform(copyRoot: root);
    FilePickerPlatform.instance = platform;
  });

  tearDown(() {
    FilePickerPlatform.instance = original;
    // No path here may empty the folder for every feature at once.
    expect(platform.clearCalls, 0);
    base.deleteSync(recursive: true);
  });

  FilePickerCopyRemover remover() => FilePickerCopyRemover(() async => root);

  /// A file the operator owns, outside the copy folder.
  File ownFile(String name) => File('${base.path}/user/$name')
    ..createSync(recursive: true)
    ..writeAsBytesSync([7, 7, 7]);

  group('the copy remover', () {
    test('removes the returned copy and nothing beside it', () async {
      final copy = File('${root.path}/1700000000000/stock.bin')
        ..createSync(recursive: true);
      final beside = File('${root.path}/1700000000000/other.bin')..createSync();
      await remover().remove(copy.path);
      expect(copy.existsSync(), isFalse);
      expect(beside.existsSync(), isTrue);
      await remover().remove(beside.path);
      // The per-pick folder is the plugin's, not a returned path.
      expect(Directory('${root.path}/1700000000000').existsSync(), isTrue);
    });

    test('never touches a file outside the copy folder', () async {
      // A desktop picker returns the operator's own file.
      final own = ownFile('stock.bin');
      await remover().remove(own.path);
      expect(own.readAsBytesSync(), [7, 7, 7]);
    });

    test('does not let .. carry the path out of the copy folder', () async {
      final victim = File('${base.path}/cache/victim.bin')
        ..writeAsBytesSync([1]);
      Directory('${root.path}/9').createSync();
      await remover().remove('${root.path}/9/../../victim.bin');
      expect(victim.existsSync(), isTrue);
    });

    test('leaves a link and what it points to alone', () async {
      final own = ownFile('linked.bin');
      Directory('${root.path}/5').createSync();
      final link = Link('${root.path}/5/linked.bin')..createSync(own.path);
      await remover().remove(link.path);
      expect(own.readAsBytesSync(), [7, 7, 7]);
    });

    test('does nothing where picks are not copies', () async {
      final copy = File('${root.path}/2/stock.bin')
        ..createSync(recursive: true);
      await FilePickerCopyRemover(() async => null).remove(copy.path);
      expect(copy.existsSync(), isTrue);
    });

    test('a failed pick returned nothing, so it removes nothing', () async {
      final earlier = File('${root.path}/0500/other-feature.csv')
        ..createSync(recursive: true);
      platform
        ..nextPick = {
          'a.xml': [1],
          'b.xml': [2],
        }
        ..failAfterCopies = 1;
      await expectLater(
        remover().guardPick(() => FilePicker.pickFiles()),
        throwsStateError,
      );
      // Its copy is left to the system, which clears the cache folder.
      expect(platform.copies.single.existsSync(), isTrue);
      expect(earlier.existsSync(), isTrue);
    });
    test('a pick refused while another runs removes nothing', () async {
      // The plugin answers `already_active` while an earlier pick is still
      // copying; the folder appearing meanwhile belongs to that pick.
      platform
        ..nextPick = {
          'other.xml': [1],
          'not-copied.xml': [2],
        }
        ..failAfterCopies = 1
        ..failure = PlatformException(code: 'already_active');
      await expectLater(
        remover().guardPick(() => FilePicker.pickFiles()),
        throwsA(isA<PlatformException>()),
      );
      expect(platform.copies.single.existsSync(), isTrue);
    });
  });

  group('the system ROM picker', () {
    test('reading a pick removes its copy right after', () async {
      platform.nextPick = {
        'stock.bin': [1, 2, 3],
      };
      final picked = await SystemRomStudioFilePicker(remover())
          .pickOne(RomStudioPickKind.romImage);
      final copy = platform.copies.single;
      expect(picked!.name, 'stock.bin');
      expect(picked.length, 3);
      expect(copy.existsSync(), isTrue);
      expect(await picked.read(1024), [1, 2, 3]);
      expect(copy.existsSync(), isFalse);
      expect(Directory('${root.path}/1000').existsSync(), isTrue);
    });

    test('a pick refused unread is removed by discard', () async {
      platform.nextPick = {
        'big.bin': [1],
      };
      final picked = await SystemRomStudioFilePicker(remover())
          .pickOne(RomStudioPickKind.romImage);
      await picked!.discard();
      expect(platform.copies.single.existsSync(), isFalse);
      // A second discard after the first is harmless.
      await picked.discard();
    });

    test('several definition files go one by one', () async {
      platform.nextPick = {
        'base.xml': [1],
        'child.xml': [2],
      };
      final picked = await SystemRomStudioFilePicker(remover())
          .pickMany(RomStudioPickKind.definition);
      expect(await picked.first.read(1024), [1]);
      expect(platform.copies.last.existsSync(), isTrue);
      expect(await picked.last.read(1024), [2]);
      expect(platform.copies.every((copy) => !copy.existsSync()), isTrue);
    });

    test('without a copy folder the picked file stays', () async {
      platform.nextPick = {
        'stock.bin': [4],
      };
      final picked = await SystemRomStudioFilePicker(
        FilePickerCopyRemover(() async => null),
      ).pickOne(RomStudioPickKind.romImage);
      expect(await picked!.read(1024), [4]);
      await picked.discard();
      expect(platform.copies.single.existsSync(), isTrue);
    });

    test(
      'a dialog that fails part way leaves its copies to the system',
      () async {
        platform
          ..nextPick = {
            'a.xml': [1],
            'b.xml': [2],
          }
          ..failAfterCopies = 1;
        await expectLater(
          SystemRomStudioFilePicker(remover())
              .pickMany(RomStudioPickKind.definition),
          throwsStateError,
        );
        expect(platform.copies.single.existsSync(), isTrue);
      },
    );
  });

  group('every controller path discards the pick', () {
    late RomHarness h;

    setUp(() => h = RomHarness());
    tearDown(() {
      expect(h.picker.answers, isEmpty);
      // RomHarness.dispose fails the test on any file not discarded.
      h.dispose();
    });

    test('an image refused before it is read', () async {
      final file = unreadableFile(
        'big.bin',
        declaredLength: RomImage.maxLength + 1,
      );
      h.picker.willReturn(file);
      await h.imageController.openImage();
      expect(discardCount(file), 1);
    });

    test('an image that opened', () async {
      final file = pickedFile('stock.bin', baselineBytes());
      h.picker.willReturn(file);
      await h.imageController.openImage();
      expect(h.image.image, isNotNull);
      expect(discardCount(file), 1);
    });

    test('a manifest refused before it is read', () async {
      await h.openImage();
      final file = unreadableFile('m.json', declaredLength: 1 << 30);
      h.picker.willReturn(file);
      await h.imageController.openManifest();
      expect(discardCount(file), 1);
    });

    test('two definition files with one name, both unread', () async {
      final first = unreadableFile('same.xml', declaredLength: 1);
      final second = unreadableFile('same.xml', declaredLength: 1);
      h.picker.willReturnMany([first, second]);
      await h.definitionController.importFiles();
      expect(
        h.definition.problem!.failure,
        RomStudioFileFailure.duplicateFileName,
      );
      expect([discardCount(first), discardCount(second)], [1, 1]);
    });

    test('a compare file refused before it is read', () async {
      await h.openImage();
      final file = unreadableFile(
        'other.bin',
        declaredLength: RomImage.maxLength + 1,
      );
      h.picker.willReturn(file);
      await h.compareController.pickAndCompare();
      expect(discardCount(file), 1);
    });

    test('a controller disposed while the dialog was open', () async {
      await h.openImage();
      final file = pickedFile('late.bin', baselineBytes());
      h.picker.willReturn(file);
      final pending = h.compareController.pickAndCompare();
      h.container.dispose();
      await pending;
      expect(discardCount(file), 1);
      h = RomHarness();
    });
  });
}
