library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/core/address_interval.dart';
import 'package:torque_obd/ecu_studio/rom/definition/definition_xml.dart';
import 'package:torque_obd/ecu_studio/rom/definition/rom_definition.dart';
import 'package:torque_obd/ecu_studio/rom/definition/scaling_expression.dart';

// Every definition below is synthetic and written for these tests. Ids,
// table names, addresses and scalings are invented; none comes from a real
// definition file.

Map<String, Uint8List> _files(Map<String, String> texts) => {
  for (final entry in texts.entries)
    entry.key: Uint8List.fromList(utf8.encode(entry.value)),
};

DefinitionSet _set(Map<String, String> texts) =>
    DefinitionSet.parse(_files(texts));

/// A RomRaider-style set with one `<rom>` holding [tables].
ResolvedRomDefinition _romRaider(String tables, {String romId = ''}) => _set({
  'one.xml':
      '<roms><rom><romid><xmlid>ONE</xmlid>$romId</romid>$tables</rom></roms>',
}).resolve('ONE');

/// An EcuFlash-style set with one `<rom>` holding [body].
ResolvedRomDefinition _ecuFlash(String body) =>
    _set({'one.xml': '<rom><romid><xmlid>ONE</xmlid></romid>$body</rom>'})
        .resolve('ONE');

Matcher _refused(DefinitionFailure reason) => throwsA(
  isA<DefinitionException>().having((e) => e.reason, 'reason', reason),
);

AddressInterval _iv(int start, int length) =>
    AddressInterval(start: start, length: length);

const String _romRaiderBase = '''
<rom>
  <romid>
    <xmlid>TTBASE</xmlid>
    <make>Telltale</make>
    <memmodel>TESTMEM</memmodel>
    <flashmethod>test-none</flashmethod>
    <filesize>1kb</filesize>
    <noramoffset/>
  </romid>
  <table type="3D" name="Fuel Map" category="Fuel" storagetype="uint16"
         endian="big" sizex="3" sizey="2" userlevel="1" logparam="P1">
    <scaling units="ratio" expression="x*.01" to_byte="x/.01" format="0.00"
             fineincrement=".01" coarseincrement=".1" min="0" max="600"/>
    <table type="X Axis" name="Load" storagetype="uint8">
      <scaling units="g" expression="x*2" to_byte="x/2"/>
    </table>
    <table type="Y Axis" name="RPM" storagetype="uint16" endian="big">
      <scaling units="rpm" expression="x*50" to_byte="x/50"/>
    </table>
    <description>synthetic fuel map</description>
  </table>
  <table type="2D" name="Idle" category="Idle" storagetype="int8" sizey="4">
    <scaling base="raw8"/>
    <table type="Y Axis" name="Temp" storagetype="uint8">
      <scaling units="C" expression="x-40" to_byte="x+40"/>
    </table>
  </table>
  <table type="1D" name="Limiter" category="Limits" storagetype="uint16"
         endian="little">
    <scaling units="rpm" expression="x" to_byte="x"/>
  </table>
</rom>''';

const String _romRaiderMid = '''
<rom base="TTBASE">
  <romid><xmlid>TTMID</xmlid><market>TEST</market></romid>
  <table name="Fuel Map" storageaddress="0x100">
    <table type="X Axis" storageaddress="0x80"/>
    <table type="Y Axis" storageaddress="0x90"/>
  </table>
  <table name="Idle" storageaddress="200">
    <table type="Y Axis" storageaddress="210"/>
  </table>
</rom>''';

const String _romRaiderLeaf = '''
<rom base="TTMID">
  <romid>
    <xmlid>TTLEAF</xmlid>
    <internalidaddress>3F0</internalidaddress>
    <internalidstring>TTLEAF01</internalidstring>
    <year>2099</year>
  </romid>
  <table name="Fuel Map" storageaddress="0x120" category="Fuel Override"/>
  <table name="Limiter" storageaddress="0x300"/>
</rom>''';

const String _scalingBase =
    '<scalingbase name="Raw8" units="raw" expression="x" to_byte="x" '
    'format="0" fineincrement="1" coarseincrement="5"/>';

Map<String, String> _romRaiderSet() => {
  'defs.xml':
      '<?xml version="1.0" encoding="UTF-8"?>\n<roms>$_scalingBase'
      '$_romRaiderBase$_romRaiderMid$_romRaiderLeaf</roms>',
};

const String _ecuFlashBase = '''
<rom>
  <romid><xmlid>EFBASE</xmlid><make>Telltale</make></romid>
  <scaling name="AFR" units="AFR" toexpr="x*.1" frexpr="x/.1" format="%.1f"
           min="5" max="25" inc=".1" storagetype="uint8" endian="big"/>
  <scaling name="RPM" units="rpm" toexpr="x*25" frexpr="x/25" format="%.0f"
           min="0" max="10000" inc="50" storagetype="uint16" endian="big"/>
  <scaling name="Load" units="g/rev" toexpr="x*.5" frexpr="x/.5"
           format="%.2f" min="0" max="4" inc=".1" storagetype="uint16"
           endian="little"/>
  <table name="Target AFR" category="Fuel" type="3D" level="1" scaling="AFR">
    <table name="Load Axis" type="X Axis" elements="3" scaling="Load"/>
    <table name="RPM Axis" type="Y Axis" elements="2" scaling="RPM"/>
  </table>
  <table name="Rev Limit" category="Limits" type="1D" scaling="RPM"/>
  <table name="Gear Table" category="Misc" type="2D" scaling="AFR">
    <table name="Gear" type="Static Y Axis" elements="2">
      <data>Low</data>
      <data>High</data>
    </table>
  </table>
</rom>''';

const String _ecuFlashLeaf = '''
<rom>
  <romid>
    <xmlid>EFLEAF</xmlid>
    <internalidaddress>2000</internalidaddress>
    <internalidstring>EFLEAF99</internalidstring>
  </romid>
  <include>EFBASE</include>
  <table name="Target AFR" address="400">
    <table name="Load Axis" address="3f0"/>
    <table name="RPM Axis" address="3f8"/>
  </table>
  <table name="Rev Limit" address="0x500"/>
  <table name="Gear Table" address="510"/>
</rom>''';

/// A stable text form of everything a resolution produced, for comparing
/// two resolutions of the same set.
String _dump(ResolvedRomDefinition rom) {
  final out = StringBuffer()
    ..writeln('${rom.id} ${rom.format.name} ${rom.inheritanceChain}')
    ..writeln(
      '${rom.identity.make} ${rom.identity.market} ${rom.identity.year} '
      '${rom.identity.fileSize} ${rom.identity.internalIdAddress} '
      '${rom.identity.internalIdString}',
    )
    ..writeln(rom.scalings.keys.toList())
    ..writeln(rom.definitionSetSha256);
  void table(TableDefinition t, String indent) {
    out.writeln(
      '$indent${t.name}|${t.kind?.name}|${t.category}|${t.storageAddress}|'
      '${t.storageType?.name}|${t.endian?.name}|${t.sizeX}x${t.sizeY}|'
      '${t.scaling?.forwardSource}|${t.scaling?.inverseSource}|'
      '${t.writability.name}|${t.issues}|'
      '${[for (final e in t.sources.entries) '${e.key.name}=${e.value}']}',
    );
    if (t.xAxis != null) table(t.xAxis!, '$indent  x:');
    if (t.yAxis != null) table(t.yAxis!, '$indent  y:');
  }

  for (final t in rom.tables) {
    table(t, '');
  }
  return out.toString();
}

void main() {
  test('resolve and look up 90,464 distinct synthetic tables', () {
    final xml = StringBuffer('<roms><rom><romid><xmlid>LARGE</xmlid></romid>');
    for (var i = 0; i < 90464; i++) {
      xml.write(
        '<table name="T$i" type="1D" storagetype="uint8" storageaddress="${i.toRadixString(16)}"/>',
      );
    }
    xml.write('</rom></roms>');
    final input = _files({'large.xml': xml.toString()});
    final watch = Stopwatch()..start();
    final rom = DefinitionSet.parse(input).resolve('LARGE');
    expect(rom.tables.length, 90464);
    for (var i = 0; i < 90464; i++) {
      if (rom.table('T$i')?.storageAddress != i) fail('lost table $i');
    }
    // Visible for the requested timing, independent of pass/fail thresholds.
    debugPrint(
      '90,464 tables: parse, resolve and lookups ${watch.elapsedMilliseconds} ms',
    );
  });

  test('data may not share bytes with an axis, including its own', () {
    final rom = _romRaider(
      '<table type="2D" name="A" storagetype="uint8" storageaddress="80" sizex="4">'
      '<table type="X Axis" name="A" storagetype="uint8" storageaddress="82"/></table>'
      '<table type="1D" name="B" storagetype="uint8" storageaddress="83"/>',
    );
    for (final name in ['A', 'B']) {
      expect(
        rom.table(name)!.issues.map((i) => i.code),
        contains(TableIssueCode.dataOverlapsAxis),
      );
      expect(rom.table(name)!.isViewable, isFalse);
    }
    expect(rom.table('A')!.xAxis!.isViewable, isFalse);
    expect(
      rom.overlappingFootprints().overlaps.any(
        (p) => p.first.tableName == p.second.tableName,
      ),
      isTrue,
    );
  });

  test('same-named definition layers still check data against their axis', () {
    final rom = _romRaider(
      '<table name="A" type="2D" storageaddress="80" storagetype="uint8" sizex="4"/>'
      '<table name="A"><table type="X Axis" name="X" storagetype="uint8" storageaddress="82"/></table>',
    );
    expect(rom.table('A')!.isViewable, isFalse);
    expect(
      rom.table('A')!.issues.map((issue) => issue.code),
      contains(TableIssueCode.dataOverlapsAxis),
    );
    expect(
      rom.overlappingFootprints().overlaps.single.intersection,
      _iv(0x82, 2),
    );
  });

  test(
    'an inherited address offset or memory model base disables all tables',
    () {
      for (final marker in [
        '<offset>0x8000</offset>',
        '<ramoffset>8</ramoffset>',
        '<memmodel base="0x8000">SYNTH</memmodel>',
      ]) {
        final set = _set({
          'b.xml':
              '<roms><rom><romid><xmlid>B</xmlid>$marker</romid>'
              '<table name="T" type="1D" storagetype="uint8" storageaddress="10"/></rom>'
              '<rom base="B"><romid><xmlid>C</xmlid></romid></rom></roms>',
        });
        final t = set.resolve('C').table('T')!;
        expect(t.resolution, TableResolution.unresolved, reason: marker);
        expect(
          t.issues.map((i) => i.code),
          contains(TableIssueCode.untranslatedAddressSpace),
        );
      }
    },
  );
  group('number parsing', () {
    test('addresses are hexadecimal with or without a prefix', () {
      // 0x1F = 31; and a bare "10" is sixteen, not ten.
      expect(parseDefinitionHex('0x1F'), 31);
      expect(parseDefinitionHex('1f'), 31);
      expect(parseDefinitionHex('10'), 16);
      expect(parseDefinitionHex(' 0X10\n'), 16);
      expect(parseDefinitionHex('FFFFFFFF'), 4294967295);
      expect(parseDefinitionHex('0'), 0);
    });

    test('bad addresses are refused, never wrapped or truncated', () {
      for (final text in [
        '',
        'zz',
        '-1',
        '+1',
        '0x',
        '0x100000000', // nine digits: past 32 bits
        '1 0',
        '0x0x10',
        '12.5',
        '1e3g',
        '\u0661', // arabic-indic digit one
      ]) {
        expect(
          () => parseDefinitionHex(text),
          _refused(DefinitionFailure.invalidNumber),
          reason: text,
        );
      }
    });

    test('sizes are decimal', () {
      expect(parseDefinitionDecimal('10'), 10);
      expect(parseDefinitionDecimal(' 16 '), 16);
      for (final text in [
        '',
        '0x10',
        '1f',
        '-3',
        '+3',
        '3.5',
        '1e2',
        '4294967296',
      ]) {
        expect(
          () => parseDefinitionDecimal(text),
          _refused(DefinitionFailure.invalidNumber),
          reason: text,
        );
      }
    });

    test('file sizes take a kb, mb or b suffix', () {
      // 512 * 1024 = 524288; 1 * 1024 * 1024 = 1048576
      expect(parseDefinitionFileSize('512kb'), 524288);
      expect(parseDefinitionFileSize('1MB'), 1048576);
      expect(parseDefinitionFileSize('16b'), 16);
      expect(parseDefinitionFileSize('2048'), 2048);
      // 4096 MiB is exactly the 32-bit space; one more is not.
      expect(parseDefinitionFileSize('4096mb'), 4294967296);
      for (final text in [
        '',
        'kb',
        '12xb',
        '1.5mb',
        '-1kb',
        '4097mb',
        '1 kb',
      ]) {
        expect(
          () => parseDefinitionFileSize(text),
          _refused(DefinitionFailure.invalidNumber),
          reason: text,
        );
      }
    });
  });

  group('RomRaider format', () {
    test('three-level chain resolves attribute by attribute', () {
      final rom = _set(_romRaiderSet()).resolve('TTLEAF');
      expect(rom.format, DefinitionFormat.romRaider);
      expect(rom.inheritanceChain, ['TTBASE', 'TTMID', 'TTLEAF']);
      expect(rom.tables.map((t) => t.name), ['Fuel Map', 'Idle', 'Limiter']);
      expect(rom.notViewableTables, isEmpty);

      final fuel = rom.table('Fuel Map')!;
      expect(fuel.kind, TableKind.table3D);
      // Address and category from the leaf, layout from the base.
      expect(fuel.storageAddress, 0x120);
      expect(fuel.category, 'Fuel Override');
      expect(fuel.storageType, StorageType.uint16);
      expect(fuel.endian, TableEndian.big);
      expect(fuel.sizeX, 3);
      expect(fuel.sizeY, 2);
      expect(fuel.cellCount, 6);
      expect(fuel.description, 'synthetic fuel map');
      expect(fuel.sources, {
        TableAttribute.kind: 'TTBASE',
        TableAttribute.category: 'TTLEAF',
        TableAttribute.description: 'TTBASE',
        TableAttribute.storageAddress: 'TTLEAF',
        TableAttribute.storageType: 'TTBASE',
        TableAttribute.endian: 'TTBASE',
        TableAttribute.sizeX: 'TTBASE',
        TableAttribute.sizeY: 'TTBASE',
        TableAttribute.scaling: 'TTBASE',
      });
      expect(fuel.formatDefaults, isEmpty);
      expect(fuel.scaling!.units, 'ratio');
      expect(fuel.scaling!.forwardSource, 'x*.01');
      expect(fuel.scaling!.inverseSource, 'x/.01');
      expect(fuel.scaling!.format, '0.00');
      expect(fuel.scaling!.min, 0);
      expect(fuel.scaling!.max, 600);
      expect(fuel.scaling!.fineIncrement, 0.01);
      expect(fuel.scaling!.coarseIncrement, 0.1);
      expect(fuel.writability, TableWritability.writable);

      // The middle definition supplied the axis addresses; the axes take
      // their sizes from the table.
      final load = fuel.xAxis!;
      expect(load.name, 'Load');
      expect(load.kind, TableKind.xAxis);
      expect(load.storageAddress, 0x80);
      expect(load.storageType, StorageType.uint8);
      expect(load.sizeX, 3);
      expect(load.sizeY, 1);
      expect(load.sources[TableAttribute.storageAddress], 'TTMID');
      expect(load.sources[TableAttribute.storageType], 'TTBASE');
      final rpm = fuel.yAxis!;
      expect(rpm.name, 'RPM');
      expect(rpm.storageAddress, 0x90);
      expect(rpm.sizeX, 1);
      expect(rpm.sizeY, 2);

      // A bare "200" is hexadecimal.
      final idle = rom.table('Idle')!;
      expect(idle.storageAddress, 0x200);
      expect(idle.sources[TableAttribute.storageAddress], 'TTMID');
      expect(idle.storageType, StorageType.int8);
      expect(idle.endian, isNull);
      expect(idle.sizeX, 1);
      expect(idle.sizeY, 4);
      expect(idle.xAxis, isNull);
      expect(idle.yAxis!.storageAddress, 0x210);
      expect(idle.yAxis!.sizeY, 4);
      // The scaling base is found case-insensitively and fully inherited.
      expect(idle.scaling!.name, 'Raw8');
      expect(idle.scaling!.units, 'raw');
      expect(idle.scaling!.forwardSource, 'x');
      expect(idle.scaling!.coarseIncrement, 5);

      // A 1D table without a size holds one cell, by rule of the format.
      final limiter = rom.table('Limiter')!;
      expect(limiter.storageAddress, 0x300);
      expect(limiter.endian, TableEndian.little);
      expect(limiter.cellCount, 1);
      expect(limiter.formatDefaults, {
        TableAttribute.sizeX,
        TableAttribute.sizeY,
      });
      expect(limiter.sources.containsKey(TableAttribute.sizeX), isFalse);
    });

    test('identity fields inherit, the internal id does not', () {
      final set = _set(_romRaiderSet());
      final leaf = set.resolve('TTLEAF');
      expect(leaf.identity.make, 'Telltale');
      expect(leaf.identity.market, 'TEST');
      expect(leaf.identity.year, '2099');
      expect(leaf.identity.memoryModel, 'TESTMEM');
      expect(leaf.identity.flashMethod, 'test-none');
      expect(leaf.identity.fileSize, 1024);
      expect(leaf.identity.internalIdAddress, 0x3F0);
      expect(leaf.identity.internalIdString, 'TTLEAF01');
      expect(leaf.identity.transmission, isNull);

      final mid = set.resolve('TTMID');
      expect(mid.identity.make, 'Telltale');
      expect(mid.identity.internalIdAddress, isNull);
      expect(mid.identity.internalIdString, isNull);
    });

    test('a child that defines its own id does not pass it down', () {
      final set = _set({
        'a.xml':
            '<roms>'
            '<rom><romid><xmlid>P</xmlid>'
            '<internalidaddress>10</internalidaddress>'
            '<internalidstring>PARENT</internalidstring></romid></rom>'
            '<rom base="P"><romid><xmlid>C</xmlid></romid></rom>'
            '</roms>',
      });
      expect(set.resolve('P').identity.internalIdString, 'PARENT');
      expect(set.resolve('C').identity.internalIdString, isNull);
      expect(set.resolve('C').identity.internalIdAddress, isNull);
    });

    test('an intermediate definition is resolved on its own terms', () {
      final mid = _set(_romRaiderSet()).resolve('TTMID');
      expect(mid.inheritanceChain, ['TTBASE', 'TTMID']);
      expect(mid.table('Fuel Map')!.storageAddress, 0x100);
      expect(mid.table('Fuel Map')!.category, 'Fuel');
      // Nothing in this chain gives Limiter an address.
      final limiter = mid.table('Limiter')!;
      expect(limiter.storageAddress, isNull);
      expect(limiter.resolution, TableResolution.unresolved);
      expect(limiter.missingAttributes, {TableAttribute.storageAddress});
    });

    test('the unresolved RomDefinition view', () {
      final set = _set(_romRaiderSet());
      expect(set.romIds, ['TTBASE', 'TTLEAF', 'TTMID']);
      final mid = set.rom('TTMID')!;
      expect(mid.format, DefinitionFormat.romRaider);
      expect(mid.baseIds, ['TTBASE']);
      expect(mid.logicalName, 'defs.xml');
      expect(mid.identity.market, 'TEST');
      expect(mid.identity.make, isNull);
      expect(mid.ownTableCount, 2);
      expect(set.rom('NOPE'), isNull);
    });

    test('scaling bases are listed by lower-cased name', () {
      final rom = _set(_romRaiderSet()).resolve('TTLEAF');
      expect(rom.scalings.keys, ['raw8']);
      expect(rom.scalings['raw8']!.forwardSource, 'x');
    });

    test('a scaling overridden attribute by attribute keeps its formulas', () {
      final set = _set({
        'a.xml':
            '<roms>'
            '<rom><romid><xmlid>P</xmlid></romid>'
            '<table type="1D" name="T" storagetype="uint8" storageaddress="10">'
            '<scaling units="old" expression="x*2" to_byte="x/2" min="0"/>'
            '</table></rom>'
            '<rom base="P"><romid><xmlid>C</xmlid></romid>'
            '<table name="T"><scaling units="new" max="99"/></table></rom>'
            '</roms>',
      });
      final scaling = set.resolve('C').table('T')!.scaling!;
      expect(scaling.units, 'new');
      expect(scaling.min, 0);
      expect(scaling.max, 99);
      expect(scaling.forwardSource, 'x*2');
      expect(scaling.inverseSource, 'x/2');
      expect(scaling.sourceDefinitionId, 'C');
      expect(
        set.resolve('C').table('T')!.writability,
        TableWritability.writable,
      );
    });

    test('a child that rewrites the formula drops the inherited inverse', () {
      final set = _set({
        'a.xml':
            '<roms>'
            '<rom><romid><xmlid>P</xmlid></romid>'
            '<table type="1D" name="T" storagetype="uint8" storageaddress="10">'
            '<scaling expression="x*2" to_byte="x/2"/></table></rom>'
            '<rom base="P"><romid><xmlid>C</xmlid></romid>'
            '<table name="T"><scaling expression="x*4"/></table></rom>'
            '</roms>',
      });
      final table = set.resolve('C').table('T')!;
      expect(table.scaling!.forwardSource, 'x*4');
      // Keeping "x/2" next to "x*4" would write half the intended raw value.
      expect(table.scaling!.inverseSource, isNull);
      expect(table.writability, TableWritability.readOnlyNoInverse);
    });

    test('the same table written twice in one definition merges in order', () {
      final rom = _romRaider(
        '<table type="1D" name="T" storagetype="uint8" storageaddress="10"/>'
        '<table name="T" storageaddress="20" category="Later"/>',
      );
      expect(rom.tables, hasLength(1));
      expect(rom.table('T')!.storageAddress, 0x20);
      expect(rom.table('T')!.storageType, StorageType.uint8);
      expect(rom.table('T')!.category, 'Later');
    });

    test('memmodel endian applies to every table', () {
      final rom = _romRaider(
        '<table type="1D" name="A" storagetype="uint16" storageaddress="10"/>'
        '<table type="1D" name="B" storagetype="uint16" endian="big" '
        'storageaddress="20"/>'
        '<table type="1D" name="F" storagetype="float" storageaddress="30"/>',
        romId: '<memmodel endian="little">TESTMEM</memmodel>',
      );
      expect(rom.memoryModelEndian, TableEndian.little);
      expect(rom.table('A')!.endian, TableEndian.little);
      expect(rom.table('A')!.isViewable, isTrue);
      expect(rom.table('B')!.endian, TableEndian.little);
      expect(rom.table('F')!.endian, TableEndian.little);
      // The byte order is the memory model's, not the float convention.
      expect(
        rom.table('F')!.formatDefaults,
        isNot(contains(TableAttribute.endian)),
      );
    });

    test('float32 is big-endian whatever the table declares', () {
      final rom = _romRaider(
        '<table type="1D" name="F" storagetype="float" endian="little" '
        'storageaddress="30"/>',
      );
      final table = rom.table('F')!;
      expect(table.storageType, StorageType.float32);
      expect(table.endian, TableEndian.big);
      expect(table.formatDefaults, contains(TableAttribute.endian));
      expect(table.sources.containsKey(TableAttribute.endian), isFalse);
    });

    test('base="none" means no base', () {
      final set = _set({
        'a.xml': '<roms><rom base="none"><romid><xmlid>A</xmlid></romid></rom></roms>',
      });
      expect(set.rom('A')!.baseIds, isEmpty);
      expect(set.resolve('A').inheritanceChain, ['A']);
    });

    test('unnamed top-level tables are counted, not shown', () {
      final rom = _romRaider(
        '<table type="1D" storagetype="uint8" storageaddress="10"/>'
        '<table type="1D" name="T" storagetype="uint8" storageaddress="20"/>',
      );
      expect(rom.tables.map((t) => t.name), ['T']);
      expect(rom.unnamedTableCount, 1);
    });
  });

  group('EcuFlash format', () {
    test('include chain, named scalings and axes matched by name', () {
      final rom = _set({'base.xml': _ecuFlashBase, 'leaf.xml': _ecuFlashLeaf})
          .resolve('EFLEAF');
      expect(rom.format, DefinitionFormat.ecuFlash);
      expect(rom.inheritanceChain, ['EFBASE', 'EFLEAF']);
      expect(rom.notViewableTables, isEmpty);
      expect(rom.identity.make, 'Telltale');
      expect(rom.identity.internalIdAddress, 0x2000);
      expect(rom.scalings.keys, ['AFR', 'RPM', 'Load']);

      final afr = rom.table('Target AFR')!;
      expect(afr.kind, TableKind.table3D);
      expect(afr.storageAddress, 0x400);
      expect(afr.storageType, StorageType.uint8);
      expect(afr.sizeX, 3);
      expect(afr.sizeY, 2);
      expect(afr.category, 'Fuel');
      expect(afr.sources[TableAttribute.storageAddress], 'EFLEAF');
      // Storage type and byte order come with the scaling, from the base.
      expect(afr.sources[TableAttribute.storageType], 'EFBASE');
      expect(afr.sources[TableAttribute.scaling], 'EFBASE');
      expect(afr.sources[TableAttribute.sizeX], 'EFBASE');
      expect(afr.scaling!.name, 'AFR');
      // toexpr is raw-to-value, frexpr is value-to-raw.
      expect(afr.scaling!.forwardSource, 'x*.1');
      expect(afr.scaling!.inverseSource, 'x/.1');
      expect(afr.scaling!.min, 5);
      expect(afr.scaling!.max, 25);
      expect(afr.scaling!.coarseIncrement, 0.1);
      expect(afr.writability, TableWritability.writable);

      final load = afr.xAxis!;
      expect(load.name, 'Load Axis');
      expect(load.storageAddress, 0x3F0);
      expect(load.storageType, StorageType.uint16);
      expect(load.endian, TableEndian.little);
      expect(load.sizeX, 3);
      final rpm = afr.yAxis!;
      expect(rpm.storageAddress, 0x3F8);
      expect(rpm.endian, TableEndian.big);
      expect(rpm.sizeY, 2);

      final limit = rom.table('Rev Limit')!;
      expect(limit.storageAddress, 0x500);
      expect(limit.storageType, StorageType.uint16);
      expect(limit.cellCount, 1);
      expect(limit.formatDefaults, {
        TableAttribute.sizeX,
        TableAttribute.sizeY,
      });

      final gear = rom.table('Gear Table')!;
      expect(gear.storageAddress, 0x510);
      expect(gear.sizeX, 1);
      expect(gear.sizeY, 2);
      expect(gear.yAxis!.kind, TableKind.staticYAxis);
      expect(gear.yAxis!.staticLabels, ['Low', 'High']);
      expect(gear.yAxis!.storageAddress, isNull);
      expect(gear.yAxis!.dataFootprint, isNull);
      expect(gear.yAxis!.writability, TableWritability.notEditable);
    });

    test('a redefined scaling replaces the inherited one as a whole', () {
      final rom = _set({
        'base.xml': _ecuFlashBase,
        'leaf.xml': _ecuFlashLeaf.replaceFirst(
          '<include>EFBASE</include>',
          '<include>EFBASE</include>'
              '<scaling name="AFR" units="lambda" toexpr="x*.01" '
              'storagetype="uint16" endian="little"/>',
        ),
      }).resolve('EFLEAF');
      final afr = rom.table('Target AFR')!;
      expect(afr.storageType, StorageType.uint16);
      expect(afr.endian, TableEndian.little);
      expect(afr.scaling!.units, 'lambda');
      expect(afr.scaling!.forwardSource, 'x*.01');
      // Nothing of the base scaling survives, in particular not its inverse.
      expect(afr.scaling!.inverseSource, isNull);
      expect(afr.scaling!.min, isNull);
      expect(afr.sources[TableAttribute.storageType], 'EFLEAF');
      expect(afr.writability, TableWritability.readOnlyNoInverse);
    });

    test('a static axis without a size takes its label count', () {
      final rom = _ecuFlash(
        '<scaling name="S" toexpr="x" frexpr="x" storagetype="uint8"/>'
        '<table name="T" type="2D" address="10" scaling="S">'
        '<table name="Modes" type="Static X Axis">'
        '<data>A</data><data>B</data><data>C</data></table></table>',
      );
      final table = rom.table('T')!;
      expect(table.isViewable, isTrue);
      expect(table.sizeX, 3);
      expect(table.sizeY, 1);
      expect(table.xAxis!.staticLabels, ['A', 'B', 'C']);
    });

    test('several includes are applied in document order', () {
      const scaling =
          '<scaling name="S" toexpr="x" frexpr="x" storagetype="uint8"/>';
      final set = _set({
        'a.xml':
            '<rom><romid><xmlid>A</xmlid></romid>$scaling'
            '<table name="T" type="1D" category="from A" scaling="S"/></rom>',
        'b.xml':
            '<rom><romid><xmlid>B</xmlid></romid>'
            '<table name="T" category="from B" address="20"/></rom>',
        'c.xml':
            '<rom><romid><xmlid>C</xmlid></romid>'
            '<include>A</include><include>B</include>'
            '<table name="U" type="1D" address="30" scaling="S"/></rom>',
        'd.xml':
            '<rom><romid><xmlid>D</xmlid></romid>'
            '<include>B</include><include>A</include></rom>',
      });
      expect(set.rom('C')!.baseIds, ['A', 'B']);
      final c = set.resolve('C');
      expect(c.inheritanceChain, ['A', 'B', 'C']);
      expect(c.table('T')!.category, 'from B');
      expect(c.table('T')!.storageAddress, 0x20);
      final d = set.resolve('D');
      expect(d.inheritanceChain, ['B', 'A', 'D']);
      expect(d.table('T')!.category, 'from A');
    });

    test('a shared ancestor is applied once, before both users', () {
      final set = _set({
        'a.xml':
            '<rom><romid><xmlid>ROOT</xmlid></romid>'
            '<scaling name="S" toexpr="x" frexpr="x" storagetype="uint8"/>'
            '<table name="T" type="1D" category="root" scaling="S"/></rom>',
        'b.xml':
            '<rom><romid><xmlid>L</xmlid></romid><include>ROOT</include>'
            '<table name="T" category="left" address="10"/></rom>',
        'c.xml':
            '<rom><romid><xmlid>R</xmlid></romid><include>ROOT</include></rom>',
        'd.xml':
            '<rom><romid><xmlid>TOP</xmlid></romid>'
            '<include>L</include><include>R</include></rom>',
      });
      final top = set.resolve('TOP');
      expect(top.inheritanceChain, ['ROOT', 'L', 'R', 'TOP']);
      // ROOT is not re-applied after L, so L's override stands.
      expect(top.table('T')!.category, 'left');
    });
  });

  group('format detection', () {
    test('an EcuFlash-style rom inside a roms root is read as EcuFlash', () {
      final set = _set({
        'a.xml':
            '<roms><rom><romid><xmlid>A</xmlid></romid>'
            '<scaling name="S" toexpr="x" storagetype="uint8"/>'
            '<table name="T" type="1D" address="10" scaling="S"/></rom></roms>',
      });
      expect(set.rom('A')!.format, DefinitionFormat.ecuFlash);
      expect(set.resolve('A').table('T')!.isViewable, isTrue);
    });

    test('a rom without markers follows its root element', () {
      expect(
        _set({
          'a.xml': '<roms><rom><romid><xmlid>A</xmlid></romid></rom></roms>',
        }).rom('A')!.format,
        DefinitionFormat.romRaider,
      );
      expect(
        _set({'a.xml': '<rom><romid><xmlid>A</xmlid></romid></rom>'})
            .rom('A')!
            .format,
        DefinitionFormat.ecuFlash,
      );
    });

    test('markers of both formats in one rom are refused', () {
      expect(
        () => _set({
          'a.xml':
              '<rom><romid><xmlid>A</xmlid></romid>'
              '<table name="T" address="10" storageaddress="10"/></rom>',
        }),
        _refused(DefinitionFailure.mixedFormat),
      );
      expect(
        () => _set({
          'a.xml':
              '<roms><rom base="B"><romid><xmlid>A</xmlid></romid>'
              '<include>B</include></rom></roms>',
        }),
        _refused(DefinitionFailure.mixedFormat),
      );
    });

    test('a chain that mixes the two formats is refused', () {
      final set = _set({
        'a.xml':
            '<roms><rom><romid><xmlid>RR</xmlid></romid>'
            '<table type="1D" name="T" storagetype="uint8" '
            'storageaddress="10"/></rom></roms>',
        'b.xml':
            '<rom><romid><xmlid>EF</xmlid></romid><include>RR</include></rom>',
      });
      expect(set.resolve('RR').table('T')!.isViewable, isTrue);
      expect(() => set.resolve('EF'), _refused(DefinitionFailure.mixedFormat));
    });

    test('an unexpected root element is refused', () {
      expect(
        () => _set({'a.xml': '<ecus><rom/></ecus>'}),
        _refused(DefinitionFailure.unexpectedRoot),
      );
    });
  });

  group('determinism', () {
    test('resolution does not depend on the order files are supplied in', () {
      final texts = {
        'base.xml': '<roms>$_scalingBase$_romRaiderBase</roms>',
        'mid.xml': '<roms>$_romRaiderMid</roms>',
        'leaf.xml': '<roms>$_romRaiderLeaf</roms>',
      };
      final orders = [
        ['base.xml', 'mid.xml', 'leaf.xml'],
        ['base.xml', 'leaf.xml', 'mid.xml'],
        ['mid.xml', 'base.xml', 'leaf.xml'],
        ['mid.xml', 'leaf.xml', 'base.xml'],
        ['leaf.xml', 'base.xml', 'mid.xml'],
        ['leaf.xml', 'mid.xml', 'base.xml'],
      ];
      final dumps = <String>{};
      for (final order in orders) {
        final set = _set({for (final name in order) name: texts[name]!});
        dumps.add(_dump(set.resolve('TTLEAF')));
      }
      expect(dumps, hasLength(1));
      // The dump is not vacuous: it carries the resolved content.
      expect(
        dumps.single,
        contains('Fuel Map|table3D|Fuel Override|288|uint16'),
      );
      expect(dumps.single, contains('storageAddress=TTLEAF'));
    });

    test('resolving twice gives the same result', () {
      final set = _set(_romRaiderSet());
      expect(_dump(set.resolve('TTLEAF')), _dump(set.resolve('TTLEAF')));
    });

    test('the set digest is carried and is order independent', () {
      // printf '<roms/>' | shasum -a 256, printf '<rom/>' | shasum -a 256,
      // then: printf '5:a.xml\n%s\n5:b.xml\n%s\n' "$a" "$b" | shasum -a 256
      const expected =
          'ecf99a35887345ef7a3e1be5cc651cb0aca4979d87a4a722b9656b6842dcb7ff';
      expect(
        definitionSetDigest(_files({'a.xml': '<roms/>', 'b.xml': '<rom/>'})),
        expected,
      );

      final one = _set({'base.xml': _ecuFlashBase, 'leaf.xml': _ecuFlashLeaf});
      final two = _set({'leaf.xml': _ecuFlashLeaf, 'base.xml': _ecuFlashBase});
      expect(one.definitionSetSha256, two.definitionSetSha256);
      expect(
        one.resolve('EFLEAF').definitionSetSha256,
        one.definitionSetSha256,
      );
      expect(
        one.definitionSetSha256,
        definitionSetDigest(
          _files({'base.xml': _ecuFlashBase, 'leaf.xml': _ecuFlashLeaf}),
        ),
      );
      // An unrelated extra file changes the identity of the set.
      final three = _set({
        'base.xml': _ecuFlashBase,
        'leaf.xml': _ecuFlashLeaf,
        'extra.xml': '<rom><romid><xmlid>X</xmlid></romid></rom>',
      });
      expect(three.definitionSetSha256, isNot(one.definitionSetSha256));
    });
  });

  group('inheritance rejections', () {
    String rr(String id, [String? base]) =>
        '<rom${base == null ? '' : ' base="$base"'}>'
        '<romid><xmlid>$id</xmlid></romid></rom>';

    test('two-definition cycle', () {
      final set = _set({
        'a.xml': '<roms>${rr('A', 'B')}${rr('B', 'A')}</roms>',
      });
      expect(
        () => set.resolve('A'),
        _refused(DefinitionFailure.inheritanceCycle),
      );
      expect(
        () => set.resolve('B'),
        _refused(DefinitionFailure.inheritanceCycle),
      );
    });

    test('three-definition cycle reached from outside it', () {
      final set = _set({
        'a.xml':
            '<roms>${rr('A', 'B')}${rr('B', 'C')}${rr('C', 'A')}'
            '${rr('D', 'A')}</roms>',
      });
      expect(
        () => set.resolve('D'),
        _refused(DefinitionFailure.inheritanceCycle),
      );
    });

    test('self reference', () {
      final set = _set({'a.xml': '<roms>${rr('A', 'A')}</roms>'});
      expect(
        () => set.resolve('A'),
        _refused(DefinitionFailure.inheritanceCycle),
      );
      final include = _set({
        'a.xml':
            '<rom><romid><xmlid>A</xmlid></romid><include>A</include></rom>',
      });
      expect(
        () => include.resolve('A'),
        _refused(DefinitionFailure.inheritanceCycle),
      );
    });

    test('missing base and missing include', () {
      final set = _set({'a.xml': '<roms>${rr('A', 'GONE')}</roms>'});
      expect(
        () => set.resolve('A'),
        throwsA(
          isA<DefinitionException>()
              .having((e) => e.reason, 'reason', DefinitionFailure.missingBase)
              .having((e) => e.subject, 'subject', 'GONE'),
        ),
      );
      final include = _set({
        'a.xml':
            '<rom><romid><xmlid>A</xmlid></romid><include>GONE</include></rom>',
      });
      expect(
        () => include.resolve('A'),
        _refused(DefinitionFailure.missingBase),
      );
      expect(
        () => _set({
          'a.xml':
              '<rom><romid><xmlid>A</xmlid></romid><include> </include></rom>',
        }),
        _refused(DefinitionFailure.missingBase),
      );
    });

    test('chain depth', () {
      // R0 has no base; Rn is based on R(n-1).
      String chain(int length) =>
          '<roms>${[for (var i = 0; i < length; i++) rr('R$i', i == 0 ? null : 'R${i - 1}')].join()}</roms>';
      // Nine definitions: the last one has eight ancestors, the cap.
      final atCap = _set({'a.xml': chain(9)});
      expect(atCap.resolve('R8').inheritanceChain, hasLength(9));
      final over = _set({'a.xml': chain(10)});
      expect(
        () => over.resolve('R9'),
        _refused(DefinitionFailure.inheritanceTooDeep),
      );
      // A shorter chain inside the same set is still fine.
      expect(over.resolve('R8').inheritanceChain, hasLength(9));
    });

    test('path-like includes and bases are refused as such', () {
      for (final reference in [
        '../BASE',
        '/defs/BASE',
        r'C:\defs\BASE',
        'http://example.invalid/BASE',
        'BASE.xml',
      ]) {
        expect(
          () => _set({
            'a.xml':
                '<rom><romid><xmlid>A</xmlid></romid>'
                '<include>$reference</include></rom>',
          }),
          _refused(DefinitionFailure.pathLikeReference),
          reason: reference,
        );
        expect(
          () => _set({
            'a.xml':
                '<roms><rom base="$reference">'
                '<romid><xmlid>A</xmlid></romid></rom></roms>',
          }),
          _refused(DefinitionFailure.pathLikeReference),
          reason: reference,
        );
      }
    });

    test('an include is never satisfied by a file name', () {
      // The base lives in a file called BASE, but its id is OTHER.
      final set = _set({
        'BASE': '<rom><romid><xmlid>OTHER</xmlid></romid></rom>',
        'leaf':
            '<rom><romid><xmlid>A</xmlid></romid><include>BASE</include></rom>',
      });
      expect(() => set.resolve('A'), _refused(DefinitionFailure.missingBase));
    });

    test('duplicate id, in one file or across files', () {
      expect(
        () => _set({'a.xml': '<roms>${rr('A')}${rr('A')}</roms>'}),
        _refused(DefinitionFailure.duplicateXmlId),
      );
      expect(
        () => _set({
          'a.xml': '<roms>${rr('A')}</roms>',
          'b.xml': '<rom><romid><xmlid>A</xmlid></romid></rom>',
        }),
        _refused(DefinitionFailure.duplicateXmlId),
      );
    });

    test('missing or oversized id', () {
      expect(
        () => _set({'a.xml': '<rom><romid><make>M</make></romid></rom>'}),
        _refused(DefinitionFailure.missingXmlId),
      );
      expect(
        () => _set({'a.xml': '<rom><romid><xmlid>  </xmlid></romid></rom>'}),
        _refused(DefinitionFailure.missingXmlId),
      );
      expect(
        () => _set({'a.xml': '<roms>${rr('I' * 129)}</roms>'}),
        _refused(DefinitionFailure.missingXmlId),
      );
      expect(
        _set({'a.xml': '<roms>${rr('I' * 128)}</roms>'}).romIds,
        hasLength(1),
      );
    });

    test('duplicate include and unknown definition', () {
      expect(
        () => _set({
          'a.xml':
              '<rom><romid><xmlid>A</xmlid></romid>'
              '<include>B</include><include>B</include></rom>',
        }),
        _refused(DefinitionFailure.duplicateBaseReference),
      );
      expect(
        () => _set(_romRaiderSet()).resolve('NOPE'),
        _refused(DefinitionFailure.unknownDefinition),
      );
    });

    test('duplicate scaling names', () {
      expect(
        () => _ecuFlash(
          '<scaling name="S" toexpr="x" storagetype="uint8"/>'
          '<scaling name="S" toexpr="x*2" storagetype="uint8"/>',
        ),
        _refused(DefinitionFailure.duplicateScalingName),
      );
      expect(
        () => _ecuFlash('<scaling toexpr="x" storagetype="uint8"/>'),
        _refused(DefinitionFailure.duplicateScalingName),
      );
      expect(
        () => _set({
          'a.xml':
              '<roms><scalingbase name="S" expression="x" to_byte="x"/>'
              '<scalingbase name="s" expression="x*2" to_byte="x/2"/></roms>',
        }),
        _refused(DefinitionFailure.duplicateScalingName),
      );
    });
  });

  group('bad numbers in a definition reject the set', () {
    String rrTable(String attributes) =>
        '<table type="2D" name="T" storagetype="uint8" $attributes/>';

    test('storage addresses', () {
      for (final value in ['zz', '-1', '0x100000000', '1 0', '', '12.5']) {
        expect(
          () => _romRaider(rrTable('storageaddress="$value" sizex="2"')),
          _refused(DefinitionFailure.invalidNumber),
          reason: value,
        );
        expect(
          () => _ecuFlash('<table name="T" type="1D" address="$value"/>'),
          _refused(DefinitionFailure.invalidNumber),
          reason: value,
        );
      }
    });

    test('sizes and element counts', () {
      for (final value in ['0', '-3', '3.5', '0x10', 'four', '']) {
        for (final attribute in ['sizex', 'sizey']) {
          expect(
            () =>
                _romRaider(rrTable('storageaddress="10" $attribute="$value"')),
            _refused(DefinitionFailure.invalidNumber),
            reason: '$attribute=$value',
          );
        }
        expect(
          () => _ecuFlash(
            '<table name="T" type="2D" address="10">'
            '<table name="A" type="X Axis" elements="$value"/></table>',
          ),
          _refused(DefinitionFailure.invalidNumber),
          reason: 'elements=$value',
        );
      }
    });

    test('element counts are capped', () {
      final atCap = _romRaider(rrTable('storageaddress="10" sizex="4096"'));
      expect(atCap.table('T')!.sizeX, 4096);
      expect(
        () => _romRaider(rrTable('storageaddress="10" sizex="4097"')),
        _refused(DefinitionFailure.invalidNumber),
      );
    });

    test('the failure names the file and the definition', () {
      expect(
        () => _romRaider(rrTable('storageaddress="zz"')),
        throwsA(
          isA<DefinitionException>()
              .having((e) => e.file, 'file', 'one.xml')
              .having((e) => e.subject, 'subject', 'ONE: zz'),
        ),
      );
    });

    test('identity numbers', () {
      expect(
        () =>
            _romRaider('', romId: '<internalidaddress>zz</internalidaddress>'),
        _refused(DefinitionFailure.invalidNumber),
      );
      expect(
        () => _romRaider('', romId: '<filesize>big</filesize>'),
        _refused(DefinitionFailure.invalidNumber),
      );
    });

    test('scaling numbers', () {
      for (final value in ['abc', '1,5', '0x10', 'Infinity', '1e999', '--1']) {
        expect(
          () => _romRaider(
            '<table type="1D" name="T" storagetype="uint8" storageaddress="10">'
            '<scaling expression="x" min="$value"/></table>',
          ),
          _refused(DefinitionFailure.invalidNumber),
          reason: value,
        );
      }
      expect(
        () => _ecuFlash(
          '<scaling name="S" toexpr="x" max="abc" storagetype="uint8"/>',
        ),
        _refused(DefinitionFailure.invalidNumber),
      );
      // Accepted spellings, and the literal NaN meaning "absent".
      final rom = _romRaider(
        '<table type="1D" name="T" storagetype="uint8" storageaddress="10">'
        '<scaling expression="x" min="-.5" max="+1.5e2" fineincrement="NaN" '
        'coarseincrement="5."/></table>',
      );
      final scaling = rom.table('T')!.scaling!;
      expect(scaling.min, -0.5);
      expect(scaling.max, 150);
      expect(scaling.fineIncrement, isNull);
      expect(scaling.coarseIncrement, 5);
    });

    test('unknown byte order', () {
      for (final value in ['middle', 'BIG', 'Little', '', '2']) {
        expect(
          () => _romRaider(rrTable('storageaddress="10" endian="$value"')),
          _refused(DefinitionFailure.unknownEndian),
          reason: value,
        );
      }
      expect(
        () => _ecuFlash(
          '<scaling name="S" toexpr="x" storagetype="uint16" endian="pdp"/>',
        ),
        _refused(DefinitionFailure.unknownEndian),
      );
      expect(
        () => _romRaider('', romId: '<memmodel endian="LITTLE">M</memmodel>'),
        _refused(DefinitionFailure.unknownEndian),
      );
    });
  });

  group('unresolved tables are reported, never defaulted', () {
    test('missing address', () {
      final table = _romRaider(
        '<table type="1D" name="T" storagetype="uint8"/>',
      ).table('T')!;
      expect(table.resolution, TableResolution.unresolved);
      expect(table.isViewable, isFalse);
      expect(table.missingAttributes, {TableAttribute.storageAddress});
      expect(table.storageAddress, isNull);
      expect(table.dataFootprint, isNull);
      expect(table.writability, TableWritability.notEditable);
    });

    test('missing storage type', () {
      final table = _romRaider(
        '<table type="1D" name="T" storageaddress="10"/>',
      ).table('T')!;
      expect(table.resolution, TableResolution.unresolved);
      expect(table.missingAttributes, {TableAttribute.storageType});
      expect(table.storageType, isNull);
      final ecuFlash = _ecuFlash('<table name="T" type="1D" address="10"/>')
          .table('T')!;
      expect(ecuFlash.missingAttributes, {TableAttribute.storageType});
    });

    test('missing byte order on a multi-byte integer', () {
      final table = _romRaider(
        '<table type="1D" name="T" storagetype="uint16" storageaddress="10"/>',
      ).table('T')!;
      expect(table.resolution, TableResolution.unresolved);
      expect(table.missingAttributes, {TableAttribute.endian});
      expect(table.endian, isNull);
      // A single-byte type needs none.
      expect(
        _romRaider(
          '<table type="1D" name="T" storagetype="int8" storageaddress="10"/>',
        ).table('T')!.isViewable,
        isTrue,
      );
      final ecuFlash = _ecuFlash(
        '<scaling name="S" toexpr="x" storagetype="int32"/>'
        '<table name="T" type="1D" address="10" scaling="S"/>',
      ).table('T')!;
      expect(ecuFlash.missingAttributes, {TableAttribute.endian});
    });

    test('missing sizes', () {
      final threeD = _romRaider(
        '<table type="3D" name="T" storagetype="uint8" storageaddress="10" '
        'sizex="4"/>',
      ).table('T')!;
      expect(threeD.missingAttributes, {TableAttribute.sizeY});
      expect(threeD.cellCount, isNull);
      final twoD = _romRaider(
        '<table type="2D" name="T" storagetype="uint8" storageaddress="10"/>',
      ).table('T')!;
      expect(twoD.missingAttributes, {TableAttribute.sizeX});
      final ecuFlash = _ecuFlash(
        '<scaling name="S" toexpr="x" storagetype="uint8"/>'
        '<table name="T" type="3D" address="10" scaling="S">'
        '<table name="A" type="X Axis" elements="4" address="20" scaling="S"/>'
        '</table>',
      ).table('T')!;
      expect(ecuFlash.missingAttributes, {TableAttribute.sizeY});
    });

    test('missing type', () {
      final table = _romRaider(
        '<table name="T" storagetype="uint8" storageaddress="10"/>',
      ).table('T')!;
      expect(table.kind, isNull);
      expect(table.missingAttributes, {TableAttribute.kind});
    });

    test('several missing attributes are all listed', () {
      final table = _romRaider('<table type="3D" name="T"/>').table('T')!;
      expect(table.missingAttributes, {
        TableAttribute.storageAddress,
        TableAttribute.storageType,
        TableAttribute.sizeX,
        TableAttribute.sizeY,
      });
    });

    test('an unresolved axis disables its table', () {
      final table = _romRaider(
        '<table type="2D" name="T" storagetype="uint8" storageaddress="10" '
        'sizex="4"><table type="X Axis" name="A" storagetype="uint8"/></table>',
      ).table('T')!;
      expect(table.xAxis!.missingAttributes, {TableAttribute.storageAddress});
      expect(table.resolution, TableResolution.unresolved);
      expect(table.issues, [
        const TableIssue(TableIssueCode.axisNotViewable, detail: 'A'),
      ]);
    });
  });

  group('unsupported features disable the table', () {
    ResolvedRomDefinition withAttribute(String attribute) => _romRaider(
      '<table type="3D" name="T" storagetype="uint8" storageaddress="10" '
      'sizex="2" sizey="2" $attribute/>',
    );

    test('layout attributes this reader does not model', () {
      for (final attribute in [
        'swapxy="true"',
        'flipx="true"',
        'flipy="true"',
        'skipCells="1"',
        'mask="0F"',
        'dataLayout="bosch_subtract"',
        'beforeram="maybe"',
        'locked="true"',
        'base="Other"',
        'omit="maybe"',
        'somethingnew="1"',
      ]) {
        final table = withAttribute(attribute).table('T')!;
        final name = attribute.split('=').first;
        expect(
          table.resolution,
          TableResolution.unsupported,
          reason: attribute,
        );
        expect(table.issues, [
          TableIssue(TableIssueCode.unsupportedAttribute, detail: name),
        ], reason: attribute);
      }
    });

    test('the same attributes switched off are harmless', () {
      for (final attribute in [
        'swapxy="false"',
        'flipx="false"',
        'flipy="False"',
        'beforeram="false"',
        'locked="false"',
        'omit="false"',
      ]) {
        expect(
          withAttribute(attribute).table('T')!.isViewable,
          isTrue,
          reason: attribute,
        );
      }
    });

    test('an inherited unsupported attribute still applies to the child', () {
      final set = _set({
        'a.xml':
            '<roms>'
            '<rom><romid><xmlid>P</xmlid></romid>'
            '<table type="3D" name="T" storagetype="uint8" sizex="2" sizey="2" '
            'swapxy="true"/></rom>'
            '<rom base="P"><romid><xmlid>C</xmlid></romid>'
            '<table name="T" storageaddress="10"/></rom></roms>',
      });
      expect(
        set.resolve('C').table('T')!.resolution,
        TableResolution.unsupported,
      );
    });

    test('EcuFlash stride and orientation attributes', () {
      const scaling = '<scaling name="S" toexpr="x" storagetype="uint8"/>';
      for (final attribute in [
        'swapxy="true"',
        'flipx="true"',
        'flipy="true"',
        'startpos="2"',
        'interval="2"',
        'somethingnew="1"',
      ]) {
        final table = _ecuFlash(
          '$scaling<table name="T" type="1D" address="10" scaling="S" '
          '$attribute/>',
        ).table('T')!;
        expect(
          table.resolution,
          TableResolution.unsupported,
          reason: attribute,
        );
        expect(table.issues, [
          TableIssue(
            TableIssueCode.unsupportedAttribute,
            detail: attribute.split('=').first,
          ),
        ], reason: attribute);
      }
      expect(
        _ecuFlash(
          '$scaling<table name="T" type="1D" address="10" scaling="S" '
          'startpos="1" interval="1" swapxy="false"/>',
        ).table('T')!.isViewable,
        isTrue,
      );
    });

    test('an inline scaling inside an EcuFlash table is not modelled', () {
      final table = _ecuFlash(
        '<table name="T" type="1D" address="10">'
        '<scaling toexpr="x" storagetype="uint8"/></table>',
      ).table('T')!;
      expect(table.isViewable, isFalse);
      expect(
        table.issues,
        contains(
          const TableIssue(
            TableIssueCode.unknownChildElement,
            detail: 'scaling',
          ),
        ),
      );
    });

    test('storage types this reader does not model', () {
      for (final type in ['movi20', 'uint24', 'hex', 'char', 'Float', '2']) {
        final table = _romRaider(
          '<table type="1D" name="T" storagetype="$type" storageaddress="10"/>',
        ).table('T')!;
        expect(table.resolution, TableResolution.unsupported, reason: type);
        expect(table.storageType, isNull);
        expect(table.issues, [
          TableIssue(TableIssueCode.unsupportedStorageType, detail: type),
        ]);
      }
      final blob = _ecuFlash(
        '<scaling name="S" storagetype="bloblist">'
        '<data name="on" value="01"/></scaling>'
        '<table name="T" type="1D" address="10" scaling="S"/>',
      ).table('T')!;
      expect(blob.resolution, TableResolution.unsupported);
      expect(
        blob.issues,
        contains(
          const TableIssue(
            TableIssueCode.unsupportedStorageType,
            detail: 'bloblist',
          ),
        ),
      );
    });

    test('switch tables', () {
      final rom = _romRaider(
        '<table type="Switch" name="S" storageaddress="10" sizey="1">'
        '<state name="on" data="01"/><state name="off" data="00"/></table>'
        '<table type="BitwiseSwitch" name="B" storageaddress="20">'
        '<bit name="a" position="0"/></table>',
      );
      for (final name in ['S', 'B']) {
        expect(rom.table(name)!.resolution, TableResolution.unsupported);
        expect(
          rom.table(name)!.issues,
          contains(const TableIssue(TableIssueCode.unsupportedKind)),
        );
      }
    });

    test('unknown child elements', () {
      final table = _romRaider(
        '<table type="1D" name="T" storagetype="uint8" storageaddress="10">'
        '<transform kind="x"/></table>',
      ).table('T')!;
      expect(table.resolution, TableResolution.unsupported);
      expect(table.issues, [
        const TableIssue(
          TableIssueCode.unknownChildElement,
          detail: 'transform',
        ),
      ]);
    });

    test('unknown scaling attributes', () {
      final table = _romRaider(
        '<table type="1D" name="T" storagetype="uint8" storageaddress="10">'
        '<scaling expression="x" to_byte="x" curve="log"/></table>',
      ).table('T')!;
      expect(table.resolution, TableResolution.unsupported);
      expect(table.issues, [
        const TableIssue(
          TableIssueCode.unsupportedAttribute,
          detail: 'scaling.curve',
        ),
      ]);
    });
  });

  group('omit', () {
    test('an inheriting definition removes a base table', () {
      final set = _set({
        'a.xml':
            '<roms>'
            '<rom><romid><xmlid>P</xmlid></romid>'
            '<table type="1D" name="Gone" storagetype="uint8" '
            'storageaddress="10"/>'
            '<table type="1D" name="Kept" storagetype="uint8" '
            'storageaddress="20"/></rom>'
            '<rom base="P"><romid><xmlid>C</xmlid></romid>'
            '<table name="Gone" omit="true"/></rom></roms>',
      });
      expect(set.resolve('P').tables.map((t) => t.name), ['Gone', 'Kept']);
      final child = set.resolve('C');
      expect(child.tables.map((t) => t.name), ['Kept']);
      expect(child.table('Gone'), isNull);
      expect(child.omittedTables, ['Gone']);
      expect(child.footprints.map((f) => f.tableName), ['Kept']);
    });
  });

  group('invalid tables', () {
    test('unknown type', () {
      final table = _romRaider(
        '<table type="4D" name="T" storagetype="uint8" storageaddress="10"/>',
      ).table('T')!;
      expect(table.resolution, TableResolution.invalid);
      expect(table.kind, isNull);
      expect(table.issues, [
        const TableIssue(TableIssueCode.unknownKind, detail: '4D'),
      ]);
      // Type names are matched exactly.
      expect(
        _romRaider(
          '<table type="3d" name="T" storagetype="uint8" storageaddress="10"/>',
        ).table('T')!.resolution,
        TableResolution.invalid,
      );
    });

    test('axis size contradicting its 3D table', () {
      final table = _romRaider(
        '<table type="3D" name="T" storagetype="uint8" storageaddress="10" '
        'sizex="4" sizey="2"><table type="X Axis" name="A" storagetype="uint8" '
        'storageaddress="20" sizex="5"/></table>',
      ).table('T')!;
      expect(table.xAxis!.resolution, TableResolution.invalid);
      expect(table.xAxis!.issues, [
        const TableIssue(TableIssueCode.sizeConflict),
      ]);
      expect(table.isViewable, isFalse);
    });

    test('2D table with two different sizes', () {
      final table = _romRaider(
        '<table type="2D" name="T" storagetype="uint8" storageaddress="10" '
        'sizex="4" sizey="5"/>',
      ).table('T')!;
      expect(table.resolution, TableResolution.invalid);
      expect(table.issues, [const TableIssue(TableIssueCode.sizeConflict)]);
    });

    test('EcuFlash element count contradicting the axes', () {
      final table = _ecuFlash(
        '<scaling name="S" toexpr="x" storagetype="uint8"/>'
        '<table name="T" type="2D" address="10" scaling="S" elements="5">'
        '<table name="A" type="X Axis" elements="4" address="20" scaling="S"/>'
        '</table>',
      ).table('T')!;
      expect(table.issues, [const TableIssue(TableIssueCode.sizeConflict)]);
    });

    test('scaling reference that does not exist', () {
      final romRaider = _romRaider(
        '<table type="1D" name="T" storagetype="uint8" storageaddress="10">'
        '<scaling base="nowhere"/></table>',
      ).table('T')!;
      expect(romRaider.resolution, TableResolution.invalid);
      expect(romRaider.issues, [
        const TableIssue(TableIssueCode.missingScaling, detail: 'nowhere'),
      ]);
      final ecuFlash = _ecuFlash(
        '<table name="T" type="1D" address="10" scaling="nowhere"/>',
      ).table('T')!;
      expect(ecuFlash.resolution, TableResolution.invalid);
      expect(ecuFlash.issues, [
        const TableIssue(TableIssueCode.missingScaling, detail: 'nowhere'),
      ]);
    });

    test('several scalings with no default among them', () {
      final ambiguous = _romRaider(
        '<table type="1D" name="T" storagetype="uint8" storageaddress="10">'
        '<scaling category="Metric" expression="x"/>'
        '<scaling category="Imperial" expression="x*2"/></table>',
      ).table('T')!;
      expect(ambiguous.issues, [
        const TableIssue(TableIssueCode.ambiguousScaling),
      ]);
      // With a Default among them, that one is used.
      final chosen = _romRaider(
        '<table type="1D" name="T" storagetype="uint8" storageaddress="10">'
        '<scaling category="Metric" expression="x*3"/>'
        '<scaling category="Default" expression="x*2"/></table>',
      ).table('T')!;
      expect(chosen.isViewable, isTrue);
      expect(chosen.scaling!.forwardSource, 'x*2');
    });

    test('forward expression outside the grammar', () {
      for (final expression in ['sin(x)', 'x^2', 'x;1', '']) {
        final table = _romRaider(
          '<table type="1D" name="T" storagetype="uint8" storageaddress="10">'
          '<scaling expression="$expression" to_byte="x"/></table>',
        ).table('T')!;
        expect(table.resolution, TableResolution.invalid, reason: expression);
        expect(
          table.issues.single.code,
          TableIssueCode.invalidForwardExpression,
        );
        expect(table.scaling!.compiled, isNull);
        expect(table.scaling!.forwardFailure, isNotNull);
      }
    });

    test('an untyped axis that matches no inherited axis', () {
      final set = _set({
        'base.xml': _ecuFlashBase,
        'leaf.xml':
            '<rom><romid><xmlid>L</xmlid></romid><include>EFBASE</include>'
            '<table name="Target AFR" address="400">'
            '<table name="No Such Axis" address="3f0"/></table></rom>',
      });
      final table = set.resolve('L').table('Target AFR')!;
      expect(table.resolution, TableResolution.invalid);
      expect(
        table.issues,
        contains(const TableIssue(TableIssueCode.axisUnmatched)),
      );
      // The stray address did not land on either real axis.
      expect(table.xAxis!.storageAddress, isNull);
      expect(table.yAxis!.storageAddress, isNull);
    });

    test('too many cells', () {
      // 512 * 512 = 262144 is the cap; 513 * 512 is over it.
      final atCap = _romRaider(
        '<table type="3D" name="T" storagetype="uint8" storageaddress="10" '
        'sizex="512" sizey="512"/>',
      ).table('T')!;
      expect(atCap.cellCount, 262144);
      expect(atCap.isViewable, isTrue);
      final over = _romRaider(
        '<table type="3D" name="T" storagetype="uint8" storageaddress="10" '
        'sizex="513" sizey="512"/>',
      ).table('T')!;
      expect(over.issues, [const TableIssue(TableIssueCode.tooManyCells)]);
    });

    test('footprint running past the 32-bit address space', () {
      // Two uint16 cells at 0xFFFFFFFD need bytes up to 0x100000000.
      final over = _romRaider(
        '<table type="2D" name="T" storagetype="uint16" endian="big" '
        'storageaddress="FFFFFFFD" sizex="2"/>',
      ).table('T')!;
      expect(over.issues, [
        const TableIssue(TableIssueCode.footprintOutsideAddressSpace),
      ]);
      expect(over.dataFootprint, isNull);
      // Ending exactly at the top of the space is allowed.
      final atTop = _romRaider(
        '<table type="2D" name="T" storagetype="uint16" endian="big" '
        'storageaddress="FFFFFFFC" sizex="2"/>',
      ).table('T')!;
      expect(atTop.isViewable, isTrue);
      expect(atTop.dataFootprint, _iv(0xFFFFFFFC, 4));
    });

    test('axes where the kind allows none', () {
      final table = _romRaider(
        '<table type="1D" name="T" storagetype="uint8" storageaddress="10">'
        '<table type="X Axis" name="A" storagetype="uint8" storageaddress="20" '
        'sizex="1"/></table>',
      ).table('T')!;
      expect(table.issues, [const TableIssue(TableIssueCode.unexpectedAxis)]);
    });

    test('static axis whose labels do not match its size', () {
      final table = _romRaider(
        '<table type="2D" name="T" storagetype="uint8" storageaddress="10" '
        'sizey="3"><table type="Static Y Axis" name="A">'
        '<data>one</data><data>two</data></table></table>',
      ).table('T')!;
      expect(table.yAxis!.issues, [
        const TableIssue(TableIssueCode.staticAxisSizeMismatch),
      ]);
      expect(table.isViewable, isFalse);
    });
  });

  group('writability', () {
    TableDefinition table(String scaling, {String type = 'uint8'}) =>
        _romRaider(
          '<table type="1D" name="T" storagetype="$type" endian="big" '
          'storageaddress="10">$scaling</table>',
        ).table('T')!;

    test('no inverse supplied means read-only', () {
      final t = table('<scaling expression="x*2"/>');
      expect(t.isViewable, isTrue);
      expect(t.writability, TableWritability.readOnlyNoInverse);
      expect(t.scaling!.compiled!.hasInverse, isFalse);
    });

    test('no scaling at all means raw only and read-only', () {
      final t = table('');
      expect(t.isViewable, isTrue);
      expect(t.scaling, isNull);
      expect(t.writability, TableWritability.readOnlyNoInverse);
    });

    test('an inverse outside the grammar means read-only', () {
      final t = table('<scaling expression="x*2" to_byte="round(x/2)"/>');
      expect(t.isViewable, isTrue);
      expect(t.writability, TableWritability.readOnlyInverseInvalid);
      expect(
        t.scaling!.inverseFailure,
        ExpressionParseFailure.illegalCharacter,
      );
    });

    test('an inverse that disagrees is flagged and read-only', () {
      // forward doubles, "inverse" divides by three: raw 3 -> 6 -> 2.
      final t = table('<scaling expression="x*2" to_byte="x/3"/>');
      expect(t.isViewable, isTrue);
      expect(t.writability, TableWritability.inverseInconsistent);
      expect(t.scaling!.compiled!.roundTripError(3).value, -1);
    });

    test('an inverse off by exactly half a raw step is still accepted', () {
      // inverse(forward(x)) = x + 0.5 everywhere: error 0.5, the tolerance.
      expect(
        table('<scaling expression="x" to_byte="x+.5"/>').writability,
        TableWritability.writable,
      );
      // error 0.75 is over it.
      expect(
        table('<scaling expression="x" to_byte="x+.75"/>').writability,
        TableWritability.inverseInconsistent,
      );
    });

    test('the whole raw range of a wider type is sampled', () {
      // inverse(forward(x)) = x * 1.00001, so the error is x / 100000: under
      // half a step up to raw 50000 and over it at the top of uint16
      // (65535 / 100000 = 0.65535).
      const pair = '<scaling expression="x/1000" to_byte="x*1000.01"/>';
      expect(
        table(pair, type: 'uint16').writability,
        TableWritability.inverseInconsistent,
      );
      // The same pair never gets that far on a uint8 (255 / 100000).
      expect(table(pair).writability, TableWritability.writable);
      // A constant forward formula cannot be inverted at all.
      expect(
        table(
          '<scaling expression="7" to_byte="x"/>',
          type: 'uint16',
        ).writability,
        TableWritability.inverseInconsistent,
      );
    });

    test('a forward formula that fails inside the raw range is read-only', () {
      // raw 0 divides by zero.
      expect(
        table('<scaling expression="100/x" to_byte="100/x"/>').writability,
        TableWritability.inverseInconsistent,
      );
    });

    test('float32 storage uses a relative tolerance', () {
      expect(
        table(
          '<scaling expression="x*2" to_byte="x/2"/>',
          type: 'float',
        ).writability,
        TableWritability.writable,
      );
      // An offset of 0.001 raw is far more than half a float32 step at 1.0.
      expect(
        table(
          '<scaling expression="x" to_byte="x+.001"/>',
          type: 'float',
        ).writability,
        TableWritability.inverseInconsistent,
      );
    });
  });

  group('inverse sampling', () {
    test('8-bit types are sampled exhaustively', () {
      expect(inverseSamplesFor(StorageType.uint8), [
        for (var i = 0; i < 256; i++) i,
      ]);
      final int8 = inverseSamplesFor(StorageType.int8);
      expect(int8, hasLength(256));
      expect(int8.first, -128);
      expect(int8.last, 127);
    });

    test('wider types get 257 samples including both ends', () {
      final uint16 = inverseSamplesFor(StorageType.uint16);
      expect(uint16, hasLength(257));
      expect(uint16.first, 0);
      // 65535 * 128 ~/ 256 = 32767
      expect(uint16[128], 32767);
      expect(uint16.last, 65535);
      final int16 = inverseSamplesFor(StorageType.int16);
      expect(int16.first, -32768);
      expect(int16.last, 32767);
      final uint32 = inverseSamplesFor(StorageType.uint32);
      expect(uint32.first, 0);
      expect(uint32.last, 4294967295);
      final int32 = inverseSamplesFor(StorageType.int32);
      expect(int32, hasLength(257));
      expect(int32.first, -2147483648);
      expect(int32.last, 2147483647);
      expect(inverseSamplesFor(StorageType.float32), contains(0.0));
      expect(inverseSamplesFor(StorageType.float32).length, lessThan(1024));
    });

    test('tolerance is half a raw step', () {
      expect(inverseToleranceFor(StorageType.uint8, 200), 0.5);
      expect(inverseToleranceFor(StorageType.int32, -5), 0.5);
      // Half of 2^-23 is 2^-24 = 1/16777216 = 5.9604644775390625e-8.
      expect(
        inverseToleranceFor(StorageType.float32, 1),
        5.9604644775390625e-8,
      );
      expect(
        inverseToleranceFor(StorageType.float32, 0),
        5.9604644775390625e-8,
      );
      // At 1024 the step is 1024 times larger: 2^-14 = 6.103515625e-5.
      expect(inverseToleranceFor(StorageType.float32, -1024), 6.103515625e-5);
    });

    test('storage type ranges', () {
      expect(StorageType.uint8.minRaw, 0);
      expect(StorageType.uint8.maxRaw, 255);
      expect(StorageType.int8.minRaw, -128);
      expect(StorageType.int8.maxRaw, 127);
      expect(StorageType.uint16.maxRaw, 65535);
      expect(StorageType.int16.minRaw, -32768);
      expect(StorageType.int16.maxRaw, 32767);
      expect(StorageType.uint32.maxRaw, 4294967295);
      expect(StorageType.int32.minRaw, -2147483648);
      expect(StorageType.int32.maxRaw, 2147483647);
      expect(StorageType.float32.byteSize, 4);
      expect(StorageType.uint16.byteSize, 2);
    });
  });

  group('footprints', () {
    test('data and axis footprints of each table', () {
      final rom = _set(_romRaiderSet()).resolve('TTLEAF');
      final fuel = rom.table('Fuel Map')!;
      // 6 uint16 cells at 0x120; 3 uint8 at 0x80; 2 uint16 at 0x90.
      expect(fuel.dataFootprint, _iv(0x120, 12));
      expect(fuel.footprint, [_iv(0x120, 12), _iv(0x80, 3), _iv(0x90, 4)]);
      expect(rom.table('Idle')!.footprint, [_iv(0x200, 4), _iv(0x210, 4)]);
      expect(rom.table('Limiter')!.footprint, [_iv(0x300, 2)]);
      expect(
        [
          for (final f in rom.footprints)
            '${f.tableName}/${f.role.name}/${f.interval}',
        ],
        [
          'Fuel Map/data/[0x120, 0x12C)',
          'Fuel Map/xAxis/[0x80, 0x83)',
          'Fuel Map/yAxis/[0x90, 0x94)',
          'Idle/data/[0x200, 0x204)',
          'Idle/yAxis/[0x210, 0x214)',
          'Limiter/data/[0x300, 0x302)',
        ],
      );
    });

    test('every footprint is checked against the image length', () {
      final rom = _set(_romRaiderSet()).resolve('TTLEAF');
      // The last byte used is 0x301, so 0x302 bytes are enough.
      expect(rom.footprintsOutside(0x302), isEmpty);
      final short = rom.footprintsOutside(0x301);
      expect(short.map((f) => f.tableName), ['Limiter']);
      // An image ending inside the Idle axis loses that axis and Limiter.
      expect(
        [
          for (final f in rom.footprintsOutside(0x212))
            '${f.tableName}/${f.role.name}',
        ],
        ['Idle/yAxis', 'Limiter/data'],
      );
      expect(rom.footprintsOutside(0), hasLength(6));
    });

    test('overlaps between different tables are reported, not rejected', () {
      final rom = _romRaider(
        '<table type="2D" name="A" storagetype="uint8" storageaddress="100" '
        'sizex="4"><table type="X Axis" name="Shared" storagetype="uint8" '
        'storageaddress="80"/></table>'
        '<table type="2D" name="B" storagetype="uint8" storageaddress="102" '
        'sizex="4"><table type="X Axis" name="Shared" storagetype="uint8" '
        'storageaddress="80"/></table>'
        '<table type="1D" name="C" storagetype="uint8" storageaddress="200"/>',
      );
      expect(rom.notViewableTables, isEmpty);
      final report = rom.overlappingFootprints();
      expect(report.truncated, isFalse);
      expect(
        [
          for (final o in report.overlaps)
            '${o.first.tableName}/${o.first.role.name} '
                '${o.second.tableName}/${o.second.role.name} ${o.intersection}',
        ],
        [
          // The shared axis, byte for byte.
          'A/xAxis B/xAxis [0x80, 0x84)',
          // A is 0x100..0x103, B is 0x102..0x105: two shared bytes.
          'A/data B/data [0x102, 0x104)',
        ],
      );
    });

    test('a table overlapping its own axis reports the exact intersection', () {
      final rom = _romRaider(
        '<table type="2D" name="A" storagetype="uint8" storageaddress="80" '
        'sizex="4"><table type="X Axis" name="X" storagetype="uint8" '
        'storageaddress="82"/></table>',
      );
      expect(
        rom.overlappingFootprints().overlaps.single.intersection,
        _iv(0x82, 2),
      );
    });

    test('the overlap report is bounded', () {
      // 46 one-cell tables on the same byte: 46*45/2 = 1035 pairs.
      final tables = [
        for (var i = 0; i < 46; i++)
          '<table type="1D" name="T$i" storagetype="uint8" storageaddress="10"/>',
      ].join();
      final report = _romRaider(tables).overlappingFootprints();
      expect(report.truncated, isTrue);
      expect(report.overlaps, hasLength(1000));
      // 45 tables give 45*44/2 = 990 pairs, under the cap.
      final under = _romRaider(
        [
          for (var i = 0; i < 45; i++)
            '<table type="1D" name="T$i" storagetype="uint8" storageaddress="10"/>',
        ].join(),
      ).overlappingFootprints();
      expect(under.truncated, isFalse);
      expect(under.overlaps, hasLength(990));
    });
  });

  group('matchesImage', () {
    Uint8List image(int length, [int? at, String text = '']) {
      final bytes = Uint8List(length);
      if (at != null) bytes.setAll(at, ascii.encode(text));
      return bytes;
    }

    test('match needs the id string at the stated address', () {
      final rom = _set(_romRaiderSet()).resolve('TTLEAF');
      expect(
        rom.matchesImage(image(1024, 0x3F0, 'TTLEAF01')),
        ImageMatchVerdict.match,
      );
    });

    test('id mismatch', () {
      final rom = _set(_romRaiderSet()).resolve('TTLEAF');
      // Last character differs.
      expect(
        rom.matchesImage(image(1024, 0x3F0, 'TTLEAF02')),
        ImageMatchVerdict.idMismatch,
      );
      // Right text, one byte off.
      expect(
        rom.matchesImage(image(1024, 0x3F1, 'TTLEAF01')),
        ImageMatchVerdict.idMismatch,
      );
      // Case matters.
      expect(
        rom.matchesImage(image(1024, 0x3F0, 'ttleaf01')),
        ImageMatchVerdict.idMismatch,
      );
      expect(rom.matchesImage(image(1024)), ImageMatchVerdict.idMismatch);
    });

    test('size mismatch wins even when the id is present', () {
      final rom = _set(_romRaiderSet()).resolve('TTLEAF');
      expect(
        rom.matchesImage(image(1023, 0x3F0, 'TTLEAF01')),
        ImageMatchVerdict.sizeMismatch,
      );
      expect(
        rom.matchesImage(image(2048, 0x3F0, 'TTLEAF01')),
        ImageMatchVerdict.sizeMismatch,
      );
    });

    test('an equal size alone is not a match', () {
      final mid = _set(_romRaiderSet()).resolve('TTMID');
      expect(mid.identity.fileSize, 1024);
      // Same size, and the bytes even contain the definition's own id text.
      expect(
        mid.matchesImage(image(1024, 0x3F0, 'TTMID')),
        ImageMatchVerdict.notCheckable,
      );
      expect(mid.matchesImage(image(1000)), ImageMatchVerdict.sizeMismatch);
    });

    test('an id without a size is checkable on the id alone', () {
      final rom = _set({'base.xml': _ecuFlashBase, 'leaf.xml': _ecuFlashLeaf})
          .resolve('EFLEAF');
      expect(rom.identity.fileSize, isNull);
      expect(
        rom.matchesImage(image(0x2008, 0x2000, 'EFLEAF99')),
        ImageMatchVerdict.match,
      );
      // An image too short to hold the id cannot carry it.
      expect(rom.matchesImage(image(0x2007)), ImageMatchVerdict.idMismatch);
      expect(rom.matchesImage(image(16)), ImageMatchVerdict.idMismatch);
    });

    test('address without string, or string without address', () {
      final onlyAddress = _romRaider(
        '',
        romId: '<internalidaddress>10</internalidaddress>',
      );
      expect(
        onlyAddress.matchesImage(image(64)),
        ImageMatchVerdict.notCheckable,
      );
      final onlyString = _romRaider(
        '',
        romId: '<internalidstring>ABCD</internalidstring>',
      );
      expect(
        onlyString.matchesImage(image(64, 0, 'ABCD')),
        ImageMatchVerdict.notCheckable,
      );
    });

    test('hexadecimal id strings compare bytes', () {
      final rom = _romRaider(
        '',
        romId:
            '<internalidaddress>4</internalidaddress>'
            '<internalidstring>0x0102FE</internalidstring>',
      );
      final bytes = Uint8List(16)..setAll(4, [0x01, 0x02, 0xFE]);
      expect(rom.matchesImage(bytes), ImageMatchVerdict.match);
      bytes[6] = 0xFF;
      expect(rom.matchesImage(bytes), ImageMatchVerdict.idMismatch);
      // An odd number of hex digits is not comparable.
      final odd = _romRaider(
        '',
        romId:
            '<internalidaddress>4</internalidaddress>'
            '<internalidstring>0x012</internalidstring>',
      );
      expect(odd.matchesImage(Uint8List(16)), ImageMatchVerdict.notCheckable);
    });

    test('the force marker identifies nothing', () {
      final rom = _romRaider(
        '',
        romId:
            '<internalidaddress>-1</internalidaddress>'
            '<internalidstring>force</internalidstring>',
      );
      expect(rom.identity.internalIdAddress, isNull);
      expect(rom.matchesImage(image(64)), ImageMatchVerdict.notCheckable);
      final withAddress = _romRaider(
        '',
        romId:
            '<internalidaddress>0</internalidaddress>'
            '<internalidstring>FORCE</internalidstring>',
      );
      expect(
        withAddress.matchesImage(image(64, 0, 'FORCE')),
        ImageMatchVerdict.notCheckable,
      );
    });
  });
}
