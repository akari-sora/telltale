import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/core/ecu_operation.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_identity_reader.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_profile_registry.dart';
import 'package:torque_obd/ecu_studio/identity/operation_eligibility.dart';

import '../flash/support/flash_fixtures.dart';

void main() {
  test('a fresh identity on the same backend cannot reuse the previous connection match', () {
    final fixture = Identified([
      qualifiedProfileJson(tier: 'vehicleQualified'),
    ], origin: IdentityOrigin.liveVehicle);
    final old = fixture.identity;
    final current = identitySnapshot(
      origin: old.origin,
      connectionGeneration: old.connectionGeneration + 1,
    );
    final freshMatch = fixture.registry.match(
      current,
      confirmed: confirmedFacts,
    );
    OperationEligibility evaluate(ProfileMatch match) => evaluateOperation(
      operation: EcuStudioOperation.liveProgram,
      match: match,
      identity: current,
      registry: fixture.registry,
      liveConnectionGeneration: current.connectionGeneration,
    );
    expect(evaluate(freshMatch).allowed, isTrue);
    expect(evaluate(fixture.match).blockers, [
      EligibilityBlocker.matchNotForThisIdentity,
    ]);
  });
}
