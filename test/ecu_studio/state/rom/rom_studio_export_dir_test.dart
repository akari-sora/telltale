// The export folder is the only place the ROM export sink and the exported
// files list may write, read or delete. A link at an app-owned level of its
// path (ecu_studio/, exports/) would carry those operations to someone
// else's files, so such a folder is refused. A save publishes the image and
// its manifest together: the list never shows half of an export.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/state/artifact_operation_gate.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_exports.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_seams.dart';

void main() {
  late Directory root;
  late Directory documents;
  late Directory outside;
  late ArtifactOperationGate gate;

  setUp(() {
    root = Directory.systemTemp.createTempSync('rom_export_dir_test');
    documents = Directory('${root.path}/documents')..createSync();
    outside = Directory('${root.path}/outside')..createSync();
    gate = ArtifactOperationGate();
  });
  tearDown(() => root.deleteSync(recursive: true));

  Directory exportsOf(Directory documents) =>
      Directory('${documents.path}/$romStudioExportFolder');

  DirectoryEcuStudioExportStore store() => DirectoryEcuStudioExportStore(
    directory: () async => exportsOf(documents),
    gate: gate,
    ownerId: 'test',
  );

  DocumentsRomStudioExportSink sink() => DocumentsRomStudioExportSink(
    documentsDirectory: () async => documents,
    gate: gate,
  );

  Future<RomStudioSaveResult> save(String baseName) => sink().save(
    baseName: baseName,
    imageBytes: Uint8List.fromList([1, 2, 3]),
    manifestJson: '{"m":1}',
    sourceId: null,
  );

  List<String> filesUnder(Directory directory) => [
    for (final entity in directory.listSync(recursive: true))
      if (entity is File) entity.path.substring(directory.path.length + 1),
  ]..sort();

  /// `documents/ecu_studio` is a link to [outside], which holds an
  /// `exports` folder with a file the app did not write.
  File linkStudioFolder() {
    final victim = File('${outside.path}/exports/victim.bin')
      ..createSync(recursive: true)
      ..writeAsBytesSync([7, 7]);
    Link('${documents.path}/ecu_studio').createSync(outside.path);
    return victim;
  }

  /// `documents/ecu_studio/exports` is a link to [outside].
  File linkExportsFolder() {
    final victim = File('${outside.path}/victim.bin')
      ..createSync(recursive: true)
      ..writeAsBytesSync([7, 7]);
    Directory('${documents.path}/ecu_studio').createSync();
    Link('${documents.path}/ecu_studio/exports').createSync(outside.path);
    return victim;
  }

  group('a linked folder on the way to the exports', () {
    for (final (what, link) in [
      ('ecu_studio', linkStudioFolder),
      ('exports', linkExportsFolder),
    ]) {
      test('through a linked $what nothing is deleted', () async {
        final victim = link();
        expect(
          await store().delete('victim.bin'),
          isNot(EcuStudioExportFileOutcome.deleted),
        );
        expect(victim.readAsBytesSync(), [7, 7]);
      });

      test('through a linked $what nothing is read for a copy', () async {
        link();
        final read = await store().read('victim.bin');
        expect(read.bytes, isNull);
      });

      test('through a linked $what nothing is listed', () async {
        link();
        // A refused folder may answer with a failure the panel names; either
        // way, no name from the other folder reaches the screen.
        EcuStudioExportListing? listing;
        try {
          listing = await store().list();
        } on FileSystemException {
          listing = null;
        }
        expect(listing?.files ?? const <EcuStudioExportedFile>[], isEmpty);
      });

      test('through a linked $what no export is written', () async {
        final victim = link();
        final result = await save('a-edited-11111111');
        expect(result, isA<RomStudioSaveFailed>());
        expect(victim.readAsBytesSync(), [7, 7]);
        expect(
          filesUnder(outside),
          anyOf(equals(['victim.bin']), equals(['exports/victim.bin'])),
        );
      });
    }
  });

  group('an export interrupted between its two files', () {
    /// The image was published, its manifest is still in this save's
    /// private staging folder: the app stopped between the two moves.
    void interrupted(String base) {
      File('${exportsOf(documents).path}/$base.bin')
        ..createSync(recursive: true)
        ..writeAsBytesSync([1, 2, 3]);
      File('${exportsOf(documents).path}/.staging/op-1/$base.manifest.json')
        ..createSync(recursive: true)
        ..writeAsStringSync('{"m":1}');
    }

    test('is not listed while half of it is missing', () async {
      interrupted('a-edited-11111111');
      final listing = await store().list();
      expect([for (final file in listing.files) file.name], isEmpty);
      expect(listing.total, 0);
    });

    // Without the record a save writes first, nothing says what this
    // leftover was, so the next export leaves it exactly as it is; a recorded
    // one is finished (rom_studio_staging_recovery_test.dart).
    test('without a record is left alone by the next export', () async {
      interrupted('a-edited-11111111');
      final result = await save('b-edited-22222222');
      expect(result, isA<RomStudioSaved>());
      final listing = await store().list();
      expect(
        {for (final file in listing.files) file.name},
        {'b-edited-22222222.bin', 'b-edited-22222222.manifest.json'},
      );
      expect(
        File(
          '${exportsOf(documents).path}/.staging/op-1/'
          'a-edited-11111111.manifest.json',
        ).readAsStringSync(),
        '{"m":1}',
      );
      expect(
        File('${exportsOf(documents).path}/a-edited-11111111.bin').existsSync(),
        isTrue,
      );
    });
  });

  test('a save leaves only its two files, nothing staged', () async {
    final result = await save('a-edited-11111111');
    expect(result, isA<RomStudioSaved>());
    expect(filesUnder(exportsOf(documents)), [
      'a-edited-11111111.bin',
      'a-edited-11111111.manifest.json',
    ]);
    expect(
      File('${exportsOf(documents).path}/a-edited-11111111.bin')
          .readAsBytesSync(),
      [1, 2, 3],
    );
    expect(gate.snapshot.isIdle, isTrue);
  });
}
