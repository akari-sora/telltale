import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/rom/definition/rom_table.dart';

import 'support/romraider_fixtures.dart';

void main() {
  test('a marker on an inherited axis restricts decode and patch across the definition', () {
    const scale = '<scaling expression="x" to_byte="x"/>';
    final rom = layeredDefinition(
      baseTables:
          '<table type="2D" name="Row" sizey="2" storagetype="uint8" storageaddress="10">'
          '$scale<table type="Y Axis" name="Labels" storagetype="uint8" beforeram="true" '
          'storageaddress="18">$scale</table></table>',
      childTables:
          '<table type="1D" name="Peer" storagetype="uint8" storageaddress="20">$scale</table>',
    );
    final row = rom.table('Row')!;
    final peer = rom.table('Peer')!;
    const changes = [CellChange(x: 0, y: 0, value: 7)];
    final full = Uint8List(64)..[0] = 0x52;
    expect(
      decodeTable(row, ByteData.sublistView(full)).yAxis!.values,
      hasLength(2),
    );
    expect(
      TableEdit.build(peer, changes, image: full).patches.single.address,
      0x20,
    );

    for (final length in [60, 68]) {
      final shifted = Uint8List(length)..[0] = 0x52;
      for (final table in [peer, row, row.yAxis!]) {
        expect(
          () => decodeTable(table, ByteData.sublistView(shifted)),
          throwsA(
            isA<TableDecodeException>().having(
              (e) => e.reason,
              'reason',
              TableDecodeFailure.notViewable,
            ),
          ),
          reason: '${table.name}, $length bytes',
        );
        expect(
          () => TableEdit.build(table, changes, image: shifted),
          throwsA(
            isA<TableEncodeException>().having(
              (e) => e.reason,
              'reason',
              TableEncodeFailure.imageMismatch,
            ),
          ),
          reason: '${table.name}, $length bytes',
        );
      }
    }
  });
}
