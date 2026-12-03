library;

import 'dart:typed_data';

import '../../diagnostics/diagnostic_link.dart';
import '../../ecu_studio/core/address_interval.dart';
import '../../ecu_studio/core/content_hash.dart';
import '../../ecu_studio/flash/programming_backend.dart';
import '../../ecu_studio/flash/programming_journal.dart';
import '../../ecu_studio/flash/programming_requirements.dart';
import '../../ecu_studio/flash/simulation/simulated_backend.dart';
import '../../ecu_studio/flash/simulation/simulated_ecu.dart';
import '../../ecu_studio/identity/ecu_identity_reader.dart';
import '../../ecu_studio/identity/ecu_profile.dart';
import '../../ecu_studio/identity/ecu_profile_registry.dart';
import '../../ecu_studio/identity/mode09_codec.dart';
import '../../ecu_studio/rom/image/rom_backup_manifest.dart';
import '../../ecu_studio/rom/image/rom_checksum.dart';
import '../../ecu_studio/rom/image/rom_image.dart';

// Everything the simulator screen runs against, built in memory for the
// synthetic reference profile. Nothing here reaches an adapter: the only
// backend is the simulated one, and the identity is a demo identity made
// from the model ECU's own calibration text.
//
// The numbers below are parameters of the MODEL ECU and of this
// simulation. They are not requirements of any real ECU and are never
// shown as such.

/// Preflight inputs the user may make fail on purpose. Each toggles one
/// simulated input and is expected to raise exactly one preflight blocker.
enum SimulatorInput {
  supplyStale,
  supplyOutOfRange,
  storageLow,
  vehicleMoving,
  linkNotOwned,
  adapterNotAllowed,
  backupMissing,
  checksumMismatch,
  imageNotReviewed,
}

/// Which of the two simulated runs a session performs.
enum SimulatorRunKind {
  /// Read the model ECU twice to obtain the backup (GitLab #140).
  backup,

  /// Back-up check, erase, write and verify (GitLab #142).
  programming,
}

/// The steps a fault may be placed at, per fault kind. A fault the engine
/// produces outside the backend (journal, process death, double tap) uses
/// the step to say where in the run it happens.
const Map<FaultKind, List<BackendStep>> simulatorFaultSteps = {
  FaultKind.linkLossBeforeBytes: [
    BackendStep.enterProgramming,
    BackendStep.eraseRegion,
    BackendStep.writeBlock,
  ],
  FaultKind.linkLossAfterPartialBytes: [
    BackendStep.eraseRegion,
    BackendStep.writeBlock,
  ],
  FaultKind.linkLossAfterAcceptanceBeforeReply: [
    BackendStep.enterProgramming,
    BackendStep.eraseRegion,
    BackendStep.writeBlock,
  ],
  FaultKind.negativeResponse: [
    BackendStep.enterProgramming,
    BackendStep.eraseRegion,
    BackendStep.writeBlock,
    BackendStep.leaveProgramming,
  ],
  FaultKind.missingResponse: [
    BackendStep.enterProgramming,
    BackendStep.eraseRegion,
    BackendStep.writeBlock,
    BackendStep.verifyRegion,
    BackendStep.leaveProgramming,
    BackendStep.observe,
  ],
  FaultKind.timeout: [
    BackendStep.enterProgramming,
    BackendStep.eraseRegion,
    BackendStep.writeBlock,
    BackendStep.leaveProgramming,
  ],
  FaultKind.watchdogExpiry: [BackendStep.eraseRegion, BackendStep.writeBlock],
  FaultKind.busError: [
    BackendStep.readRegion,
    BackendStep.eraseRegion,
    BackendStep.writeBlock,
  ],
  FaultKind.identityChanged: [BackendStep.identify, BackendStep.observe],
  FaultKind.competingRequest: [
    BackendStep.enterProgramming,
    BackendStep.eraseRegion,
    BackendStep.writeBlock,
  ],
  FaultKind.supplyDrop: [BackendStep.measureSupply, BackendStep.writeBlock],
  FaultKind.corruptedImageBlock: [BackendStep.writeBlock],
  FaultKind.verificationMismatch: [BackendStep.verifyRegion],
  FaultKind.corruptedReadBlock: [BackendStep.readRegion],
  FaultKind.acknowledgedWithoutEffect: [
    BackendStep.eraseRegion,
    BackendStep.writeBlock,
  ],
  FaultKind.journalStorageFailure: [
    BackendStep.enterProgramming,
    BackendStep.eraseRegion,
    BackendStep.writeBlock,
    BackendStep.verifyRegion,
  ],
  FaultKind.processDeath: [
    BackendStep.enterProgramming,
    BackendStep.readRegion,
    BackendStep.eraseRegion,
    BackendStep.writeBlock,
    BackendStep.verifyRegion,
  ],
  // A second confirm and a second start are sent while the first are in
  // flight; there is no step to choose.
  FaultKind.duplicateConfirmTap: [],
};

/// Which call of a step a fault hits. The first identify and supply
/// reading belong to preflight, so those faults hit the second, the last
/// check before the erase. Reads and writes are hit part way through.
int simulatorFaultOccurrence(BackendStep step) => switch (step) {
  BackendStep.identify || BackendStep.measureSupply => 1,
  BackendStep.readRegion => 3,
  BackendStep.writeBlock => 5,
  BackendStep.enterProgramming ||
  BackendStep.eraseRegion ||
  BackendStep.verifyRegion ||
  BackendStep.leaveProgramming ||
  BackendStep.observe => 0,
};

/// For a journal storage failure: how many lines after the opening of the
/// programming session the failing one is. Hand-counted from the session:
/// 0 awaiting_authorization, 1 prepared, 2 backing_up, 3 backup_verified,
/// 4 erasing (written before the first erase), 5 writing, 6 verifying.
int simulatorJournalFailureOffset(BackendStep step) => switch (step) {
  BackendStep.enterProgramming => 2,
  BackendStep.eraseRegion => 4,
  BackendStep.writeBlock => 5,
  BackendStep.verifyRegion => 6,
  BackendStep.identify ||
  BackendStep.measureSupply ||
  BackendStep.readRegion ||
  BackendStep.leaveProgramming ||
  BackendStep.observe => 4,
};

/// The model ECU and everything bound to the synthetic reference profile.
final class SimulatorWorld {
  SimulatorWorld._({
    required this.registry,
    required this.profile,
    required this.requirements,
  });

  /// Builds the world from the synthetic reference profile's document.
  ///
  /// Throws [StateError] when the document is not a synthetic fixture
  /// profile: the simulator never runs against a real profile.
  factory SimulatorWorld.fromProfileJson(String profileJson) {
    final registry = EcuProfileRegistry.fromJsonStrings([profileJson]);
    final profile = registry.profiles.single;
    if (!profile.isSynthetic) {
      throw StateError('simulator_profile_not_synthetic');
    }
    return SimulatorWorld._(
      registry: registry,
      profile: profile,
      requirements: _requirementsFor(profile),
    );
  }

  final EcuProfileRegistry registry;
  final EcuProfile profile;

  /// The simulation's declared requirements for the synthetic profile.
  final ProgrammingProfileRequirements requirements;

  /// Where the model ECU keeps its calibration text: 16 bytes at 0x1100,
  /// inside the calibration region of the synthetic geometry.
  static final AddressInterval fingerprintField = AddressInterval(
    start: 0x1100,
    length: 16,
  );

  /// Model ECU parameters, in millivolts. Not a requirement of any ECU.
  static const int modelSupplyMillivolts = 13200;
  static const int modelBrownOutMillivolts = 9000;
  static const int simulatedRangeMinMillivolts = 12500;
  static const int simulatedRangeMaxMillivolts = 14500;

  /// A reading below the simulated range that the model still answers at.
  static const int lowSupplyMillivolts = 11000;

  /// A reading at which the model stops answering.
  static const int collapsedSupplyMillivolts = 5000;

  /// Free storage the simulated phone reports.
  static const int simulatedFreeStorageBytes = 8 * 1024 * 1024;

  static const AdapterDescriptor simulatedAdapter = AdapterDescriptor(
    model: 'simulated-adapter',
    firmware: 'simulated-1',
  );

  static const AdapterDescriptor unlistedAdapter = AdapterDescriptor(
    model: 'unlisted-adapter',
    firmware: 'unlisted-1',
  );

  /// The one recovery recipe the simulation declares for the synthetic
  /// profile. It names no real procedure.
  static const String simulatedRecipeId = 'simulated_recipe_unknown_outcome';

  static ProgrammingProfileRequirements _requirementsFor(EcuProfile profile) {
    final regions = profile.romGeometry.regions;
    AddressInterval regionOf(RomRegionKind kind) =>
        regions.firstWhere((region) => region.kind == kind).interval;
    final checksum = regionOf(RomRegionKind.checksumTable);
    return ProgrammingProfileRequirements(
      profileId: profile.profileId,
      profileRevision: profile.revision,
      profileCanonicalHash: profile.canonicalHash,
      supplyRange: SupplyVoltageRange(
        minMillivolts: simulatedRangeMinMillivolts,
        maxMillivolts: simulatedRangeMaxMillivolts,
      ),
      // Generous, so reading the consent dialog does not age the
      // simulated readings out.
      supplyFreshnessBudget: const Duration(minutes: 2),
      stationaryFreshnessBudget: const Duration(minutes: 2),
      authorizationValidity: const Duration(minutes: 2),
      requiredFreeStorageBytes: 1024 * 1024,
      allowedAdapters: const [simulatedAdapter],
      readableRegions: [
        AddressInterval(start: 0, length: profile.romGeometry.totalSize),
      ],
      programmableRegions: [
        regionOf(RomRegionKind.calibrationAndCode),
        checksum,
      ],
      readBlockLength: 4096,
      writeBlockLength: 256,
      // One entry at the start of the checksum table, summed over
      // [0x1000, 0x1010) with an exclusive end (RomRaider's reading,
      // RomChecksum.java:103) and no address offset.
      checksumLayout: ChecksumTableLayout(
        tableAddress: checksum.start,
        entryCount: 1,
        convention: const RomRaiderChecksumConvention(ramOffset: 0),
      ),
      validatedRecoveryRecipes: [
        ValidatedRecoveryRecipe(
          recipeId: simulatedRecipeId,
          validatedFor: const [InterruptionClass.unknownOutcome],
        ),
      ],
    );
  }

  /// The model ECU's content before programming: calibration text ending
  /// in 1, which is the synthetic profile's listed calibration id.
  Uint8List originalImage() => _image(lastDigit: 0x31, marker: 0x5A);

  /// What the simulation writes: calibration text ending in 2 and one
  /// changed byte at 0x2000. Both inside the calibration region.
  Uint8List editedImage({bool checksumMismatch = false}) => _image(
    lastDigit: 0x32,
    marker: 0x11,
    checksumLowByte: checksumMismatch ? 0x51 : 0x50,
  );

  /// Another unit of the same model, for a changed-identity fault.
  Uint8List otherUnitImage() => _image(lastDigit: 0x39, marker: 0x5A);

  /// The calibration text the edited image carries.
  static const String referenceUnitId = 'simulated-unit-a';
  static const String editedFingerprint = 'SYNTHCAL00000002';

  /// The fixture recipe only restores this reviewed model, under the same
  /// profile, target, original calibration and interruption class.
  bool canRestoreReference(JournalRecord record) {
    final target = record.target;
    return record.simulated && record.resolution == null && target != null &&
        record.profileId == profile.profileId && record.profileHash == profile.canonicalHash &&
        record.profileRevision == profile.revision && target.requirements == requirements.digest &&
        SimulatedBackend.trustedRequirements.contains(target.requirements) &&
        target.unit == digest(referenceUnitId.codeUnits) &&
        target.initialCalibration == digest(profile.calibrationIds.single.codeUnits) &&
        requirements.recipesFor(record.interruption ?? InterruptionClass.unknownOutcome)
            .contains(simulatedRecipeId);
  }

  /// Layout: 0x5A everywhere, the big-endian words 1, 2, 3, 4 at 0x1000,
  /// "SYNTHCAL0000000" plus [lastDigit] at 0x1100, [marker] at 0x2000 and
  /// one checksum entry {0x1000, 0x1010, 0x5AA5A550} at the table address.
  /// The words sum to 10 and 0x5AA5A55A - 10 = 0x5AA5A550; the edit does
  /// not touch the summed range, so the stored value holds for both.
  Uint8List _image({
    required int lastDigit,
    required int marker,
    int checksumLowByte = 0x50,
  }) {
    final total = profile.romGeometry.totalSize;
    final table = requirements.checksumLayout!.tableAddress;
    final bytes = Uint8List(total)..fillRange(0, total, 0x5A);
    bytes.setRange(0x1000, 0x1010, const [
      0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x02, //
      0x00, 0x00, 0x00, 0x03, 0x00, 0x00, 0x00, 0x04,
    ]);
    bytes.setRange(0x1100, 0x110F, const [
      0x53, 0x59, 0x4E, 0x54, 0x48, 0x43, 0x41, 0x4C, //
      0x30, 0x30, 0x30, 0x30, 0x30, 0x30, 0x30,
    ]);
    bytes[0x110F] = lastDigit;
    bytes[0x2000] = marker;
    bytes.setRange(table, table + 12, [
      0x00, 0x00, 0x10, 0x00, //
      0x00, 0x00, 0x10, 0x10, //
      0x5A, 0xA5, 0xA5, checksumLowByte,
    ]);
    return bytes;
  }

  /// A fresh model ECU holding [originalImage].
  SimulatedEcu newEcu() => SimulatedEcu(
    geometry: profile.romGeometry,
    initialFlash: originalImage(),
    fingerprintField: fingerprintField,
    instanceId: referenceUnitId,
    supplyMillivolts: modelSupplyMillivolts,
    minOperatingMillivolts: modelBrownOutMillivolts,
    watchdogBudgetTicks: 50,
  );

  /// A demo identity made from what the model ECU reports, matched by this
  /// world's registry. It is never a live-vehicle identity.
  ({VehicleIdentitySnapshot identity, ProfileMatch match}) demoIdentity({
    required String calibrationText,
    required int connectionGeneration,
    required Duration capturedAt,
  }) {
    final identity = VehicleIdentitySnapshot(
      origin: IdentityOrigin.demo,
      backendId: 'simulator',
      connectionGeneration: connectionGeneration,
      capturedAt: capturedAt,
      responders: [
        ResponderIdentity(
          sourceAddress: DiagnosticSourceAddress(profile.addressing.responseId),
          calibrationIds: Mode09Codec.decodeCalibrationIds(
            ApplicationPdu([0x49, 0x04, 0x01, ...calibrationText.codeUnits]),
          ),
        ),
      ],
      readStates: const {
        Mode09InfoType.calibrationIds: InfoTypeReadState.answered,
      },
      supportKnown: false,
      requestsSent: 0,
    );
    return (identity: identity, match: registry.match(identity));
  }

  /// The tool written into simulated readback manifests.
  static RomToolInfo tool() =>
      RomToolInfo(name: 'telltale-simulator', version: '1');

  /// The SHA-256 of [bytes], for the oracle view.
  static String digest(List<int> bytes) => sha256Hex(bytes);

  /// The image the user reviews, as a [RomImage].
  RomImage editedRomImage({bool checksumMismatch = false}) =>
      RomImage.fromBytes(editedImage(checksumMismatch: checksumMismatch));
}
