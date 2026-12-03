library;

import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:torque_obd/diagnostics/diagnostic_link.dart';
import 'package:torque_obd/ecu_studio/core/address_interval.dart';
import 'package:torque_obd/ecu_studio/core/content_hash.dart';
import 'package:torque_obd/ecu_studio/core/ecu_operation.dart';
import 'package:torque_obd/ecu_studio/flash/programming_backend.dart';
import 'package:torque_obd/ecu_studio/flash/programming_journal.dart';
import 'package:torque_obd/ecu_studio/flash/programming_preflight.dart';
import 'package:torque_obd/ecu_studio/flash/programming_requirements.dart';
import 'package:torque_obd/ecu_studio/flash/programming_session.dart';
import 'package:torque_obd/ecu_studio/flash/programming_state.dart';
import 'package:torque_obd/ecu_studio/flash/simulation/in_memory_journal_store.dart';
import 'package:torque_obd/ecu_studio/flash/simulation/simulated_backend.dart';
import 'package:torque_obd/ecu_studio/flash/simulation/simulated_ecu.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_identity_reader.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_profile.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_profile_registry.dart';
import 'package:torque_obd/ecu_studio/identity/mode09_codec.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_backup_manifest.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_checksum.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_image.dart';

// ---------------------------------------------------------------------------
// Geometry. Every number is hand-typed from
// assets/ecu_studio/profiles/synthetic_reference_ecu.json:
//   total 65536; protected [0, 4096); calibration_and_code [4096, 65280);
//   checksum_table [65280, 65536).

const int totalSize = 65536;
final AddressInterval calibrationRegion = AddressInterval(
  start: 4096,
  length: 61184,
);
final AddressInterval checksumRegion = AddressInterval(
  start: 65280,
  length: 256,
);
final AddressInterval wholeImage = AddressInterval(start: 0, length: 65536);

/// Where the model ECU keeps its calibration text: 16 bytes at 0x1100.
final AddressInterval fingerprintField = AddressInterval(
  start: 0x1100,
  length: 16,
);

/// Block lengths the test requirements declare.
/// Reads: 65536 / 4096 = 16 blocks per pass.
/// Writes: 61184 / 256 = 239 blocks, plus 256 / 256 = 1 block = 240 blocks.
const int readBlock = 4096;
const int writeBlock = 256;

const String syntheticVin = 'TELLTALE0TEST0001';
const String originalFingerprint = 'SYNTHCAL00000001';
const String editedFingerprint = 'SYNTHCAL00000002';
const String otherUnitFingerprint = 'SYNTHCAL00000009';

/// "SYNTHCAL0000000" in ASCII: S=53 Y=59 N=4E T=54 H=48 C=43 A=41 L=4C,
/// then seven 0x30. The sixteenth byte is the digit that differs.
const List<int> _fingerprintPrefix = [
  0x53, 0x59, 0x4E, 0x54, 0x48, 0x43, 0x41, 0x4C, //
  0x30, 0x30, 0x30, 0x30, 0x30, 0x30, 0x30,
];

/// A 65536-byte image for the model ECU.
///
/// Layout, all hand-placed:
///  * every byte 0x5A unless listed below;
///  * 0x1000..0x1010: the big-endian words 1, 2, 3, 4;
///  * 0x1100..0x1110: "SYNTHCAL0000000" + [lastDigit];
///  * 0x2000: [marker];
///  * 0x0010: [protectedByte] (inside the protected region);
///  * 0xFF00..0xFF0C: one checksum entry {0x00001000, 0x00001010,
///    0x5AA5A550}.
///
/// The checksum value is the fixture stated by
/// firefighter-19/tuneforge@2c38400
/// crates/tuneforge-rom/src/checksum/subaru_classic.rs:185-194: words 1, 2,
/// 3, 4 sum to 10 and 0x5AA5A55A - 10 = 0x5AA5A550.
Uint8List buildImage({
  int lastDigit = 0x31,
  int marker = 0x5A,
  int protectedByte = 0x5A,
  int checksumLowByte = 0x50,
  List<int>? secondEntry,
}) {
  final bytes = Uint8List(totalSize)..fillRange(0, totalSize, 0x5A);
  bytes.setRange(0x1000, 0x1010, const [
    0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x02, //
    0x00, 0x00, 0x00, 0x03, 0x00, 0x00, 0x00, 0x04,
  ]);
  bytes.setRange(0x1100, 0x110F, _fingerprintPrefix);
  bytes[0x110F] = lastDigit;
  bytes[0x2000] = marker;
  bytes[0x0010] = protectedByte;
  bytes.setRange(0xFF00, 0xFF0C, [
    0x00, 0x00, 0x10, 0x00, //
    0x00, 0x00, 0x10, 0x10, //
    0x5A, 0xA5, 0xA5, checksumLowByte,
  ]);
  if (secondEntry != null) bytes.setRange(0xFF0C, 0xFF18, secondEntry);
  return bytes;
}

/// What the ECU holds before programming.
Uint8List originalBytes() => buildImage();

/// The edit: calibration text ends in 2 and the byte at 0x2000 is 0x11.
/// Both changes are inside the calibration region.
Uint8List editedBytes() => buildImage(lastDigit: 0x32, marker: 0x11);

/// Another unit: same layout, calibration text ending in 9.
Uint8List otherUnitBytes() => buildImage(lastDigit: 0x39);

// ---------------------------------------------------------------------------
// Profiles.

const String _sourceUrl = 'https://example.invalid/flash-test-fixture';
const String _sourceRevision = 'rev-1';

/// Sorted-key JSON, written separately from the profile code so a sealed
/// fixture does not owe its hash to the implementation under test.
String _canonical(Object? value) {
  Object? sorted(Object? node) {
    if (node is Map) {
      return SplayTreeMap<String, Object?>.from({
        for (final entry in node.entries)
          entry.key as String: sorted(entry.value),
      });
    }
    if (node is List) return [for (final item in node) sorted(item)];
    return node;
  }

  return jsonEncode(sorted(value));
}

String assetProfileJson() =>
    File('assets/ecu_studio/profiles/synthetic_reference_ecu.json')
        .readAsStringSync();

/// The asset profile's document with every operation granted at [tier],
/// under another id. It is a test fixture claiming a qualification no real
/// profile has; it exists only so the simulator can be driven past the
/// eligibility gate without that gate being weakened.
String qualifiedProfileJson({
  String tier = 'syntheticFixture',
  String id = 'flash_test_fixture',
  bool revoked = false,
  String claim = 'synthetic_claim',
}) {
  final document = (jsonDecode(assetProfileJson()) as Map)
      .cast<String, Object?>();
  document
    ..remove('canonical_hash')
    ..['profile_id'] = id
    ..['is_revoked'] = revoked
    ..['sources'] = [
      {
        'url': _sourceUrl,
        'revision': _sourceRevision,
        'licence': 'synthetic-fixture',
      },
    ]
    ..['operations'] = {
      for (final operation in EcuStudioOperation.values)
        if (!operation.isSimulated || tier == 'syntheticFixture')
          operation.stableId: {
            'qualification': tier,
            'evidence': [
              {
                'claim': claim,
                'status': 'confirmed',
                'source_url': _sourceUrl,
                'source_revision': _sourceRevision,
                'source_path': 'fixture',
              },
            ],
          },
    };
  return jsonEncode({
    ...document,
    'canonical_hash': sha256Hex(utf8.encode(_canonical(document))),
  });
}

/// `49 02 01` + "TELLTALE0TEST0001".
const List<int> _vinPdu = [
  0x49, 0x02, 0x01, //
  0x54, 0x45, 0x4C, 0x4C, 0x54, 0x41, 0x4C, 0x45, 0x30,
  0x54, 0x45, 0x53, 0x54, 0x30, 0x30, 0x30, 0x31,
];

/// `49 04 01` + "SYNTHCAL00000001".
const List<int> _calibrationPdu = [
  0x49, 0x04, 0x01, //
  0x53, 0x59, 0x4E, 0x54, 0x48, 0x43, 0x41, 0x4C,
  0x30, 0x30, 0x30, 0x30, 0x30, 0x30, 0x30, 0x31,
];

VehicleIdentitySnapshot identitySnapshot({
  IdentityOrigin origin = IdentityOrigin.demo,
  int connectionGeneration = 7,
}) => VehicleIdentitySnapshot(
  origin: origin,
  backendId: 'scripted',
  // The same connection the fake environment reports.
  connectionGeneration: connectionGeneration,
  capturedAt: const Duration(seconds: 1),
  responders: [
    ResponderIdentity(
      sourceAddress: DiagnosticSourceAddress('7EA'),
      vin: Mode09Codec.decodeVin(ApplicationPdu(_vinPdu)),
      calibrationIds: Mode09Codec.decodeCalibrationIds(
        ApplicationPdu(_calibrationPdu),
      ),
    ),
  ],
  readStates: const {
    Mode09InfoType.supportBitmap: InfoTypeReadState.answered,
    Mode09InfoType.vin: InfoTypeReadState.answered,
    Mode09InfoType.calibrationIds: InfoTypeReadState.answered,
  },
  supportKnown: true,
  requestsSent: 3,
);

const OperatorConfirmedFacts confirmedFacts = OperatorConfirmedFacts(
  hardwarePartNumber: ConfirmedFact(
    'SYNTH-PN-0001',
    FactProvenance.ecuLabelInspection,
  ),
  market: ConfirmedFact('synthetic_market', FactProvenance.vehicleDocument),
  modelYear: ConfirmedFact(2000, FactProvenance.vehicleDocument),
  transmission: ConfirmedFact(
    EcuTransmission.manual,
    FactProvenance.vehicleDocument,
  ),
);

/// A registry, an identity snapshot read "from the vehicle", and the match
/// that registry computed from that very snapshot. Eligibility honours a
/// match only together with the registry and the snapshot it came from, so
/// tests carry the three as one value.
final class Identified {
  final EcuProfileRegistry registry;
  final VehicleIdentitySnapshot identity;
  final ProfileMatch match;

  Identified._(this.registry, this.identity, this.match);

  /// The registry trusts exactly the digests the given documents state in
  /// their own `canonical_hash` field (read here with jsonDecode, not with
  /// the profile code), unless [trustedHashes] says otherwise. A real app
  /// trusts only reviewed release digests; a test registry trusts its own
  /// fixtures.
  factory Identified(
    Iterable<String> profileJsons, {
    IdentityOrigin origin = IdentityOrigin.demo,
    int connectionGeneration = 7,
    OperatorConfirmedFacts confirmed = confirmedFacts,
    Set<String>? trustedHashes,
  }) {
    final registry = EcuProfileRegistry.fromJsonStrings(
      profileJsons,
      trustedHashes:
          trustedHashes ??
          {
            for (final document in profileJsons)
              (jsonDecode(document) as Map)['canonical_hash'] as String,
          },
    );
    final identity = identitySnapshot(
      origin: origin,
      connectionGeneration: connectionGeneration,
    );
    return Identified._(
      registry,
      identity,
      registry.match(identity, confirmed: confirmed),
    );
  }
}

// ---------------------------------------------------------------------------
// Requirements. Every value is a test value for a synthetic ECU.

const AdapterDescriptor testAdapter = AdapterDescriptor(
  model: 'synthetic-adapter',
  firmware: '1.0.0',
);

ProgrammingProfileRequirements requirementsFor(
  EcuProfile profile, {
  bool declareSupplyRange = true,
  bool declareChecksum = true,
  String? canonicalHash,
  List<AdapterDescriptor> adapters = const [testAdapter],
  List<AddressInterval>? readable,
  List<AddressInterval>? programmable,
  List<ValidatedRecoveryRecipe> recipes = const [],
  ChecksumTableLayout? checksumLayout,
}) => ProgrammingProfileRequirements(
  profileId: profile.profileId,
  profileRevision: profile.revision,
  profileCanonicalHash: canonicalHash ?? profile.canonicalHash,
  supplyRange: declareSupplyRange
      ? SupplyVoltageRange(minMillivolts: 12500, maxMillivolts: 14500)
      : null,
  supplyFreshnessBudget: const Duration(seconds: 5),
  stationaryFreshnessBudget: const Duration(seconds: 5),
  authorizationValidity: const Duration(seconds: 30),
  requiredFreeStorageBytes: 1000000,
  allowedAdapters: adapters,
  readableRegions: readable ?? [wholeImage],
  programmableRegions: programmable ?? [calibrationRegion, checksumRegion],
  readBlockLength: readBlock,
  writeBlockLength: writeBlock,
  // The entry's end 0x1010 is exclusive under RomRaider's reading
  // (RomRaider@9ee89f8 maps/RomChecksum.java:103,
  // `for (i = startAddr; i < endAddr; i += 4)`), so it sums exactly the
  // four words at 0x1000..0x1010. No RAM offset in this synthetic layout.
  checksumLayout: !declareChecksum
      ? null
      : checksumLayout ??
            ChecksumTableLayout(
              tableAddress: 0xFF00,
              entryCount: 1,
              convention: const RomRaiderChecksumConvention(ramOffset: 0),
            ),
  validatedRecoveryRecipes: recipes,
);

RomToolInfo testTool() => RomToolInfo(name: 'flash-test', version: '0');

const String testCapturedAt = '2026-01-01T00:00:00Z';

// ---------------------------------------------------------------------------
// Backups. A backup cannot be built by hand: only a session creates a
// BackupReadOutcome. These are read by the engine itself, once per test
// file (see mintFixtureBackups), from a model ECU holding originalBytes().

final Map<String, VerifiedBackupRead> _verified = {};
UnverifiedBackupRead? _unverified;
PartialBackupRead? _partial;

/// Runs a BackupJob on a fresh rig for [profileJson] and returns what it
/// produced.
Future<BackupReadOutcome> readBackupWithEngine(
  String profileJson, {
  FaultPlan? plan,
}) async {
  final rig = Rig(profileJson: profileJson, plan: plan);
  final session = await rig.prepared(rig.backupJob());
  await session.start();
  final outcome = session.backupOutcome;
  if (outcome == null) throw StateError('the backup run produced nothing');
  return outcome;
}

/// Profile documents the tests run flash jobs for.
List<String> get fixtureProfileJsons => [
  qualifiedProfileJson(),
  qualifiedProfileJson(claim: 'alternate_fixture_claim'),
  qualifiedProfileJson(id: 'flash_test_fixture_b'),
  assetProfileJson(),
];

/// Call from setUpAll in every file that builds a flash job.
Future<void> mintFixtureBackups() async {
  for (final json in fixtureProfileJsons) {
    if (_verified.containsKey(json)) continue;
    _verified[json] = (await readBackupWithEngine(json)) as VerifiedBackupRead;
  }
  // Read 17 is block 1 of the second pass: the passes differ.
  _unverified ??= (await readBackupWithEngine(
    qualifiedProfileJson(),
    plan: FaultPlan([
      FaultInjection(
        kind: FaultKind.corruptedReadBlock,
        step: BackendStep.readRegion,
        occurrence: 17,
      ),
    ]),
  )) as UnverifiedBackupRead;
  // The link is lost before read 5 of the first pass.
  _partial ??= (await readBackupWithEngine(
    qualifiedProfileJson(),
    plan: FaultPlan([
      FaultInjection(
        kind: FaultKind.linkLossBeforeBytes,
        step: BackendStep.readRegion,
        occurrence: 5,
      ),
    ]),
  )) as PartialBackupRead;
}

/// The engine-read, two-pass backup of originalBytes() for [profileJson].
VerifiedBackupRead backupFor(String profileJson) =>
    _verified[profileJson] ??
    (throw StateError('call mintFixtureBackups() in setUpAll'));

/// A complete first pass whose second pass differed.
UnverifiedBackupRead get unverifiedBackup =>
    _unverified ?? (throw StateError('call mintFixtureBackups() in setUpAll'));

/// A first pass that lost the link after five blocks.
PartialBackupRead get partialBackup =>
    _partial ?? (throw StateError('call mintFixtureBackups() in setUpAll'));

// ---------------------------------------------------------------------------
// Environment and rig.

final class FakeEnvironment implements ProgrammingEnvironment {
  Duration now = const Duration(seconds: 100);
  DateTime wall = DateTime.utc(2026, 1, 1, 12);

  @override
  int connectionGeneration = 7;

  @override
  int lifecycleEpoch = 3;

  bool _owned = true;
  void Function()? onOwnershipCheck;
  @override
  bool get exclusiveLinkOwnershipHeld {
    onOwnershipCheck?.call();
    return _owned;
  }

  set exclusiveLinkOwnershipHeld(bool held) => _owned = held;

  @override
  bool competingDiagnosticActivity = false;

  @override
  int? freeStorageBytes = 5000000;

  @override
  final storageReservations = ProgrammingStorageReservations();

  @override
  StationaryObservation? stationaryObservation = const StationaryObservation(
    stationary: true,
    observedAt: Duration(seconds: 99),
  );

  @override
  AdapterDescriptor? adapter = testAdapter;

  @override
  Duration monotonicNow() => now;

  @override
  DateTime wallNow() => wall;
}

/// Thrown by a rig's call hook to model the process stopping at that call.
typedef ProcessDied = SimulatedProcessStop;

/// Everything one scenario needs, wired the way the app would wire it.
final class Rig {
  /// [syntheticProfile] uses the shipped synthetic reference profile instead
  /// of the test-only qualified copy; [identityOrigin] is the origin of the
  /// identity snapshot the rig's match is computed from.
  Rig({
    FaultPlan? plan,
    this.coverage,
    String tier = 'syntheticFixture',
    bool syntheticProfile = false,
    String? profileJson,
    this.identityOrigin = IdentityOrigin.demo,
    Uint8List? ecuFlash,
    Duration supplyReadingAge = Duration.zero,
    InMemoryJournalStore? store,
    SimulatedEcu? ecu,
  }) : profileJson =
           profileJson ??
           (syntheticProfile
               ? assetProfileJson()
               : qualifiedProfileJson(tier: tier)),
       store = store ?? InMemoryJournalStore() {
    profile = EcuProfile.fromJsonString(this.profileJson);
    this.ecu =
        ecu ??
        SimulatedEcu(
          geometry: profile.romGeometry,
          initialFlash: ecuFlash ?? originalBytes(),
          fingerprintField: fingerprintField,
          instanceId: 'unit-a',
          supplyMillivolts: 13200,
          minOperatingMillivolts: 9000,
          watchdogBudgetTicks: 50,
        );
    backend = SimulatedBackend(
      ecu: this.ecu,
      monotonicClock: () => environment.now,
      ticksPerCall: 1,
      plan: plan,
      supplyReadingAge: supplyReadingAge,
      onCall: (call) => onCall?.call(call),
    );
    journal = ProgrammingJournal(this.store);
  }

  final ProgrammingCoverageRecorder? coverage;
  final IdentityOrigin identityOrigin;
  final String profileJson;
  final InMemoryJournalStore store;
  final FakeEnvironment environment = FakeEnvironment();
  final ProgrammingSessionRegistry registry = ProgrammingSessionRegistry();
  late final EcuProfile profile;
  late final SimulatedEcu ecu;
  late final SimulatedBackend backend;
  late final ProgrammingJournal journal;

  /// Set by a scenario to act at an exact call.
  void Function(BackendCall call)? onCall;

  /// The vehicle as identified against this rig's profile: an exact match.
  late final Identified identified = Identified([
    profileJson,
  ], origin: identityOrigin);

  FlashJob flashJob({
    EcuStudioOperation operation = EcuStudioOperation.simulatedProgram,
    Identified? identified,
    ProgrammingProfileRequirements? requirements,
    bool withRequirements = true,
    Uint8List? image,
    String? expectedImageSha256,
    BackupReadOutcome? backup,
    bool withBackup = true,
    String expectedFingerprint = editedFingerprint,
  }) {
    final rom = RomImage.fromBytes(image ?? editedBytes());
    final vehicle = identified ?? this.identified;
    return FlashJob(
      operation: operation,
      match: vehicle.match,
      identity: vehicle.identity,
      registry: vehicle.registry,
      requirements: withRequirements
          ? requirements ?? requirementsFor(profile)
          : null,
      tool: testTool(),
      capturedAt: testCapturedAt,
      image: rom,
      expectedImageSha256: expectedImageSha256 ?? rom.sha256,
      backup: withBackup ? backup ?? backupFor(profileJson) : null,
      expectedCalibrationFingerprint: expectedFingerprint,
    );
  }

  BackupJob backupJob({ProgrammingProfileRequirements? requirements}) =>
      BackupJob(
        match: identified.match,
        identity: identified.identity,
        registry: identified.registry,
        requirements: requirements ?? requirementsFor(profile),
        tool: testTool(),
        capturedAt: testCapturedAt,
      );

  Future<void> holdCompetingSession() async {
    final other = Rig(ecu: ecu);
    await other
        .open(other.backupJob(), sessionId: 'session-9999')
        .runPreflight();
  }

  ProgrammingSession open(
    ProgrammingJob job, {
    String sessionId = 'session-0001',
    ProgrammingProfileRequirements? reviewedPolicy,
  }) => ProgrammingSession.open(
    sessionId: sessionId,
    job: job,
    backend: backend,
    environment: environment,
    journal: journal,
    trustedRequirements: {(reviewedPolicy ?? requirementsFor(profile)).digest},
    registry: registry,
    coverage: coverage,
  );

  /// Answers the consent bound to this session's current preflight.
  ProgrammingAuthorization? authorize(
    ProgrammingSession session, {
    bool granted = true,
  }) {
    final binding = session.authorizationBinding;
    if (binding == null) return null;
    return session
        .issueAuthorization(OperatorConsent(binding: binding, granted: granted))
        .authorization;
  }

  /// Preflight, authorize, confirm. Leaves the session in `prepared`.
  Future<ProgrammingSession> prepared(ProgrammingJob job) async {
    final session = open(job, reviewedPolicy: job.requirements);
    await session.runPreflight();
    await session.confirm(authorize(session));
    return session;
  }

  /// The journal as a restart would read it: one decoded map per line that
  /// is valid JSON.
  List<String> get journalStates => [
    for (final line in store.lines) _stateOf(line),
  ];

  static String _stateOf(String line) {
    try {
      return (jsonDecode(line) as Map)['state'] as String;
    } on FormatException {
      return '<torn>';
    }
  }
}

/// Hand-typed model counters for a row of the fault matrix.
SimulatedEcuCounters counters({
  int enters = 0,
  int leaves = 0,
  int erases = 0,
  int writes = 0,
  int bytesErased = 0,
  int bytesWritten = 0,
  int refusals = 0,
  int watchdogResets = 0,
}) => SimulatedEcuCounters(
  enters: enters,
  leaves: leaves,
  erases: erases,
  writes: writes,
  bytesErased: bytesErased,
  bytesWritten: bytesWritten,
  refusals: refusals,
  watchdogResets: watchdogResets,
);

/// How many mutating calls of each kind the backend received.
({int enter, int erase, int write, int leave}) mutatingCounts(
  SimulatedBackend backend,
) {
  int count(BackendStep step) =>
      backend.mutatingSteps.where((s) => s == step).length;
  return (
    enter: count(BackendStep.enterProgramming),
    erase: count(BackendStep.eraseRegion),
    write: count(BackendStep.writeBlock),
    leave: count(BackendStep.leaveProgramming),
  );
}
