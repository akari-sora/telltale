import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_checksum.dart';
import 'package:torque_obd/ecu_studio/rom/workspace/rom_workspace.dart';

import '../rom/workspace/support/workspace_fixtures.dart';
import 'support/romraider_fixtures.dart';

void main() {
  test('a request matching the first whole table must also account for its sibling', () {
    final tables =
        checksumSwitch('Checksum Fix A', address: 'E00') +
        checksumSwitch('Checksum Fix B', address: 'E0C');
    final discovered = checksumWorkspace(tables);
    expect(discovered.checksumLayouts.map((layout) => layout.tableAddress), [
      0xE00,
      0xE0C,
    ]);
    expect(
      discovered.export(capturedAt: capturedAt, tool: fixtureTool()),
      isA<RomExported>(),
    );

    final requested = checksumWorkspace(
      tables,
      requested: ChecksumTableLayout(
        tableAddress: 0xE00,
        entryCount: 1,
        convention: const RomRaiderChecksumConvention(ramOffset: 0),
      ),
    );
    expect(
      requested.checksumStatus().state,
      WorkspaceChecksumState.layoutUnconfirmed,
    );
    expect(
      requested.export(capturedAt: capturedAt, tool: fixtureTool()),
      isA<RomExportRefused>().having(
        (result) => result.reason,
        'reason',
        RomExportRefusal.checksumLayoutUnconfirmed,
      ),
    );
  });
}
