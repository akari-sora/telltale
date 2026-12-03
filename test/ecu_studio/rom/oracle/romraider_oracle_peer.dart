library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_profile.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_profile_registry.dart';
import 'package:torque_obd/ecu_studio/rom/definition/definition_xml.dart';
import 'package:torque_obd/ecu_studio/rom/definition/rom_definition.dart';
import 'package:torque_obd/ecu_studio/rom/definition/rom_table.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_backup_manifest.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_checksum.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_image.dart';
import 'package:torque_obd/ecu_studio/rom/workspace/rom_workspace.dart';
import 'package:xml/xml.dart';

import '../workspace/support/workspace_fixtures.dart' show fixtureProfile;

// Opt-in RomRaider oracle peer. NOT part of the default `flutter test` run:
// the file name does not end in _test.dart and it needs inputs that only
// exist while tool/ecu_studio/romraider_oracle/run_oracle.py runs.
//
// The runner writes a job file and runs
//   flutter test test/ecu_studio/rom/oracle/romraider_oracle_peer.dart
// with ROMRAIDER_ORACLE_JOB set to its path. For every case this writes, as
// JSON, what THIS repository's implementation makes of the inputs RomRaider
// was given: the resolved tables with every decoded cell, checksum verdicts,
// what encodeCell stores for typed values, and a workspace edit and export.
// Nothing here decides pass or fail and no expected value is computed here;
// the runner compares the output with RomRaider's.

const String _capturedAt = '2026-12-03T00:00:00Z';

void main() {
  final jobPath = Platform.environment['ROMRAIDER_ORACLE_JOB'];
  test('RomRaider oracle peer', () {
    if (jobPath == null) {
      fail('ROMRAIDER_ORACLE_JOB is not set; start this through run_oracle.py');
    }
    final job =
        jsonDecode(File(jobPath).readAsStringSync()) as Map<String, Object?>;
    for (final item in job['cases'] as List<Object?>) {
      _runCase(item as Map<String, Object?>);
    }
  }, timeout: const Timeout(Duration(minutes: 60)));
}

void _runCase(Map<String, Object?> c) {
  final out = <String, Object?>{'id': c['id']};
  final watch = Stopwatch()..start();
  try {
    final files = <String, Uint8List>{
      for (final path in (c['definitions'] as List<Object?>).cast<String>())
        path.split('/').last: File(path).readAsBytesSync(),
    };
    final ResolvedRomDefinition definition;
    try {
      definition = DefinitionSet.parse(files).resolve(c['romId'] as String);
    } on DefinitionException catch (error) {
      out['resolveError'] = error.toString();
      return;
    }
    final image = RomImage.fromBytes(
      File(c['image'] as String).readAsBytesSync(),
    );
    out['imageSha256'] = image.sha256;
    out['format'] = definition.format.name;
    out['inheritanceChain'] = definition.inheritanceChain;
    out['matchVerdict'] = definition.matchesImage(image.bytes).name;
    out['ramOffset'] = definition.identity.ramOffsetFor(image.length);
    out['fileSize'] = definition.identity.fileSize;
    out['memoryModelEndian'] = definition.memoryModelEndian?.name;
    out['omittedTables'] = definition.omittedTables;
    final data = ByteData.sublistView(image.bytes);
    if (c['decode'] != false) {
      out['tables'] = [
        for (final table in definition.tables) _table(table, data),
      ];
      out['overlapReads'] = {
        for (final t in definition.tables)
          if (t.kind == TableKind.table2D &&
              t.issues.length == 1 &&
              t.issues.single.code == TableIssueCode.dataOverlapsAxis &&
              t.footprint.length == 2 &&
              t.footprint.first.overlaps(t.footprint.last) &&
              definition.matchesImage(image.bytes) == ImageMatchVerdict.match)
            t.name: {
              for (final part in ['data', 'axis'])
                part: _readOverlapPart(files, definition.id, t, part, data),
            },
      };
    }
    out['checksums'] = [
      for (final layout in (c['checksumLayouts'] as List<Object?>? ?? const []))
        _verify(image, layout as Map<String, Object?>),
    ];
    if (c['discoverLayout'] == true) {
      out['discoveredLayout'] = _discover(image, definition, c);
    }
    out['probes'] = [
      for (final probe in (c['probes'] as List<Object?>? ?? const []))
        _probe(definition, data, probe as Map<String, Object?>),
    ];
    final workspace = c['workspace'];
    if (workspace is Map<String, Object?>) {
      out['workspace'] = _workspace(image, definition, workspace);
    }
  } catch (error, stack) {
    out['error'] = '$error';
    out['stack'] = '$stack'.split('\n').take(8).join('\n');
  } finally {
    out['elapsedMs'] = watch.elapsedMilliseconds;
    File(c['out'] as String).writeAsStringSync(jsonEncode(out));
  }
}

// ---------------------------------------------------------------------------
// Numbers. A double travels as its IEEE-754 bits and a readable value, so a
// comparison can be exact and NaN or infinity survive JSON.

String _hex32(int value) => value.toRadixString(16).padLeft(8, '0');

Map<String, Object?> _double(num value) {
  final bytes = ByteData(8)..setFloat64(0, value.toDouble());
  final d = value.toDouble();
  return {
    'bits': _hex32(bytes.getUint32(0)) + _hex32(bytes.getUint32(4)),
    'value': d.isFinite ? d : d.toString(),
  };
}

String _bytesHex(List<int> bytes) =>
    [for (final b in bytes) b.toRadixString(16).padLeft(2, '0')].join();

// ---------------------------------------------------------------------------
// Tables.

// F5b: two community rows really overlap their float axes. Preserve the
// workspace refusal. In a temporary definition, read just one owner of
// those bytes, with the original inheritance, addresses, scaling and image.
Map<String, Object?> _readOverlapPart(
  Map<String, Uint8List> files,
  String id,
  TableDefinition original,
  String part,
  ByteData image,
) {
  final projected = <String, Uint8List>{};
  for (final file in files.entries) {
    final doc = XmlDocument.parse(utf8.decode(file.value));
    for (final rom in doc.findAllElements('rom')) {
      for (final t in rom.findElements('table').toList()) {
        if (t.getAttribute('name') != original.name) {
          t.remove();
        } else if (part == 'axis') {
          t.removeAttribute('storageaddress');
        } else {
          for (final axis in t.findElements('table').toList()) {
            axis.remove();
          }
        }
      }
    }
    projected[file.key] = utf8.encode(doc.toXmlString());
  }
  final table = DefinitionSet.parse(projected)
      .resolve(id)
      .table(original.name)!;
  final span = part == 'axis' ? (table.xAxis ?? table.yAxis)! : table;
  final owner = part == 'axis' ? (original.xAxis ?? original.yAxis)! : original;
  if (span.dataFootprint != owner.dataFootprint ||
      span.storageType != owner.storageType ||
      span.endian != owner.endian) {
    throw StateError(
      'Overlap probe changed the resolved $part of ${original.name}',
    );
  }
  return _definitionOf(span, image.lengthInBytes)
    ..['cells'] = _cells(span, decodeTable(span, image).cells, image);
}

Map<String, Object?>? _scaling(ScalingDefinition? s) => s == null
    ? null
    : {
        'name': s.name,
        'units': s.units,
        'forward': s.forwardSource,
        'inverse': s.inverseSource,
        'format': s.format,
        'min': s.min,
        'max': s.max,
        'forwardFailure': s.forwardFailure?.name,
        'inverseFailure': s.inverseFailure?.name,
        'source': s.sourceDefinitionId,
      };

Map<String, Object?> _definitionOf(TableDefinition t, int imageLength) => {
  'name': t.name,
  'kind': t.kind?.name,
  'category': t.category,
  'resolution': t.resolution.name,
  'issues': [for (final issue in t.issues) issue.toString()],
  'writability': t.writability.name,
  'storageAddress': t.storageAddress,
  'ramOffset': t.ramOffsetFor(imageLength),
  'storageType': t.storageType?.name,
  'endian': t.endian?.name,
  'sizeX': t.sizeX,
  'sizeY': t.sizeY,
  'formatDefaults': [for (final a in t.formatDefaults) a.name],
  'scaling': _scaling(t.scaling),
  'staticLabels': t.staticLabels,
};

List<Map<String, Object?>> _cells(
  TableDefinition t,
  List<CellValue> cells,
  ByteData image,
) {
  final type = t.storageType;
  final start = t.storageAddress == null
      ? null
      : t.storageAddress! - t.ramOffsetFor(image.lengthInBytes);
  return [
    for (var i = 0; i < cells.length; i++)
      {
        'index': i,
        'raw': _double(cells[i].raw),
        'real': cells[i].value == null ? null : _double(cells[i].value!),
        'failure': cells[i].failure?.name,
        if (type != null && start != null)
          'bytes': _bytesHex(
            Uint8List.sublistView(
              image,
              start + i * type.byteSize,
              start + (i + 1) * type.byteSize,
            ),
          ),
      },
  ];
}

Map<String, Object?> _table(TableDefinition t, ByteData image) {
  final json = _definitionOf(t, image.lengthInBytes);
  for (final (key, axis) in [('xAxis', t.xAxis), ('yAxis', t.yAxis)]) {
    if (axis != null) json[key] = _definitionOf(axis, image.lengthInBytes);
  }
  if (!t.isViewable) return json;
  try {
    final decoded = decodeTable(t, image);
    json['cells'] = _cells(t, decoded.cells, image);
    for (final (key, axis) in [
      ('xAxis', decoded.xAxis),
      ('yAxis', decoded.yAxis),
    ]) {
      if (axis == null) continue;
      final target = json[key] as Map<String, Object?>;
      target['labels'] = axis.labels;
      target['cells'] = _cells(axis.definition, axis.values, image);
    }
  } on TableDecodeException catch (error) {
    json['decodeError'] = error.toString();
  }
  return json;
}

// ---------------------------------------------------------------------------
// Checksums.

Map<String, Object?> _report(ChecksumTableReport report) => {
  'verdict': report.verdict.name,
  'entries': [
    for (final e in report.entries)
      {
        'index': e.index,
        'entryAddress': e.entryAddress,
        'start': e.start,
        'end': e.end,
        'stored': e.storedValue,
        'status': e.status.name,
        'defect': e.rangeDefect?.name,
        'expected': e.expectedValue,
        'summedStart': e.summedInterval?.start,
        'summedEnd': e.summedInterval?.end,
      },
  ],
};

/// Verifies under the RomRaider reading at a layout the runner took from
/// RomRaider's own output, not from this implementation's definition model.
Map<String, Object?> _verify(RomImage image, Map<String, Object?> layout) {
  final json = <String, Object?>{'table': layout['table']};
  try {
    final checked = ChecksumTableLayout(
      tableAddress: layout['storageAddress'] as int,
      entryCount: layout['entryCount'] as int,
      convention: RomRaiderChecksumConvention(
        ramOffset: layout['ramOffset'] as int,
      ),
    );
    json.addAll(_report(verifyChecksumTable(image, checked)));
  } on RomChecksumRefusal catch (refusal) {
    json['refusal'] = refusal.reason.name;
  }
  return json;
}

List<Map<String, Object?>> _regions(Map<String, Object?> c, int length) {
  final given = c['profileRegions'];
  if (given is List<Object?>) {
    return [
      for (final r in given.cast<Map<String, Object?>>())
        {
          'interval': {'start': r['start'], 'length': r['length']},
          'kind': r['kind'],
        },
    ];
  }
  return [
    {
      'interval': {'start': 0, 'length': length},
      'kind': 'calibration_and_code',
    },
  ];
}

({EcuProfile profile, EcuProfileRegistry registry}) _profile(
  int length,
  Map<String, Object?> c,
) {
  final candidate = fixtureProfile(
    totalSize: length,
    regions: _regions(c, length),
  );
  final registry = EcuProfileRegistry.fromJsonStrings([
    jsonEncode(candidate.toJson()),
  ]);
  return (profile: registry.profiles.single, registry: registry);
}

/// Whether this implementation finds all checksum layouts in the definition on
/// its own, the way the workspace does.
Map<String, Object?> _discover(
  RomImage image,
  ResolvedRomDefinition definition,
  Map<String, Object?> c,
) {
  final declarations = [
    for (final t in definition.tables)
      if (ChecksumTableLayout.isDeclaration(t)) _definitionOf(t, image.length),
  ];
  final (:profile, :registry) = _profile(image.length, c);
  try {
    final layouts = ChecksumTableLayout.allFromMatchedDefinition(
      baseline: image,
      definition: definition,
      profile: profile,
      registry: registry,
    );
    return {
      'declarations': declarations,
      'layouts': [
        for (final layout in layouts)
          {
            'tableAddress': layout.tableAddress,
            'ramOffset':
                (layout.convention as RomRaiderChecksumConvention).ramOffset,
            'entryCount': layout.entryCount,
          },
      ],
    };
  } on RomChecksumRefusal catch (refusal) {
    return {'declarations': declarations, 'refusal': refusal.reason.name};
  }
}

// ---------------------------------------------------------------------------
// Typed values.

TableDefinition? _part(
  ResolvedRomDefinition definition,
  String name,
  String part,
) {
  final table = definition.table(name);
  if (table == null) return null;
  return switch (part) {
    'data' => table,
    'x' => table.xAxis,
    'y' => table.yAxis,
    // RomRaider's 2D table has one axis, X or Y.
    'axis' => table.xAxis ?? table.yAxis,
    _ => null,
  };
}

double _input(Map<String, Object?> p) {
  final value = double.parse(p['input'] as String);
  final bits = _double(value)['bits'];
  if (p['bits'] != null && p['bits'] != bits) {
    throw StateError('input ${p['input']} parsed to $bits, not ${p['bits']}');
  }
  return value;
}

Map<String, Object?> _probe(
  ResolvedRomDefinition definition,
  ByteData image,
  Map<String, Object?> p,
) {
  final json = <String, Object?>{...p};
  final table = _part(definition, p['table'] as String, p['part'] as String);
  if (table == null) return json..['error'] = 'no such table';
  try {
    final encoded = encodeCell(table, _input(p));
    json['raw'] = _double(encoded.raw);
    json['bytes'] = _bytesHex(encoded.bytes);
    final back = table.scaling?.compiled?.toEngineering(encoded.raw);
    json['real'] = back?.value == null ? null : _double(back!.value!);
  } on TableEncodeException catch (refusal) {
    json['refusal'] = refusal.reason.name;
    json['writability'] = refusal.writability?.name;
    json['evalFailure'] = refusal.evalFailure?.name;
  }
  return json;
}

// ---------------------------------------------------------------------------
// Workspace: edit, then export.

double? _rawStepValue(
  TableDefinition table,
  ByteData image,
  int x,
  int y,
  int step,
) {
  final decoded = decodeTable(table, image);
  final raw = decoded.cellAt(x, y).raw;
  final type = table.storageType!;
  final scaling = table.scaling?.compiled;
  if (scaling == null) return null;
  num target;
  if (type.isFloat) {
    // One float32 step away from zero: adding 1.0 to a large float can
    // round back to the same number. A NaN or infinite cell has no step.
    if (!raw.toDouble().isFinite) return null;
    final cell = ByteData(4)..setFloat32(0, raw.toDouble());
    cell.setUint32(0, cell.getUint32(0) + step);
    target = cell.getFloat32(0);
    if (!target.isFinite) return null;
  } else {
    target = raw + step;
    if (target > type.maxRaw || target < type.minRaw) target = raw - step;
  }
  return scaling.toEngineering(target).value;
}

Map<String, Object?> _workspace(
  RomImage image,
  ResolvedRomDefinition definition,
  Map<String, Object?> c,
) {
  final json = <String, Object?>{};
  final (:profile, :registry) = _profile(image.length, c);
  final workspace = RomWorkspace.open(
    original: image,
    definition: definition,
    profile: profile,
    registry: registry,
  );
  json['compatibility'] = {
    'definition': workspace.compatibility.definition.name,
    'profile': workspace.compatibility.profile.name,
    'manifest': workspace.compatibility.manifest.name,
    'offlineEditAllowed': workspace.compatibility.offlineEdit?.allowed,
  };
  final tiers = <String, int>{};
  for (final t in workspace.tables) {
    tiers.update(t.access.tier.name, (n) => n + 1, ifAbsent: () => 1);
  }
  json['tiers'] = tiers;
  final status = workspace.checksumStatus();
  json['checksumStatus'] = {
    'state': status.state.name,
    if (status.report != null) ..._report(status.report!),
  };
  final layout = workspace.checksumLayout;
  json['checksumLayout'] = layout == null
      ? null
      : {
          'tableAddress': layout.tableAddress,
          'entryCount': layout.entryCount,
          'convention': layout.convention.toString(),
        };

  final data = ByteData.sublistView(image.bytes);
  final patched = image.toBytes();
  final edits = <Map<String, Object?>>[];
  for (final item in (c['edits'] as List<Object?>? ?? const [])) {
    final e = item as Map<String, Object?>;
    final record = <String, Object?>{...e};
    edits.add(record);
    final name = e['table'] as String;
    final table = definition.table(name);
    final access = workspace.table(name)?.access;
    record['access'] = access == null
        ? null
        : {
            'tier': access.tier.name,
            'reasons': [for (final r in access.reasons) r.name],
          };
    if (table == null) {
      record['error'] = 'no such table';
      continue;
    }
    // The runner names a cell by its storage index, as RomRaider counts it;
    // this table's own width turns that into a column and a row.
    final index = e['index'] as int;
    final width = table.sizeX ?? 1;
    final row = index ~/ width;
    final column = index % width;
    record['row'] = row;
    record['column'] = column;
    final double? value;
    try {
      value = e['mode'] == 'rawStep'
          ? _rawStepValue(table, data, column, row, e['rawStep'] as int)
          : _input(e);
    } on TableDecodeException catch (error) {
      record['error'] = error.toString();
      continue;
    }
    if (value == null) {
      record['error'] = 'no engineering value for the stepped raw';
      continue;
    }
    record['value'] = _double(value);
    // The bytes a table edit produces, applied to a copy without the
    // workspace's checks, so that RomRaider can read them even when the
    // workspace refuses to export.
    try {
      final edit = TableEdit.build(table, [
        CellChange(x: column, y: row, value: value),
      ], image: patched);
      for (final patch in edit.patches) {
        patched.setAll(patch.address, patch.bytes);
        record['patch'] = {
          'address': patch.address,
          'bytes': _bytesHex(patch.bytes),
        };
      }
    } on TableEncodeException catch (refusal) {
      record['tableEditRefusal'] = refusal.reason.name;
    }
    final result = workspace.editCell(
      table: name,
      row: row,
      column: column,
      value: value,
    );
    switch (result) {
      case CellEditApplied():
        record['applied'] = {
          'rawBefore': _double(result.rawBefore),
          'rawStored': _double(result.rawStored),
          'valueStored': result.valueStored == null
              ? null
              : _double(result.valueStored!),
          'start': result.bytes.start,
          'length': result.bytes.length,
        };
      case CellEditRejected():
        record['rejected'] = result.reason.name;
        record['rejectedAccess'] = result.access?.reasons
            .map((r) => r.name)
            .toList();
    }
  }
  json['edits'] = edits;
  final patchedOut = c['patchedOut'] as String?;
  if (patchedOut != null) File(patchedOut).writeAsBytesSync(patched);

  final exported = workspace.export(
    capturedAt: _capturedAt,
    tool: RomToolInfo(name: 'telltale-romraider-oracle', version: '1'),
  );
  switch (exported) {
    case RomExported():
      final exportOut = c['exportOut'] as String?;
      if (exportOut != null) {
        File(exportOut).writeAsBytesSync(exported.image.toBytes());
      }
      json['export'] = {
        'sha256': exported.image.sha256,
        'checksumsNotUpdated': exported.checksumsNotUpdated,
        'changedByteCount': exported.report.changedByteCount,
        'changedIntervals': [
          for (final i in exported.report.changedIntervals)
            {'start': i.start, 'end': i.end},
        ],
        'tableChanges': [
          for (final d in exported.report.tableChanges)
            {
              'table': d.table,
              'row': d.row,
              'column': d.column,
              'rawBefore': _double(d.rawBefore),
              'rawAfter': _double(d.rawAfter),
            },
        ],
        'checksumEntriesChanged': [
          for (final ch in exported.report.checksumEntriesChanged)
            {
              'index': ch.index,
              'valueAddress': ch.valueAddress,
              'oldValue': ch.oldValue,
              'newValue': ch.newValue,
            },
        ],
        'flashBlockers': [
          for (final b in exported.flashEligibility.blockers) b.name,
        ],
      };
    case RomExportRefused():
      json['exportRefused'] = {
        'reason': exported.reason.name,
        'checksumEntry': exported.checksumEntry?.index,
        'checksumEntryStatus': exported.checksumEntry?.status.name,
      };
  }
  return json;
}
