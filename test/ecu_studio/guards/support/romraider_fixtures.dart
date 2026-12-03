import 'dart:convert';
import 'dart:typed_data';

import 'package:torque_obd/ecu_studio/rom/definition/rom_definition.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_checksum.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_image.dart';
import 'package:torque_obd/ecu_studio/rom/workspace/rom_workspace.dart';

import '../../rom/workspace/support/workspace_fixtures.dart';

String checksumSwitch(String name, {String? address, int bytes = 12}) =>
    '<table type="Switch" name="$name" sizey="$bytes"'
    '${address == null ? '' : ' storageaddress="$address"'}/>';

// The profile allows the whole fixture image. Only the XML declarations
// determine the number and locations of checksum tables in these tests.
RomWorkspace checksumWorkspace(
  String tables, {
  RomImage? image,
  ChecksumTableLayout? requested,
}) => openBaseline(
  definition: romRaiderDefinition(tables: tables),
  image: image,
  profile: fixtureProfile(
    regions: [
      {
        'kind': 'calibration_and_code',
        'interval': {'start': 0, 'length': imageLength},
      },
    ],
  ),
  withLayout: requested != null,
  layout: requested,
);

ResolvedRomDefinition layeredDefinition({
  required String baseTables,
  required String childTables,
}) => DefinitionSet.parse({
  'layers.xml': Uint8List.fromList(
    utf8.encode(
      '<roms><rom><romid><xmlid>BASE</xmlid><filesize>64</filesize></romid>'
      '$baseTables</rom><rom base="BASE"><romid><xmlid>CHILD</xmlid>'
      '<internalidaddress>0</internalidaddress><internalidstring>R</internalidstring>'
      '</romid>$childTables</rom></roms>',
    ),
  ),
}).resolve('CHILD');
