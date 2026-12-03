import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_image.dart';
import 'package:torque_obd/ecu_studio/rom/workspace/rom_workspace.dart';

import '../rom/workspace/support/workspace_fixtures.dart';
import 'support/romraider_fixtures.dart';

void main() {
  test('an untouched final cell survives export beside an edited cell and a changed checksum', () {
    const scale = '<scaling expression="x" to_byte="x"/>';
    final bytes = baselineBytes()..setAll(imageLength - 2, [0x2e, 0xa7]);
    final ws = checksumWorkspace(
      '<table type="1D" name="Word" storageaddress="400" storagetype="uint16" endian="big">$scale</table>'
      '<table type="2D" name="Tail" storageaddress="FFE" storagetype="uint8" sizex="2">$scale</table>'
      '${checksumSwitch('Checksum Fix A', address: 'E00', bytes: 24)}',
      image: RomImage.fromBytes(bytes),
    );
    expect(
      ws.editCell(table: 'Tail', row: 0, column: 0, value: 33),
      isA<CellEditApplied>(),
    );
    expect(
      ws.editCell(table: 'Word', row: 0, column: 0, value: 260),
      isA<CellEditApplied>(),
    );

    // Lowering the high half of the summed word by 20 increases its checksum by 20 << 16.
    final expected = Uint8List.fromList(bytes)..[imageLength - 2] = 33;
    ByteData.sublistView(expected)
      ..setUint16(0x400, 260)
      ..setUint32(0xE14, 0x593da492);
    final result = ws.export(capturedAt: capturedAt, tool: fixtureTool());
    expect(result, isA<RomExported>());
    final saved = result as RomExported;
    expect(saved.image.bytes.last, 0xa7);
    expect(saved.image.bytes, expected);
    expect(ws.original.bytes, bytes);
  });
}
