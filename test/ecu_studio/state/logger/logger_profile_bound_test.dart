// The logger's definition picker reads at most the definition limit, whatever
// size the platform states for the file: a stated size that is too small, or
// unknown, must not let a whole oversized file into memory.
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/rom/definition/definition_xml.dart'
    show maxDefinitionFileBytes;
import 'package:torque_obd/state/ecu_studio/logger_profile.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_seams.dart';

import '../rom/support/fake_file_picker_platform.dart';

void main() {
  late FilePickerPlatform original;
  late FakeFilePickerPlatform platform;
  late ProviderContainer container;

  setUp(() {
    original = FilePickerPlatform.instance;
    platform = FakeFilePickerPlatform();
    FilePickerPlatform.instance = platform;
    container = ProviderContainer(
      overrides: [
        ecuStudioPickerCopyRemoverProvider.overrideWithValue(
          FilePickerCopyRemover(() async => null),
        ),
      ],
    );
  });
  tearDown(() {
    container.dispose();
    FilePickerPlatform.instance = original;
  });

  Future<LoggerPickedFile?> pick() =>
      container.read(ecuStudioLoggerDefinitionPickerProvider)('Definition');

  test(
    'a file stated smaller than it is stops one chunk past the limit',
    () async {
      final file = StreamedPlatformFile(
        'big.xml',
        claimedLength: 1024,
        contentLength: maxDefinitionFileBytes * 2,
        fill: 0x20,
      );
      platform.nextFiles = [file];
      final picked = await pick();
      expect(picked!.name, 'big.xml');
      expect(picked.bytes, isNull);
      expect(
        file.pulled,
        lessThanOrEqualTo(maxDefinitionFileBytes + file.chunk),
      );
    },
  );

  test('a file of unknown size within the limit is read in full', () async {
    final file = StreamedPlatformFile(
      'small.xml',
      contentLength: 3000,
      chunk: 1000,
      fill: 0x20,
    );
    platform.nextFiles = [file];
    final picked = await pick();
    expect(picked!.bytes, hasLength(3000));
    expect(file.pulled, 3000);
  });

  test('a file stated above the limit is not read at all', () async {
    final file = StreamedPlatformFile(
      'big.xml',
      claimedLength: maxDefinitionFileBytes + 1,
      contentLength: maxDefinitionFileBytes + 1,
    );
    platform.nextFiles = [file];
    final picked = await pick();
    expect(picked!.bytes, isNull);
    expect(file.pulled, 0);
  });
}
