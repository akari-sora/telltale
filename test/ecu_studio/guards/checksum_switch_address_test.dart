import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_image.dart';
import 'package:torque_obd/ecu_studio/rom/workspace/rom_workspace.dart';

import '../rom/workspace/support/workspace_fixtures.dart';
import 'support/romraider_fixtures.dart';

void main() {
  test('a valid slot at byte zero still requires an explicit address', () {
    final bytes = baselineBytes();
    bytes.setRange(0, 12, baselineBytes(), 0xE00);
    final image = RomImage.fromBytes(bytes);

    final explicit = checksumWorkspace(
      checksumSwitch('Checksum Fix A', address: '0'),
      image: image,
    );
    expect(explicit.checksumLayouts.single.tableAddress, 0);
    expect(
      explicit.export(capturedAt: capturedAt, tool: fixtureTool()),
      isA<RomExported>(),
    );

    final missing = checksumWorkspace(
      checksumSwitch('Checksum Fix A'),
      image: image,
    );
    expect(
      missing.checksumStatus().state,
      WorkspaceChecksumState.layoutUnconfirmed,
    );
    expect(
      missing.export(capturedAt: capturedAt, tool: fixtureTool()),
      isA<RomExportRefused>().having(
        (result) => result.reason,
        'reason',
        RomExportRefusal.checksumLayoutUnconfirmed,
      ),
    );
  });
}
