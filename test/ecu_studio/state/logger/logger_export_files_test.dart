// Exported logs taken out of the app's storage, and the logger definition
// picker's copy. Runs the production seams: the system save dialog and the
// picker go through a fake file_picker platform, the files are real.
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/rom/definition/definition_xml.dart'
    show maxDefinitionFileBytes;
import 'package:torque_obd/state/ecu_studio/logger_export_controller.dart';
import 'package:torque_obd/state/ecu_studio/logger_profile.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_exports.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_seams.dart';

import '../rom/support/fake_file_picker_platform.dart';
import 'support/logger_harness.dart';

const _interval = Duration(milliseconds: 100);

void main() {
  late Directory root;
  late FilePickerPlatform original;
  late FakeFilePickerPlatform platform;

  setUp(() {
    root = Directory.systemTemp.createTempSync('logger_export_files_test');
    original = FilePickerPlatform.instance;
    platform = FakeFilePickerPlatform(
      copyRoot: Directory('${root.path}/cache/file_picker'),
    );
    FilePickerPlatform.instance = platform;
  });

  tearDown(() {
    FilePickerPlatform.instance = original;
    expect(platform.clearCalls, 0);
    root.deleteSync(recursive: true);
  });

  group('exported logs', () {
    late Directory logs;
    late LoggerHarness h;
    late ProviderSubscription<AsyncValue<EcuStudioExportFiles>> files;

    setUp(() {
      logs = Directory('${root.path}/ecu_studio/logs');
      h = LoggerHarness(exportDirectory: logs);
      files = h.container.listen(ecuStudioLoggerExportFilesProvider, (_, _) {});
    });

    tearDown(() {
      files.close();
      expect(h.link.unscripted, 0);
      h.dispose();
    });

    Future<EcuStudioExportFiles> settled() =>
        h.container.read(ecuStudioLoggerExportFilesProvider.future);

    EcuStudioExportFilesController controller() =>
        h.container.read(ecuStudioLoggerExportFilesProvider.notifier);

    Future<String> exportOne() async {
      await h.ready();
      h.select(['P1', 'P2']);
      await h.start();
      h.link.script
        ..add(LinkStep.reply([0xE8, 0x80, 0x3C]))
        ..add(LinkStep.reply([0xE8, 0xFF, 0x00]));
      await h.time.advance(_interval);
      h.runController.stop();
      await h.container.read(ecuStudioLoggerExportProvider.notifier).export();
      final path = h.export.path!;
      return path.substring(path.lastIndexOf('/') + 1);
    }

    test('a log exported earlier is listed even before any run', () async {
      expect((await settled()).files, isEmpty);
      File('${logs.path}/ssm-log-20260101T000000Z.csv')
        ..createSync(recursive: true)
        ..writeAsStringSync('Time (msec)\n');
      await controller().refresh();
      final listing = files.read().value!;
      expect(
        [for (final file in listing.files) file.name],
        ['ssm-log-20260101T000000Z.csv'],
      );
    });

    test('an export is listed and its copy is the CSV byte for byte', () async {
      final name = await exportOne();
      expect(name, 'ssm-log-20261202T101530Z.csv');
      final listing = await settled();
      expect(listing.contains(name), isTrue);

      await controller().saveCopy(name);
      final save = platform.saves.single;
      expect(save.fileName, name);
      expect(save.mimeType, 'text/csv');
      expect(save.bytes, File('${logs.path}/$name').readAsBytesSync());
      expect(files.read().value!.outcome, EcuStudioExportFileOutcome.copySaved);
    });

    test('a dismissed dialog hands nothing over and keeps the log', () async {
      final name = await exportOne();
      await settled();
      platform.saveAnswer = null;
      await controller().saveCopy(name);
      expect(
        files.read().value!.outcome,
        EcuStudioExportFileOutcome.copyCancelled,
      );
      expect(File('${logs.path}/$name').existsSync(), isTrue);
    });

    test('deleting removes the log from the folder and the list', () async {
      final name = await exportOne();
      await settled();
      await controller().delete(name);
      expect(File('${logs.path}/$name').existsSync(), isFalse);
      final after = files.read().value!;
      expect(after.outcome, EcuStudioExportFileOutcome.deleted);
      expect(after.files, isEmpty);
    });
  });

  group('the logger definition picker', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer(
        overrides: [
          ecuStudioPickerCopyRemoverProvider.overrideWithValue(
            FilePickerCopyRemover(() async => platform.copyRoot),
          ),
        ],
      );
    });
    tearDown(() => container.dispose());

    test('removes the picker copy once the file is read', () async {
      platform.nextPick = {
        'logger.xml': [60, 47, 62],
      };
      final picked = await container.read(
        ecuStudioLoggerDefinitionPickerProvider,
      )('Choose');
      expect(picked!.name, 'logger.xml');
      expect(picked.bytes, [60, 47, 62]);
      expect(platform.copies.single.existsSync(), isFalse);
    });

    test('removes the copy of a file too large to read, unread', () async {
      platform.nextPick = {
        'huge.xml': List.filled(maxDefinitionFileBytes + 1, 32),
      };
      final picked = await container.read(
        ecuStudioLoggerDefinitionPickerProvider,
      )('Choose');
      expect(picked!.bytes, isNull);
      expect(platform.copies.single.existsSync(), isFalse);
    });

    test('a failed definition pick leaves unreturned bytes in the system cache', () async {
      platform
        ..nextPick = {
          'logger.xml': [60, 47, 62, 10],
        }
        ..dropMembers = {'logger.xml'};
      await expectLater(
        container.read(ecuStudioLoggerDefinitionPickerProvider)('Choose'),
        throwsA(isA<PlatformException>().having((error) => error.code, 'code', 'unknown_path')),
      );
      expect(await platform.copies.single.readAsBytes(), [60, 47]);
    });
  });
}
