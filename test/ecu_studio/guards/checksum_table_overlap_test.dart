import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_image.dart';
import 'package:torque_obd/ecu_studio/rom/workspace/rom_workspace.dart';

import '../rom/workspace/support/workspace_fixtures.dart';
import 'support/romraider_fixtures.dart';

void main() {
  test('two valid tables may touch but cannot share even one complete slot', () {
    // Four individually valid slots, A/B/A/B. Either pair verifies on its own.
    final bytes = baselineBytes();
    bytes.setRange(0xE18, 0xE30, baselineBytes(), 0xE00);
    final image = RomImage.fromBytes(bytes);
    final first = checksumSwitch('Checksum Fix A', address: 'E00', bytes: 24);
    RomWorkspace withSecondAt(String address) => checksumWorkspace(
      first + checksumSwitch('Checksum Fix B', address: address, bytes: 24),
      image: image,
    );

    final adjacent = withSecondAt('E18');
    expect(adjacent.checksumLayouts.map((table) => table.tableAddress), [
      0xE00,
      0xE18,
    ]);
    expect(
      adjacent.export(capturedAt: capturedAt, tool: fixtureTool()),
      isA<RomExported>(),
    );

    final overlap = withSecondAt('E0C');
    expect(
      overlap.checksumStatus().state,
      WorkspaceChecksumState.layoutUnconfirmed,
    );
    expect(
      overlap.export(capturedAt: capturedAt, tool: fixtureTool()),
      isA<RomExportRefused>().having(
        (result) => result.reason,
        'reason',
        RomExportRefusal.checksumLayoutUnconfirmed,
      ),
    );
  });
}
