import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/rom/workspace/rom_workspace.dart';

import '../rom/workspace/support/workspace_fixtures.dart';

void main() {
  test('reopening the issued export cannot qualify its bytes for programming review', () {
    final profile = fixtureProfile(synthetic: false);
    final parent = openBaseline(profile: profile);
    expect(
      parent.editCell(table: 'Fuel Map', row: 1, column: 2, value: 50),
      isA<CellEditApplied>(),
    );
    final issued = parent.export(
      capturedAt: capturedAt,
      tool: fixtureTool(),
    ) as RomExported;
    final reopened = openBaseline(
      image: issued.image,
      sourceExport: issued,
      profile: profile,
    );

    final child = reopened.export(
      capturedAt: capturedAt,
      tool: fixtureTool(),
    ) as RomExported;

    expect(child.parentManifest, same(issued.manifest));
    expect(child.flashEligibility.verdict, FlashReviewVerdict.notEligible);
    expect(
      child.flashEligibility.blockers,
      contains(FlashReviewBlocker.provenanceNotDeviceReadback),
    );
  });
}
