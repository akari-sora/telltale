import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/rom/definition/rom_table.dart';

import 'support/romraider_fixtures.dart';

void main() {
  test('mixed addressing follows the view length even when the backing allocation matches', () {
    final table = layeredDefinition(
      baseTables:
          '<table type="1D" name="Early" beforeram="true" '
          'storagetype="uint8" storageaddress="10"/>',
      childTables:
          '<table type="1D" name="Peer" storagetype="uint8" storageaddress="20">'
          '<scaling expression="x" to_byte="x"/></table>',
    ).table('Peer')!;
    const changes = [CellChange(x: 0, y: 0, value: 9)];
    final short = Uint8List.sublistView(Uint8List(64), 2, 62)..[0] = 0x52;
    expect(
      () => decodeTable(table, ByteData.sublistView(short)),
      throwsA(
        isA<TableDecodeException>().having(
          (e) => e.reason,
          'reason',
          TableDecodeFailure.notViewable,
        ),
      ),
    );
    expect(
      () => TableEdit.build(table, changes, image: short),
      throwsA(
        isA<TableEncodeException>().having(
          (e) => e.reason,
          'reason',
          TableEncodeFailure.imageMismatch,
        ),
      ),
    );

    final full = Uint8List.sublistView(Uint8List(68), 2, 66)
      ..[0] = 0x52
      ..[0x20] = 7;
    expect(decodeTable(table, ByteData.sublistView(full)).cells.single.raw, 7);
    expect(
      TableEdit.build(table, changes, image: full).patches.single.address,
      0x20,
    );
  });
}
