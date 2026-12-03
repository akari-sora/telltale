// The ROM export list offers an export only as a complete pair: an image and
// a manifest of the same name, where the manifest parses and the image is
// the file it describes (RomBackupManifest.validateAgainst: length, SHA-256
// and every stated fill byte). A copy is checked the same way and hands out
// exactly the bytes it checked, each file read once. A lone file, or a pair
// that does not fit in any byte, is not offered, and deleting either file of
// a pair removes both. A folder the listing could not check in full shows
// nothing it did not check.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/rom/workspace/rom_workspace.dart';
import 'package:torque_obd/state/artifact_operation_gate.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_exports.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_seams.dart';

import 'support/rom_studio_harness.dart';

const _image = 'a-edited-11111111.bin';
const _manifest = 'a-edited-11111111.manifest.json';

void main() {
  late Directory root;
  late Directory exports;
  late ProviderContainer container;
  late Uint8List imageBytes;
  late String manifestJson;

  setUpAll(() async {
    // One real export: the image and the manifest the engine wrote for it.
    final h = RomHarness();
    await h.ready();
    h.workspaceController.editCell(
      table: 'Fuel Map',
      row: 1,
      column: 2,
      value: 47.3,
    );
    final exported = h.workspaceController.prepareExport()! as RomExported;
    imageBytes = exported.image.toBytes();
    manifestJson = exported.manifest.encode();
    h.dispose();
  });

  setUp(() {
    root = Directory.systemTemp.createTempSync('rom_export_pairs_test');
    exports = Directory('${root.path}/$romStudioExportFolder')
      ..createSync(recursive: true);
    container = ProviderContainer(
      overrides: [
        romStudioDocumentsDirectoryProvider.overrideWithValue(() async => root),
      ],
    );
  });
  tearDown(() {
    container.dispose();
    root.deleteSync(recursive: true);
  });

  EcuStudioExportStore store() => container.read(romStudioExportStoreProvider);

  File image([List<int>? bytes]) =>
      File('${exports.path}/$_image')..writeAsBytesSync(bytes ?? imageBytes);
  File manifest() =>
      File('${exports.path}/$_manifest')..writeAsStringSync(manifestJson);

  Future<List<String>> listed() async =>
      [for (final file in (await store().list()).files) file.name]..sort();

  test('a complete pair is listed with both its files', () async {
    image();
    manifest();
    expect(await listed(), [_image, _manifest]);
    expect((await store().read(_image)).bytes, imageBytes);
  });

  test('a lone image is neither listed nor handed out', () async {
    image();
    expect(await listed(), isEmpty);
    final read = await store().read(_image);
    expect(read.bytes, isNull);
    expect(read.refusal, EcuStudioExportFileOutcome.missing);
    expect((await store().list()).withheld, 1);
  });

  test('a lone manifest is neither listed nor handed out', () async {
    manifest();
    expect(await listed(), isEmpty);
    expect((await store().read(_manifest)).bytes, isNull);
  });

  test('a pair whose manifest records another length is not listed', () async {
    image([...imageBytes, 0]);
    manifest();
    expect(await listed(), isEmpty);
    expect((await store().read(_image)).bytes, isNull);
  });

  test(
    'an image one byte off its manifest is neither listed nor copied',
    () async {
      final changed = Uint8List.fromList(imageBytes);
      changed[0] ^= 0xFF;
      image(changed);
      manifest();
      expect(await listed(), isEmpty);
      expect((await store().list()).withheld, 2);
      for (final name in [_image, _manifest]) {
        final read = await store().read(name);
        expect(read.bytes, isNull);
        expect(read.refusal, EcuStudioExportFileOutcome.damaged);
      }
    },
  );

  test('a manifest whose stated fill does not hold is neither listed nor '
      'copied', () async {
    // Same length and SHA-256 as the image; only the fill byte it claims for
    // the first byte is wrong, which only validateAgainst sees.
    final json = jsonDecode(manifestJson) as Map<String, Object?>;
    json['coverage'] = [
      {
        'interval': {'start': 0, 'length': 1},
        'kind': 'synthetic_fill',
        'fill_byte': imageBytes[0] ^ 1,
      },
      {
        'interval': {'start': 1, 'length': imageBytes.length - 1},
        'kind': 'unknown_provenance',
      },
    ];
    image();
    File('${exports.path}/$_manifest').writeAsStringSync(jsonEncode(json));
    expect(await listed(), isEmpty);
    for (final name in [_image, _manifest]) {
      expect((await store().read(name)).bytes, isNull);
    }
  });

  test(
    'a copy hands out the bytes it checked, reading each file once',
    () async {
      image();
      manifest();
      final opened = <String>[];
      final read = await IOOverrides.runZoned(
        () => store().read(_manifest),
        createFile: (path) => _CountingFile(path, opened),
      );
      expect(utf8.decode(read.bytes!), manifestJson);
      opened.sort();
      expect(opened, [_image, _manifest]);
    },
  );

  test('deleting either file of a pair removes both', () async {
    image();
    manifest();
    expect(
      await store().delete(_manifest),
      EcuStudioExportFileOutcome.pairDeleted,
    );
    expect(File('${exports.path}/$_image').existsSync(), isFalse);
    expect(File('${exports.path}/$_manifest').existsSync(), isFalse);
  });

  test('a staging folder too large to check withholds every file', () async {
    // A folder listed file by file, as the logger's is.
    final folder = Directory('${root.path}/ecu_studio/logs')
      ..createSync(recursive: true);
    File('${folder.path}/ssm-log-20260101T000000Z.csv').writeAsStringSync('t');
    final work = Directory('${folder.path}/$romStudioExportStagingFolder/w')
      ..createSync(recursive: true);
    for (var i = 0; i <= DirectoryEcuStudioExportStore.maxStaged; i++) {
      File('${work.path}/staged-$i.csv').writeAsStringSync('');
    }
    final logs = DirectoryEcuStudioExportStore(
      directory: () async => folder,
      gate: ArtifactOperationGate(),
      ownerId: 'test',
    );
    expect((await logs.list()).files, isEmpty);
  });
}

/// A file that records each read it is asked for, then reads the real file.
final class _CountingFile implements File {
  _CountingFile(this.path, this.opened);

  @override
  final String path;
  final List<String> opened;

  @override
  Stream<List<int>> openRead([int? start, int? end]) {
    opened.add(path.split(Platform.pathSeparator).last);
    // Outside the test's overrides: the real file.
    return Zone.root.run(() => File(path)).openRead(start, end);
  }

  /// The real file stream opens the file through `File(path).open()` when
  /// it is listened to, which in this zone lands here.
  @override
  Future<RandomAccessFile> open({FileMode mode = FileMode.read}) =>
      Zone.root.run(() => File(path)).open(mode: mode);

  @override
  Object? noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('not used by the export store');
}
