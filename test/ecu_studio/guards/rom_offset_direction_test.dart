import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/rom/definition/rom_table.dart';

import 'support/romraider_fixtures.dart';

void main() {
  test('opposite size differences select opposite in-bounds file cells', () {
    final row = layeredDefinition(
      baseTables: '',
      childTables:
          '<table type="1D" name="Row" storagetype="uint8" storageaddress="20">'
          '<scaling expression="x" to_byte="x"/></table>',
    ).table('Row')!;

    for (final (length, expectedAddress) in [(60, 0x1c), (68, 0x24)]) {
      final bytes = Uint8List(length)
        ..[0] = 0x52
        ..[0x1c] = 11
        ..[0x24] = 23;
      final decoded = decodeTable(row, ByteData.sublistView(bytes));
      expect(
        decoded.cells.single.raw,
        bytes[expectedAddress],
        reason: 'image length $length',
      );
      final edit = TableEdit.build(row, const [
        CellChange(x: 0, y: 0, value: 7),
      ], image: bytes);
      expect(edit.patches.single.address, expectedAddress);
    }
  });
}
