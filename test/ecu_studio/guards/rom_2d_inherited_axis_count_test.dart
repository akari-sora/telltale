import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/rom/definition/rom_table.dart';

import 'support/romraider_fixtures.dart';

void main() {
  test(
    'resizing only a 2D parent preserves each inherited numeric axis cell',
    () {
      final row = layeredDefinition(
        baseTables:
            '<table type="2D" name="Row" sizey="3" storagetype="uint8" storageaddress="20">'
            '<table type="Y Axis" name="Scale" storagetype="uint8" storageaddress="10"/></table>',
        childTables: '<table name="Row" sizey="2"/>',
      ).table('Row')!;
      final bytes = Uint8List(64)
        ..[0] = 0x52
        ..setAll(0x10, [4, 5, 6])
        ..setAll(0x20, [7, 8, 9]);
      final decoded = decodeTable(row, ByteData.sublistView(bytes));
      expect(decoded.cells.map((cell) => cell.raw), [7, 8]);
      expect(decoded.yAxis!.values.map((cell) => cell.raw), [4, 5, 6]);
    },
  );
}
