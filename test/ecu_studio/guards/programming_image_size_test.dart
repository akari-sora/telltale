import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/flash/programming_preflight.dart';

import '../flash/support/flash_fixtures.dart';

void main() {
  setUpAll(mintFixtureBackups);

  test(
    'one extra byte blocks a reviewed image before backend access',
    () async {
      final rig = Rig();
      final oversized = Uint8List.fromList([...editedBytes(), 0]);
      final session = rig.open(rig.flashJob(image: oversized));

      final outcome = await session.runPreflight();

      expect(outcome.report!.blockers, [PreflightBlocker.imageLengthMismatch]);
      expect(rig.backend.totalCalls, 0);
      expect(session.authorizationBinding, isNull);
    },
  );
}
