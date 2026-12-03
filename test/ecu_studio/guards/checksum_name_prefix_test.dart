import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/rom/workspace/rom_workspace.dart';

import '../rom/workspace/support/workspace_fixtures.dart';
import 'support/romraider_fixtures.dart';

void main() {
  test(
    'checksum fix inside an ordinary Switch name cannot bind a second table',
    () {
      const ordinary = 'Display Checksum Fix State';
      // Both locations hold valid slots, so the name decides membership.
      final workspace = checksumWorkspace(
        checksumSwitch('cHeCkSuM fIx A', address: 'E00') +
            checksumSwitch(ordinary, address: 'E0C'),
      );
      expect(workspace.checksumLayouts.map((layout) => layout.tableAddress), [
        0xE00,
      ]);
      expect(
        workspace.table(ordinary)!.access.tier,
        TableAccessTier.unavailable,
      );
      expect(
        workspace.export(capturedAt: capturedAt, tool: fixtureTool()),
        isA<RomExported>(),
      );
    },
  );
}
