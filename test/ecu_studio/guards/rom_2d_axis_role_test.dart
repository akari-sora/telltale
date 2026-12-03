import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/rom/definition/rom_definition.dart';

import 'support/romraider_fixtures.dart';

void main() {
  test('changing a numeric 2D axis role preserves one resolved inherited axis', () {
    for (final (base, child, kind) in [
      ('X Axis', 'Y Axis', TableKind.yAxis),
      ('Y Axis', 'X Axis', TableKind.xAxis),
    ]) {
      final row = layeredDefinition(
        baseTables:
            '<table type="2D" name="Row" sizey="2" storagetype="uint8">'
            '<table type="$base" name="Scale" storagetype="uint8" storageaddress="10"/>'
            '</table>',
        childTables:
            '<table name="Row" storageaddress="20">'
            '<table type="$child" storageaddress="14"/></table>',
      ).table('Row')!;
      expect(
        row.resolution,
        TableResolution.resolved,
        reason: '$base to $child',
      );
      final axes = [row.xAxis, row.yAxis].nonNulls;
      expect(axes, hasLength(1));
      final axis = axes.single;
      expect(axis.name, 'Scale');
      expect(axis.kind, kind);
      expect(axis.storageAddress, 0x14);
      expect(axis.cellCount, 2);
    }
  });
}
