import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/core/ecu_operation.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_identity_reader.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_profile_registry.dart';
import 'package:torque_obd/ecu_studio/identity/operation_eligibility.dart';

import '../flash/support/flash_fixtures.dart';

void main() {
  for (final missing in [true, false]) {
    final label = missing ? 'unconfirmed' : 'contradictory';
    test(
      'one $label fact blocks backup, bench programming and vehicle programming',
      () {
        final facts = OperatorConfirmedFacts(
          hardwarePartNumber: confirmedFacts.hardwarePartNumber,
          market: confirmedFacts.market,
          modelYear: missing
              ? null
              : const ConfirmedFact(2001, FactProvenance.vehicleDocument),
          transmission: confirmedFacts.transmission,
        );
        final fixture = Identified(
          [qualifiedProfileJson(tier: 'vehicleQualified')],
          origin: IdentityOrigin.liveVehicle,
          confirmed: facts,
        );
        final blocker = missing
            ? EligibilityBlocker.profileCandidateOnly
            : EligibilityBlocker.profileUnknown;
        for (final operation in [
          EcuStudioOperation.romBackup,
          EcuStudioOperation.benchProgram,
          EcuStudioOperation.liveProgram,
        ]) {
          final decision = evaluateOperation(
            operation: operation,
            match: fixture.match,
            identity: fixture.identity,
            registry: fixture.registry,
            liveConnectionGeneration: fixture.identity.connectionGeneration,
          );
          expect(decision.allowed, isFalse, reason: operation.name);
          expect(decision.blockers, contains(blocker), reason: operation.name);
        }
      },
    );
  }
}
