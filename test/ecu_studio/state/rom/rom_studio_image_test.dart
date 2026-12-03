import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_backup_manifest.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_image.dart';
import 'package:torque_obd/ecu_studio/rom/workspace/rom_workspace.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_seams.dart';

import '../../rom/image/support/manifest_record.dart';
import 'support/rom_studio_harness.dart';

void main() {
  late RomHarness h;

  setUp(() => h = RomHarness());
  tearDown(() {
    expect(h.picker.answers, isEmpty, reason: 'unused dialog answers');
    h.dispose();
  });

  group('opening a ROM file', () {
    test('keeps the base name, the length and the hash', () async {
      h.picker.willReturn(
        pickedFile('dir/sub\\stock.bin', baselineBytes(), sourceId: '/x'),
      );
      await h.imageController.openImage();
      final image = h.image;
      expect(h.picker.asked, [RomStudioPickKind.romImage]);
      expect(image.fileName, 'stock.bin');
      expect(image.image!.length, 0x1000);
      expect(image.image!.sha256, baselineImage().sha256);
      expect(image.sourceId, '/x');
      expect(image.imageProblem, isNull);
      expect(image.busy, isFalse);
    });

    test('a dismissed dialog changes nothing', () async {
      h.picker.willReturn(null);
      await h.imageController.openImage();
      expect(h.image.image, isNull);
      expect(h.image.imageProblem, isNull);
    });

    test('a failing dialog is reported as such', () async {
      h.picker.willThrow();
      await h.imageController.openImage();
      expect(h.image.image, isNull);
      expect(h.image.imageProblem!.failure, RomStudioFileFailure.pickerFailed);
    });

    test('a file declared above 8 MiB is refused without being read', () async {
      h.picker.willReturn(
        unreadableFile('big.bin', declaredLength: RomImage.maxLength + 1),
      );
      await h.imageController.openImage();
      expect(h.image.imageProblem!.rejection, RomImageRejection.oversize);
    });

    test('an empty file is refused with that reason', () async {
      h.picker.willReturn(pickedFile('empty.bin', const []));
      await h.imageController.openImage();
      expect(h.image.imageProblem!.rejection, RomImageRejection.empty);
    });

    test(
      'an oversized file of unknown size is refused after the read',
      () async {
        h.picker.willReturn(
          pickedFile(
            'big.bin',
            List.filled(RomImage.maxLength + 1, 0),
            knownLength: false,
          ),
        );
        await h.imageController.openImage();
        expect(h.image.imageProblem!.rejection, RomImageRejection.oversize);
      },
    );

    test('a read failure is reported as such', () async {
      h.picker.willReturn(unreadableFile('gone.bin'));
      await h.imageController.openImage();
      expect(h.image.imageProblem!.failure, RomStudioFileFailure.readFailed);
    });

    test('a refused file leaves the open one in place', () async {
      await h.openImage();
      final before = h.image.image;
      h.picker.willReturn(pickedFile('empty.bin', const []));
      await h.imageController.openImage();
      expect(identical(h.image.image, before), isTrue);
      expect(h.image.imageProblem!.rejection, RomImageRejection.empty);
    });

    test('a new file drops the manifest and the profile statement', () async {
      await h.openImage();
      h.picker.willReturn(
        pickedFile(
          'm.json',
          utf8.encode(manifestFor(baselineImage()).encode()),
        ),
      );
      await h.imageController.openManifest();
      h.chooseProfile();
      expect(h.image.manifest, isNotNull);
      expect(h.image.profile, isNotNull);
      await h.openImage();
      expect(h.image.manifest, isNull);
      expect(h.image.profile, isNull);
      expect(h.image.profileRegistry, isNull);
    });
  });

  group('opening a manifest', () {
    setUp(() async => h.openImage());

    test('a valid manifest is kept with its file name', () async {
      h.picker.willReturn(
        pickedFile(
          'm.json',
          utf8.encode(manifestFor(baselineImage()).encode()),
        ),
      );
      await h.imageController.openManifest();
      expect(h.picker.asked.last, RomStudioPickKind.manifest);
      expect(h.image.manifest!.imageSha256, baselineImage().sha256);
      expect(h.image.manifestFileName, 'm.json');
      expect(h.image.manifestProblem, isNull);
      // The fixture manifest comes from the simulated readback: synthetic.
      expect(h.image.manifest!.origin, RomImageOrigin.syntheticFixture);
      expect(h.image.manifestRecordsEcuReadback, isFalse);
    });

    test(
      'a saved ECU readback record opens as an import, its claim kept apart',
      () async {
        // A historical schema-v1 record claiming every byte was read from an
        // ECU. Nothing in a file can show that.
        final record = storedManifest(
          imageSha256: baselineImage().sha256,
          imageLength: imageLength,
          origin: RomImageOrigin.ecuReadback,
          coverage: [
            RomCoverageSegment(
              interval: iv(0, imageLength),
              kind: RomCoverageKind.readFromEcu,
            ),
          ],
          tool: fixtureTool(),
          capturedAt: capturedAt,
        );
        h.picker.willReturn(
          pickedFile('dump.manifest.json', utf8.encode(record.encode())),
        );
        await h.imageController.openManifest();
        final manifest = h.image.manifest!;
        expect(manifest.origin, RomImageOrigin.desktopToolImport);
        expect(h.image.manifestRecordsEcuReadback, isTrue);
        // The record's statement stays a statement: 4096 bytes claimed.
        expect(manifest.byteCountOfKind(RomCoverageKind.readFromEcu), 4096);

        await h.importDefinition();
        h.chooseProfile();
        expect(h.image.manifestRecordsEcuReadback, isTrue);
        h.workspaceController.editCell(
          table: 'Fuel Map',
          row: 1,
          column: 2,
          value: 47.3,
        );
        final exported = h.workspaceController.prepareExport()! as RomExported;
        expect(
          exported.flashEligibility.blockers,
          contains(FlashReviewBlocker.provenanceNotDeviceReadback),
        );
        expect(
          exported.flashEligibility.verdict,
          FlashReviewVerdict.notEligible,
        );
        // The export does not pass the claim on.
        expect(
          exported.manifest.byteCountOfKind(RomCoverageKind.readFromEcu),
          0,
        );

        h.imageController.removeManifest();
        expect(h.image.manifestRecordsEcuReadback, isFalse);
      },
    );

    test('a manifest declared above the cap is refused unread', () async {
      h.picker.willReturn(
        unreadableFile(
          'm.json',
          declaredLength: RomBackupManifest.maxJsonLength + 1,
        ),
      );
      await h.imageController.openManifest();
      expect(
        h.image.manifestProblem!.rejection,
        RomManifestRejection.inputTooLarge,
      );
    });

    test('bytes that are not UTF-8 are not a manifest', () async {
      h.picker.willReturn(pickedFile('m.json', const [0xFF, 0xFE, 0x00]));
      await h.imageController.openManifest();
      expect(h.image.manifestProblem!.rejection, RomManifestRejection.notJson);
    });

    test('text that is not JSON is not a manifest', () async {
      h.picker.willReturn(pickedFile('m.json', utf8.encode('not json')));
      await h.imageController.openManifest();
      expect(h.image.manifestProblem!.rejection, RomManifestRejection.notJson);
      expect(h.image.manifest, isNull);
    });

    test('a rejection keeps the field it names', () async {
      final json = jsonDecode(
        manifestFor(baselineImage()).encode(),
      ) as Map<String, Object?>;
      json['image_length'] = -1;
      h.picker.willReturn(pickedFile('m.json', utf8.encode(jsonEncode(json))));
      await h.imageController.openManifest();
      final problem = h.image.manifestProblem!;
      expect(problem.rejection, RomManifestRejection.invalidLength);
      expect(problem.field, 'image_length');
    });

    test('a dialog failure is reported as such', () async {
      h.picker.willThrow();
      await h.imageController.openManifest();
      expect(
        h.image.manifestProblem!.failure,
        RomStudioFileFailure.pickerFailed,
      );
    });

    test('removing the manifest keeps the image and the profile', () async {
      h.picker.willReturn(
        pickedFile(
          'm.json',
          utf8.encode(manifestFor(baselineImage()).encode()),
        ),
      );
      await h.imageController.openManifest();
      h.chooseProfile();
      h.imageController.removeManifest();
      expect(h.image.manifest, isNull);
      expect(h.image.image, isNotNull);
      expect(h.image.profile, isNotNull);
    });
  });

  test('no manifest or profile can be stated before a file is open', () async {
    h.imageController.chooseProfile(
      h.registry.matchableProfiles.single,
      registry: h.registry,
    );
    await h.imageController.openManifest();
    expect(h.image.profile, isNull);
    expect(h.picker.asked, isEmpty);
  });

  test(
    'the profile statement is recorded with its registry and withdrawn',
    () async {
      await h.openImage();
      h.chooseProfile();
      expect(
        identical(h.image.profile, h.registry.matchableProfiles.single),
        isTrue,
      );
      expect(identical(h.image.profileRegistry, h.registry), isTrue);
      h.imageController.chooseProfile(null);
      expect(h.image.profile, isNull);
      expect(h.image.profileRegistry, isNull);
    },
  );
}
