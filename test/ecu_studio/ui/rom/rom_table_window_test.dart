// An accepted definition must not be able to break the table page: a display
// precision is bounded before it is parsed, and a large table builds only
// the rows and columns on screen, never all of its up to 262,144 cells.
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ui/screens/ecu_studio/rom/rom_studio_widgets.dart';

import '../../state/rom/support/rom_studio_harness.dart';
import 'support/rom_screen_pump.dart';

/// The fixture's internal id, without its file size, so a larger image still
/// matches. `noramoffset` keeps RomRaider's automatic offset (declared size
/// minus image size) at zero for an image of any size.
const String _idOnly =
    '<noramoffset/>'
    '<internalidaddress>200</internalidaddress>'
    '<internalidstring>TTSYNTH1</internalidstring>';

/// A uint8 3D table of [columns] x [rows] at 0x2000 with uint8 axes at 0x1000
/// (columns) and 0x1400 (rows), in an image that is the fixture image
/// followed by the table. Cell (row, column) holds (row + column) % 256.
({Uint8List bytes, String tables}) _bigTable(int columns, int rows) {
  final bytes = Uint8List(0x2000 + columns * rows)..setAll(0, baselineBytes());
  for (var x = 0; x < columns; x++) {
    bytes[0x1000 + x] = x % 256;
  }
  for (var y = 0; y < rows; y++) {
    bytes[0x1400 + y] = y % 256;
  }
  for (var y = 0; y < rows; y++) {
    for (var x = 0; x < columns; x++) {
      bytes[0x2000 + y * columns + x] = (y + x) % 256;
    }
  }
  const identity = '<scaling units="u" expression="x" to_byte="x"/>';
  final tables =
      '<table type="3D" name="Big Map" category="Big" storagetype="uint8" '
      'storageaddress="2000" sizex="$columns" sizey="$rows">$identity'
      '<table type="X Axis" name="Cols" storagetype="uint8" '
      'storageaddress="1000">$identity</table>'
      '<table type="Y Axis" name="Rows" storagetype="uint8" '
      'storageaddress="1400">$identity</table></table>';
  return (bytes: bytes, tables: tables);
}

final RegExp _cellKey = RegExp(r'^ecu_studio_rom_cell_\d+_\d+$');

int _builtCells() => find
    .byWidgetPredicate(
      (widget) =>
          widget.key is ValueKey<String> &&
          _cellKey.hasMatch((widget.key! as ValueKey<String>).value),
    )
    .evaluate()
    .length;

void main() {
  group('display precision', () {
    test('a precision too long for an int is bounded, not parsed', () {
      // 20 nines: above the largest 64-bit integer.
      expect(romFormatDecimals('%.99999999999999999999f'), 10);
      expect(romFormatValue(1.5, '%.99999999999999999999f'), '1.5000000000');
      expect(romFormatDecimals('%.${'9' * 5000}f'), 10);
      expect(romFormatDecimals('0.${'0' * 5000}'), 10);
      // Within the bound the definition's own precision stays.
      expect(romFormatDecimals('%.3f'), 3);
      expect(romFormatDecimals('%.10f'), 10);
      expect(romFormatDecimals('%.11f'), 10);
      expect(romFormatDecimals('%.007f'), 7);
    });
  });

  group('the table page', () {
    late RomHarness h;

    setUp(() => h = RomHarness());
    tearDown(() {
      expect(h.picker.answers, isEmpty, reason: 'unused dialog answers');
      h.dispose();
    });

    testWidgets('a table with a precision too long for an int still shows', (
      tester,
    ) async {
      await h.openImage();
      await h.importDefinition(
        bytes: definitionBytes(
          tables: fixtureTables.replaceFirst(
            '<scaling units="ms" expression="x*.5" to_byte="x/.5"/>',
            '<scaling units="ms" expression="x*.5" to_byte="x/.5" '
                'format="%.99999999999999999999f"/>',
          ),
        ),
      );
      await pumpRomRoute(tester, h);
      await tapVisible(tester, find.text('Fuel Map'));
      expect(tester.takeException(), isNull);
      // Byte 0x10 scaled x*0.5 is 8, shown with the bounded ten decimals.
      expect(
        find.descendant(
          of: find.byKey(romKey('cell_0_0')),
          matching: find.text('8.0000000000'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a 64 x 64 table builds one 32 x 32 window and moves it', (
      tester,
    ) async {
      final table = _bigTable(64, 64);
      await h.openImage(bytes: table.bytes);
      await h.importDefinition(
        bytes: definitionBytes(romId: _idOnly, tables: table.tables),
      );
      await pumpRomRoute(tester, h);
      await tapVisible(tester, find.text('Big Map'));
      expect(find.byKey(romKey('table_view')), findsOneWidget);
      expect(_builtCells(), 32 * 32);
      expect(find.byKey(romKey('cell_0_0')), findsOneWidget);
      expect(find.byKey(romKey('cell_31_31')), findsOneWidget);
      expect(find.byKey(romKey('cell_32_0')), findsNothing);
      expect(find.byKey(romKey('cell_0_32')), findsNothing);
      expect(
        find.text('Rows 1 to 32 of 64, columns 1 to 32 of 64.'),
        findsOneWidget,
      );

      await tapVisible(tester, find.byKey(romKey('grid_next_rows')));
      expect(find.byKey(romKey('cell_0_0')), findsNothing);
      expect(find.byKey(romKey('cell_32_0')), findsOneWidget);
      expect(
        find.text('Rows 33 to 64 of 64, columns 1 to 32 of 64.'),
        findsOneWidget,
      );
      await tapVisible(tester, find.byKey(romKey('grid_next_columns')));
      // (32 + 33) % 256 = 65, typed by hand from the fixture pattern.
      expect(
        find.descendant(
          of: find.byKey(romKey('cell_32_33')),
          matching: find.text('65'),
        ),
        findsOneWidget,
      );
      expect(_builtCells(), 32 * 32);
      // The last rows and columns are on screen: nothing further to show.
      for (final name in ['grid_next_rows', 'grid_next_columns']) {
        expect(
          tester.widget<ButtonStyleButton>(find.byKey(romKey(name))).enabled,
          isFalse,
          reason: name,
        );
      }
      await tapVisible(tester, find.byKey(romKey('grid_previous_rows')));
      await tapVisible(tester, find.byKey(romKey('grid_previous_columns')));
      expect(find.byKey(romKey('cell_0_0')), findsOneWidget);
    });

    testWidgets('a table of the maximum size opens and builds one window', (
      tester,
    ) async {
      // 512 x 512 = 262,144 cells, the definition module's maxTableCells.
      final table = _bigTable(512, 512);
      await h.openImage(bytes: table.bytes);
      await h.importDefinition(
        bytes: definitionBytes(romId: _idOnly, tables: table.tables),
      );
      await pumpRomRoute(tester, h);
      await tapVisible(tester, find.text('Big Map'));
      expect(tester.takeException(), isNull);
      expect(find.text('512 columns by 512 rows'), findsOneWidget);
      expect(_builtCells(), 32 * 32);
      expect(
        find.text('Rows 1 to 32 of 512, columns 1 to 32 of 512.'),
        findsOneWidget,
      );
      // Selecting a cell in a later window keeps its own coordinates.
      for (var i = 0; i < 15; i++) {
        await tapVisible(tester, find.byKey(romKey('grid_next_rows')));
      }
      expect(
        find.text('Rows 481 to 512 of 512, columns 1 to 32 of 512.'),
        findsOneWidget,
      );
      await tapVisible(tester, find.byKey(romKey('cell_511_0')));
      expect(find.text('Selected cell: row 512, column 1'), findsOneWidget);
      // (511 + 0) % 256 = 255.
      expect(find.text('Stored raw value: 255'), findsOneWidget);
    });

    testWidgets('the window controls fit 320 dp at 2.0x text', (tester) async {
      final table = _bigTable(64, 64);
      await h.openImage(bytes: table.bytes);
      await h.importDefinition(
        bytes: definitionBytes(romId: _idOnly, tables: table.tables),
      );
      await pumpRomRoute(
        tester,
        h,
        size: const Size(320, 6000),
        textScale: 2.0,
      );
      await tapVisible(tester, find.text('Big Map'));
      await tester.ensureVisible(find.byKey(romKey('grid_next_columns')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final handle = tester.ensureSemantics();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      handle.dispose();
    });
  });
}
