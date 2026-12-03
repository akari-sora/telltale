import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_checksum.dart';
import 'package:torque_obd/ecu_studio/rom/workspace/rom_workspace.dart';

import '../rom/workspace/support/workspace_fixtures.dart';

void main() {
  test(
    'a four-byte offset conflicts with a zero-offset RomRaider declaration',
    () {
      final workspace = openBaseline(
        layout: ChecksumTableLayout(
          tableAddress: 0xE00,
          entryCount: 2,
          convention: const RomRaiderChecksumConvention(ramOffset: 4),
        ),
      );

      expect(
        workspace.checksumStatus().state,
        WorkspaceChecksumState.layoutUnconfirmed,
      );
      expect(
        workspace.export(capturedAt: capturedAt, tool: fixtureTool()),
        isA<RomExportRefused>().having(
          (result) => result.reason,
          'reason',
          RomExportRefusal.checksumLayoutUnconfirmed,
        ),
      );
    },
  );
}
