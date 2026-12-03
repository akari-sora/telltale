import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_checksum.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_image.dart';

void main() {
  test('a range above 64 KiB excludes the word at its low-half alias', () {
    const start = 0x10010;
    final bytes = Uint8List(start + 4);
    ByteData.sublistView(bytes)
      ..setUint32(0, start)
      ..setUint32(4, start + 4)
      ..setUint32(8, checksumTarget - 7)
      ..setUint32(0x10, 11)
      ..setUint32(start, 7);

    final table = ChecksumTableLayout(
      tableAddress: 0,
      entryCount: 1,
      convention: const RomRaiderChecksumConvention(ramOffset: 0),
    );
    final entry = verifyChecksumTable(
      RomImage.fromBytes(bytes),
      table,
    ).entries.single;
    expect(entry.start, start);
    expect(entry.summedInterval?.start, start);
    expect(entry.summedInterval?.length, 4);
    expect(entry.status, ChecksumEntryStatus.ok);
  });
}
