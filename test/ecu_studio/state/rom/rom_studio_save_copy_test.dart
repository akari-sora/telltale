// "Save a copy" claims only what it checked, keeps "closed the dialog" apart
// from "the place refused the file", and never writes over or removes a
// document it did not make: on Android, where the create screen can hand
// back an existing document and android_file_picker 1.0.1 answers with the
// document even when it wrote nothing, nothing is written into a document
// that already holds data. Windows and Linux offer no copy at all: the
// exports are already in the operator's Documents folder there.
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/state/artifact_operation_gate.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_seams.dart';

import 'support/fake_file_picker_platform.dart';

/// A provider behind the Storage Access Framework. [held] is what the
/// document holds: null or empty for a new one, data for an existing one the
/// operator chose. [keeps] is what it holds after a write: all bytes, none,
/// others, or more.
final class _FakeDocuments implements EcuStudioAndroidDocuments {
  String? created = 'content://test/document/1';
  bool createRefused = false;
  bool givesStream = true;
  bool writeFails = false;

  /// The check before the write cannot read the document.
  bool probeFails = false;

  /// The read-back after the write fails.
  bool readBackFails = false;
  bool deleteRefuses = false;
  bool deleteThrows = false;
  Uint8List Function(Uint8List written) keeps = (written) => written;

  final List<String> calls = [];
  final List<String> deleted = [];
  final List<int> digestLimits = [];
  Uint8List? held;
  bool _written = false;

  @override
  Future<String?> create({
    required String fileName,
    required String mimeType,
  }) async {
    calls.add('create $fileName $mimeType');
    if (createRefused) throw PlatformException(code: 'no_document');
    return created;
  }

  @override
  Future<bool> write(String uri, Uint8List bytes) async {
    calls.add('write $uri');
    if (writeFails) throw PlatformException(code: 'io_failed');
    if (!givesStream) return false;
    held = keeps(bytes);
    _written = true;
    return true;
  }

  @override
  Future<EcuStudioDocumentDigest> digest(
    String uri, {
    required int maxBytes,
  }) async {
    calls.add('digest $uri');
    digestLimits.add(maxBytes);
    if (!_written && probeFails) throw PlatformException(code: 'io_failed');
    if (_written && readBackFails) throw PlatformException(code: 'io_failed');
    final bytes = held ?? Uint8List(0);
    final shown = bytes.length > maxBytes
        ? Uint8List.sublistView(bytes, 0, maxBytes)
        : bytes;
    return (
      length: shown.length,
      sha256: _sha256Of(shown),
      longer: bytes.length > maxBytes,
    );
  }

  @override
  Future<bool> delete(String uri) async {
    calls.add('delete $uri');
    if (deleteThrows) throw PlatformException(code: 'io_failed');
    if (deleteRefuses) return false;
    deleted.add(uri);
    return true;
  }
}

// Digests of the byte strings this file uses, worked out once with
// `printf '\x01\x02\x03\x04' | shasum -a 256` and its siblings; the empty
// string's digest is the published SHA-256 of the empty message.
const Map<String, String> _sha256 = {
  '': 'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
  '1,2,3,4': '9f64a747e1b97f131fabb6b447296c9b6f0201e79fb3c5356e6c77e89b6a806a',
  '1,2,3,5': '1571902abec0a45661de965dbe90cb0177b98c49fc58a5aabfa1edb6c678d972',
};

String _sha256Of(Uint8List bytes) =>
    _sha256[bytes.join(',')] ??
    (throw StateError('no hand-worked digest for ${bytes.join(',')}'));

void main() {
  final bytes = Uint8List.fromList([1, 2, 3, 4]);

  group('on Android', () {
    late _FakeDocuments documents;

    setUp(() => documents = _FakeDocuments());

    Future<EcuStudioCopyResult> save({
      bool Function() allowed = ecuStudioAlwaysAllowed,
    }) =>
        SystemEcuStudioFileSaver(
          os: () => EcuStudioHostOs.android,
          documents: documents,
        ).saveCopy(
          fileName: 'x.bin',
          bytes: bytes,
          mimeType: 'application/octet-stream',
          allowed: allowed,
        );

    Iterable<String> writes() =>
        documents.calls.where((call) => call.startsWith('write'));

    test(
      'a document that holds no bytes is not a saved copy, and goes',
      () async {
        documents.keeps = (_) => Uint8List(0);
        expect(await save(), EcuStudioCopyResult.failed);
        expect(documents.deleted, ['content://test/document/1']);
      },
    );

    test('a copy read back in full is reported as read back', () async {
      expect(await save(), EcuStudioCopyResult.readBack);
      expect(documents.calls, [
        'create x.bin application/octet-stream',
        'digest content://test/document/1',
        'write content://test/document/1',
        'digest content://test/document/1',
      ]);
      // Before the write: whether it holds anything at all. After: never
      // more than one byte past the copy.
      expect(documents.digestLimits, [0, 4]);
      expect(documents.deleted, isEmpty);
    });

    test('a provider that gives no stream: nothing written, the document '
        'stays and the copy says it may remain', () async {
      // Empty when it came back does not prove this copy made it, and
      // nothing of the copy is in it, so it is left where it is.
      documents.givesStream = false;
      expect(await save(), EcuStudioCopyResult.leftBehind);
      expect(documents.deleted, isEmpty);
    });

    test('closing the screen is a cancellation that writes nothing', () async {
      documents.created = null;
      expect(await save(), EcuStudioCopyResult.cancelled);
      expect(documents.calls, ['create x.bin application/octet-stream']);
      expect(documents.deleted, isEmpty);
    });

    test('a screen that comes back without a document is a refusal', () async {
      documents.createRefused = true;
      expect(await save(), EcuStudioCopyResult.refused);
      expect(documents.deleted, isEmpty);
    });

    test('other bytes of the same length are not a saved copy', () async {
      documents.keeps = (_) => Uint8List.fromList([1, 2, 3, 5]);
      expect(await save(), EcuStudioCopyResult.failed);
      expect(documents.deleted, ['content://test/document/1']);
    });

    test('a document holding more than the copy is not a saved copy', () async {
      documents.keeps = (written) => Uint8List.fromList([...written, 9]);
      expect(await save(), EcuStudioCopyResult.failed);
      expect(documents.deleted, ['content://test/document/1']);
    });

    test('a document that already holds data is left as it is', () async {
      // The create screen hands back an existing document when the operator
      // taps one and confirms that it may be replaced.
      documents.held = Uint8List.fromList([9, 9, 9]);
      expect(await save(), EcuStudioCopyResult.exists);
      expect(writes(), isEmpty);
      expect(documents.deleted, isEmpty);
      expect(documents.held, [9, 9, 9]);
    });

    test(
      'a document that cannot be checked is neither written nor removed',
      () async {
        documents.probeFails = true;
        expect(await save(), EcuStudioCopyResult.leftBehind);
        expect(writes(), isEmpty);
        expect(
          documents.calls.where((call) => call.startsWith('delete')),
          isEmpty,
        );
      },
    );

    test('a write or a read-back that fails removes the document', () async {
      documents.writeFails = true;
      expect(await save(), EcuStudioCopyResult.failed);
      documents
        ..writeFails = false
        ..readBackFails = true;
      expect(await save(), EcuStudioCopyResult.failed);
      expect(documents.deleted, [
        'content://test/document/1',
        'content://test/document/1',
      ]);
    });

    test(
      'a document this copy made that cannot be removed is reported',
      () async {
        documents.keeps = (_) => Uint8List(0);
        documents.deleteRefuses = true;
        expect(await save(), EcuStudioCopyResult.leftBehind);
        documents
          ..deleteRefuses = false
          ..deleteThrows = true;
        expect(await save(), EcuStudioCopyResult.leftBehind);
      },
    );

    test('ECU Studio switched off first: no screen, nothing made', () async {
      expect(await save(allowed: () => false), EcuStudioCopyResult.cancelled);
      expect(documents.calls, isEmpty);
    });

    test('switched off while the screen was open: nothing is written, the '
        'document stays and the copy says it may remain', () async {
      var asked = 0;
      // Allowed when the screen opens, withdrawn right before the write.
      final result = await save(allowed: () => asked++ == 0);
      expect(result, EcuStudioCopyResult.leftBehind);
      expect(writes(), isEmpty);
      expect(documents.deleted, isEmpty);
    });
  });

  group('the channel to the Android code', () {
    const channel = MethodChannel('com.cbstudio.telltale/document_copy');
    late List<MethodCall> calls;

    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      calls = [];
    });
    tearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );

    void answer(Object? Function(MethodCall call) on) =>
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              calls.add(call);
              return on(call);
            });

    test('answers become typed values, unknown answers fail', () async {
      answer(
        (call) => switch (call.method) {
          'create' => 'content://test/document/7',
          'write' => 'refused',
          'digest' => {
            'length': 4,
            'sha256': _sha256['1,2,3,4'],
            'longer': false,
          },
          'delete' => true,
          _ => null,
        },
      );
      const documents = ChannelEcuStudioAndroidDocuments();
      expect(
        await documents.create(fileName: 'x.bin', mimeType: 'text/csv'),
        'content://test/document/7',
      );
      expect(calls.single.arguments, {
        'fileName': 'x.bin',
        'mimeType': 'text/csv',
      });
      expect(
        await documents.write('content://test/document/7', bytes),
        isFalse,
      );
      final digest = await documents.digest(
        'content://test/document/7',
        maxBytes: 4,
      );
      expect(digest.length, 4);
      expect(digest.longer, isFalse);
      expect(await documents.delete('content://test/document/7'), isTrue);

      answer((call) => 'stored, probably');
      await expectLater(
        documents.write('content://test/document/7', bytes),
        throwsA(isA<PlatformException>()),
      );
      answer((call) => {'length': '4'});
      await expectLater(
        documents.digest('content://test/document/7', maxBytes: 4),
        throwsA(isA<PlatformException>()),
      );
    });
  });

  group('on Windows and Linux', () {
    late Directory root;
    late Directory folder;
    late FilePickerPlatform original;
    late FakeFilePickerPlatform platform;

    setUp(() {
      root = Directory.systemTemp.createTempSync('save_copy_test');
      folder = Directory('${root.path}/chosen')..createSync();
      original = FilePickerPlatform.instance;
      platform = FakeFilePickerPlatform()..directoryAnswer = folder.path;
      FilePickerPlatform.instance = platform;
    });
    tearDown(() {
      FilePickerPlatform.instance = original;
      root.deleteSync(recursive: true);
    });

    // The exports already sit in the operator's Documents folder there, and
    // a copy written next to the operator's own files could meet one of
    // them, the opened ROM included.
    for (final (os, platformOf) in [
      (EcuStudioHostOs.windows, TargetPlatform.windows),
      (EcuStudioHostOs.linux, TargetPlatform.linux),
    ]) {
      test('${os.name}: no copy is offered and no dialog opens', () async {
        expect(ecuStudioSaveCopyOffered(platformOf), isFalse);
        final result = await SystemEcuStudioFileSaver(os: () => os).saveCopy(
          fileName: 'x.bin',
          bytes: bytes,
          mimeType: 'application/octet-stream',
        );
        expect(result, EcuStudioCopyResult.refused);
        expect(platform.directoryCalls, 0);
        expect(platform.saves, isEmpty);
        expect(folder.listSync(), isEmpty);
      });
    }
  });

  group('on macOS', () {
    test('the action is offered only where the build may write user files', () {
      const write = 'com.apple.security.files.user-selected.read-write';
      final release = File('macos/Runner/Release.entitlements')
          .readAsStringSync();
      final debug = File('macos/Runner/DebugProfile.entitlements')
          .readAsStringSync();
      expect(
        ecuStudioSaveCopyOffered(TargetPlatform.macOS),
        release.contains(write) && debug.contains(write),
      );
      // Today both grant only the read-only user-selected entitlement.
      expect(ecuStudioSaveCopyOffered(TargetPlatform.macOS), isFalse);
      for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
        expect(ecuStudioSaveCopyOffered(platform), isTrue, reason: '$platform');
      }
    });
  });

  group('an iOS pick', () {
    late Directory temp;
    late FilePickerPlatform original;
    late FakeFilePickerPlatform platform;

    setUp(() {
      temp = Directory.systemTemp.createTempSync('ios_pick_test');
      original = FilePickerPlatform.instance;
      // file_picker_darwin copies each pick to NSTemporaryDirectory()/<name>.
      platform = FakeFilePickerPlatform(copyRoot: temp)..flatCopies = true;
      FilePickerPlatform.instance = platform;
    });
    tearDown(() {
      FilePickerPlatform.instance = original;
      temp.deleteSync(recursive: true);
    });

    test(
      'is left to the system once read; nothing in the folder is touched',
      () async {
        // The plugin copies to NSTemporaryDirectory()/<name> and removes a
        // same-named item first, so the file at a returned path may already
        // belong to another pick by the time this one is done with it.
        final other = File('${temp.path}/other.bin')..writeAsBytesSync([5]);
        platform.nextPick = {
          'stock.bin': [1, 2, 3],
        };
        final remover = FilePickerCopyRemover(() async => temp, flat: true);
        final picker = SystemRomStudioFilePicker(remover);
        final picked = await picker.pickOne(RomStudioPickKind.romImage);
        expect(await picked!.read(1024), [1, 2, 3]);
        await picked.discard();
        expect(File('${temp.path}/stock.bin').readAsBytesSync(), [1, 2, 3]);
        expect(other.readAsBytesSync(), [5]);
        await remover.remove(other.path);
        expect(other.readAsBytesSync(), [5]);
      },
    );
  });

  group('the export sink against a writer racing it', () {
    late Directory root;
    late ArtifactOperationGate gate;

    setUp(() {
      root = Directory.systemTemp.createTempSync('rom_sink_race_test');
      gate = ArtifactOperationGate();
    });
    tearDown(() => root.deleteSync(recursive: true));

    String exports() => '${root.path}/$romStudioExportFolder';

    test(
      "another writer's manifest stays; only this save's image goes",
      () async {
        final sink = DocumentsRomStudioExportSink(
          documentsDirectory: () async => root,
          gate: gate,
          onStep: (step) async {
            if (step == RomStudioSaveStep.imagePublished) {
              File('${exports()}/a-edited-11111111.manifest.json')
                  .writeAsStringSync('theirs');
            }
          },
        );
        final result = await sink.save(
          baseName: 'a-edited-11111111',
          imageBytes: bytes,
          manifestJson: 'ours',
          sourceId: null,
        );
        expect(result, isA<RomStudioSaveFailed>());
        expect(
          File('${exports()}/a-edited-11111111.manifest.json')
              .readAsStringSync(),
          'theirs',
        );
        expect(
          File('${exports()}/a-edited-11111111.bin').existsSync(),
          isFalse,
        );
        expect(
          Directory('${exports()}/$romStudioExportStagingFolder').listSync(),
          isEmpty,
        );
        expect(gate.snapshot.isIdle, isTrue);
      },
    );

    test(
      'a save that fails while staging puts nothing in the folder',
      () async {
        final sink = DocumentsRomStudioExportSink(
          documentsDirectory: () async => root,
          gate: gate,
          onStep: (step) async {
            if (step == RomStudioSaveStep.staged) {
              throw const FileSystemException('disk full');
            }
          },
        );
        final result = await sink.save(
          baseName: 'a-edited-11111111',
          imageBytes: bytes,
          manifestJson: 'ours',
          sourceId: null,
        );
        expect(result, isA<RomStudioSaveFailed>());
        expect(Directory(exports()).listSync().whereType<File>(), isEmpty);
        expect(
          Directory('${exports()}/$romStudioExportStagingFolder').listSync(),
          isEmpty,
        );
      },
    );
  });
}
