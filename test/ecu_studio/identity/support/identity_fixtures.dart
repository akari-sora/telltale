library;

import 'dart:collection';
import 'dart:convert';

import 'package:torque_obd/diagnostics/diagnostic_link.dart';
import 'package:torque_obd/ecu_studio/core/content_hash.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_identity_reader.dart';
import 'package:torque_obd/ecu_studio/identity/mode09_codec.dart';

// ---------------------------------------------------------------------------
// Literal service 09 PDUs. Layout per SAE J1979 on ISO 15765-4:
//   49 <infotype> <NODI> <fixed-width items>      (info type 00 has no NODI)
// Each is typed by hand from the ASCII table; none is produced by the codec.

/// The synthetic VIN required by the packet rules.
const String syntheticVin1 = 'TELLTALE0TEST0001';
const String syntheticVin2 = 'TELLTALE0TEST0002';

/// `49 02 01` + "TELLTALE0TEST0001".
/// T=54 E=45 L=4C L=4C T=54 A=41 L=4C E=45 0=30 T=54 E=45 S=53 T=54 0=30
/// 0=30 0=30 1=31.
///
/// Shape (17 ASCII bytes directly after the response header, no fill) as in
/// the real-vehicle reply replayed by bisak/openport-j2534@343fc1b
/// tests/unit/test_golden.c:79-81 (`vin_resp`); that fixture is a UDS 62 F1
/// 90 reply, so only the 17-byte VIN shape is taken from it.
const List<int> vin1Pdu = [
  0x49, 0x02, 0x01, //
  0x54, 0x45, 0x4C, 0x4C, 0x54, 0x41, 0x4C, 0x45, 0x30,
  0x54, 0x45, 0x53, 0x54, 0x30, 0x30, 0x30, 0x31,
];

/// Same with the last character 2 (0x32).
const List<int> vin2Pdu = [
  0x49, 0x02, 0x01, //
  0x54, 0x45, 0x4C, 0x4C, 0x54, 0x41, 0x4C, 0x45, 0x30,
  0x54, 0x45, 0x53, 0x54, 0x30, 0x30, 0x30, 0x32,
];

/// GitLab #122 capture, responder 7EC, with the ISO-TP PCI bytes removed:
///   7EC 10 14 49 02 01 4E 45 45
///   7EC 21 56 2D 2D 20 42 4D 53
///   7EC 22 20 20 20 20 20 20 20
/// Length 0x14 = 20 bytes: `49 02 01` + "NEEV-- BMS" + seven spaces. A battery
/// management system answering the VIN request with its own name.
const List<int> bmsNotAVinPdu = [
  0x49, 0x02, 0x01, //
  0x4E, 0x45, 0x45, 0x56, 0x2D, 0x2D, 0x20, 0x42, 0x4D, 0x53,
  0x20, 0x20, 0x20, 0x20, 0x20, 0x20, 0x20,
];

/// `49 00 55 40 00 00`. Bit 7 of the first byte is info type 01.
/// 0x55 = 0101 0101 -> info types 02, 04, 06, 08.
/// 0x40 = 0100 0000 -> second byte covers 09..10 hex; bit 6 is info type 0A.
/// These are the info types bisak docs/PROTOCOL.md section 11 (line 695)
/// lists as answered on a real vehicle: 00, 02, 04, 06 and 0A.
const List<int> supportAllPdu = [0x49, 0x00, 0x55, 0x40, 0x00, 0x00];

/// 0x40 = 0100 0000 -> info type 02 only.
const List<int> supportVinOnlyPdu = [0x49, 0x00, 0x40, 0x00, 0x00, 0x00];

/// `49 04 01` + "SYNTHCAL00000001".
/// S=53 Y=59 N=4E T=54 H=48 C=43 A=41 L=4C then 30 x7, 31.
const List<int> calibrationSynthPdu = [
  0x49, 0x04, 0x01, //
  0x53, 0x59, 0x4E, 0x54, 0x48, 0x43, 0x41, 0x4C,
  0x30, 0x30, 0x30, 0x30, 0x30, 0x30, 0x30, 0x31,
];

/// `49 04 01` + "SYNTH-AB-9XZ7" + three 0x00 fill bytes.
/// S=53 Y=59 N=4E T=54 H=48 -=2D A=41 B=42 -=2D 9=39 X=58 Z=5A 7=37.
const List<int> calibrationPaddedPdu = [
  0x49, 0x04, 0x01, //
  0x53, 0x59, 0x4E, 0x54, 0x48, 0x2D, 0x41, 0x42,
  0x2D, 0x39, 0x58, 0x5A, 0x37, 0x00, 0x00, 0x00,
];

/// `49 06 01 1A 2B 3C 4D`.
const List<int> cvnPdu = [0x49, 0x06, 0x01, 0x1A, 0x2B, 0x3C, 0x4D];

/// `49 0A 01` + "ECM" 00 "-SynthEngine" + four 0x00 fill bytes (20 bytes).
/// E=45 C=43 M=4D, -=2D S=53 y=79 n=6E t=74 h=68 E=45 n=6E g=67 i=69 n=6E
/// e=65.
const List<int> ecuNamePdu = [
  0x49, 0x0A, 0x01, //
  0x45, 0x43, 0x4D, 0x00, 0x2D, 0x53, 0x79, 0x6E, 0x74, 0x68,
  0x45, 0x6E, 0x67, 0x69, 0x6E, 0x65, 0x00, 0x00, 0x00, 0x00,
];

// ---------------------------------------------------------------------------

/// A snapshot holding one responder that reported [calibrationPdu].
VehicleIdentitySnapshot snapshotWith({
  String? source = '7EA',
  List<int>? calibrationPdu = calibrationSynthPdu,
  IdentityOrigin origin = IdentityOrigin.liveVehicle,
  IdentityReadInterruption? interruption,
  List<List<int>> vinPdus = const [vin1Pdu],
}) {
  final address = source == null ? null : DiagnosticSourceAddress(source);
  return VehicleIdentitySnapshot(
    origin: origin,
    interruption: interruption,
    backendId: 'scripted',
    connectionGeneration: 1,
    capturedAt: const Duration(seconds: 3),
    responders: [
      ResponderIdentity(
        sourceAddress: address,
        vin: vinPdus.isEmpty
            ? const IdentityField.absent()
            : Mode09Codec.decodeVin(ApplicationPdu(vinPdus.first)),
        calibrationIds: calibrationPdu == null
            ? const IdentityField.absent()
            : Mode09Codec.decodeCalibrationIds(ApplicationPdu(calibrationPdu)),
      ),
      for (final extra in vinPdus.skip(1))
        ResponderIdentity(
          sourceAddress: DiagnosticSourceAddress('7EF'),
          vin: Mode09Codec.decodeVin(ApplicationPdu(extra)),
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
}

// ---------------------------------------------------------------------------
// Profile documents for tests.

const String testSourceUrl = 'https://example.invalid/synthetic-source';
const String testSourceRevision = 'rev-1';

Map<String, Object?> evidence({
  String claim = 'synthetic_claim',
  String status = 'unverified',
  String url = testSourceUrl,
  String revision = testSourceRevision,
}) => {
  'claim': claim,
  'status': status,
  'source_url': url,
  'source_revision': revision,
  'source_path': 'fixture',
};

const List<String> allOperationIds = [
  'generic_obd_read',
  'enhanced_logging',
  'rom_backup',
  'offline_edit',
  'bench_program',
  'live_program',
];

/// A valid profile document without its hash. Every operation is granted at
/// [tier] with the least evidence that tier requires; `tier: null` grants
/// nothing.
Map<String, Object?> profileDocument({
  String id = 'test_ecu',
  int revision = 1,
  String? tier = 'needsBench',
  List<String> calibrationIds = const ['SYNTHCAL00000001'],
  String responseId = '7EA',
  bool revoked = false,
  Object? supersedes,
  List<String> partNumbers = const ['SYNTH-PN-0001'],
  List<String> markets = const ['synthetic_market'],
  List<int> modelYears = const [2000],
  List<String> transmissions = const ['manual'],
}) {
  final needsEvidence =
      tier == 'needsBench' ||
      tier == 'benchQualified' ||
      tier == 'vehicleQualified';
  final needsConfirmed = tier == 'benchQualified' || tier == 'vehicleQualified';
  return {
    'profile_id': id,
    'schema_version': 1,
    'revision': revision,
    'display': {
      'label_key': 'ecu_studio.profile.$id',
      'family_label_key': 'ecu_studio.family.test',
    },
    'family': 'test_family',
    'hardware': {'mcu': 'SYNTH-MCU-1', 'part_numbers': partNumbers},
    'rom_geometry': {
      'total_size': 4096,
      'regions': [
        {
          'interval': {'start': 0, 'length': 1024},
          'kind': 'protected',
        },
        {
          'interval': {'start': 1024, 'length': 3072},
          'kind': 'calibration_and_code',
        },
      ],
    },
    'addressing': {
      'bus': 'can_11bit_500k',
      'request_id': '7E2',
      'response_id': responseId,
    },
    'applicability': {
      'markets': markets,
      'model_years': modelYears,
      'transmissions': transmissions,
    },
    'calibration_ids': calibrationIds,
    'operations': {
      if (tier != null)
        for (final operation in allOperationIds)
          operation: {
            'qualification': tier,
            'evidence': [
              if (needsEvidence)
                evidence(status: needsConfirmed ? 'confirmed' : 'unverified'),
            ],
          },
    },
    'sources': [
      {
        'url': testSourceUrl,
        'revision': testSourceRevision,
        'licence': 'synthetic-fixture',
      },
    ],
    'supersedes': supersedes,
    'is_revoked': revoked,
  };
}

/// Sorted-key, whitespace-free JSON. Written separately from the code under
/// test (a `SplayTreeMap` walk handed to `jsonEncode`) so a sealed fixture
/// does not owe its hash to the implementation it is checking.
String independentCanonicalJson(Object? value) {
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

/// Adds the canonical hash to [document] and returns the JSON text.
String seal(Map<String, Object?> document) {
  final withoutHash = Map<String, Object?>.of(document)
    ..remove('canonical_hash');
  return jsonEncode({
    ...withoutHash,
    'canonical_hash': sha256Hex(
      utf8.encode(independentCanonicalJson(withoutHash)),
    ),
  });
}

/// A deep, mutable copy of a profile document.
Map<String, Object?> deepCopy(Map<String, Object?> document) =>
    (jsonDecode(jsonEncode(document)) as Map).cast<String, Object?>();
