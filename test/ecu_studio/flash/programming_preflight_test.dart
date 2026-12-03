library;

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/core/address_interval.dart';
import 'package:torque_obd/ecu_studio/core/ecu_operation.dart';
import 'package:torque_obd/ecu_studio/flash/programming_backend.dart';
import 'package:torque_obd/ecu_studio/flash/programming_preflight.dart';
import 'package:torque_obd/ecu_studio/flash/programming_requirements.dart';
import 'package:torque_obd/ecu_studio/flash/programming_session.dart';
import 'package:torque_obd/ecu_studio/flash/programming_state.dart';
import 'package:torque_obd/ecu_studio/flash/simulation/in_memory_journal_store.dart';
import 'package:torque_obd/ecu_studio/flash/simulation/simulated_backend.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_identity_reader.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_profile.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_profile_registry.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_checksum.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_image.dart';

import 'support/flash_fixtures.dart';

/// One preflight case. [job] builds the job from a rig the case may have
/// altered in [arrange].
final class PreflightCase {
  final String name;
  final Rig Function() rig;
  final FutureOr<void> Function(Rig rig)? arrange;
  final ProgrammingJob Function(Rig rig) job;

  /// Hand-typed.
  final List<PreflightBlocker> blockers;
  final ProgrammingState state;
  final int backendCalls;
  final bool trustJobRequirements;

  const PreflightCase(
    this.name, {
    required this.job,
    required this.blockers,
    required this.state,
    required this.backendCalls,
    this.rig = Rig.new,
    this.trustJobRequirements = true,
    this.arrange,
  });
}

FaultPlan _missing(BackendStep step) => FaultPlan([
  FaultInjection(kind: FaultKind.missingResponse, step: step, occurrence: 0),
]);

ProgrammingJob _default(Rig rig) => rig.flashJob();

/// A hand-written journal line of an earlier session.
String _journalLine(String state) =>
    '{"schema_version":1,"sequence":0,"session_id":"session-0000",'
    '"simulated":true,"backend_kind":"simulated","state":"$state",'
    '"monotonic_us":1,"wall_time":"2026-01-01T11:00:00Z",'
    '"image_sha256":null,"profile_id":"flash_test_fixture",'
    '"profile_revision":1,"profile_hash":"$_otherSha",'
    '"last_verified_region":null,"last_dispatch_certainty":null}';

const String _otherSha =
    '0000000000000000000000000000000000000000000000000000000000000000';

final ValidatedRecoveryRecipe _recipe = ValidatedRecoveryRecipe(
  recipeId: 'bench_recipe_a',
  validatedFor: const [InterruptionClass.unknownOutcome],
);

/// Paths on which the default production wiring must send nothing at all:
/// not even an identification request reaches the backend.
final List<PreflightCase> zeroCallCases = [
  PreflightCase(
    'nothing was matched',
    job: (rig) => FlashJob(
      operation: EcuStudioOperation.simulatedProgram,
      match: ProfileMatch.notEvaluated,
      identity: rig.identified.identity,
      registry: rig.identified.registry,
      requirements: requirementsFor(rig.profile),
      tool: testTool(),
      capturedAt: testCapturedAt,
      image: RomImage.fromBytes(editedBytes()),
      expectedImageSha256: RomImage.fromBytes(editedBytes()).sha256,
      backup: backupFor(rig.profileJson),
      expectedCalibrationFingerprint: editedFingerprint,
    ),
    blockers: const [
      PreflightBlocker.eligibilityNotAllowed,
      PreflightBlocker.requirementsNotBoundToProfile,
    ],
    state: ProgrammingState.unsupported,
    backendCalls: 0,
  ),
  PreflightCase(
    'unknown profile (no profile loaded)',
    job: (rig) => rig.flashJob(identified: Identified(const [])),
    blockers: const [
      PreflightBlocker.eligibilityNotAllowed,
      PreflightBlocker.requirementsNotBoundToProfile,
    ],
    state: ProgrammingState.unsupported,
    backendCalls: 0,
  ),
  PreflightCase(
    'ambiguous profile (two profiles list the calibration id)',
    job: (rig) => rig.flashJob(
      identified: Identified([
        qualifiedProfileJson(id: 'flash_test_fixture'),
        qualifiedProfileJson(id: 'flash_test_fixture_b'),
      ]),
    ),
    blockers: const [
      PreflightBlocker.eligibilityNotAllowed,
      PreflightBlocker.requirementsNotBoundToProfile,
    ],
    state: ProgrammingState.unsupported,
    backendCalls: 0,
  ),
  PreflightCase(
    'real programming has no simulator authority on a candidate',
    job: (rig) => rig.flashJob(
      identified: Identified([
        rig.profileJson,
      ], confirmed: OperatorConfirmedFacts.none),
      operation: EcuStudioOperation.benchProgram,
    ),
    blockers: const [
      PreflightBlocker.eligibilityNotAllowed,
      PreflightBlocker.operationNotSupported,
    ],
    state: ProgrammingState.unsupported,
    backendCalls: 0,
  ),
  PreflightCase(
    'revoked profile',
    job: (rig) => rig.flashJob(
      identified: Identified([qualifiedProfileJson(revoked: true)]),
    ),
    blockers: const [
      PreflightBlocker.eligibilityNotAllowed,
      PreflightBlocker.requirementsNotBoundToProfile,
    ],
    state: ProgrammingState.unsupported,
    backendCalls: 0,
  ),
  PreflightCase(
    'synthetic asset profile with a live-vehicle identity',
    job: (rig) {
      final synthetic = EcuProfile.fromJsonString(assetProfileJson());
      return rig.flashJob(
        identified: Identified([
          assetProfileJson(),
        ], origin: IdentityOrigin.liveVehicle),
        requirements: requirementsFor(synthetic),
        backup: backupFor(assetProfileJson()),
      );
    },
    blockers: const [PreflightBlocker.eligibilityNotAllowed],
    state: ProgrammingState.unsupported,
    backendCalls: 0,
  ),
  for (final origin in const [
    IdentityOrigin.liveVehicle,
    IdentityOrigin.replay,
    IdentityOrigin.imported,
  ])
    PreflightCase(
      '${origin.name} identity',
      job: (rig) => rig.flashJob(
        identified: Identified([rig.profileJson], origin: origin),
      ),
      blockers: const [PreflightBlocker.eligibilityNotAllowed],
      state: ProgrammingState.unsupported,
      backendCalls: 0,
    ),
  PreflightCase(
    'no identity at all',
    job: (rig) => FlashJob(
      operation: EcuStudioOperation.simulatedProgram,
      match: rig.identified.match,
      identity: null,
      registry: rig.identified.registry,
      requirements: requirementsFor(rig.profile),
      tool: testTool(),
      capturedAt: testCapturedAt,
      image: RomImage.fromBytes(editedBytes()),
      expectedImageSha256: RomImage.fromBytes(editedBytes()).sha256,
      backup: backupFor(rig.profileJson),
      expectedCalibrationFingerprint: editedFingerprint,
    ),
    blockers: const [PreflightBlocker.eligibilityNotAllowed],
    state: ProgrammingState.unsupported,
    backendCalls: 0,
  ),
  PreflightCase(
    'a match computed for another identity snapshot',
    job: (rig) {
      // Same profile, same content, but another read of "the vehicle".
      final other = Identified([rig.profileJson]);
      return FlashJob(
        operation: EcuStudioOperation.simulatedProgram,
        match: rig.identified.match,
        identity: other.identity,
        registry: rig.identified.registry,
        requirements: requirementsFor(rig.profile),
        tool: testTool(),
        capturedAt: testCapturedAt,
        image: RomImage.fromBytes(editedBytes()),
        expectedImageSha256: RomImage.fromBytes(editedBytes()).sha256,
        backup: backupFor(rig.profileJson),
        expectedCalibrationFingerprint: editedFingerprint,
      );
    },
    blockers: const [PreflightBlocker.eligibilityNotAllowed],
    state: ProgrammingState.unsupported,
    backendCalls: 0,
  ),
  PreflightCase(
    'a match computed by a registry that is no longer the active one',
    job: (rig) {
      final replaced = Identified([rig.profileJson]);
      return FlashJob(
        operation: EcuStudioOperation.simulatedProgram,
        match: rig.identified.match,
        identity: rig.identified.identity,
        registry: replaced.registry,
        requirements: requirementsFor(rig.profile),
        tool: testTool(),
        capturedAt: testCapturedAt,
        image: RomImage.fromBytes(editedBytes()),
        expectedImageSha256: RomImage.fromBytes(editedBytes()).sha256,
        backup: backupFor(rig.profileJson),
        expectedCalibrationFingerprint: editedFingerprint,
      );
    },
    blockers: const [PreflightBlocker.eligibilityNotAllowed],
    state: ProgrammingState.unsupported,
    backendCalls: 0,
  ),
  PreflightCase(
    'live programming on a profile qualified for the bench only',
    job: (rig) => rig.flashJob(
      operation: EcuStudioOperation.liveProgram,
      requirements: requirementsFor(rig.profile, recipes: [_recipe]),
    ),
    blockers: const [
      PreflightBlocker.eligibilityNotAllowed,
      PreflightBlocker.operationNotSupported,
    ],
    state: ProgrammingState.unsupported,
    backendCalls: 0,
  ),
  PreflightCase(
    'a profile whose digest the registry does not trust',
    job: (rig) => rig.flashJob(
      identified: Identified([rig.profileJson], trustedHashes: const {}),
    ),
    blockers: const [PreflightBlocker.eligibilityNotAllowed],
    state: ProgrammingState.unsupported,
    backendCalls: 0,
  ),
  PreflightCase(
    'an operation this job type does not perform',
    job: (rig) => rig.flashJob(operation: EcuStudioOperation.offlineEdit),
    blockers: const [PreflightBlocker.operationNotSupported],
    state: ProgrammingState.unsupported,
    backendCalls: 0,
  ),
  PreflightCase(
    'no requirements for the profile',
    job: (rig) => rig.flashJob(withRequirements: false),
    blockers: const [PreflightBlocker.requirementsAbsent],
    state: ProgrammingState.unsupported,
    backendCalls: 0,
  ),
  PreflightCase(
    'requirements written for another revision of the profile',
    job: (rig) => rig.flashJob(
      requirements: requirementsFor(rig.profile, canonicalHash: _otherSha),
    ),
    blockers: const [PreflightBlocker.requirementsNotBoundToProfile],
    state: ProgrammingState.unsupported,
    backendCalls: 0,
  ),
  PreflightCase(
    'live programming with no demonstrated recovery',
    rig: Rig.new,
    job: (rig) => rig.flashJob(operation: EcuStudioOperation.liveProgram),
    blockers: const [
      PreflightBlocker.eligibilityNotAllowed,
      PreflightBlocker.operationNotSupported,
      PreflightBlocker.noValidatedRecovery,
    ],
    state: ProgrammingState.unsupported,
    backendCalls: 0,
  ),
  PreflightCase(
    'live programming with a demonstrated recovery, vehicle-qualified',
    rig: Rig.new,
    job: (rig) => rig.flashJob(
      operation: EcuStudioOperation.liveProgram,
      requirements: requirementsFor(rig.profile, recipes: [_recipe]),
    ),
    blockers: const [
      PreflightBlocker.eligibilityNotAllowed,
      PreflightBlocker.operationNotSupported,
    ],
    state: ProgrammingState.unsupported,
    backendCalls: 0,
  ),
  PreflightCase(
    'a recovery-required record cannot resolve damaged history',
    // A damaged line followed by the record of the observation.
    arrange: (rig) {
      rig.store.append(_journalLine('writing').substring(0, 40));
      rig.store.append(_journalLine('recovery_required'));
    },
    job: _default,
    blockers: const [PreflightBlocker.priorSessionUnresolved],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),
  // --- simulator rehearsal: each leg of the gate broken alone ---------------
  PreflightCase(
    'real ROM backup cannot run through the simulator',
    rig: _rehearsalRig,
    job: (rig) => BackupJob(
      operation: EcuStudioOperation.romBackup,
      match: rig.identified.match,
      identity: rig.identified.identity,
      registry: rig.identified.registry,
      requirements: requirementsFor(rig.profile),
      tool: testTool(),
      capturedAt: testCapturedAt,
    ),
    blockers: const [
      PreflightBlocker.eligibilityNotAllowed,
      PreflightBlocker.operationNotSupported,
    ],
    state: ProgrammingState.unsupported,
    backendCalls: 0,
  ),
  for (final origin in const [
    IdentityOrigin.liveVehicle,
    IdentityOrigin.replay,
    IdentityOrigin.imported,
  ])
    PreflightCase(
      'simulation with a ${origin.name} identity',
      rig: () => Rig(syntheticProfile: true, identityOrigin: origin),
      job: (rig) => rig.flashJob(),
      blockers: const [PreflightBlocker.eligibilityNotAllowed],
      state: ProgrammingState.unsupported,
      backendCalls: 0,
    ),
  PreflightCase(
    'simulation on a profile that is not a synthetic fixture',
    rig: () => Rig(profileJson: qualifiedProfileJson(tier: 'benchQualified')),
    job: (rig) => rig.backupJob(),
    blockers: const [PreflightBlocker.eligibilityNotAllowed],
    state: ProgrammingState.unsupported,
    backendCalls: 0,
  ),
  PreflightCase(
    'simulation of live programming',
    rig: _rehearsalRig,
    job: (rig) => rig.flashJob(
      operation: EcuStudioOperation.liveProgram,
      requirements: requirementsFor(rig.profile, recipes: [_recipe]),
    ),
    blockers: const [
      PreflightBlocker.eligibilityNotAllowed,
      PreflightBlocker.operationNotSupported,
    ],
    state: ProgrammingState.unsupported,
    backendCalls: 0,
  ),
  PreflightCase(
    'simulation with a match computed for another demo snapshot',
    rig: _rehearsalRig,
    job: (rig) => FlashJob(
      operation: EcuStudioOperation.simulatedProgram,
      match: rig.identified.match,
      identity: Identified([
        rig.profileJson,
      ], origin: IdentityOrigin.demo).identity,
      registry: rig.identified.registry,
      requirements: requirementsFor(rig.profile),
      tool: testTool(),
      capturedAt: testCapturedAt,
      image: RomImage.fromBytes(editedBytes()),
      expectedImageSha256: RomImage.fromBytes(editedBytes()).sha256,
      backup: backupFor(rig.profileJson),
      expectedCalibrationFingerprint: editedFingerprint,
    ),
    blockers: const [PreflightBlocker.eligibilityNotAllowed],
    state: ProgrammingState.unsupported,
    backendCalls: 0,
  ),
  PreflightCase(
    'simulation with a match from a registry that is no longer active',
    rig: _rehearsalRig,
    job: (rig) => FlashJob(
      operation: EcuStudioOperation.simulatedProgram,
      match: rig.identified.match,
      identity: rig.identified.identity,
      registry: Identified([
        rig.profileJson,
      ], origin: IdentityOrigin.demo).registry,
      requirements: requirementsFor(rig.profile),
      tool: testTool(),
      capturedAt: testCapturedAt,
      image: RomImage.fromBytes(editedBytes()),
      expectedImageSha256: RomImage.fromBytes(editedBytes()).sha256,
      backup: backupFor(rig.profileJson),
      expectedCalibrationFingerprint: editedFingerprint,
    ),
    blockers: const [PreflightBlocker.eligibilityNotAllowed],
    state: ProgrammingState.unsupported,
    backendCalls: 0,
  ),
  PreflightCase(
    'simulation on a synthetic profile whose digest is not trusted',
    job: (rig) => rig.flashJob(
      identified: Identified(
        [rig.profileJson],
        origin: IdentityOrigin.demo,
        trustedHashes: const {},
      ),
    ),
    rig: _rehearsalRig,
    blockers: const [PreflightBlocker.eligibilityNotAllowed],
    state: ProgrammingState.unsupported,
    backendCalls: 0,
  ),
  PreflightCase(
    'simulation with no identity',
    rig: _rehearsalRig,
    job: (rig) => FlashJob(
      operation: EcuStudioOperation.simulatedProgram,
      match: rig.identified.match,
      identity: null,
      registry: rig.identified.registry,
      requirements: requirementsFor(rig.profile),
      tool: testTool(),
      capturedAt: testCapturedAt,
      image: RomImage.fromBytes(editedBytes()),
      expectedImageSha256: RomImage.fromBytes(editedBytes()).sha256,
      backup: backupFor(rig.profileJson),
      expectedCalibrationFingerprint: editedFingerprint,
    ),
    blockers: const [PreflightBlocker.eligibilityNotAllowed],
    state: ProgrammingState.unsupported,
    backendCalls: 0,
  ),
];

/// The shipped synthetic reference profile, identified from a demo
/// snapshot: the only inputs a rehearsal accepts.
Rig _rehearsalRig() =>
    Rig(syntheticProfile: true, identityOrigin: IdentityOrigin.demo);

/// One blocker alone, everything else in order.
final List<PreflightCase> singleBlockerCases = [
  PreflightCase(
    'policy differs from the reviewed requirements',
    trustJobRequirements: false,
    job: (rig) => rig.flashJob(
      requirements: requirementsFor(rig.profile, recipes: [_recipe]),
    ),
    blockers: const [PreflightBlocker.requirementsNotTrusted],
    state: ProgrammingState.unsupported,
    backendCalls: 0,
  ),
  PreflightCase(
    'preflight crosses a lifecycle epoch',
    arrange: (rig) {
      rig.onCall = (call) {
        if (call.step == BackendStep.identify) rig.environment.lifecycleEpoch++;
      };
    },
    job: _default,
    blockers: const [PreflightBlocker.preflightContextChanged],
    state: ProgrammingState.refused,
    backendCalls: 1,
  ),
  PreflightCase(
    'profile declares no supply range',
    job: (rig) => rig.flashJob(
      requirements: requirementsFor(rig.profile, declareSupplyRange: false),
    ),
    blockers: const [PreflightBlocker.supplyRangeNotDeclared],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),
  PreflightCase(
    'free storage unknown',
    arrange: (rig) => rig.environment.freeStorageBytes = null,
    job: _default,
    blockers: const [PreflightBlocker.storageInsufficient],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),
  PreflightCase(
    'free storage one byte short',
    // Required: 1000000.
    arrange: (rig) => rig.environment.freeStorageBytes = 999999,
    job: _default,
    blockers: const [PreflightBlocker.storageInsufficient],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),
  PreflightCase(
    'no stationary observation',
    arrange: (rig) => rig.environment.stationaryObservation = null,
    job: _default,
    blockers: const [PreflightBlocker.vehicleStationaryNotConfirmed],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),
  PreflightCase(
    'vehicle observed moving',
    arrange: (rig) =>
        rig.environment.stationaryObservation = const StationaryObservation(
          stationary: false,
          observedAt: Duration(seconds: 99),
        ),
    job: _default,
    blockers: const [PreflightBlocker.vehicleStationaryNotConfirmed],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),
  PreflightCase(
    'stationary observation one millisecond too old',
    // Now is 100 s, the budget 5 s.
    arrange: (rig) =>
        rig.environment.stationaryObservation = const StationaryObservation(
          stationary: true,
          observedAt: Duration(seconds: 94, milliseconds: 999),
        ),
    job: _default,
    blockers: const [PreflightBlocker.vehicleStationaryNotConfirmed],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),
  PreflightCase(
    'stationary observation from the future',
    arrange: (rig) =>
        rig.environment.stationaryObservation = const StationaryObservation(
          stationary: true,
          observedAt: Duration(seconds: 101),
        ),
    job: _default,
    blockers: const [PreflightBlocker.vehicleStationaryNotConfirmed],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),
  PreflightCase(
    'identity was read on an earlier connection',
    // The environment reports generation 7.
    job: (rig) => rig.flashJob(
      identified: Identified([rig.profileJson], connectionGeneration: 6),
    ),
    blockers: const [PreflightBlocker.identityNotFromThisConnection],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),
  PreflightCase(
    'the journal ends in a session that was never observed',
    arrange: (rig) => rig.store.append(_journalLine('writing')),
    job: _default,
    blockers: const [PreflightBlocker.priorSessionUnresolved],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),
  PreflightCase(
    'the journal ends at backup_verified (the next line would be the erase)',
    arrange: (rig) => rig.store.append(_journalLine('backup_verified')),
    job: _default,
    blockers: const [PreflightBlocker.priorSessionUnresolved],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),
  PreflightCase(
    'the journal ends in an interrupted session',
    arrange: (rig) => rig.store.append(_journalLine('interrupted')),
    job: _default,
    blockers: const [PreflightBlocker.priorSessionUnresolved],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),
  PreflightCase(
    'the last journal line is damaged',
    arrange: (rig) {
      rig.store.append(_journalLine('refused'));
      rig.store.append(_journalLine('refused').substring(0, 40));
    },
    job: _default,
    blockers: const [PreflightBlocker.priorSessionUnresolved],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),
  PreflightCase(
    'link ownership not held',
    arrange: (rig) => rig.environment.exclusiveLinkOwnershipHeld = false,
    job: _default,
    blockers: const [PreflightBlocker.linkOwnershipNotHeld],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),
  PreflightCase(
    'polling or logging still active on the link',
    arrange: (rig) => rig.environment.competingDiagnosticActivity = true,
    job: _default,
    blockers: const [PreflightBlocker.competingDiagnosticActivity],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),
  PreflightCase(
    'another session holds the registry',
    arrange: (rig) => rig.holdCompetingSession(),
    job: _default,
    blockers: const [PreflightBlocker.competingSession],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),
  PreflightCase(
    'adapter not identified',
    arrange: (rig) => rig.environment.adapter = null,
    job: _default,
    blockers: const [PreflightBlocker.adapterNotAllowed],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),
  PreflightCase(
    'adapter firmware not in the allowed list',
    arrange: (rig) => rig.environment.adapter = const AdapterDescriptor(
      model: 'synthetic-adapter',
      firmware: '1.0.1',
    ),
    job: _default,
    blockers: const [PreflightBlocker.adapterNotAllowed],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),
  PreflightCase(
    'profile allows no adapter',
    job: (rig) => rig.flashJob(
      requirements: requirementsFor(rig.profile, adapters: const []),
    ),
    blockers: const [PreflightBlocker.adapterNotAllowed],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),
  PreflightCase(
    'no readable region declared',
    job: (rig) => rig.flashJob(
      requirements: requirementsFor(rig.profile, readable: const []),
    ),
    blockers: const [PreflightBlocker.readableRegionsNotDeclared],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),
  PreflightCase(
    'readable region past the end of the image',
    job: (rig) => rig.flashJob(
      requirements: requirementsFor(
        rig.profile,
        readable: [AddressInterval(start: 0, length: 65537)],
      ),
    ),
    blockers: const [PreflightBlocker.readableRegionsNotDeclared],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),
  PreflightCase(
    'no programmable region declared',
    job: (rig) => rig.flashJob(
      requirements: requirementsFor(rig.profile, programmable: const []),
    ),
    blockers: const [PreflightBlocker.programmableRegionsNotPermitted],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),
  PreflightCase(
    'programmable region inside the protected region',
    job: (rig) => rig.flashJob(
      requirements: requirementsFor(
        rig.profile,
        programmable: [AddressInterval(start: 0, length: 4096)],
      ),
    ),
    blockers: const [PreflightBlocker.programmableRegionsNotPermitted],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),
  PreflightCase(
    'programmable region reaching one byte into the protected region',
    job: (rig) => rig.flashJob(
      requirements: requirementsFor(
        rig.profile,
        programmable: [AddressInterval(start: 4095, length: 61185)],
      ),
    ),
    blockers: const [PreflightBlocker.programmableRegionsNotPermitted],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),
  PreflightCase(
    'programmable regions overlapping each other',
    job: (rig) => rig.flashJob(
      requirements: requirementsFor(
        rig.profile,
        programmable: [
          calibrationRegion,
          AddressInterval(start: 8192, length: 16),
        ],
      ),
    ),
    blockers: const [PreflightBlocker.programmableRegionsNotPermitted],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),

  PreflightCase(
    'image is not the one that was reviewed',
    job: (rig) => rig.flashJob(expectedImageSha256: _otherSha),
    blockers: const [PreflightBlocker.imageHashMismatch],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),
  PreflightCase(
    'image length differs from the profile geometry',
    job: (rig) =>
        rig.flashJob(image: Uint8List(4096)..fillRange(0, 4096, 0x5A)),
    blockers: const [PreflightBlocker.imageLengthMismatch],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),
  PreflightCase(
    'profile declares no checksum table',
    job: (rig) => rig.flashJob(
      requirements: requirementsFor(rig.profile, declareChecksum: false),
    ),
    blockers: const [PreflightBlocker.checksumLayoutNotDeclared],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),
  PreflightCase(
    'image checksum is wrong',
    // Stored value 0x5AA5A551 where the words sum to 0x5AA5A550.
    job: (rig) => rig.flashJob(
      image: buildImage(lastDigit: 0x32, marker: 0x11, checksumLowByte: 0x51),
    ),
    blockers: const [PreflightBlocker.checksumNotOk],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),
  PreflightCase(
    'a declared checksum slot is skipped by the convention, never summed',
    // FastECU's reading (checksum_ecu_subaru_denso_sh7xxx.cpp:60) sums a
    // slot only when its stored value is not 0x5AA5A55A; a slot storing the
    // constant "verifies" whatever its range holds. Entry 0 is the summed
    // fixture entry; entry 1 {0x1000, 0x1010, 0x5AA5A55A} is skipped, so
    // "all active entries ok" holds while slot 1 checked nothing.
    job: (rig) => rig.flashJob(
      image: buildImage(
        lastDigit: 0x32,
        marker: 0x11,
        secondEntry: const [
          0x00, 0x00, 0x10, 0x00, //
          0x00, 0x00, 0x10, 0x10, //
          0x5A, 0xA5, 0xA5, 0x5A,
        ],
      ),
      requirements: requirementsFor(
        rig.profile,
        checksumLayout: ChecksumTableLayout(
          tableAddress: 0xFF00,
          entryCount: 2,
          convention: const FastEcuChecksumConvention(offset: 0),
        ),
      ),
    ),
    blockers: const [PreflightBlocker.checksumNotOk],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),
  PreflightCase(
    'edit changes a byte in the protected region',
    job: (rig) => rig.flashJob(
      image: buildImage(lastDigit: 0x32, marker: 0x11, protectedByte: 0x00),
    ),
    blockers: const [PreflightBlocker.editOutsidePermittedRegions],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),
  PreflightCase(
    'edit changes a byte outside the declared programmable regions',
    // The byte at 0x2000 changes, and only the checksum table is declared.
    job: (rig) => rig.flashJob(
      requirements: requirementsFor(
        rig.profile,
        programmable: [checksumRegion],
      ),
    ),
    blockers: const [PreflightBlocker.editOutsidePermittedRegions],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),
  PreflightCase(
    'no backup',
    job: (rig) => rig.flashJob(withBackup: false),
    blockers: const [PreflightBlocker.backupAbsent],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),
  PreflightCase(
    'backup was read once and its second pass differed',
    job: (rig) => rig.flashJob(backup: unverifiedBackup),
    blockers: const [PreflightBlocker.backupNotVerified],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),
  PreflightCase(
    'backup was read under another profile',
    // Same bytes, same model ECU, read under profile flash_test_fixture_b.
    job: (rig) => rig.flashJob(
      backup: backupFor(qualifiedProfileJson(id: 'flash_test_fixture_b')),
    ),
    blockers: const [PreflightBlocker.backupManifestInvalid],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),
  PreflightCase(
    'backup was read under the same profile id and revision with other '
    'content',
    // Same id flash_test_fixture, same revision 1, but the document grants
    // vehicleQualified, so its canonical hash differs: only the hash tells
    // the two apart.
    job: (rig) => rig.flashJob(
      backup: backupFor(qualifiedProfileJson(claim: 'alternate_fixture_claim')),
    ),
    blockers: const [PreflightBlocker.backupManifestInvalid],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),
  // A backup with no profile, a desktop import, a hand-stated coverage, a
  // missing fingerprint or a manifest of another image cannot be expressed
  // any more: FlashJob takes only what a session read
  // (BackupReadOutcome has no public constructor).
  // From here on every local fact is in order, so the backend is asked:
  // one identification and one supply reading.
  PreflightCase(
    'ECU does not identify itself',
    rig: () => Rig(plan: _missing(BackendStep.identify)),
    job: _default,
    blockers: const [PreflightBlocker.backendIdentityNotObserved],
    state: ProgrammingState.refused,
    backendCalls: 2,
  ),
  PreflightCase(
    'ECU on the link is not the one the backup came from',
    rig: () => Rig(ecuFlash: otherUnitBytes()),
    job: _default,
    blockers: const [PreflightBlocker.backendIdentityMismatch],
    state: ProgrammingState.refused,
    backendCalls: 2,
  ),
  PreflightCase(
    'supply not measured',
    rig: () => Rig(plan: _missing(BackendStep.measureSupply)),
    job: _default,
    blockers: const [PreflightBlocker.supplyNotMeasured],
    state: ProgrammingState.refused,
    backendCalls: 2,
  ),
  PreflightCase(
    'supply reading one millisecond too old',
    rig: () =>
        Rig(supplyReadingAge: const Duration(seconds: 5, milliseconds: 1)),
    job: _default,
    blockers: const [PreflightBlocker.supplyStale],
    state: ProgrammingState.refused,
    backendCalls: 2,
  ),
  PreflightCase(
    'supply one millivolt below the declared range',
    // Declared: 12500..14500 mV.
    arrange: (rig) => rig.ecu.supplyMillivolts = 12499,
    job: _default,
    blockers: const [PreflightBlocker.supplyOutOfRange],
    state: ProgrammingState.refused,
    backendCalls: 2,
  ),
  PreflightCase(
    'supply one millivolt above the declared range',
    arrange: (rig) => rig.ecu.supplyMillivolts = 14501,
    job: _default,
    blockers: const [PreflightBlocker.supplyOutOfRange],
    state: ProgrammingState.refused,
    backendCalls: 2,
  ),
  PreflightCase(
    'journal cannot be written',
    arrange: (rig) => rig.store.failAppend(0, JournalFaultMode.appendThrows),
    job: _default,
    blockers: const [PreflightBlocker.journalUnavailable],
    state: ProgrammingState.refused,
    backendCalls: 2,
  ),
  PreflightCase(
    'the journal store is missing',
    // Decided locally, from the store alone: nothing is asked of the ECU.
    arrange: (rig) => rig.store.deleteFile(),
    job: _default,
    blockers: const [PreflightBlocker.journalUnavailable],
    state: ProgrammingState.refused,
    backendCalls: 0,
  ),
];

/// Cases that must pass, so the tables above are known to fail for the
/// reason they name and not because the fixture is broken.
final List<PreflightCase> clearCases = [
  const PreflightCase(
    'everything in order',
    job: _default,
    blockers: [],
    state: ProgrammingState.awaitingAuthorization,
    backendCalls: 2,
  ),
  PreflightCase(
    'the journal ends in a closed session',
    arrange: (rig) async {
      await rig.store.append(_journalLine('awaiting_authorization'));
      await rig.store.append(
        _journalLine('refused').replaceFirst('"sequence":0', '"sequence":1'),
      );
    },
    job: _default,
    blockers: const [],
    state: ProgrammingState.awaitingAuthorization,
    backendCalls: 2,
  ),

  PreflightCase(
    'supply exactly at the lower bound',
    arrange: (rig) => rig.ecu.supplyMillivolts = 12500,
    job: _default,
    blockers: const [],
    state: ProgrammingState.awaitingAuthorization,
    backendCalls: 2,
  ),
  PreflightCase(
    'supply exactly at the upper bound',
    arrange: (rig) => rig.ecu.supplyMillivolts = 14500,
    job: _default,
    blockers: const [],
    state: ProgrammingState.awaitingAuthorization,
    backendCalls: 2,
  ),
  PreflightCase(
    'supply reading exactly as old as the budget',
    rig: () => Rig(supplyReadingAge: const Duration(seconds: 5)),
    job: _default,
    blockers: const [],
    state: ProgrammingState.awaitingAuthorization,
    backendCalls: 2,
  ),
  PreflightCase(
    'stationary observation exactly as old as the budget',
    arrange: (rig) =>
        rig.environment.stationaryObservation = const StationaryObservation(
          stationary: true,
          observedAt: Duration(seconds: 95),
        ),
    job: _default,
    blockers: const [],
    state: ProgrammingState.awaitingAuthorization,
    backendCalls: 2,
  ),
  PreflightCase(
    'free storage exactly the required amount',
    arrange: (rig) => rig.environment.freeStorageBytes = 1000000,
    job: _default,
    blockers: const [],
    state: ProgrammingState.awaitingAuthorization,
    backendCalls: 2,
  ),

  PreflightCase(
    'restoring the backup itself',
    job: (rig) => rig.flashJob(
      image: originalBytes(),
      expectedFingerprint: originalFingerprint,
    ),
    blockers: const [],
    state: ProgrammingState.awaitingAuthorization,
    backendCalls: 2,
  ),
  PreflightCase(
    'backup job',
    job: (rig) => rig.backupJob(),
    blockers: const [],
    state: ProgrammingState.awaitingAuthorization,
    backendCalls: 2,
  ),
  PreflightCase(
    'simulation: synthetic profile, demo identity, simulated backend',
    rig: _rehearsalRig,
    job: (rig) => rig.flashJob(),
    blockers: const [],
    state: ProgrammingState.awaitingAuthorization,
    backendCalls: 2,
  ),
  PreflightCase(
    'simulation backup job',
    rig: _rehearsalRig,
    job: (rig) => rig.backupJob(),
    blockers: const [],
    state: ProgrammingState.awaitingAuthorization,
    backendCalls: 2,
  ),
  PreflightCase(
    'simulation with a candidate match (no operator-confirmed facts)',
    // A rehearsal reaches no hardware, so there is nothing for confirmed
    // facts to protect, and asking for them would make the simulator
    // invent an operator's confirmation.
    rig: _rehearsalRig,
    job: (rig) => rig.flashJob(
      identified: Identified(
        [rig.profileJson],
        origin: IdentityOrigin.demo,
        confirmed: OperatorConfirmedFacts.none,
      ),
    ),
    blockers: const [],
    state: ProgrammingState.awaitingAuthorization,
    backendCalls: 2,
  ),
];

void _define(String group_, List<PreflightCase> cases) {
  group(group_, () {
    for (final c in cases) {
      test(c.name, () async {
        final rig = c.rig();
        await c.arrange?.call(rig);
        final job = c.job(rig);
        final session = rig.open(
          job,
          reviewedPolicy: c.trustJobRequirements ? job.requirements : null,
        );
        final outcome = await session.runPreflight();
        expect(outcome.status, PreflightStatus.evaluated);
        expect(outcome.report!.blockers, c.blockers);
        expect(outcome.report!.clear, c.blockers.isEmpty);
        expect(outcome.report!.backendCalls, c.backendCalls);
        expect(session.state, c.state);
        // The oracle: what the backend itself saw.
        expect(rig.backend.totalCalls, c.backendCalls);
        expect(rig.backend.mutatingCalls, 0);
        expect(rig.ecu.counters, counters());
        expect(rig.ecu.snapshotFlash(), originalOrOther(rig));

        if (c.blockers.isNotEmpty) {
          // A blocked session cannot be authorized or started.
          final confirm = await session.confirm(null);
          expect(confirm.status, ConfirmStatus.notAwaitingAuthorization);
          expect((await session.start()).status, StartStatus.notPrepared);
          expect(
            (await session.runPreflight()).status,
            PreflightStatus.notInPreflight,
          );
          expect(rig.backend.totalCalls, c.backendCalls);
          expect(rig.backend.mutatingCalls, 0);
        }
      });
    }
  });
}

Uint8List originalOrOther(Rig rig) =>
    rig.ecu.calibrationFingerprint == otherUnitFingerprint
    ? otherUnitBytes()
    : originalBytes();

void main() {
  setUpAll(mintFixtureBackups);

  _define('zero backend calls for paths that must send nothing', zeroCallCases);
  _define('each blocker alone', singleBlockerCases);
  _define('in order', clearCases);

  test('the tables cover every blocker', () {
    final covered = <PreflightBlocker>{
      for (final c in [...zeroCallCases, ...singleBlockerCases]) ...c.blockers,
    };
    expect(covered, PreflightBlocker.values.toSet());
    // Hand-counted zero-call and individually isolated blocker cases.
    expect(zeroCallCases, hasLength(30));
    expect(singleBlockerCases, hasLength(45));
    expect(PreflightBlocker.values, hasLength(32));
  });

  test('every single-blocker row names exactly one blocker', () {
    for (final c in singleBlockerCases) {
      expect(c.blockers, hasLength(1), reason: c.name);
    }
  });

  test('the blockers that mean "cannot be programmed at all"', () {
    expect(unsupportedBlockers, {
      PreflightBlocker.eligibilityNotAllowed,
      PreflightBlocker.operationNotSupported,
      PreflightBlocker.requirementsAbsent,
      PreflightBlocker.requirementsNotBoundToProfile,
      PreflightBlocker.requirementsNotTrusted,
    });
  });

  test('several blockers are all reported, in declaration order', () async {
    final rig = Rig();
    rig.environment
      ..freeStorageBytes = 0
      ..adapter = null
      ..exclusiveLinkOwnershipHeld = false;
    final session = rig.open(rig.flashJob(withBackup: false));
    final outcome = await session.runPreflight();
    expect(outcome.report!.blockers, const [
      PreflightBlocker.backupAbsent,
      PreflightBlocker.storageInsufficient,
      PreflightBlocker.linkOwnershipNotHeld,
      PreflightBlocker.adapterNotAllowed,
    ]);
    expect(rig.backend.totalCalls, 0);
  });

  test('preflight takes no override of any kind', () {
    // The evaluator's whole input is the job, the backend kind, the
    // environment and the registry slot. A parameter that could waive a
    // blocker would have to appear in this signature.
    expect(
      evaluateLocalPreflight.runtimeType.toString(),
      '({required ProgrammingJob job, required BackendKind backendKind, '
      'required ProgrammingEnvironment environment, '
      'required bool registrySlotHeld, required Set<String> trustedRequirements}) => List<PreflightBlocker>',
    );
  });

  test('a supply reading is judged only against a declared range', () {
    final range = SupplyVoltageRange(
      minMillivolts: 12500,
      maxMillivolts: 14500,
    );
    const now = Duration(seconds: 100);
    const budget = Duration(seconds: 5);
    List<PreflightBlocker> judge(
      SupplyMeasurement measurement, {
      bool declared = true,
    }) => evaluateSupply(
      measurement: measurement,
      range: declared ? range : null,
      now: now,
      freshnessBudget: budget,
    );
    const good = SupplyMeasurement.answered(
      millivolts: 13200,
      measuredAt: Duration(seconds: 100),
    );
    expect(judge(good), isEmpty);
    // With no declared range even a plausible reading blocks: there is no
    // number to compare it with.
    expect(judge(good, declared: false), const [
      PreflightBlocker.supplyRangeNotDeclared,
    ]);
    expect(
      judge(
        const SupplyMeasurement.unanswered(
          status: BackendQueryStatus.noAnswer,
          linkState: BackendLinkState.up,
        ),
      ),
      const [PreflightBlocker.supplyNotMeasured],
    );
    // Stale and out of range at once: both are reported.
    expect(
      judge(
        const SupplyMeasurement.answered(
          millivolts: 11000,
          measuredAt: Duration(seconds: 90),
        ),
      ),
      const [PreflightBlocker.supplyStale, PreflightBlocker.supplyOutOfRange],
    );
    // A reading stamped later than now is not fresh.
    expect(
      judge(
        const SupplyMeasurement.answered(
          millivolts: 13200,
          measuredAt: Duration(seconds: 101),
        ),
      ),
      const [PreflightBlocker.supplyStale],
    );
  });

  test('requirements reject values that are not requirements', () {
    final profile = Rig().profile;
    expect(
      () => SupplyVoltageRange(minMillivolts: 0, maxMillivolts: 14500),
      throwsArgumentError,
    );
    expect(
      () => SupplyVoltageRange(minMillivolts: 14500, maxMillivolts: 12500),
      throwsArgumentError,
    );
    expect(
      () => ValidatedRecoveryRecipe(
        recipeId: 'Cycle power!',
        validatedFor: [InterruptionClass.unknownOutcome],
      ),
      throwsArgumentError,
    );
    expect(
      () => ValidatedRecoveryRecipe(recipeId: 'recipe', validatedFor: const []),
      throwsArgumentError,
    );
    ProgrammingProfileRequirements build({
      Duration budget = const Duration(seconds: 5),
      int block = 256,
      int storage = 1,
    }) => ProgrammingProfileRequirements(
      profileId: profile.profileId,
      profileRevision: profile.revision,
      profileCanonicalHash: profile.canonicalHash,
      supplyRange: null,
      supplyFreshnessBudget: budget,
      stationaryFreshnessBudget: const Duration(seconds: 5),
      authorizationValidity: const Duration(seconds: 30),
      requiredFreeStorageBytes: storage,
      allowedAdapters: const [],
      readableRegions: const [],
      programmableRegions: const [],
      readBlockLength: 4096,
      writeBlockLength: block,
      checksumLayout: null,
      validatedRecoveryRecipes: const [],
    );
    expect(build().bindsTo(profile), isTrue);
    expect(() => build(budget: Duration.zero), throwsArgumentError);
    expect(() => build(block: 0), throwsArgumentError);
    expect(() => build(block: 4097), throwsArgumentError);
    expect(() => build(storage: 0), throwsArgumentError);
    expect(() => build(storage: -1), throwsArgumentError);
  });
}
