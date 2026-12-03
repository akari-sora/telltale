import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_compare.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_image.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_seams.dart';

import 'support/rom_studio_harness.dart';

void main() {
  late RomHarness h;

  setUp(() async {
    h = RomHarness();
    await h.openImage();
  });
  tearDown(() {
    expect(h.picker.answers, isEmpty, reason: 'unused dialog answers');
    h.dispose();
  });

  Future<void> compareWith(List<int> bytes, {String name = 'other.bin'}) async {
    h.picker.willReturn(pickedFile(name, bytes));
    await h.compareController.pickAndCompare();
  }

  test('the same bytes are identical', () async {
    await compareWith(baselineBytes());
    final state = h.compare;
    expect(h.picker.asked.last, RomStudioPickKind.romImage);
    expect(state.comparison!.verdict, RomCompareVerdict.identical);
    expect(state.comparison!.differingByteCount, 0);
    expect(state.otherFileName, 'other.bin');
    expect(state.otherLength, 0x1000);
    expect(state.listed, isEmpty);
  });

  test('differences are counted, listed and named by table', () async {
    await h.importDefinition();
    // 0x305 is in Fuel Map; 0x700 belongs to no table of the fixture.
    await compareWith(
      bytesWith({
        0x305: [0x61],
        0x700: [0x01, 0x02],
      }),
    );
    final state = h.compare;
    expect(state.comparison!.verdict, RomCompareVerdict.different);
    expect(state.comparison!.differingByteCount, 3);
    expect(state.comparison!.comparedByteCount, 0x1000);
    expect(state.definitionLoaded, isTrue);
    expect(
      [for (final d in state.listed) (d.interval.start, d.interval.length)],
      [(0x305, 1), (0x700, 2)],
    );
    expect(state.listed[0].tables, ['Fuel Map']);
    expect(state.listed[1].tables, isEmpty);
  });

  test('without a definition the ranges are not attributed', () async {
    await compareWith(
      bytesWith({
        0x305: [0x61],
      }),
    );
    expect(h.compare.definitionLoaded, isFalse);
    expect(h.compare.listed.single.tables, isEmpty);
  });

  test('files of different length are not comparable, and why', () async {
    await compareWith(List.filled(0x800, 0));
    final comparison = h.compare.comparison!;
    expect(comparison.verdict, RomCompareVerdict.notComparable);
    expect(
      comparison.notComparableReason,
      RomNotComparableReason.lengthMismatch,
    );
  });

  test('the comparison is against the opened file, not the edits', () async {
    await h.importDefinition();
    h.chooseProfile();
    h.workspaceController.editCell(
      table: 'Fuel Map',
      row: 1,
      column: 2,
      value: 47.3,
    );
    await compareWith(baselineBytes());
    expect(h.compare.comparison!.verdict, RomCompareVerdict.identical);
  });

  test('the listed ranges are capped and the total stays exact', () async {
    final bytes = baselineBytes();
    // Every other byte from 0x900: 60 separate one-byte runs.
    for (var i = 0; i < 60; i++) {
      bytes[0x900 + 2 * i] ^= 0xFF;
    }
    await compareWith(bytes);
    // Typed by hand, not read from the production constant: the screen lists
    // 50 runs. The 50th listed run starts at 0x900 + 2 * 49 = 0x962 and the
    // first one left out at 0x900 + 2 * 50 = 0x964.
    final listed = h.compare.listed;
    expect(listed, hasLength(50));
    expect(
      (listed.first.interval.start, listed.first.interval.length),
      (0x900, 1),
    );
    expect(
      (listed.last.interval.start, listed.last.interval.length),
      (0x962, 1),
    );
    expect([
      for (final difference in listed) difference.interval.start,
    ], isNot(contains(0x964)));
    final omitted = h.compare.comparison!.differingIntervals[50];
    expect((omitted.start, omitted.length), (0x964, 1));
    expect(h.compare.comparison!.differingIntervals, hasLength(60));
    expect(h.compare.comparison!.differingByteCount, 60);
  });

  test('rejected and unreadable files are reported', () async {
    h.picker.willReturn(
      unreadableFile('big.bin', declaredLength: RomImage.maxLength + 1),
    );
    await h.compareController.pickAndCompare();
    expect(h.compare.rejection, RomImageRejection.oversize);
    expect(h.compare.otherFileName, 'big.bin');

    await compareWith(const [], name: 'empty.bin');
    expect(h.compare.rejection, RomImageRejection.empty);

    h.picker.willReturn(unreadableFile('gone.bin'));
    await h.compareController.pickAndCompare();
    expect(h.compare.failure, RomStudioFileFailure.readFailed);

    h.picker.willThrow();
    await h.compareController.pickAndCompare();
    expect(h.compare.failure, RomStudioFileFailure.pickerFailed);
  });

  test('a new base image clears the result', () async {
    await compareWith(baselineBytes());
    await h.openImage(
      bytes: bytesWith({
        0x10: [1],
      }),
    );
    expect(h.compare.comparison, isNull);
  });
}
