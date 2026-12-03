library;

import 'dart:collection';
import 'dart:convert';
import 'dart:typed_data';

import 'package:torque_obd/ecu_studio/core/address_interval.dart';
import 'package:crypto/crypto.dart' as crypto;
import 'package:torque_obd/ecu_studio/identity/ecu_profile.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_profile_registry.dart';
import 'package:torque_obd/ecu_studio/rom/definition/rom_definition.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_backup_manifest.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_checksum.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_image.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_readback.dart';
import 'package:torque_obd/ecu_studio/rom/workspace/rom_workspace.dart';

import '../../image/support/manifest_record.dart';

// Everything here is synthetic and written by hand for these tests: the
// image bytes, the definitions, the profile and the manifests. No byte comes
// from a real ROM or a real definition file.
//
// Layout of the 4096-byte (0x1000) fixture image. Bytes not listed are 0x00.
//
//   0x200  54 54 53 59 4E 54 48 31   "TTSYNTH1", the internal id
//   0x300  10 20 30 40 50 60         Fuel Map, uint8, 3 columns x 2 rows
//   0x310  01 02 03                  its X axis
//   0x318  00 14 00 28               its Y axis, uint16 big-endian
//   0x400  01 18                     Rev Limit, uint16 BE: 280 -> 7000 rpm
//   0x500  00 64 00 C8               Boost Target, uint16 BE: 100, 200
//   0x800..0x8FF  FF                 a declared synthetic fill
//   0xE00  checksum table, two 12-byte entries {start, end, value}
//
// Profile regions:  [0x000,0x100) protected, [0x100,0x200) unreadable over
// OBD, [0xE00,0xE18) checksum table, remaining bytes calibration and code.
//
// Baseline manifest coverage: the whole image is synthetic, provenance unknown.
// Mixed manifest coverage (mixedCoverage): [0x000,0x800) unknown provenance,
// [0x800,0x900) synthetic fill 0xFF, [0x900,0xA00) not read, [0xA00,0xB00)
// unknown provenance, [0xB00,0x1000) unknown provenance.
//
// Checksum arithmetic (big-endian 32-bit words, sum modulo 2^32, value =
// 0x5AA5A55A - sum), worked by hand:
//
//   entry 0 sums [0x200, 0x400):
//     0x200 54545359
//     0x204 4E544831   -> A2A89B8A
//     0x300 10203040   -> B2C8CBCA
//     0x304 50600000   -> 1 0328CBCA, kept as 0328CBCA
//     0x310 01020300   -> 042ACECA
//     0x318 00140028   -> 043ECEF2
//     value = 5AA5A55A - 043ECEF2 = 5666D668
//
//   entry 1 is written {0x400, 0x7FF}: `end` names the last byte, so it sums
//   [0x400, 0x800):
//     0x400 01180000
//     0x500 006400C8   -> 017C00C8
//     value = 5AA5A55A - 017C00C8 = 5929A492

const int imageLength = 0x1000;

AddressInterval iv(int start, int length) =>
    AddressInterval(start: start, length: length);

/// The fixture image, as a fresh list each call.
Uint8List baselineBytes() {
  final bytes = Uint8List(imageLength)
    ..setAll(0x200, const [0x54, 0x54, 0x53, 0x59, 0x4E, 0x54, 0x48, 0x31])
    ..setAll(0x300, const [0x10, 0x20, 0x30, 0x40, 0x50, 0x60])
    ..setAll(0x310, const [0x01, 0x02, 0x03])
    ..setAll(0x318, const [0x00, 0x14, 0x00, 0x28])
    ..setAll(0x400, const [0x01, 0x18])
    ..setAll(0x500, const [0x00, 0x64, 0x00, 0xC8])
    ..fillRange(0x800, 0x900, 0xFF)
    ..setAll(0xE00, const [
      0x00, 0x00, 0x02, 0x00, 0x00, 0x00, 0x04, 0x00, 0x56, 0x66, 0xD6, 0x68, //
      0x00, 0x00, 0x04, 0x00, 0x00, 0x00, 0x07, 0xFF, 0x59, 0x29, 0xA4, 0x92,
    ]);
  return bytes;
}

/// [baselineBytes] with [patches] written over it.
Uint8List bytesWith(Map<int, List<int>> patches) {
  final bytes = baselineBytes();
  patches.forEach(bytes.setAll);
  return bytes;
}

RomImage baselineImage() => RomImage.fromBytes(baselineBytes());

ChecksumTableLayout baselineLayout() => ChecksumTableLayout(
  convention: const RomRaiderChecksumConvention(ramOffset: 0),
  tableAddress: 0xE00,
  entryCount: 2,
);

const String _identityScaling = '<scaling expression="x" to_byte="x"/>';

String _byteTable(String name, String address, [String scaling = '']) =>
    '<table type="1D" name="$name" storagetype="uint8" '
    'storageaddress="$address">'
    '${scaling.isEmpty ? _identityScaling : scaling}</table>';

/// Every table of the RomRaider-format fixture definition.
final String fixtureTables = [
  // Editable in the baseline workspace.
  '<table type="3D" name="Fuel Map" category="Fuel" storagetype="uint8" '
      'storageaddress="300" sizex="3" sizey="2">'
      '<scaling units="ms" expression="x*.5" to_byte="x/.5"/>'
      '<table type="X Axis" name="Load" storagetype="uint8" '
      'storageaddress="310">'
      '<scaling units="g" expression="x*2" to_byte="x/2"/></table>'
      '<table type="Y Axis" name="RPM" storagetype="uint16" endian="big" '
      'storageaddress="318">'
      '<scaling units="rpm" expression="x*50" to_byte="x/50"/></table>'
      '</table>',
  '<table type="1D" name="Rev Limit" category="Limits" storagetype="uint16" '
      'endian="big" storageaddress="400">'
      '<scaling units="rpm" expression="x*25" to_byte="x/25" min="0" '
      'max="10000"/></table>',
  '<table type="2D" name="Boost Target" category="Boost" storagetype="uint16" '
      'endian="big" storageaddress="500" sizex="2">'
      '<scaling units="bar" expression="x*.01" to_byte="x/.01"/></table>',
  '<table type="1D" name="Boost Trim" category="Boost" storagetype="uint8" '
      'storageaddress="504">$_identityScaling</table>',
  // The inverse is x everywhere except at 300, where it divides by zero.
  _byteTable(
    'Div Table',
    '530',
    '<scaling expression="x" to_byte="x*(x-300)/(x-300)"/>',
  ),
  _byteTable('Cks Overlap', '604'),
  // View-only, one reason each.
  _byteTable('Trim Alias', '504', '<scaling expression="x*2"/>'),
  _byteTable('No Inverse', '520', '<scaling expression="x*2"/>'),
  _byteTable('Bad Inverse', '524', '<scaling expression="x" to_byte="x^2"/>'),
  _byteTable(
    'Wrong Inverse',
    '528',
    '<scaling expression="x*2" to_byte="x/3"/>',
  ),
  _byteTable('Protected Tbl', '80'),
  _byteTable('Unreadable Tbl', '180'),
  _byteTable('Checksum Region Tbl', 'E00'),
  _byteTable('Fill Tbl', '800'),
  _byteTable('Unread Tbl', '900'),
  _byteTable('Unknown Tbl', 'A00'),
  _byteTable('Id Overlap', '204'),
  '<table type="2D" name="Axis In Protected" storagetype="uint8" '
      'storageaddress="540" sizey="2">$_identityScaling'
      '<table type="Y Axis" name="Hidden" storagetype="uint8" '
      'storageaddress="90">$_identityScaling</table></table>',
  // Unavailable, one reason each.
  '<table type="1D" name="Unresolved" storagetype="uint8">'
      '$_identityScaling</table>',
  '<table type="1D" name="Unsupported" storagetype="uint8" '
      'storageaddress="550" swapxy="true">$_identityScaling</table>',
  _byteTable('Invalid', '554', '<scaling expression="x^2" to_byte="x"/>'),
  '<table type="1D" name="Outside" storagetype="uint16" endian="big" '
      'storageaddress="1004">$_identityScaling</table>',
  '<table type="2D" name="Axis Outside" storagetype="uint8" '
      'storageaddress="560" sizey="2">$_identityScaling'
      '<table type="Y Axis" name="Beyond" storagetype="uint8" '
      'storageaddress="FFF">$_identityScaling</table></table>',
].join();

const String fixtureChecksumTable =
    '<table type="2D" name="Checksum Fix" storagetype="uint8" storageaddress="E00" sizey="24"/>';

const String matchingRomId =
    '<internalidaddress>200</internalidaddress>'
    '<internalidstring>TTSYNTH1</internalidstring>'
    '<filesize>4kb</filesize>';

/// A RomRaider-format definition holding [tables].
ResolvedRomDefinition romRaiderDefinition({
  String romId = matchingRomId,
  String? tables,
}) => DefinitionSet.parse({
  'fixture.xml': Uint8List.fromList(
    utf8.encode(
      '<roms><rom><romid><xmlid>TTWS1</xmlid><noramoffset/>$romId</romid>'
      '${tables ?? fixtureTables}</rom></roms>',
    ),
  ),
}).resolve('TTWS1');

/// An EcuFlash-format definition of the same image: named scalings,
/// `address`, and `toexpr`/`frexpr`.
ResolvedRomDefinition ecuFlashDefinition() => DefinitionSet.parse({
  'fixture.xml': Uint8List.fromList(
    utf8.encode(
      '<rom><romid><xmlid>TTEF1</xmlid>'
      '<internalidaddress>200</internalidaddress>'
      '<internalidstring>TTSYNTH1</internalidstring></romid>'
      '<scaling name="RPM" units="rpm" toexpr="x*25" frexpr="x/25" '
      'format="%.0f" min="0" max="10000" inc="50" storagetype="uint16" '
      'endian="big"/>'
      '<table name="Rev Limit" category="Limits" type="1D" scaling="RPM" '
      'address="400"/></rom>',
    ),
  ),
}).resolve('TTEF1');

Map<String, Object?> _region(int start, int length, String kind) => {
  'interval': {'start': start, 'length': length},
  'kind': kind,
};

/// Sorted-key, whitespace-free JSON, written here instead of calling
/// `EcuProfile.canonicalJson` so the fixture is sealed independently.
String _canonicalJson(Object? value) {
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

/// A synthetic profile whose geometry describes an image of [totalSize]
/// bytes. The last region grows with [totalSize].
EcuProfile fixtureProfile({
  int totalSize = imageLength,
  bool revoked = false,
  bool synthetic = true,
  bool grantsOfflineEdit = true,
  List<Map<String, Object?>>? regions,
}) {
  final document = <String, Object?>{
    'profile_id': 'workspace_test_ecu',
    'schema_version': 1,
    'revision': 1,
    'display': {
      'label_key': 'ecu_studio.profile.workspace_test_ecu',
      'family_label_key': 'ecu_studio.family.test',
    },
    'family': 'test_family',
    'hardware': {
      'mcu': 'SYNTH-MCU-1',
      'part_numbers': ['SYNTH-PN-0001'],
    },
    'rom_geometry': {
      'total_size': totalSize,
      'regions':
          regions ??
          [
            _region(0x000, 0x100, 'protected'),
            _region(0x100, 0x100, 'unreadable_over_obd'),
            _region(0x200, 0xC00, 'calibration_and_code'),
            _region(0xE00, 24, 'checksum_table'),
            _region(0xE18, totalSize - 0xE18, 'calibration_and_code'),
          ],
    },
    'addressing': {
      'bus': 'can_11bit_500k',
      'request_id': '7E2',
      'response_id': '7EA',
    },
    'applicability': {
      'markets': ['synthetic_market'],
      'model_years': [2000],
      'transmissions': ['manual'],
    },
    'calibration_ids': ['SYNTHCAL00000001'],
    'operations': {
      for (final operation in const [
        'generic_obd_read',
        'enhanced_logging',
        'rom_backup',
        'offline_edit',
        'bench_program',
        'live_program',
      ])
        if (operation != 'offline_edit' || grantsOfflineEdit)
          operation: {
            'qualification': synthetic ? 'syntheticFixture' : 'needsSource',
            'evidence': <Object?>[],
          },
    },
    'sources': <Object?>[],
    'supersedes': null,
    'is_revoked': revoked,
  };
  return EcuProfile.fromJsonString(
    jsonEncode({
      ...document,
      'canonical_hash': crypto.sha256
          .convert(utf8.encode(_canonicalJson(document)))
          .toString(),
    }),
  );
}

RomProfileRef profileRef(
  EcuProfile profile, {
  String? id,
  int? revision,
  String? hash,
}) => RomProfileRef(
  profileId: id ?? profile.profileId,
  revision: revision ?? profile.revision,
  canonicalHash: hash ?? profile.canonicalHash,
);

RomToolInfo fixtureTool() => RomToolInfo(name: 'telltale-test', version: '0');

const String capturedAt = '2026-01-02T03:04:05Z';

List<RomCoverageSegment> baselineCoverage() => [
  RomCoverageSegment(
    interval: iv(0x000, 0x1000),
    kind: RomCoverageKind.unknownProvenance,
  ),
];

List<RomCoverageSegment> mixedCoverage() => [
  RomCoverageSegment(
    interval: iv(0x000, 0x800),
    kind: RomCoverageKind.unknownProvenance,
  ),
  RomCoverageSegment(
    interval: iv(0x800, 0x100),
    kind: RomCoverageKind.syntheticFill,
    fillByte: 0xFF,
  ),
  RomCoverageSegment(interval: iv(0x900, 0x100), kind: RomCoverageKind.notRead),
  RomCoverageSegment(
    interval: iv(0xA00, 0x100),
    kind: RomCoverageKind.unknownProvenance,
  ),
  RomCoverageSegment(
    interval: iv(0xB00, 0x500),
    kind: RomCoverageKind.unknownProvenance,
  ),
];

/// A manifest that describes [image] with the fixture coverage.
RomBackupManifest manifestFor(
  RomImage image, {
  RomProfileRef? profile,
  List<RomCoverageSegment>? coverage,
}) {
  if (coverage != null) {
    return storedManifest(
      profile: profile,
      imageSha256: image.sha256,
      imageLength: image.length,
      origin: RomImageOrigin.syntheticFixture,
      coverage: coverage,
      tool: fixtureTool(),
      capturedAt: capturedAt,
    );
  }
  final pass = RomReadbackAccumulator.simulated(image.length)
    ..addChunk(offset: 0, requestedLength: image.length, bytes: image.bytes);
  return (pass.finish(
    tool: fixtureTool(),
    capturedAt: capturedAt,
    profile: profile,
  ) as CompleteReadback).manifest;
}

/// An offline synthetic workspace.
RomWorkspace openBaseline({
  RomImage? image,
  bool withDefinition = true,
  ResolvedRomDefinition? definition,
  bool withProfile = true,
  EcuProfile? profile,
  EcuProfileRegistry? registry,
  bool withRegistry = true,
  RomExported? sourceExport,
  bool withManifest = true,
  RomBackupManifest? manifest,
  bool withLayout = true,
  ChecksumTableLayout? layout,
}) {
  final original = image ?? baselineImage();
  final candidate = profile ?? fixtureProfile();
  final activeRegistry = withRegistry
      ? registry ??
            EcuProfileRegistry.fromJsonStrings([jsonEncode(candidate.toJson())])
      : null;
  final selected = registry == null && activeRegistry != null
      ? activeRegistry.profiles.single
      : candidate;
  return RomWorkspace.open(
    original: original,
    definition: withDefinition
        ? definition ??
              romRaiderDefinition(
                tables: withLayout
                    ? fixtureTables + fixtureChecksumTable
                    : fixtureTables,
              )
        : null,
    profile: withProfile ? selected : null,
    registry: activeRegistry,
    sourceExport: sourceExport,
    manifest: withManifest
        ? manifest ??
              sourceExport?.manifest ??
              manifestFor(original, profile: profileRef(selected))
        : null,
    checksumLayout: withLayout ? layout ?? baselineLayout() : null,
  );
}
