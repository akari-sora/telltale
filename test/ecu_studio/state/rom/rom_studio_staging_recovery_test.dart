// A save stages its two files in a folder of its own below
// exports/.staging and, before anything else, writes a record there: the
// names, lengths and SHA-256 of the two files it is about to write. Only a
// folder holding such a record is this app's to finish or to clear after an
// interruption, and a recorded file is published or removed only after its
// bytes are checked against the record. Anything else in the staging folder
// is left exactly as it is.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/state/artifact_operation_gate.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_seams.dart';

// Worked out by hand with `printf '\x01\x02\x03\x04' | shasum -a 256` and
// `printf '{"m":1}' | shasum -a 256`.
const _imageSha =
    '9f64a747e1b97f131fabb6b447296c9b6f0201e79fb3c5356e6c77e89b6a806a';
const _manifestSha =
    '3227ed0614bb57255f2bde87551b9c1518eb4c8a4374cb40557d5bac62e7129f';

const _image = 'a-edited-11111111.bin';
const _manifest = 'a-edited-11111111.manifest.json';

void main() {
  late Directory root;
  late Directory exports;
  late Directory staging;

  setUp(() {
    root = Directory.systemTemp.createTempSync('rom_staging_recovery_test');
    exports = Directory('${root.path}/$romStudioExportFolder')
      ..createSync(recursive: true);
    staging = Directory('${exports.path}/$romStudioExportStagingFolder')
      ..createSync();
  });
  tearDown(() => root.deleteSync(recursive: true));

  DocumentsRomStudioExportSink sink({
    Future<void> Function(RomStudioSaveStep step)? onStep,
  }) => DocumentsRomStudioExportSink(
    documentsDirectory: () async => root,
    gate: ArtifactOperationGate(),
    onStep: onStep,
  );

  /// Another export, whose save runs the recovery first.
  Future<RomStudioSaveResult> saveAnother() => sink().save(
    baseName: 'b-edited-22222222',
    imageBytes: Uint8List.fromList([5, 6]),
    manifestJson: '{"m":3}',
    sourceId: null,
  );

  /// The record a save of [_image] and [_manifest] writes first.
  Map<String, Object?> record(String id) => {
    'record': 'telltale-rom-export',
    'version': 1,
    'save': id,
    'files': [
      {'name': _image, 'length': 4, 'sha256': _imageSha},
      {'name': _manifest, 'length': 7, 'sha256': _manifestSha},
    ],
  };

  /// A save folder as an interrupted save left it: the record, then the
  /// files it had staged.
  Directory recordedSave(
    String id, {
    Map<String, List<int>> staged = const {},
  }) {
    final folder = Directory('${staging.path}/$id')..createSync();
    File('${folder.path}/export-record.json')
        .writeAsStringSync(jsonEncode(record(id)));
    for (final MapEntry(:key, :value) in staged.entries) {
      File('${folder.path}/$key').writeAsBytesSync(value);
    }
    return folder;
  }

  List<String> filesIn(Directory directory) => [
    for (final entity in directory.listSync())
      if (entity is File) entity.path.split(Platform.pathSeparator).last,
  ]..sort();

  test('a folder this app has no record of is left exactly as it is', () async {
    final foreign = File('${staging.path}/foreign/notes.txt')
      ..createSync(recursive: true)
      ..writeAsBytesSync([1]);
    final loose = File('${staging.path}/loose.txt')..writeAsBytesSync([2]);
    // A save of an older build: a staged manifest whose image is published,
    // with no record to say what either should hold.
    final old = File('${staging.path}/op-1/$_manifest')
      ..createSync(recursive: true)
      ..writeAsStringSync('{"m":1}');
    File('${exports.path}/$_image').writeAsBytesSync([1, 2, 3, 4]);

    expect(await saveAnother(), isA<RomStudioSaved>());

    expect(foreign.readAsBytesSync(), [1]);
    expect(loose.readAsBytesSync(), [2]);
    expect(old.readAsStringSync(), '{"m":1}');
    expect(File('${exports.path}/$_manifest').existsSync(), isFalse);
  });

  test('a recorded save cut short after its image is finished', () async {
    final folder = recordedSave(
      'save-1',
      staged: {_manifest: utf8.encode('{"m":1}')},
    );
    File('${exports.path}/$_image').writeAsBytesSync([1, 2, 3, 4]);

    expect(await saveAnother(), isA<RomStudioSaved>());

    expect(filesIn(exports), [
      _image,
      _manifest,
      'b-edited-22222222.bin',
      'b-edited-22222222.manifest.json',
    ]);
    expect(File('${exports.path}/$_manifest').readAsStringSync(), '{"m":1}');
    expect(folder.existsSync(), isFalse);
  });

  test('a staged file that does not match its record is never published, '
      'and the export it belonged to is withdrawn', () async {
    // Same length as the recorded manifest, other bytes: a write that was
    // cut short or damaged.
    final folder = recordedSave(
      'save-1',
      staged: {_manifest: utf8.encode('{"m":2}')},
    );
    File('${exports.path}/$_image').writeAsBytesSync([1, 2, 3, 4]);

    expect(await saveAnother(), isA<RomStudioSaved>());

    expect(File('${exports.path}/$_manifest').existsSync(), isFalse);
    // The published image is this save's own (it matches the record), and a
    // lone image is no export, so it goes too.
    expect(File('${exports.path}/$_image').existsSync(), isFalse);
    expect(folder.existsSync(), isFalse);
  });

  test(
    'a published file that does not match the record is not touched',
    () async {
      final folder = recordedSave(
        'save-1',
        staged: {_manifest: utf8.encode('{"m":1}')},
      );
      // Someone else's file under the recorded name.
      final theirs = File('${exports.path}/$_image')
        ..writeAsBytesSync([9, 9, 9, 9]);

      expect(await saveAnother(), isA<RomStudioSaved>());

      expect(theirs.readAsBytesSync(), [9, 9, 9, 9]);
      expect(File('${exports.path}/$_manifest').existsSync(), isFalse);
      expect(folder.existsSync(), isFalse);
    },
  );

  test(
    'a recorded save that published nothing loses only what it recorded',
    () async {
      final folder = recordedSave(
        'save-1',
        // Cut short while the image was written.
        staged: {
          _image: [1, 2],
        },
      );
      final extra = File('${folder.path}/extra.txt')..writeAsBytesSync([3]);

      expect(await saveAnother(), isA<RomStudioSaved>());

      expect(File('${folder.path}/$_image').existsSync(), isFalse);
      expect(File('${folder.path}/export-record.json').existsSync(), isFalse);
      expect(extra.readAsBytesSync(), [3]);
      expect(File('${exports.path}/$_image').existsSync(), isFalse);
    },
  );

  test(
    'a failed save does not take back a file replaced since it moved it',
    () async {
      const name = 'c-edited-33333333';
      final result =
          await sink(
            onStep: (step) async {
              if (step != RomStudioSaveStep.imagePublished) return;
              // Another program rewrites the image just published and takes the
              // manifest's name, so the save fails and rolls back.
              File('${exports.path}/$name.bin').writeAsBytesSync([7, 7]);
              File('${exports.path}/$name.manifest.json')
                  .writeAsStringSync('x');
            },
          ).save(
            baseName: name,
            imageBytes: Uint8List.fromList([1, 2, 3, 4]),
            manifestJson: '{"m":1}',
            sourceId: null,
          );
      expect(result, isA<RomStudioSaveFailed>());
      expect(File('${exports.path}/$name.bin').readAsBytesSync(), [7, 7]);
      expect(
        File('${exports.path}/$name.manifest.json').readAsStringSync(),
        'x',
      );
      expect(staging.listSync(), isEmpty);
    },
  );

  test('switched off while the manifest name is checked: nothing is '
      'published', () async {
    // The last check comes right before the final rename. A timer queued
    // when the image is out fires while the manifest's free name is looked
    // up, which is between the earlier check and the rename.
    var on = true;
    const name = 'd-edited-44444444';
    final result =
        await sink(
          onStep: (step) async {
            if (step == RomStudioSaveStep.imagePublished) {
              Timer.run(() => on = false);
            }
          },
        ).save(
          baseName: name,
          imageBytes: Uint8List.fromList([1, 2, 3, 4]),
          manifestJson: '{"m":1}',
          sourceId: null,
          allowed: () => on,
        );
    expect(result, isA<RomStudioSaveFailed>());
    expect(
      (result as RomStudioSaveFailed).failure,
      RomStudioSaveFailure.accessWithdrawn,
    );
    expect(File('${exports.path}/$name.manifest.json').existsSync(), isFalse);
    expect(File('${exports.path}/$name.bin').existsSync(), isFalse);
    expect(staging.listSync(), isEmpty);
  });

  test('a save records its two files before it publishes either', () async {
    Object? seen;
    String? id;
    final result =
        await sink(
          onStep: (step) async {
            if (step != RomStudioSaveStep.staged) return;
            final folder = staging.listSync().whereType<Directory>().single;
            id = folder.path.split(Platform.pathSeparator).last;
            seen = jsonDecode(
              File('${folder.path}/export-record.json').readAsStringSync(),
            );
            expect(filesIn(exports), isEmpty);
          },
        ).save(
          baseName: 'a-edited-11111111',
          imageBytes: Uint8List.fromList([1, 2, 3, 4]),
          manifestJson: '{"m":1}',
          sourceId: null,
        );
    expect(result, isA<RomStudioSaved>());
    expect(seen, record(id!));
    expect(staging.listSync(), isEmpty);
  });
}
