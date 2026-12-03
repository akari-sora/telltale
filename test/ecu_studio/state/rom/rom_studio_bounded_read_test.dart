// Every size limit bounds the read itself. A platform that does not know a
// file's size, or states a smaller one, must not get a whole oversized file
// into memory: reading stops one chunk past the limit. A ROM whose bytes do
// not add up to the size the platform stated is not opened.
import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/rom/definition/definition_xml.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_backup_manifest.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_image.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_seams.dart';

import 'support/fake_file_picker_platform.dart';
import 'support/rom_studio_harness.dart';

void main() {
  group('a ROM whose bytes differ from its stated size', () {
    late RomHarness h;

    setUp(() => h = RomHarness());
    tearDown(() {
      expect(h.picker.answers, isEmpty, reason: 'unused dialog answers');
      h.dispose();
    });

    test('is not opened when fewer bytes arrive than stated', () async {
      // Stated 4096, delivered 4000: a cut-off read, not a 4000-byte ROM.
      h.picker.willReturn(
        pickedFile('short.bin', List.filled(4000, 0), declaredLength: 0x1000),
      );
      await h.imageController.openImage();
      expect(h.image.image, isNull);
      expect(h.image.imageProblem, isNotNull);
    });

    test('is not opened when more bytes arrive than stated', () async {
      h.picker.willReturn(
        pickedFile('long.bin', baselineBytes(), declaredLength: 0x0F00),
      );
      await h.imageController.openImage();
      expect(h.image.image, isNull);
      expect(h.image.imageProblem, isNotNull);
    });

    test('a refused file leaves the opened one in place', () async {
      await h.openImage();
      final opened = h.image.image;
      h.picker.willReturn(
        pickedFile('short.bin', List.filled(4000, 0), declaredLength: 0x1000),
      );
      await h.imageController.openImage();
      expect(h.image.image, same(opened));
    });

    test('is not compared either', () async {
      await h.openImage();
      h.picker.willReturn(
        pickedFile('short.bin', List.filled(4000, 0), declaredLength: 0x1000),
      );
      await h.compareController.pickAndCompare();
      expect(h.compare.comparison, isNull);
      expect(h.compare.failure ?? h.compare.rejection, isNotNull);
    });
  });

  group('reading through the system picker', () {
    late FilePickerPlatform original;
    late FakeFilePickerPlatform platform;
    late RomHarness h;

    setUp(() {
      original = FilePickerPlatform.instance;
      platform = FakeFilePickerPlatform();
      FilePickerPlatform.instance = platform;
      h = RomHarness(
        filePicker: SystemRomStudioFilePicker(
          FilePickerCopyRemover(() async => null),
        ),
      );
    });
    tearDown(() {
      h.dispose();
      FilePickerPlatform.instance = original;
    });

    /// A 4096-byte base image, read whole by any reader.
    Future<void> openBase() async {
      platform.nextFiles = [
        StreamedPlatformFile(
          'stock.bin',
          contentLength: 0x1000,
          claimedLength: 0x1000,
          allowWholeRead: true,
        ),
      ];
      await h.imageController.openImage();
      expect(h.image.image, isNotNull);
    }

    test('an image of unknown size stops one chunk past 8 MiB', () async {
      final file = StreamedPlatformFile(
        'huge.bin',
        contentLength: RomImage.maxLength * 4,
      );
      platform.nextFiles = [file];
      await h.imageController.openImage();
      expect(h.image.image, isNull);
      expect(h.image.imageProblem?.rejection, RomImageRejection.oversize);
      expect(file.pulled, lessThanOrEqualTo(RomImage.maxLength + file.chunk));
    });

    test('an image stated smaller than it is stops at the limit', () async {
      final file = StreamedPlatformFile(
        'huge.bin',
        claimedLength: 0x1000,
        contentLength: RomImage.maxLength + 1,
      );
      platform.nextFiles = [file];
      await h.imageController.openImage();
      expect(h.image.imageProblem?.rejection, RomImageRejection.oversize);
      expect(file.pulled, lessThanOrEqualTo(RomImage.maxLength + file.chunk));
    });

    test('a manifest of unknown size stops one chunk past 1 MiB', () async {
      await openBase();
      final file = StreamedPlatformFile(
        'huge.json',
        contentLength: RomBackupManifest.maxJsonLength * 8,
        fill: 0x20,
      );
      platform.nextFiles = [file];
      await h.imageController.openManifest();
      expect(
        h.image.manifestProblem?.rejection,
        RomManifestRejection.inputTooLarge,
      );
      expect(
        file.pulled,
        lessThanOrEqualTo(RomBackupManifest.maxJsonLength + file.chunk),
      );
    });

    test('a definition of unknown size stops one chunk past 16 MiB', () async {
      final file = StreamedPlatformFile(
        'huge.xml',
        contentLength: maxDefinitionFileBytes * 2,
        fill: 0x20,
      );
      platform.nextFiles = [file];
      await h.definitionController.importFiles();
      expect(h.definition.problem?.rejection, DefinitionFailure.fileTooLarge);
      expect(h.definition.problem?.file, 'huge.xml');
      expect(
        file.pulled,
        lessThanOrEqualTo(maxDefinitionFileBytes + file.chunk),
      );
      expect(h.definition.files, isEmpty);
    });

    test('a compare file of unknown size stops one chunk past 8 MiB', () async {
      await openBase();
      final file = StreamedPlatformFile(
        'huge.bin',
        contentLength: RomImage.maxLength * 2,
      );
      platform.nextFiles = [file];
      await h.compareController.pickAndCompare();
      expect(h.compare.rejection, RomImageRejection.oversize);
      expect(file.pulled, lessThanOrEqualTo(RomImage.maxLength + file.chunk));
    });

    test('a file within its limit is read in full', () async {
      final file = StreamedPlatformFile(
        'small.bin',
        contentLength: 0x1000,
        claimedLength: 0x1000,
        chunk: 1000,
      );
      platform.nextFiles = [file];
      await h.imageController.openImage();
      expect(h.image.image?.length, 0x1000);
      expect(file.pulled, 0x1000);
    });
  });
}
