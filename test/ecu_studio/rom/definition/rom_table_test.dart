library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/core/address_interval.dart';
import 'package:torque_obd/ecu_studio/rom/definition/rom_definition.dart';
import 'package:torque_obd/ecu_studio/rom/definition/rom_table.dart';
import 'package:torque_obd/ecu_studio/rom/definition/scaling_expression.dart';

// Definitions and image bytes below are synthetic and written by hand for
// these tests.

ResolvedRomDefinition _rom(
  String tables, {
  String romId = '',
  bool automaticRamOffset = false,
}) => DefinitionSet.parse({
  'one.xml': Uint8List.fromList(
    utf8.encode(
      '<roms><rom><romid><xmlid>ONE</xmlid><internalidaddress>0</internalidaddress><internalidstring>0x00</internalidstring>'
      '${automaticRamOffset ? '' : '<noramoffset/>'}$romId</romid>$tables</rom>'
      '</roms>',
    ),
  ),
}).resolve('ONE');

/// A RomRaider-style table named T.
TableDefinition _table(String attributes, [String children = '']) =>
    _rom('<table name="T" $attributes>$children</table>').table('T')!;

/// A one-row table of [count] cells at address 0x10.
TableDefinition _row(
  String storageType,
  int count, {
  String? endian,
  String scaling = '',
}) => _table(
  'type="2D" storagetype="$storageType" storageaddress="10" sizex="$count"'
  '${endian == null ? '' : ' endian="$endian"'}',
  scaling,
);

/// An image of [length] zero bytes with [bytes] written at the given
/// offsets.
ByteData _image(int length, Map<int, List<int>> bytes) {
  final data = Uint8List(length);
  bytes.forEach((offset, values) => data.setAll(offset, values));
  return ByteData.sublistView(data);
}

List<num> _raw(String storageType, List<int> bytes, {String? endian}) {
  final size = switch (storageType) {
    'uint8' || 'int8' => 1,
    'uint16' || 'int16' => 2,
    _ => 4,
  };
  final table = _row(storageType, bytes.length ~/ size, endian: endian);
  final decoded = decodeTable(
    table,
    _image(0x10 + bytes.length, {0x10: bytes}),
  );
  return [for (final cell in decoded.cells) cell.raw];
}

Matcher _decodeRefused(TableDecodeFailure reason) => throwsA(
  isA<TableDecodeException>().having((e) => e.reason, 'reason', reason),
);

Matcher _encodeRefused(TableEncodeFailure reason) => throwsA(
  isA<TableEncodeException>().having((e) => e.reason, 'reason', reason),
);

const String _identity = '<scaling expression="x" to_byte="x"/>';

// Byte zero identifies the synthetic image in _rom.
TableEdit _edit(TableDefinition table, List<CellChange> changes) =>
    TableEdit.build(table, changes, image: Uint8List(256));

void main() {
  test('round 2 D1 a float inverse mapping 2 to zero refuses before returning bytes', () {
    final t = _row(
      'float',
      1,
      scaling:
          '<scaling expression="x" to_byte="x-x*1e-9/((x-2)*(x-2)+1e-9)"/>',
    );
    expect(t.writability, TableWritability.writable);
    expect(
      () => encodeCell(t, 2),
      _encodeRefused(TableEncodeFailure.inverseFailed),
    );
  });
  test(
    'round 2 D1 validates the decoded bytes at the declared decimal precision',
    () {
      final t = _row(
        'uint8',
        1,
        scaling: '<scaling expression="x" to_byte="x" format="0.00"/>',
      );
      expect(encodeCell(t, 2.004).bytes, [2]);
      expect(
        () => encodeCell(t, 2.02),
        _encodeRefused(TableEncodeFailure.inverseFailed),
      );
    },
  );
  test('explicit printf precision checks stored float32 bytes and unknown formats require an exact value', () {
    final precise = _row(
      'float',
      1,
      scaling: '<scaling expression="x" to_byte="x" format="%.9f"/>',
    );
    expect(encodeCell(precise, 1.5).bytes, [0x3F, 0xC0, 0, 0]);
    expect(
      () => encodeCell(precise, 11.7),
      _encodeRefused(TableEncodeFailure.inverseFailed),
    );
    final unknown = _row(
      'uint8',
      1,
      scaling: '<scaling expression="x" to_byte="x" format="0.0E0"/>',
    );
    expect(encodeCell(unknown, 2).bytes, [2]);
    expect(
      () => encodeCell(unknown, 2.4),
      _encodeRefused(TableEncodeFailure.inverseFailed),
    );
  });

  test('round 2 N4 rounds the unrounded reciprocal inverse in raw space', () {
    final t = _rom(
      '<table type="1D" name="T" storagetype="uint8" storageaddress="10">'
      '<scaling expression="1/(x+1)" to_byte="1/x-1"/></table>',
      romId: '<filesize>32</filesize>',
      automaticRamOffset: true,
    ).table('T')!;
    expect(t.writability, TableWritability.writable);
    expect(encodeCell(t, .41).bytes, [1]);
  });
  test(
    'round 2 D2 standalone axes overlapping writable data disable both owners',
    () {
      for (final (axis, size) in [('X Axis', 'sizex'), ('Y Axis', 'sizey')]) {
        final rom = _rom(
          '<table type="1D" name="D" storagetype="uint8" storageaddress="30">'
          '$_identity</table><table type="$axis" name="A" storagetype="uint8" '
          'storageaddress="2F" $size="2">$_identity</table>',
        );
        for (final name in ['D', 'A']) {
          final t = rom.table(name)!;
          expect(
            t.issues.map((issue) => issue.code),
            contains(TableIssueCode.dataOverlapsAxis),
          );
          expect(
            () => _edit(t, const [CellChange(x: 0, y: 0, value: 7)]),
            _encodeRefused(TableEncodeFailure.notViewable),
          );
        }
      }
    },
  );
  test('round 2 D2 fileSize translates a cell at 0x30 into file byte 0x10', () {
    final t = _rom(
      '<table type="1D" name="T" storagetype="uint8" storageaddress="30">'
      '$_identity</table>',
      romId: '<fileSize>96</fileSize>',
      automaticRamOffset: true,
    ).table('T')!;
    final bytes = Uint8List(64)
      ..[0x10] = 11
      ..[0x30] = 123;
    expect(decodeTable(t, ByteData.sublistView(bytes)).cells.single.raw, 11);
    expect(
      TableEdit.build(t, const [
        CellChange(x: 0, y: 0, value: 7),
      ], image: bytes).patches.single.address,
      0x10,
    );
  });
  test('RomRaider maps axes with the data and honors explicit zero offsets', () {
    const tables =
        '<table type="2D" name="D" storagetype="uint8" storageaddress="30" sizex="2">'
        '$_identity<table type="X Axis" name="A" storagetype="uint8" storageaddress="38">'
        '$_identity</table></table>';
    final bytes = Uint8List(64)
      ..[0x10] = 7
      ..[0x18] = 9
      ..[0x30] = 17
      ..[0x38] = 19;
    for (final (marker, d, a) in [
      ('', 0x10, 0x18),
      ('<noRamOffset/>', 0x30, 0x38),
      ('<OFFSET>0</OFFSET>', 0x30, 0x38),
    ]) {
      final t = _rom(
        tables,
        romId: '<FILESIZE>96b</FILESIZE>$marker',
        automaticRamOffset: true,
      ).table('D')!;
      final decoded = decodeTable(t, ByteData.sublistView(bytes));
      expect(decoded.cells.first.raw, bytes[d]);
      expect(decoded.xAxis!.values.first.raw, bytes[a]);
      expect(
        TableEdit.build(t.xAxis!, const [
          CellChange(x: 1, y: 0, value: 1),
        ], image: bytes).patches.single.address,
        a + 1,
      );
    }
    final unresolved = _rom(
      tables,
      romId: '<fileSize>96</fileSize><OFFSET>20</OFFSET>',
      automaticRamOffset: true,
    ).table('D')!;
    expect(unresolved.resolution, TableResolution.unresolved);
    expect(unresolved.xAxis!.resolution, TableResolution.unresolved);
  });

  test('the ID of a ByteData subview is checked within the view', () {
    final t = _row('uint8', 1, scaling: _identity);
    final backing = Uint8List(64)..[8] = 1;
    expect(
      () => decodeTable(t, ByteData.sublistView(backing, 8, 40)),
      _decodeRefused(TableDecodeFailure.notViewable),
    );
    backing[0] = 1;
    backing[8] = 0;
    backing[24] = 123;
    expect(
      decodeTable(t, ByteData.sublistView(backing, 8, 40)).cells.single.raw,
      123,
    );
  });

  test('a missing RomRaider file size cannot imply direct file addressing', () {
    final t = _rom(
      '<table name="T" type="1D" storageaddress="10" storagetype="uint8">$_identity</table>',
      automaticRamOffset: true,
    ).table('T')!;
    final bytes = Uint8List(32)..[16] = 123;
    expect(
      () => decodeTable(t, ByteData.sublistView(bytes)),
      _decodeRefused(TableDecodeFailure.outOfBounds),
    );
    expect(
      () => TableEdit.build(t, const [
        CellChange(x: 0, y: 0, value: 7),
      ], image: bytes),
      _encodeRefused(TableEncodeFailure.imageMismatch),
    );
  });

  test('round 2 D2 a same-size image with another ID cannot decode 123', () {
    final t = _row('uint8', 1, scaling: _identity);
    final data = _image(32, {
      0: [1],
      16: [123],
    });
    expect(
      () => decodeTable(t, data),
      _decodeRefused(TableDecodeFailure.notViewable),
    );
  });

  test('patches require a matching internal ID, image size and axis bounds', () {
    final t = _rom(
      '<table type="1D" name="T" storagetype="uint8" storageaddress="10">'
      '$_identity</table>',
      romId: '<filesize>64</filesize>',
      automaticRamOffset: true,
    ).table('T')!;
    const change = [CellChange(x: 0, y: 0, value: 7)];
    expect(
      () => TableEdit.build(t, change, image: Uint8List(64)..[0] = 1),
      _encodeRefused(TableEncodeFailure.imageMismatch),
    );
    expect(
      () => TableEdit.build(t, change, image: Uint8List(32)),
      _encodeRefused(TableEncodeFailure.imageMismatch),
    );
    expect(
      () => decodeTable(t, ByteData(32)),
      _decodeRefused(TableDecodeFailure.outOfBounds),
    );
    final axisOutside = _table(
      'type="2D" storagetype="uint8" storageaddress="10" sizex="2"',
      '$_identity<table type="X Axis" name="X" storagetype="uint8" storageaddress="80"/>',
    );
    expect(
      () => TableEdit.build(axisOutside, change, image: Uint8List(64)),
      _encodeRefused(TableEncodeFailure.imageMismatch),
    );
  });
  group('decode: storage type and byte order', () {
    test('uint8 and int8, including the sign bit', () {
      const bytes = [0x00, 0x7F, 0x80, 0xFF];
      expect(_raw('uint8', bytes), [0, 127, 128, 255]);
      // 0x80 is -128 and 0xFF is -1 in two's complement.
      expect(_raw('int8', bytes), [0, 127, -128, -1]);
    });

    test('uint16 and int16, both byte orders', () {
      const bytes = [0x80, 0x00, 0x12, 0x34, 0xFF, 0xFF];
      // Big-endian words: 0x8000, 0x1234, 0xFFFF.
      expect(_raw('uint16', bytes, endian: 'big'), [32768, 4660, 65535]);
      expect(_raw('int16', bytes, endian: 'big'), [-32768, 4660, -1]);
      // Little-endian words: 0x0080, 0x3412, 0xFFFF.
      expect(_raw('uint16', bytes, endian: 'little'), [128, 13330, 65535]);
      expect(_raw('int16', bytes, endian: 'little'), [128, 13330, -1]);
      // The sign bit in little-endian order.
      expect(_raw('int16', [0x00, 0x80], endian: 'little'), [-32768]);
    });

    test('uint32 and int32, both byte orders', () {
      const bytes = [
        0xFF, 0xFF, 0xFF, 0xFF, //
        0x80, 0x00, 0x00, 0x00,
        0x12, 0x34, 0x56, 0x78,
      ];
      // Big-endian: 0xFFFFFFFF, 0x80000000, 0x12345678 = 305419896.
      expect(_raw('uint32', bytes, endian: 'big'), [
        4294967295,
        2147483648,
        305419896,
      ]);
      expect(_raw('int32', bytes, endian: 'big'), [-1, -2147483648, 305419896]);
      // Little-endian: 0xFFFFFFFF, 0x00000080, 0x78563412 = 2018915346.
      expect(_raw('uint32', bytes, endian: 'little'), [
        4294967295,
        128,
        2018915346,
      ]);
      expect(_raw('int32', bytes, endian: 'little'), [-1, 128, 2018915346]);
      expect(_raw('int32', [0x00, 0x00, 0x00, 0x80], endian: 'little'), [
        -2147483648,
      ]);
      expect(_raw('uint32', [0x00, 0x00, 0x00, 0x80], endian: 'little'), [
        2147483648,
      ]);
    });

    test('integer raw values are ints, float raw values are doubles', () {
      expect(_raw('uint32', [0, 0, 0, 1], endian: 'big').single, isA<int>());
      expect(_raw('float', [0, 0, 0, 0]).single, isA<double>());
    });

    test('float32 is read big-endian', () {
      // IEEE 754 single precision: 0x3FC00000 = 1.5, 0xC0000000 = -2.0.
      // 0x413B3333: exponent 130 (2^3), fraction 0x3B3333 / 2^23, i.e.
      // 8 * (1 + 3879731 / 8388608) = 11.6999998..., the float nearest 11.7.
      // tuneforge@2c384000 crates/tuneforge-rom/src/decode.rs:63-65 names
      // the same four bytes as 11.7.
      const bytes = [
        0x3F, 0xC0, 0x00, 0x00, //
        0xC0, 0x00, 0x00, 0x00,
        0x41, 0x3B, 0x33, 0x33,
      ];
      final values = _raw('float', bytes);
      expect(values[0], 1.5);
      expect(values[1], -2.0);
      expect(values[2], closeTo(11.7, 1e-6));
    });

    test('float32 stays big-endian when the table declares little', () {
      // All three upstream readers ignore the declared byte order for
      // floats (RomRaider@9ee89f86 xml/RomAttributeParser.java:271-286,
      // tuneforge@2c384000 crates/tuneforge-rom/src/decode.rs:61-70,
      // FastECU@7361fafc file_actions.cpp:2086-2094).
      expect(_raw('float', [0x3F, 0xC0, 0x00, 0x00], endian: 'little'), [1.5]);
      expect(_raw('float', [0x3F, 0xC0, 0x00, 0x00], endian: 'big'), [1.5]);
    });

    test('a memmodel endian switches floats and integers to it', () {
      final rom = _rom(
        '<table type="1D" name="F" storagetype="float" storageaddress="10"/>'
        '<table type="1D" name="I" storagetype="uint16" endian="big" '
        'storageaddress="14"/>',
        romId: '<memmodel endian="little">TESTMEM</memmodel>',
      );
      final image = _image(0x16, {
        0x10: [0x00, 0x00, 0xC0, 0x3F],
        0x14: [0x34, 0x12],
      });
      // 0x3FC00000 = 1.5 stored low byte first; 0x1234 = 4660 likewise.
      expect(decodeTable(rom.table('F')!, image).cells.single.raw, 1.5);
      expect(decodeTable(rom.table('I')!, image).cells.single.raw, 4660);
    });

    test('a float cell holding NaN has a raw NaN and no value', () {
      final table = _row('float', 2, scaling: _identity);
      final decoded = decodeTable(
        table,
        _image(0x18, {
          // 0x7FC00000 is a quiet NaN, 0x7F800000 is +infinity.
          0x10: [0x7F, 0xC0, 0x00, 0x00, 0x7F, 0x80, 0x00, 0x00],
        }),
      );
      expect(decoded.cells[0].raw.isNaN, isTrue);
      expect(decoded.cells[0].value, isNull);
      expect(decoded.cells[0].failure, ScalingEvalFailure.nonFiniteInput);
      expect(decoded.cells[1].raw, double.infinity);
      expect(decoded.cells[1].value, isNull);
      expect(decoded.cells[1].failure, ScalingEvalFailure.nonFiniteInput);
    });
  });

  group('decode: cell order', () {
    // RomRaider@9ee89f86 maps/Table3D.java:186-212 and FastECU@7361fafc
    // calibration_maps.cpp:467-485: rows are stored one after another.
    const threeByTwo =
        'type="3D" storagetype="uint8" storageaddress="20" sizex="3" sizey="2"';
    const axes =
        '<table type="X Axis" name="X" storagetype="uint8" '
        'storageaddress="10"><scaling expression="x*10" to_byte="x/10"/>'
        '</table>'
        '<table type="Y Axis" name="Y" storagetype="uint16" endian="big" '
        'storageaddress="14"><scaling expression="x*100" to_byte="x/100"/>'
        '</table>';

    test('an asymmetric table three wide and two high', () {
      final table = _table(threeByTwo, '$_identity$axes');
      final decoded = decodeTable(
        table,
        _image(0x26, {
          0x10: [1, 2, 3],
          0x14: [0x00, 0x05, 0x00, 0x09],
          0x20: [11, 12, 13, 21, 22, 23],
        }),
      );
      expect(decoded.sizeX, 3);
      expect(decoded.sizeY, 2);
      expect([for (final c in decoded.cells) c.raw], [11, 12, 13, 21, 22, 23]);
      // First row runs along X.
      expect(decoded.cellAt(0, 0).raw, 11);
      expect(decoded.cellAt(1, 0).raw, 12);
      expect(decoded.cellAt(2, 0).raw, 13);
      // Second row. A transposed reader would return 12 for (0, 1).
      expect(decoded.cellAt(0, 1).raw, 21);
      expect(decoded.cellAt(1, 1).raw, 22);
      expect(decoded.cellAt(2, 1).raw, 23);
      expect(() => decoded.cellAt(3, 0), throwsRangeError);
      expect(() => decoded.cellAt(0, 2), throwsRangeError);
      expect(() => decoded.cellAt(-1, 0), throwsRangeError);

      // Axis values: raw 1,2,3 times 10; raw 5,9 times 100.
      expect(decoded.xAxis!.length, 3);
      expect([for (final c in decoded.xAxis!.values) c.value], [10, 20, 30]);
      expect(decoded.yAxis!.length, 2);
      expect([for (final c in decoded.yAxis!.values) c.value], [500, 900]);
    });

    test('the mirror shape, two wide and three high', () {
      final table = _table(
        'type="3D" storagetype="uint8" storageaddress="20" sizex="2" sizey="3"',
      );
      final decoded = decodeTable(
        table,
        _image(0x26, {
          0x20: [11, 12, 21, 22, 31, 32],
        }),
      );
      expect(decoded.cellAt(1, 0).raw, 12);
      expect(decoded.cellAt(0, 1).raw, 21);
      expect(decoded.cellAt(1, 2).raw, 32);
      expect(() => decoded.cellAt(2, 0), throwsRangeError);
    });

    test('an EcuFlash table uses the same order', () {
      final rom = DefinitionSet.parse({
        'one.xml': Uint8List.fromList(
          utf8.encode(
            '<rom><romid><xmlid>ONE</xmlid><internalidaddress>0</internalidaddress><internalidstring>0x00</internalidstring></romid>'
            '<scaling name="S" toexpr="x" frexpr="x" storagetype="uint8"/>'
            '<table name="T" type="3D" address="20" scaling="S">'
            '<table name="X" type="X Axis" elements="3" address="10" '
            'scaling="S"/>'
            '<table name="Y" type="Y Axis" elements="2" address="14" '
            'scaling="S"/></table></rom>',
          ),
        ),
      }).resolve('ONE');
      final decoded = decodeTable(
        rom.table('T')!,
        _image(0x26, {
          0x20: [11, 12, 13, 21, 22, 23],
        }),
      );
      expect(decoded.cellAt(2, 0).raw, 13);
      expect(decoded.cellAt(0, 1).raw, 21);
    });

    test('a static axis decodes to its labels', () {
      final table = _table(
        'type="2D" storagetype="uint8" storageaddress="20" sizey="2"',
        '<table type="Static Y Axis" name="Mode"><data>Low</data>'
            '<data>High</data></table>',
      );
      final decoded = decodeTable(
        table,
        _image(0x22, {
          0x20: [7, 9],
        }),
      );
      expect(decoded.yAxis!.labels, ['Low', 'High']);
      expect(decoded.yAxis!.values, isEmpty);
      expect(decoded.yAxis!.length, 2);
      expect(decoded.cellAt(0, 1).raw, 9);
    });
  });

  group('decode: scaling', () {
    test('engineering values', () {
      final table = _row(
        'uint16',
        2,
        endian: 'big',
        scaling: '<scaling expression="x*.01" to_byte="x/.01"/>',
      );
      // 0x05BE = 1470 -> 14.70; 0x0064 = 100 -> 1.00
      final decoded = decodeTable(
        table,
        _image(0x14, {
          0x10: [0x05, 0xBE, 0x00, 0x64],
        }),
      );
      expect(decoded.cells[0].raw, 1470);
      expect(decoded.cells[0].value, closeTo(14.7, 1e-9));
      expect(decoded.cells[0].failure, isNull);
      expect(decoded.cells[1].value, closeTo(1.0, 1e-9));
    });

    test('a cell whose formula fails has a raw value and a reason', () {
      final table = _row('uint8', 3, scaling: '<scaling expression="100/x"/>');
      final decoded = decodeTable(
        table,
        _image(0x13, {
          0x10: [4, 0, 50],
        }),
      );
      // 100/4 = 25, 100/0 fails, 100/50 = 2.
      expect(decoded.cells[0].value, 25);
      expect(decoded.cells[1].raw, 0);
      expect(decoded.cells[1].value, isNull);
      expect(decoded.cells[1].failure, ScalingEvalFailure.divisionByZero);
      expect(decoded.cells[2].value, 2);
    });

    test('a table without scaling shows raw values only', () {
      final decoded = decodeTable(
        _row('uint8', 1),
        _image(0x11, {
          0x10: [200],
        }),
      );
      expect(decoded.cells.single.raw, 200);
      expect(decoded.cells.single.value, isNull);
      expect(decoded.cells.single.failure, ScalingEvalFailure.noScaling);
    });
  });

  group('decode: refusals', () {
    test('every read is bounds-checked against the image', () {
      // Three uint16 cells at 0x10 need bytes 0x10..0x15.
      final table = _row('uint16', 3, endian: 'big');
      expect(decodeTable(table, _image(0x16, {})).cells, hasLength(3));
      expect(
        () => decodeTable(table, _image(0x15, {})),
        throwsA(
          isA<TableDecodeException>()
              .having((e) => e.reason, 'reason', TableDecodeFailure.outOfBounds)
              // The third cell is the one that does not fit.
              .having((e) => e.address, 'address', 0x14)
              .having((e) => e.tableName, 'tableName', 'T'),
        ),
      );
      expect(
        () => decodeTable(table, _image(0x10, {})),
        throwsA(
          isA<TableDecodeException>().having((e) => e.address, 'address', 0x10),
        ),
      );
      expect(
        () => decodeTable(table, _image(0, {})),
        _decodeRefused(TableDecodeFailure.notViewable),
      );
    });

    test('the bound is the view passed in, not its backing buffer', () {
      final table = _row('uint8', 4);
      final backing = Uint8List(64);
      // Only the first 0x12 bytes are the image; the table needs 0x14.
      expect(
        () => decodeTable(table, ByteData.sublistView(backing, 0, 0x12)),
        _decodeRefused(TableDecodeFailure.outOfBounds),
      );
      // A view that starts later is addressed from its own start.
      backing.setAll(8 + 0x10, [9, 8, 7, 6]);
      final shifted = decodeTable(
        table,
        ByteData.sublistView(backing, 8, 8 + 0x14),
      );
      expect([for (final c in shifted.cells) c.raw], [9, 8, 7, 6]);
    });

    test('an axis outside the image fails the whole table', () {
      final table = _table(
        'type="2D" storagetype="uint8" storageaddress="10" sizex="2"',
        '<table type="X Axis" name="X" storagetype="uint8" '
            'storageaddress="40"/>',
      );
      expect(
        () => decodeTable(table, _image(0x41, {})),
        throwsA(
          isA<TableDecodeException>()
              .having((e) => e.tableName, 'tableName', 'X')
              .having((e) => e.address, 'address', 0x41),
        ),
      );
      expect(decodeTable(table, _image(0x42, {})).xAxis!.values, hasLength(2));
    });

    test('tables that are not viewable are not decoded', () {
      final image = _image(0x100, {});
      for (final table in [
        // unresolved: no address
        _table('type="1D" storagetype="uint8"'),
        // unresolved: no byte order
        _table('type="1D" storagetype="uint16" storageaddress="10"'),
        // unsupported: layout modifier
        _table(
          'type="3D" storagetype="uint8" storageaddress="10" sizex="2" '
          'sizey="2" swapxy="true"',
        ),
        // unsupported: storage type
        _table('type="1D" storagetype="movi20" storageaddress="10"'),
        // invalid: unknown type
        _table('type="9D" storagetype="uint8" storageaddress="10"'),
      ]) {
        expect(table.isViewable, isFalse);
        expect(
          () => decodeTable(table, image),
          _decodeRefused(TableDecodeFailure.notViewable),
        );
        expect(
          () => encodeCell(table, 1),
          _encodeRefused(TableEncodeFailure.notViewable),
        );
        expect(
          () => _edit(table, const []),
          _encodeRefused(TableEncodeFailure.notViewable),
        );
      }
    });
  });

  group('encode: rounding and bytes', () {
    test('a biased float inverse near zero makes the table read-only', () {
      for (final bias in ['1e-8', '1e-60']) {
        final t = _row(
          'float',
          1,
          scaling: '<scaling expression="x" to_byte="x+$bias"/>',
        );
        expect(t.writability, TableWritability.inverseInconsistent);
        expect(
          () => encodeCell(t, 0),
          _encodeRefused(TableEncodeFailure.readOnly),
        );
      }
    });
    test(
      'decode the edited value even when the inverse passes every sample',
      () {
        // At 2 the extra term is 20. Of 22 and its two adjacent float32
        // values the lower neighbor is strictly closer to 2.
        final table = _row(
          'float',
          1,
          scaling:
              '<scaling expression="x" to_byte="x+1e-8*x/((x-2)*(x-2)+1e-9)"/>',
        );
        expect(table.writability, TableWritability.writable);
        expect(encodeCell(table, 1).raw, 1);
        expect(
          () => encodeCell(table, 2),
          _encodeRefused(TableEncodeFailure.inverseFailed),
        );
      },
    );

    test('a nonzero engineering value that narrows to zero is refused', () {
      final t = _row('float', 1, scaling: _identity);
      expect(
        () => encodeCell(t, 1e-49),
        _encodeRefused(TableEncodeFailure.outsideStorageRange),
      );
    });
    test('goes through the inverse expression', () {
      final table = _row(
        'uint8',
        1,
        scaling: '<scaling expression="x*2" to_byte="x/2"/>',
      );
      // 10 / 2 = 5
      final encoded = encodeCell(table, 10);
      expect(encoded.raw, 5);
      expect(encoded.raw, isA<int>());
      expect(encoded.bytes, [5]);
    });

    test('half-way values round toward positive infinity', () {
      // Java Math.round, as RomRaider@9ee89f86 maps/DataCell.java:448 uses:
      // 2.5 -> 3 and -2.5 -> -2 (not -3, which Rust's and Dart's round give).
      final table = _row('int8', 1, scaling: _identity);
      expect(encodeCell(table, 2.5).raw, 3);
      expect(encodeCell(table, -2.5).raw, -2);
      expect(encodeCell(table, 2.4).raw, 2);
      expect(encodeCell(table, 2.6).raw, 3);
      expect(encodeCell(table, -2.4).raw, -2);
      expect(encodeCell(table, -2.6).raw, -3);
      expect(encodeCell(table, 0.49999999999999994).raw, 0);
      expect(encodeCell(table, -0.5000000000000001).raw, -1);
      expect(encodeCell(table, 0.5).raw, 1);
      expect(encodeCell(table, -0.5).raw, 0);
      expect(encodeCell(table, -2.5).bytes, [0xFE]);
    });

    test('bytes for every integer type and byte order', () {
      EncodedCell encode(String type, String endian, double value) =>
          encodeCell(_row(type, 1, endian: endian, scaling: _identity), value);
      // 4660 = 0x1234
      expect(encode('uint16', 'big', 4660).bytes, [0x12, 0x34]);
      expect(encode('uint16', 'little', 4660).bytes, [0x34, 0x12]);
      // -2 = 0xFFFE
      expect(encode('int16', 'big', -2).bytes, [0xFF, 0xFE]);
      expect(encode('int16', 'little', -2).bytes, [0xFE, 0xFF]);
      // 305419896 = 0x12345678
      expect(encode('uint32', 'big', 305419896).bytes, [
        0x12,
        0x34,
        0x56,
        0x78,
      ]);
      expect(encode('uint32', 'little', 305419896).bytes, [
        0x78,
        0x56,
        0x34,
        0x12,
      ]);
      // -2147483648 = 0x80000000
      expect(encode('int32', 'big', -2147483648).bytes, [0x80, 0, 0, 0]);
      expect(encode('int32', 'little', -1).bytes, [0xFF, 0xFF, 0xFF, 0xFF]);
      expect(encodeCell(_row('uint8', 1, scaling: _identity), 255).bytes, [
        0xFF,
      ]);
      expect(encodeCell(_row('int8', 1, scaling: _identity), -128).bytes, [
        0x80,
      ]);
    });

    test('float32 is not rounded and is written big-endian', () {
      final declaredLittle = _row(
        'float',
        1,
        endian: 'little',
        scaling: _identity,
      );
      // 1.5 = 0x3FC00000
      final encoded = encodeCell(declaredLittle, 1.5);
      expect(encoded.raw, 1.5);
      expect(encoded.bytes, [0x3F, 0xC0, 0x00, 0x00]);
      // 11.7 narrows to 0x413B3333 (see the decode test).
      final narrowed = encodeCell(declaredLittle, 11.7);
      expect(narrowed.bytes, [0x41, 0x3B, 0x33, 0x33]);
      expect(narrowed.raw, closeTo(11.7, 1e-6));
      expect(narrowed.raw, isNot(11.7));
    });

    test('float32 under a little-endian memmodel', () {
      final rom = _rom(
        '<table type="1D" name="F" storagetype="float" storageaddress="10">'
        '$_identity</table>',
        romId: '<memmodel endian="little">TESTMEM</memmodel>',
      );
      expect(encodeCell(rom.table('F')!, 1.5).bytes, [0x00, 0x00, 0xC0, 0x3F]);
    });
  });

  group('encode: rejections', () {
    TableDefinition identity(String type) =>
        _row(type, 1, endian: 'big', scaling: _identity);

    test('storage range is a rejection, not a clamp or a wrap', () {
      final uint8 = identity('uint8');
      expect(encodeCell(uint8, 255).raw, 255);
      // 255.4 rounds to 255; 255.5 rounds to 256.
      expect(encodeCell(uint8, 255.4).raw, 255);
      for (final value in [255.5, 256.0, 1000.0, -0.6, -1.0, 1e300]) {
        expect(
          () => encodeCell(uint8, value),
          _encodeRefused(TableEncodeFailure.outsideStorageRange),
          reason: '$value',
        );
      }
      // -0.4 rounds to 0.
      expect(encodeCell(uint8, -0.4).raw, 0);

      final int8 = identity('int8');
      // -128.5 rounds toward positive infinity, to -128.
      expect(encodeCell(int8, -128.5).raw, -128);
      expect(encodeCell(int8, 127.4).raw, 127);
      for (final value in [127.5, 128.0, -128.6, -129.0]) {
        expect(
          () => encodeCell(int8, value),
          _encodeRefused(TableEncodeFailure.outsideStorageRange),
          reason: '$value',
        );
      }

      expect(encodeCell(identity('uint16'), 65535).raw, 65535);
      expect(
        () => encodeCell(identity('uint16'), 65536),
        _encodeRefused(TableEncodeFailure.outsideStorageRange),
      );
      expect(
        () => encodeCell(identity('int16'), -32769),
        _encodeRefused(TableEncodeFailure.outsideStorageRange),
      );
      expect(encodeCell(identity('uint32'), 4294967295).raw, 4294967295);
      expect(
        () => encodeCell(identity('uint32'), 4294967296),
        _encodeRefused(TableEncodeFailure.outsideStorageRange),
      );
      expect(encodeCell(identity('int32'), -2147483648).raw, -2147483648);
      expect(
        () => encodeCell(identity('int32'), -2147483649),
        _encodeRefused(TableEncodeFailure.outsideStorageRange),
      );
      expect(
        () => encodeCell(identity('int32'), 2147483648),
        _encodeRefused(TableEncodeFailure.outsideStorageRange),
      );
    });

    test('a value too large for float32 is refused', () {
      final table = identity('float');
      // The largest float32 is about 3.4028235e38.
      expect(encodeCell(table, 3.4e38).raw, closeTo(3.4e38, 1e32));
      for (final value in [3.5e38, -3.5e38, 1e39]) {
        expect(
          () => encodeCell(table, value),
          _encodeRefused(TableEncodeFailure.outsideStorageRange),
          reason: '$value',
        );
      }
    });

    test('declared min and max', () {
      final bounded = _row(
        'uint8',
        1,
        scaling: '<scaling expression="x" to_byte="x" min="10" max="100"/>',
      );
      expect(encodeCell(bounded, 10).raw, 10);
      expect(encodeCell(bounded, 100).raw, 100);
      for (final value in [9.9, 100.5, 0.0, 200.0]) {
        expect(
          () => encodeCell(bounded, value),
          _encodeRefused(TableEncodeFailure.outsideDeclaredRange),
          reason: '$value',
        );
      }
      // Bounds written high-to-low still describe the same interval.
      final reversed = _row(
        'uint8',
        1,
        scaling: '<scaling expression="x" to_byte="x" min="100" max="10"/>',
      );
      expect(encodeCell(reversed, 50).raw, 50);
      expect(
        () => encodeCell(reversed, 101),
        _encodeRefused(TableEncodeFailure.outsideDeclaredRange),
      );
      final onlyMin = _row(
        'uint8',
        1,
        scaling: '<scaling expression="x" to_byte="x" min="10"/>',
      );
      expect(encodeCell(onlyMin, 255).raw, 255);
      expect(
        () => encodeCell(onlyMin, 9),
        _encodeRefused(TableEncodeFailure.outsideDeclaredRange),
      );
      final onlyMax = _row(
        'uint8',
        1,
        scaling: '<scaling expression="x" to_byte="x" max="100"/>',
      );
      expect(encodeCell(onlyMax, 0).raw, 0);
      expect(
        () => encodeCell(onlyMax, 101),
        _encodeRefused(TableEncodeFailure.outsideDeclaredRange),
      );
    });

    test('non-finite input', () {
      final table = identity('float');
      for (final value in [double.nan, double.infinity, -double.infinity]) {
        expect(
          () => encodeCell(table, value),
          _encodeRefused(TableEncodeFailure.nonFiniteInput),
        );
      }
    });

    test('an inverse that cannot be evaluated at the value', () {
      // The inverse is x-1 written so that it divides by zero at 300; the
      // sampled raw range 0..255 maps to 1..256 and never reaches it.
      final table = _row(
        'uint8',
        1,
        scaling: '<scaling expression="x+1" to_byte="(x-1)*(x-300)/(x-300)"/>',
      );
      expect(table.writability, TableWritability.writable);
      expect(encodeCell(table, 11).raw, 10);
      expect(
        () => encodeCell(table, 300),
        throwsA(
          isA<TableEncodeException>()
              .having(
                (e) => e.reason,
                'reason',
                TableEncodeFailure.inverseFailed,
              )
              .having(
                (e) => e.evalFailure,
                'evalFailure',
                ScalingEvalFailure.divisionByZero,
              ),
        ),
      );
    });

    test('read-only tables refuse every edit', () {
      final cases = {
        TableWritability.readOnlyNoInverse: '<scaling expression="x*2"/>',
        TableWritability.readOnlyInverseInvalid:
            '<scaling expression="x*2" to_byte="round(x/2)"/>',
        TableWritability.inverseInconsistent:
            '<scaling expression="x*2" to_byte="x/3"/>',
      };
      cases.forEach((writability, scaling) {
        final table = _row('uint8', 2, scaling: scaling);
        expect(table.isViewable, isTrue);
        expect(table.writability, writability);
        expect(
          () => encodeCell(table, 4),
          throwsA(
            isA<TableEncodeException>()
                .having((e) => e.reason, 'reason', TableEncodeFailure.readOnly)
                .having((e) => e.writability, 'writability', writability),
          ),
        );
        expect(
          () => _edit(table, const [CellChange(x: 0, y: 0, value: 4)]),
          _encodeRefused(TableEncodeFailure.readOnly),
        );
      });
      // No scaling at all is read-only too.
      expect(
        () => encodeCell(_row('uint8', 1), 4),
        _encodeRefused(TableEncodeFailure.readOnly),
      );
    });

    test('a static axis has nothing to encode', () {
      final table = _table(
        'type="2D" storagetype="uint8" storageaddress="20" sizey="2"',
        '$_identity<table type="Static Y Axis" name="Mode"><data>Low</data>'
            '<data>High</data></table>',
      );
      expect(
        () => encodeCell(table.yAxis!, 1),
        _encodeRefused(TableEncodeFailure.notViewable),
      );
      expect(
        () => _edit(table.yAxis!, const []),
        _encodeRefused(TableEncodeFailure.notViewable),
      );
    });
  });

  group('TableEdit', () {
    // Data: six uint16 cells at 0x20..0x2B. X axis: three uint8 at 0x10.
    // Y axis: two uint16 at 0x14.
    TableDefinition table() => _table(
      'type="3D" storagetype="uint16" endian="big" storageaddress="20" '
          'sizex="3" sizey="2"',
      '$_identity'
          '<table type="X Axis" name="X" storagetype="uint8" '
          'storageaddress="10">$_identity</table>'
          '<table type="Y Axis" name="Y" storagetype="uint16" endian="little" '
          'storageaddress="14">$_identity</table>',
    );

    test('exact patches, sorted by address', () {
      final edit = _edit(table(), const [
        // Cell (2, 1) is number 1*3 + 2 = 5: address 0x20 + 5*2 = 0x2A.
        CellChange(x: 2, y: 1, value: 4660),
        // Cell (0, 0): address 0x20.
        CellChange(x: 0, y: 0, value: 1),
        // Cell (1, 0) is number 1: address 0x22.
        CellChange(x: 1, y: 0, value: 258),
      ]);
      expect([for (final p in edit.patches) p.address], [0x20, 0x22, 0x2A]);
      expect(edit.patches[0].bytes, [0x00, 0x01]);
      // 258 = 0x0102
      expect(edit.patches[1].bytes, [0x01, 0x02]);
      expect(edit.patches[2].bytes, [0x12, 0x34]);
    });

    test('patches stay inside the data footprint and off the axes', () {
      final t = table();
      final edit = _edit(t, [
        for (var y = 0; y < 2; y++)
          for (var x = 0; x < 3; x++)
            CellChange(x: x, y: y, value: (10 * y + x).toDouble()),
      ]);
      expect(edit.patches, hasLength(6));
      final data = t.dataFootprint!;
      expect(data, AddressInterval(start: 0x20, length: 12));
      for (final patch in edit.patches) {
        final touched = AddressInterval(
          start: patch.address,
          length: patch.bytes.length,
        );
        expect(data.containsInterval(touched), isTrue);
        expect(touched.overlaps(t.xAxis!.dataFootprint!), isFalse);
        expect(touched.overlaps(t.yAxis!.dataFootprint!), isFalse);
      }
      // Together the six patches cover the footprint exactly once.
      expect(
        AddressInterval.normalise([
          for (final p in edit.patches)
            AddressInterval(start: p.address, length: p.bytes.length),
        ]),
        [data],
      );
    });

    test('applying the patches changes exactly those cells', () {
      final t = table();
      final bytes = Uint8List(0x2C)
        ..setAll(0x10, [1, 2, 3])
        ..setAll(0x14, [5, 0, 9, 0])
        ..setAll(0x20, [0, 11, 0, 12, 0, 13, 0, 21, 0, 22, 0, 23]);
      final edit = _edit(t, const [CellChange(x: 1, y: 1, value: 999)]);
      for (final patch in edit.patches) {
        bytes.setAll(patch.address, patch.bytes);
      }
      final decoded = decodeTable(t, ByteData.sublistView(bytes));
      expect([for (final c in decoded.cells) c.raw], [11, 12, 13, 21, 999, 23]);
      // 999 = 0x03E7 at 0x20 + 4*2 = 0x28; nothing else moved.
      expect(bytes.sublist(0x28, 0x2A), [0x03, 0xE7]);
      expect(bytes.sublist(0x10, 0x18), [1, 2, 3, 0, 5, 0, 9, 0]);
    });

    test('a cell index outside the table is refused', () {
      final t = table();
      for (final change in const [
        // x = 3 would be address 0x26, inside the footprint but a
        // different cell: (0, 1).
        CellChange(x: 3, y: 0, value: 1),
        CellChange(x: 0, y: 2, value: 1),
        CellChange(x: -1, y: 0, value: 1),
        CellChange(x: 0, y: -1, value: 1),
        CellChange(x: 2, y: 2, value: 1),
      ]) {
        expect(
          () => _edit(t, [change]),
          _encodeRefused(TableEncodeFailure.cellOutOfRange),
          reason: '${change.x},${change.y}',
        );
      }
    });

    test('two changes to one cell are refused', () {
      expect(
        () => _edit(table(), const [
          CellChange(x: 1, y: 1, value: 1),
          CellChange(x: 1, y: 1, value: 2),
        ]),
        _encodeRefused(TableEncodeFailure.duplicateCell),
      );
    });

    test('one refused change refuses the whole edit', () {
      expect(
        () => _edit(table(), const [
          CellChange(x: 0, y: 0, value: 1),
          CellChange(x: 1, y: 0, value: 70000),
        ]),
        _encodeRefused(TableEncodeFailure.outsideStorageRange),
      );
    });

    test('no changes, no patches', () {
      expect(_edit(table(), const []).patches, isEmpty);
    });

    test('an axis is edited only as its own target', () {
      final t = table();
      // X axis cell 1: address 0x11, one byte.
      final xEdit = _edit(t.xAxis!, const [CellChange(x: 1, y: 0, value: 77)]);
      expect(xEdit.patches.single.address, 0x11);
      expect(xEdit.patches.single.bytes, [77]);
      // Y axis cell 1: address 0x14 + 2 = 0x16, little-endian 0x0102.
      final yEdit = _edit(t.yAxis!, const [CellChange(x: 0, y: 1, value: 258)]);
      expect(yEdit.patches.single.address, 0x16);
      expect(yEdit.patches.single.bytes, [0x02, 0x01]);
      // The X axis has one row: there is no y = 1.
      expect(
        () => _edit(t.xAxis!, const [CellChange(x: 0, y: 1, value: 1)]),
        _encodeRefused(TableEncodeFailure.cellOutOfRange),
      );
      // And it has three cells, not six.
      expect(
        () => _edit(t.xAxis!, const [CellChange(x: 3, y: 0, value: 1)]),
        _encodeRefused(TableEncodeFailure.cellOutOfRange),
      );
    });
  });

  group('diagnostics', () {
    DecodedTable decode(List<int> axis, List<int> data, {String bounds = ''}) {
      final table = _table(
        'type="2D" storagetype="uint8" storageaddress="20" '
            'sizex="${data.length}"',
        '<scaling expression="x" to_byte="x" $bounds/>'
            '<table type="X Axis" name="X" storagetype="uint8" '
            'storageaddress="10">$_identity</table>',
      );
      return decodeTable(table, _image(0x40, {0x10: axis, 0x20: data}));
    }

    test('a rising or falling axis raises nothing', () {
      expect(tableDiagnostics(decode([1, 2, 3], [5, 5, 5])), isEmpty);
      expect(tableDiagnostics(decode([9, 4, 1], [5, 5, 5])), isEmpty);
    });

    test('an axis that turns round or stalls', () {
      expect(tableDiagnostics(decode([1, 3, 2], [0, 0, 0])), [
        const TableDiagnostic(
          TableDiagnosticCode.axisNotMonotonic,
          FootprintRole.xAxis,
          2,
        ),
      ]);
      expect(tableDiagnostics(decode([1, 2, 2], [0, 0, 0])), [
        const TableDiagnostic(
          TableDiagnosticCode.axisNotMonotonic,
          FootprintRole.xAxis,
          2,
        ),
      ]);
      expect(tableDiagnostics(decode([3, 3, 1], [0, 0, 0])), [
        const TableDiagnostic(
          TableDiagnosticCode.axisNotMonotonic,
          FootprintRole.xAxis,
          1,
        ),
      ]);
    });

    test('an axis of identical values', () {
      expect(tableDiagnostics(decode([7, 7, 7], [0, 0, 0])), [
        const TableDiagnostic(
          TableDiagnosticCode.axisAllEqual,
          FootprintRole.xAxis,
        ),
      ]);
    });

    test('values outside the declared range', () {
      final diagnostics = tableDiagnostics(
        decode([1, 2, 3], [5, 50, 200], bounds: 'min="10" max="100"'),
      );
      expect(diagnostics, [
        const TableDiagnostic(
          TableDiagnosticCode.valueBelowDeclaredMin,
          FootprintRole.data,
          0,
        ),
        const TableDiagnostic(
          TableDiagnosticCode.valueAboveDeclaredMax,
          FootprintRole.data,
          2,
        ),
      ]);
      expect(
        tableDiagnostics(
          decode([1, 2, 3], [10, 50, 100], bounds: 'min="10" max="100"'),
        ),
        isEmpty,
      );
    });

    test('a cell without a value', () {
      final table = _row('uint8', 2, scaling: '<scaling expression="8/x"/>');
      final decoded = decodeTable(
        table,
        _image(0x12, {
          0x10: [2, 0],
        }),
      );
      expect(tableDiagnostics(decoded), [
        const TableDiagnostic(
          TableDiagnosticCode.valueUnavailable,
          FootprintRole.data,
          1,
        ),
      ]);
      // A table without scaling is not a list of failures.
      expect(
        tableDiagnostics(decodeTable(_row('uint8', 2), _image(0x12, {}))),
        isEmpty,
      );
    });

    test('the list is bounded', () {
      // 2000 cells of 0, all below the declared minimum of 1.
      final table = _row(
        'uint8',
        2000,
        scaling: '<scaling expression="x" to_byte="x" min="1"/>',
      );
      final diagnostics = tableDiagnostics(
        decodeTable(table, _image(0x10 + 2000, {})),
      );
      expect(diagnostics, hasLength(1025));
      expect(diagnostics.last.code, TableDiagnosticCode.truncated);
      expect(
        diagnostics.first,
        const TableDiagnostic(
          TableDiagnosticCode.valueBelowDeclaredMin,
          FootprintRole.data,
          0,
        ),
      );
    });
  });
}
