import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/rom/definition/rom_definition.dart';
import 'package:torque_obd/ecu_studio/rom/definition/rom_table.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_checksum.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_image.dart';
import 'package:torque_obd/ecu_studio/rom/workspace/rom_workspace.dart';

import 'workspace/support/workspace_fixtures.dart';

// One identifying byte and two independent four-byte checksum ranges.
const _size = 128;
const _scale = '<scaling expression="x" to_byte="x"/>';
const _first = '<table type="Switch" name="cHeCkSuM fIx A" sizey="12"/>';
const _second = '<table type="Switch" name="Checksum Fix B" sizey="12"/>';
const _atFirst = '<table name="cHeCkSuM fIx A" storageaddress="40"/>';
const _atSecond = '<table name="Checksum Fix B" storageaddress="60"/>';
const _data =
    '<table type="1D" name="Left" storageaddress="13" storagetype="uint8">$_scale</table>'
    '<table type="1D" name="Right" storageaddress="23" storagetype="uint8">$_scale</table>';

ResolvedRomDefinition _definition(
  String base,
  String child,
) => DefinitionSet.parse({
  'test.xml': Uint8List.fromList(
    utf8.encode(
      '<roms><rom><romid><xmlid>BASE</xmlid><filesize>128</filesize></romid>$base</rom>'
      '<rom base="BASE"><romid><xmlid>LEAF</xmlid><internalidaddress>0</internalidaddress>'
      '<internalidstring>R</internalidstring></romid>$child</rom></roms>',
    ),
  ),
}).resolve('LEAF');

Uint8List _bytes() {
  final bytes = Uint8List(_size)..[0] = 0x52;
  final data = ByteData.sublistView(bytes);
  for (final (word, value, table) in [(0x10, 7, 0x40), (0x20, 11, 0x60)]) {
    data.setUint32(word, value);
    data.setUint32(table, word);
    data.setUint32(table + 4, word + 4);
    data.setUint32(table + 8, checksumTarget - value);
  }
  return bytes;
}

RomWorkspace _open(
  ResolvedRomDefinition rom, {
  Uint8List? bytes,
  bool reserveBoth = false,
}) {
  Map<String, Object?> region(int from, int to, String kind) => {
    'interval': {'start': from, 'length': to - from},
    'kind': kind,
  };
  return openBaseline(
    image: RomImage.fromBytes(bytes ?? _bytes()),
    definition: rom,
    withLayout: false,
    profile: fixtureProfile(
      totalSize: _size,
      regions: [
        if (reserveBoth) ...[
          region(0, 0x40, 'calibration_and_code'),
          region(0x40, 0x4c, 'checksum_table'),
          region(0x4c, 0x60, 'calibration_and_code'),
          region(0x60, 0x6c, 'checksum_table'),
          region(0x6c, _size, 'calibration_and_code'),
        ] else
          region(0, _size, 'calibration_and_code'),
      ],
    ),
  );
}

RomExportResult _export(RomWorkspace ws) =>
    ws.export(capturedAt: capturedAt, tool: fixtureTool());

void main() {
  test(
    'F1 discovers a mixed-case checksum Switch beside an ordinary Switch',
    () {
      final rom = _definition(
        _first,
        '$_atFirst$_data'
        '<table type="Switch" name="Other" sizey="4" storageaddress="30"/>',
      );
      final ws = _open(rom);
      expect(ws.table('Other')!.access.tier, TableAccessTier.unavailable);
      expect(ws.table('cHeCkSuM fIx A')!.access.isEditable, isFalse);
      expect(
        ws.editCell(table: 'Left', row: 0, column: 0, value: 9),
        isA<CellEditApplied>(),
      );
      expect(
        _export(ws),
        isA<RomExported>().having(
          (e) => e.image.readU32(0x48, Endian.big),
          'checksum',
          checksumTarget - 9,
        ),
      );
    },
  );

  test(
    'F1 exports both declared Switch tables and only the expected bytes',
    () {
      final ws = _open(
        _definition('$_first$_second', '$_atFirst$_atSecond$_data'),
        reserveBoth: true,
      );
      expect(ws.checksumLayouts.map((l) => l.tableAddress), [0x40, 0x60]);
      expect(
        ws.editCell(table: 'Right', row: 0, column: 0, value: 15),
        isA<CellEditApplied>(),
      );
      final status = ws.checksumStatus();
      expect(status.reports.map((r) => r.verdict), [
        ChecksumTableVerdict.allActiveEntriesOk,
        ChecksumTableVerdict.hasMismatch,
      ]);
      expect(status.report!.layout.tableAddress, 0x60);
      expect(
        ws.editCell(table: 'Left', row: 0, column: 0, value: 9),
        isA<CellEditApplied>(),
      );
      final out = _export(ws);
      expect(out, isA<RomExported>());
      final saved = out as RomExported;
      final expected = _bytes()
        ..[0x13] = 9
        ..[0x23] = 15;
      ByteData.sublistView(expected)
        ..setUint32(0x48, checksumTarget - 9)
        ..setUint32(0x68, checksumTarget - 15);
      expect(saved.image.bytes, expected);
      expect(saved.report.checksumEntriesChanged.map((e) => e.valueAddress), [
        0x48,
        0x68,
      ]);
      expect(saved.checksumsNotUpdated, isFalse);
      expect(ws.original.bytes, _bytes());
    },
  );

  test('F1 recomputes an explicitly addressed inherited sibling', () {
    final ws = _open(
      _definition('$_first$_second$_atSecond', '$_atFirst$_data'),
      reserveBoth: true,
    );
    expect(
      ws.editCell(table: 'Right', row: 0, column: 0, value: 15),
      isA<CellEditApplied>(),
    );
    final result = _export(ws);
    expect(result, isA<RomExported>());
    expect(
      (result as RomExported).image.readU32(0x68, Endian.big),
      checksumTarget - 15,
    );
  });

  test('F1 refuses missing, conflicting or base-only checksum layouts', () {
    for (final (base, child) in [
      (_first, '<table name="cHeCkSuM fIx A"/>'),
      (_first, _data),
      (_first.replaceFirst('/>', ' storageaddress="40"/>'), _data),
      ('$_first$_second', _atFirst),
      (
        '',
        '<table type="Switch" name="checksum fix" storageaddress="40" sizey="12"/>'
            '<table type="Switch" name="CHECKSUM FIX" storageaddress="60" sizey="12"/>',
      ),
      (_first.replaceFirst('12', '13'), _atFirst),
      (_first.replaceFirst('sizey', 'sizex'), _atFirst),
      (_first.replaceFirst('sizey', 'sizex="24" sizey'), _atFirst),
      (_first.replaceFirst('/>', ' storagetype="uint16"/>'), _atFirst),
      (_first.replaceFirst('/>', ' mask="FF"/>'), _atFirst),
      (_first.replaceFirst('Switch', 'BitwiseSwitch'), _atFirst),
    ]) {
      expect(
        _export(_open(_definition(base, child))),
        isA<RomExportRefused>().having(
          (r) => r.reason,
          'reason',
          RomExportRefusal.checksumLayoutUnconfirmed,
        ),
        reason: '$base / $child',
      );
    }
  });

  test('F1 refuses the overlap between individually valid checksum tables', () {
    final bytes = _bytes();
    // The second valid slot of A is also the first (and only) slot of B.
    bytes.setRange(0x4c, 0x58, bytes, 0x60);
    final first = _first.replaceFirst('12', '24');
    final secondAddress = _atSecond.replaceFirst('60', '4c');
    RomExportResult export(String base, String child) =>
        _export(_open(_definition(base, child), bytes: bytes));

    expect(export(first, _atFirst), isA<RomExported>());
    expect(export(_second, secondAddress), isA<RomExported>());
    expect(export('$first$_second', '$_atFirst$_atSecond'), isA<RomExported>());
    expect(
      export('$first$_second', '$_atFirst$secondAddress'),
      isA<RomExportRefused>().having(
        (r) => r.reason,
        'reason',
        RomExportRefusal.checksumLayoutUnconfirmed,
      ),
    );
  });

  test('F1 a 2D Checksum Fix requires uint8 storage', () {
    // Every spelling describes the same 12 physical bytes of a valid slot.
    RomExportResult withStorage(String type, int cells) {
      final rom = _definition(
        '',
        '<table type="2D" name="Checksum Fix" storageaddress="40" '
            'storagetype="$type" endian="big" sizey="$cells"/>',
      );
      return _export(_open(rom));
    }

    expect(withStorage('uint8', 12), isA<RomExported>());
    for (final (type, cells) in [
      ('uint16', 6),
      ('uint32', 3),
      ('int8', 12),
      ('int16', 6),
      ('int32', 3),
      ('float', 3),
    ]) {
      expect(
        withStorage(type, cells),
        isA<RomExportRefused>().having(
          (r) => r.reason,
          'reason',
          RomExportRefusal.checksumLayoutUnconfirmed,
        ),
        reason: type,
      );
    }
  });

  test('F1 refuses a valid sum over a sibling checksum table and a corrupt second baseline', () {
    final rom = _definition('$_first$_second', '$_atFirst$_atSecond$_data');
    final cross = _bytes();
    ByteData.sublistView(cross)
      ..setUint32(0x40, 0x60)
      ..setUint32(0x44, 0x64)
      ..setUint32(0x48, checksumTarget - 0x20);
    for (final bytes in [cross, _bytes()..[0x6b] ^= 1]) {
      final ws = _open(rom, bytes: bytes);
      final before = ws.checksumStatus().report!;
      expect(
        before.verdict,
        identical(bytes, cross)
            ? ChecksumTableVerdict.hasUncomputableEntry
            : ChecksumTableVerdict.hasMismatch,
      );
      expect(
        ws.editCell(table: 'Left', row: 0, column: 0, value: 8),
        isA<CellEditApplied>(),
      );
      expect(
        _export(ws),
        isA<RomExportRefused>().having(
          (r) => r.reason,
          'reason',
          RomExportRefusal.checksumEntryNotComputable,
        ),
      );
      expect(ws.original.bytes, bytes);
    }
  });

  test('F2 reads and patches mixed beforeram tables only at zero RAM offset', () {
    final rom = _definition(
      '<table type="1D" name="Early" beforeram="true" storagetype="uint8">$_scale</table>',
      '<table name="Early" storageaddress="13"/>$_data',
    );
    for (final name in ['Early', 'Right']) {
      final t = rom.table(name)!;
      final address = t.storageAddress!;
      final full = _bytes();
      expect(
        decodeTable(t, ByteData.sublistView(full)).cells.single.raw,
        full[address],
      );
      const changes = [CellChange(x: 0, y: 0, value: 5)];
      expect(
        TableEdit.build(t, changes, image: full).patches.single.address,
        address,
      );
      for (final length in [_size - 4, _size + 4]) {
        final shifted = Uint8List(length)..[0] = 0x52;
        expect(
          () => decodeTable(t, ByteData.sublistView(shifted)),
          throwsA(isA<TableDecodeException>()),
        );
        expect(
          () => TableEdit.build(t, changes, image: shifted),
          throwsA(isA<TableEncodeException>()),
        );
      }
    }
    final invalid = _definition(
      '<table type="1D" name="Bad" beforeram="maybe" storagetype="uint8"/>',
      _data,
    );
    expect(invalid.table('Right')!.resolution, TableResolution.unresolved);
  });

  test('F5a a child X or Y address updates the one inherited 2D axis', () {
    for (final (baseRole, leafRole) in [
      ('X Axis', 'X Axis'),
      ('X Axis', 'Y Axis'),
      ('Y Axis', 'X Axis'),
      ('Y Axis', 'Y Axis'),
    ]) {
      final t = _definition(
        '<table type="2D" name="Row" storagetype="uint8" sizey="2">'
            '<table type="$baseRole" name="Axis" storageaddress="22" '
            'storagetype="uint8">$_scale</table></table>',
        '<table name="Row" storageaddress="30"><table type="$leafRole" storageaddress="12"/></table>',
      ).table('Row')!;
      final row = decodeTable(t, ByteData.sublistView(_bytes()));
      final axis = [row.xAxis, row.yAxis].nonNulls.single;
      expect(axis.definition.name, 'Axis');
      expect(axis.definition.storageAddress, 0x12);
      expect(axis.values.map((c) => c.value), [0, 7]);
    }
    final twoAxes = _definition(
      '',
      '<table type="2D" name="Row" storageaddress="30" '
          'sizey="2" storagetype="uint8"><table type="X Axis" storagetype="uint8" storageaddress="12"/>'
          '<table type="Y Axis" storagetype="uint8" storageaddress="22"/></table>',
    ).table('Row')!;
    expect(
      twoAxes.issues,
      contains(const TableIssue(TableIssueCode.unexpectedAxis)),
    );
  });

  for (final role in ['X Axis', 'Y Axis']) {
    test('GM-3 refuses two $role siblings with different addresses', () {
      const row = '<table type="2D" name="Row" storageaddress="30" '
          'sizey="2" storagetype="uint8">';
      final first = '<table type="$role" name="First" storagetype="uint8" '
          'storageaddress="12"/>';
      final second = '<table type="$role" name="Second" storagetype="uint8" '
          'storageaddress="22"/>';
      for (final (base, child) in [
        ('', '$row$first$second</table>'),
        ('', '$row$first${second.replaceFirst('Second', 'First')}</table>'),
        ('$row$first</table>', '<table name="Row">$first$second</table>'),
        ('$row$first$second</table>', '<table name="Row">$second</table>'),
      ]) {
        final rom = _definition(base, child);
        final table = rom.table('Row')!;
        expect(
          table.issues,
          contains(const TableIssue(TableIssueCode.unexpectedAxis)),
        );
        expect(table.resolution, TableResolution.invalid);
        expect(
          _open(rom).table('Row')!.access.tier,
          TableAccessTier.unavailable,
        );
      }
    });
  }

  test(
    'F5b the later 2D size replaces a count spelled on the other dimension',
    () {
      for (final (baseAttr, leafAttr) in [
        ('sizex', 'sizey'),
        ('sizey', 'sizex'),
      ]) {
        final t = _definition(
          '<table type="2D" name="Row" storagetype="uint8" $baseAttr="2"/>',
          '<table name="Row" storageaddress="11" $leafAttr="3"/>',
        ).table('Row')!;
        expect(
          decodeTable(
            t,
            ByteData.sublistView(_bytes()),
          ).cells.map((c) => c.raw),
          [0, 0, 7],
        );
      }
    },
  );

  test(
    'F5c a resized 2D table retains its inherited static axis until redeclared',
    () {
      final t = _definition(
        '<table type="2D" name="Row" storagetype="uint8" sizey="3">'
            '<table type="Static Y Axis" sizey="3"><data>Low</data><data>Mid</data><data>High</data></table></table>',
        '<table name="Row" storageaddress="12" sizey="2"/>',
      ).table('Row')!;
      final row = decodeTable(t, ByteData.sublistView(_bytes()));
      expect(row.cells.map((c) => c.raw), [0, 7]);
      expect(row.yAxis!.labels, ['Low', 'Mid', 'High']);
    },
  );

  test('F5c a redeclared numeric 2D axis takes the current parent count', () {
    final t = _definition(
      '<table type="2D" name="Row" storagetype="uint8" sizey="3">'
          '<table type="Y Axis" name="Axis" storagetype="uint8" sizey="3"/></table>',
      '<table name="Row" storageaddress="30" sizey="2"><table type="Y Axis" storageaddress="12"/></table>',
    ).table('Row')!;
    final row = decodeTable(t, ByteData.sublistView(_bytes()));
    expect(row.yAxis!.values.map((c) => c.raw), [0, 7]);
  });
}
