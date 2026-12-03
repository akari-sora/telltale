import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_backup_manifest.dart';
import 'package:torque_obd/ecu_studio/rom/workspace/rom_workspace.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_seams.dart';
import 'package:torque_obd/ui/screens/ecu_studio/ecu_studio_routes.dart';
import 'package:torque_obd/ui/screens/ecu_studio/rom/ecu_studio_rom_screen.dart';

import '../../../support/localized_app.dart';
import '../../rom/image/support/manifest_record.dart';
import '../../state/rom/support/rom_studio_harness.dart';

const _en = Locale('en');

Key _k(String name) => Key('ecu_studio_rom_$name');

/// The exported files panel, the last section of the screen in every state.
const _exportFiles = Key('ecu_studio_export_files');

Finder _scrollableOf(Finder list) =>
    find.descendant(of: list, matching: find.byType(Scrollable)).first;

/// Pumps the ROM screen over the harness's providers with a test router.
Future<void> _pump(
  WidgetTester tester,
  RomHarness h, {
  Locale locale = _en,
  // Tall enough that the lazy list builds every section at once.
  Size size = const Size(420, 6000),
  double textScale = 1.0,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final router = GoRouter(
    initialLocation: EcuStudioRoutes.rom,
    routes: [
      GoRoute(
        path: EcuStudioRoutes.rom,
        builder: (_, _) => const EcuStudioRomScreen(),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: h.container,
      child: localizedMaterialAppRouter(routerConfig: router, locale: locale),
    ),
  );
  // Duration.zero also runs the zero-delay timers Riverpod schedules for
  // state changed before the scope was mounted; a bare pump() would not.
  await tester.pump(Duration.zero);
  await tester.pump(Duration.zero);
}

/// Taps [finder] after scrolling it into view.
Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _openFuelMap(WidgetTester tester) async {
  await _tap(tester, find.text('Fuel Map'));
  expect(find.byKey(_k('table_view')), findsOneWidget);
}

Future<void> _edit(WidgetTester tester, String row, String text) async {
  await _tap(tester, find.byKey(_k('cell_$row')));
  await tester.enterText(find.byKey(_k('edit_field')), text);
  await _tap(tester, find.byKey(_k('edit_apply')));
}

void main() {
  late RomHarness h;

  setUp(() => h = RomHarness());
  tearDown(() {
    expect(h.picker.answers, isEmpty, reason: 'unused dialog answers');
    h.dispose();
  });

  testWidgets('before a file is open only the file step is offered', (
    tester,
  ) async {
    await _pump(tester, h);
    expect(find.text('ROM workspace'), findsOneWidget);
    expect(
      find.text(
        'Everything on this screen works on files on this device. Nothing is '
        'sent to a vehicle, an adapter or the network.',
      ),
      findsOneWidget,
    );
    expect(find.text('No ROM file open'), findsOneWidget);
    expect(find.byKey(_k('open_file')), findsOneWidget);
    expect(find.byKey(_k('profile')), findsNothing);
    expect(find.byKey(_k('definition')), findsNothing);
    expect(find.byKey(_k('tables')), findsNothing);
    expect(find.byKey(_k('compare')), findsNothing);
    // Nothing on this screen offers to program an ECU.
    expect(
      find.textContaining(RegExp('flash', caseSensitive: false)),
      findsNothing,
    );
  });

  testWidgets('the empty state is localized in Traditional Chinese', (
    tester,
  ) async {
    await _pump(tester, h, locale: testUiLocale);
    expect(find.text('ROM 工作區'), findsOneWidget);
    expect(find.text('尚未開啟 ROM 檔案'), findsOneWidget);
    expect(find.text('開啟 ROM 檔案'), findsOneWidget);
  });

  testWidgets('an opened file shows its summary and where it came from', (
    tester,
  ) async {
    await _pump(tester, h);
    h.picker.willReturn(
      pickedFile('dumps/stock.bin', baselineBytes(), sourceId: '/x'),
    );
    await _tap(tester, find.byKey(_k('open_file')));
    expect(find.text('stock.bin'), findsOneWidget);
    expect(find.textContaining('dumps'), findsNothing);
    expect(find.text('4096'), findsOneWidget);
    final sha = baselineImage().sha256;
    expect(
      find.text('${sha.substring(0, 12)}...${sha.substring(sha.length - 6)}'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Imported file. Which of its bytes were really read from an ECU is '
        'not known.',
      ),
      findsOneWidget,
    );
    expect(find.text('No manifest is open for this file.'), findsOneWidget);

    // A historical record claiming an ECU readback of every byte: the claim
    // is shown as the record's statement, and the file is treated as an
    // import, never as read from an ECU.
    final record = storedManifest(
      imageSha256: baselineImage().sha256,
      imageLength: imageLength,
      origin: RomImageOrigin.ecuReadback,
      coverage: [
        RomCoverageSegment(
          interval: iv(0, imageLength),
          kind: RomCoverageKind.readFromEcu,
        ),
      ],
      tool: fixtureTool(),
      capturedAt: capturedAt,
    );
    h.picker.willReturn(pickedFile('m.json', utf8.encode(record.encode())));
    await _tap(tester, find.byKey(_k('open_manifest')));
    expect(
      find.text(
        'The manifest states that 4096 of 4096 bytes were read from an ECU. '
        'This app cannot check that statement.',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'The manifest matches this file: same length, same hash, and the fill '
        'bytes it declares are present.',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'The manifest records this file as read back from an ECU. This app '
        'cannot confirm that, so it treats the file as an import.',
      ),
      findsOneWidget,
    );
    expect(
      find.text('Origin recorded in the manifest: read back from an ECU.'),
      findsNothing,
    );
    expect(
      find.text(
        'Origin recorded in the manifest: imported from a desktop tool.',
      ),
      findsNothing,
    );

    // The simulated readback the fixtures make is synthetic, and says so.
    h.picker.willReturn(
      pickedFile('m.json', utf8.encode(manifestFor(baselineImage()).encode())),
    );
    await _tap(tester, find.byKey(_k('open_manifest')));
    expect(
      find.text(
        'The manifest states that 0 of 4096 bytes were read from an ECU. '
        'This app cannot check that statement.',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'Origin recorded in the manifest: synthetic test data, not from a '
        'vehicle.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a refused file and a refused manifest say why', (tester) async {
    await _pump(tester, h);
    h.picker.willReturn(pickedFile('empty.bin', const []));
    await _tap(tester, find.byKey(_k('open_file')));
    expect(find.text('The file is empty.'), findsOneWidget);

    await h.openImage();
    await tester.pumpAndSettle();
    final json = jsonDecode(
      manifestFor(baselineImage()).encode(),
    ) as Map<String, Object?>;
    json['image_length'] = -1;
    h.picker.willReturn(pickedFile('m.json', utf8.encode(jsonEncode(json))));
    await _tap(tester, find.byKey(_k('open_manifest')));
    expect(
      find.text('A manifest field holds an invalid value.'),
      findsOneWidget,
    );
    expect(find.text('Reason code: invalidLength'), findsOneWidget);
    expect(find.text('Field at fault: image_length'), findsOneWidget);
  });

  testWidgets('a profile whose size differs from the file is called out', (
    tester,
  ) async {
    h.dispose();
    h = RomHarness(registry: registryOf([profileJson(totalSize: 0x2000)]));
    await h.openImage();
    await h.importDefinition();
    await _pump(tester, h);
    expect(
      find.text('No profile is chosen, so tables stay view only.'),
      findsOneWidget,
    );
    await _tap(tester, find.byKey(_k('choose_profile')));
    expect(find.text('Which ECU is this file for?'), findsOneWidget);
    await _tap(tester, find.byKey(_k('profile_option_0')));
    expect(
      find.text(
        'Your statement: this file is for profile workspace_test_ecu, '
        'revision 1.',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'ROM size in the profile: 8192 bytes. Length of this file: 4096 bytes.',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'The file length differs from the profile\'s ROM size, so tables stay '
        'view only.',
      ),
      findsOneWidget,
    );
    expect(
      find.text('Synthetic profile for testing. It describes no real ECU.'),
      findsOneWidget,
    );
    expect(find.text('Can be edited: 0'), findsOneWidget);
    expect(
      find.text("The file length differs from the chosen profile's ROM size."),
      findsWidgets,
    );
  });

  testWidgets('a profile without the offline-edit grant turns editing off', (
    tester,
  ) async {
    h.dispose();
    h = RomHarness(registry: registryOf([profileJson(offlineEdit: false)]));
    await h.ready();
    await _pump(tester, h);
    expect(
      find.text(
        'This profile does not grant offline editing, so editing is off.',
      ),
      findsOneWidget,
    );
    await _openFuelMap(tester);
    await _tap(tester, find.byKey(_k('cell_0_0')));
    expect(find.byKey(_k('edit_field')), findsNothing);
  });

  testWidgets('definition verdicts and rejections are spelled out', (
    tester,
  ) async {
    await h.openImage();
    await _pump(tester, h);
    expect(find.text('No definition file imported.'), findsOneWidget);
    expect(
      find.text('Choose a definition to list the tables of this file.'),
      findsOneWidget,
    );

    h.picker.willReturnMany([
      pickedFile(
        'evil.xml',
        utf8.encode(
          '<?xml version="1.0"?><!DOCTYPE roms [<!ENTITY x "y">]><roms/>',
        ),
      ),
    ]);
    await _tap(tester, find.byKey(_k('import_definitions')));
    expect(
      find.text(
        'A file declares or uses XML entities other than the standard ones. '
        'Such files are refused.',
      ),
      findsOneWidget,
    );
    expect(
      find.text('Reason code: entityDeclarationForbidden'),
      findsOneWidget,
    );
    expect(find.text('File at fault: evil.xml'), findsOneWidget);

    h.picker.willReturnMany([
      pickedFile(
        'other.xml',
        definitionBytes(
          romId:
              '<internalidaddress>200</internalidaddress>'
              '<internalidstring>OTHERID1</internalidstring>'
              '<filesize>4kb</filesize>',
        ),
      ),
    ]);
    await _tap(tester, find.byKey(_k('import_definitions')));
    expect(find.text('Chosen definition: TTWS1'), findsOneWidget);
    expect(
      find.text('Inherits in this order, base first: TTWS1'),
      findsOneWidget,
    );
    expect(
      find.text(
        "ID mismatch: the internal ID in this file differs from the "
        "definition's. Tables are view only.",
      ),
      findsOneWidget,
    );

    await _tap(tester, find.byKey(_k('clear_definitions')));
    await h.importDefinition();
    await tester.pumpAndSettle();
    expect(
      find.text(
        'The definition matches this file: the size and the internal ID '
        'agree.',
      ),
      findsOneWidget,
    );
    expect(find.text('fixture.xml'), findsOneWidget);
  });

  testWidgets('several definition ids wait for the operator to choose', (
    tester,
  ) async {
    await h.openImage();
    h.picker.willReturnMany([
      pickedFile('base.xml', definitionBytes()),
      pickedFile(
        'child.xml',
        utf8.encode(
          '<roms><rom base="TTWS1"><romid><xmlid>TTWS2</xmlid>'
          '$matchingRomId</romid></rom></roms>',
        ),
      ),
    ]);
    await h.definitionController.importFiles();
    await _pump(tester, h);
    expect(find.text('Definitions found in the files: 2'), findsOneWidget);
    expect(
      find.text(
        'Several definitions were found. Choose the one for this file; the '
        'app does not choose for you.',
      ),
      findsOneWidget,
    );
    await _tap(tester, find.byKey(_k('choose_definition')));
    await tester.enterText(find.byKey(_k('definition_search')), 'ws2');
    await tester.pump();
    expect(find.byKey(_k('definition_id_0')), findsNothing);
    await _tap(tester, find.byKey(_k('definition_id_1')));
    expect(find.text('Chosen definition: TTWS2'), findsOneWidget);
    expect(
      find.text('Inherits in this order, base first: TTWS1 > TTWS2'),
      findsOneWidget,
    );
  });

  testWidgets('hundreds of definition ids stay out of the page', (
    tester,
  ) async {
    await h.openImage();
    h.picker.willReturnMany([
      pickedFile(
        'combined.xml',
        utf8.encode(
          '<roms>${[for (var i = 0; i < 500; i++) '<rom><romid><xmlid>ID$i</xmlid></romid></rom>'].join()}</roms>',
        ),
      ),
    ]);
    await h.definitionController.importFiles();
    await _pump(tester, h);
    expect(find.text('Definitions found in the files: 500'), findsOneWidget);
    // Only the button is on the page; no id is listed inline.
    expect(find.byKey(_k('definition_id_0')), findsNothing);
    await _tap(tester, find.byKey(_k('choose_definition')));
    await tester.enterText(find.byKey(_k('definition_search')), 'id499');
    await tester.pump();
    expect(find.text('ID499'), findsOneWidget);
    await tester.enterText(find.byKey(_k('definition_search')), 'zzz');
    await tester.pump();
    expect(find.text('No definition ID matches the search.'), findsOneWidget);
    await _tap(tester, find.byKey(_k('definition_picker_close')));
    expect(h.definition.selectedId, isNull);
  });

  testWidgets('tier counts and the reasons of each table', (tester) async {
    await h.ready();
    await _pump(tester, h);
    expect(find.text('Can be edited: 9'), findsOneWidget);
    expect(find.text('View only: 9'), findsOneWidget);
    expect(find.text('Cannot be shown: 5'), findsOneWidget);
    expect(
      find.text(
        'The definition gives no formula for turning a value back into stored '
        'data.',
      ),
      findsWidgets,
    );
    expect(
      find.text('The table touches a region the profile marks as protected.'),
      findsWidgets,
    );
    expect(
      find.text(
        'The definition uses a feature for this table that this app does not '
        'decode.',
      ),
      findsOneWidget,
    );
    // Search narrows the list.
    await tester.enterText(find.byKey(_k('table_search')), 'boost');
    await tester.pump();
    expect(find.text('Boost Target'), findsOneWidget);
    expect(find.text('Boost Trim'), findsOneWidget);
    expect(find.text('Fuel Map'), findsNothing);
    await tester.enterText(find.byKey(_k('table_search')), 'zzz');
    await tester.pump();
    expect(find.text('No table matches the search.'), findsOneWidget);
  });

  testWidgets('a 2x3 table is laid out rows by columns with its axes', (
    tester,
  ) async {
    await h.ready();
    await _pump(tester, h);
    await _openFuelMap(tester);
    expect(find.text('3 columns by 2 rows'), findsOneWidget);
    expect(find.text('Values are in ms'), findsOneWidget);
    expect(find.text('Column axis: Load (g)'), findsOneWidget);
    expect(find.text('Row axis: RPM (rpm)'), findsOneWidget);
    // Bytes 10 20 30 / 40 50 60 at 0x300, scaled x*0.5, typed by hand.
    const expected = {
      '0_0': '8',
      '0_1': '16',
      '0_2': '24',
      '1_0': '32',
      '1_1': '40',
      '1_2': '48',
    };
    for (final MapEntry(:key, :value) in expected.entries) {
      expect(
        find.descendant(
          of: find.byKey(_k('cell_$key')),
          matching: find.text(value),
        ),
        findsOneWidget,
        reason: 'cell $key',
      );
    }
    // Axis bytes 01 02 03 scaled x*2; 0014 0028 scaled x*50.
    for (final label in ['2', '4', '6', '1000', '2000']) {
      expect(find.text(label), findsOneWidget, reason: 'axis $label');
    }
    // The address stays hidden until asked for.
    await _tap(tester, find.byKey(_k('cell_1_2')));
    expect(find.text('Selected cell: row 2, column 3'), findsOneWidget);
    expect(find.text('Scaled value: 48 ms'), findsOneWidget);
    expect(find.text('Stored raw value: 96'), findsOneWidget);
    expect(find.byKey(_k('cell_address')), findsNothing);
    await _tap(tester, find.byKey(_k('advanced')));
    expect(find.text('Offset in the file: 0x305'), findsOneWidget);
    expect(
      find.text('Bytes in the opened file, before any edit: 60'),
      findsOneWidget,
    );
  });

  testWidgets('an edit shows the rounded value, marks the cell and undoes', (
    tester,
  ) async {
    await h.ready();
    await _pump(tester, h);
    await _openFuelMap(tester);
    await _edit(tester, '1_2', '47.3');
    expect(
      find.text('Stored after rounding: 47.5. You entered 47.3.'),
      findsOneWidget,
    );
    final cell = find.byKey(_k('cell_1_2'));
    expect(
      find.descendant(of: cell, matching: find.text('47.5')),
      findsOneWidget,
    );
    // The mark is an icon and a label, not only a colour.
    expect(
      find.descendant(of: cell, matching: find.byIcon(Icons.edit)),
      findsOneWidget,
    );
    expect(
      tester.getSemantics(cell),
      isSemantics(
        label: 'Row 2, column 3, changed',
        value: '47.5',
        isButton: true,
        isSelected: true,
        hasTapAction: true,
      ),
    );

    await _tap(tester, find.byKey(_k('undo')));
    expect(find.text('The edit history moved one step.'), findsOneWidget);
    expect(
      find.descendant(of: cell, matching: find.text('48')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: cell, matching: find.byIcon(Icons.edit)),
      findsNothing,
    );
    expect(
      tester.widget<OutlinedButton>(find.byKey(_k('undo'))).onPressed,
      isNull,
    );
    await _tap(tester, find.byKey(_k('redo')));
    expect(
      find.descendant(of: cell, matching: find.text('47.5')),
      findsOneWidget,
    );
  });

  testWidgets('a refused edit says why in words', (tester) async {
    await h.ready();
    await _pump(tester, h);
    await _openFuelMap(tester);
    await _edit(tester, '0_0', 'abc');
    expect(find.text('Enter a number.'), findsOneWidget);
    await tester.enterText(find.byKey(_k('edit_field')), '8');
    await _tap(tester, find.byKey(_k('edit_apply')));
    expect(
      find.text('Nothing changed: the cell already stores that value.'),
      findsOneWidget,
    );
    await tester.enterText(find.byKey(_k('edit_field')), '200');
    await _tap(tester, find.byKey(_k('edit_apply')));
    expect(
      find.text(
        "Nothing was written: the value does not fit this table's storage "
        'type.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a view-only table says so and offers no edit field', (
    tester,
  ) async {
    await h.ready();
    await _pump(tester, h);
    await _tap(tester, find.text('No Inverse'));
    expect(find.text('View only'), findsOneWidget);
    expect(
      find.text(
        'The definition gives no formula for turning a value back into stored '
        'data.',
      ),
      findsOneWidget,
    );
    await _tap(tester, find.byKey(_k('cell_0_0')));
    expect(find.byKey(_k('edit_field')), findsNothing);
  });

  testWidgets('the review lists cells, byte ranges and the checksum status', (
    tester,
  ) async {
    await h.ready();
    await _pump(tester, h);
    await _openFuelMap(tester);
    await _edit(tester, '1_2', '47.3');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Changed cells: 1, in 1 tables. Bytes that differ from the opened '
        'file: 1.',
      ),
      findsOneWidget,
    );
    await _tap(tester, find.byKey(_k('review')));
    expect(find.byKey(_k('review_view')), findsOneWidget);
    expect(find.text('Row 2, column 3: 48 became 47.5'), findsOneWidget);
    expect(
      find.text('From 0x305 up to, not including, 0x306: 1 bytes'),
      findsOneWidget,
    );
    expect(
      find.text(
        "This app does not know where this ROM's checksum table is. "
        'Checksums are not checked and are not updated.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('the export summary states the facts before anything is written', (
    tester,
  ) async {
    await h.ready();
    await _pump(tester, h);
    await _openFuelMap(tester);
    await _edit(tester, '1_2', '47.3');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await _tap(tester, find.byKey(_k('review')));
    await _tap(tester, find.byKey(_k('export')));
    expect(find.byKey(_k('export_summary')), findsOneWidget);
    expect(
      find.text(
        'What changed: 1 table cells; 1 bytes differ from the opened file.',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        "Checksums were not updated: this app does not know where this ROM's "
        'checksum table is.',
      ),
      findsOneWidget,
    );
    expect(
      find.text('This export is not eligible for programming review.'),
      findsOneWidget,
    );
    expect(find.text('Why it is not eligible'), findsOneWidget);
    expect(
      find.text(
        'The chosen profile is a synthetic test profile and describes no '
        'real ECU.',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'The file came without a backup manifest, so nothing states where its '
        'bytes come from.',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'This app does not know where the checksum table is, so checksums '
        'were not updated.',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'The export is written as a new file with its own manifest. The '
        'opened file is not changed.',
      ),
      findsOneWidget,
    );
    final sink = h.sink as FakeExportSink;
    expect(sink.saves, isEmpty);

    await _tap(tester, find.byKey(_k('export_confirm')));
    expect(sink.saves, hasLength(1));
    final base = sink.saves.single.baseName;
    expect(
      find.text(
        "Written to the app's documents folder: ecu_studio/exports/$base.bin "
        'and ecu_studio/exports/$base.manifest.json.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('cancelling the summary writes nothing', (tester) async {
    await h.ready();
    h.workspaceController.editCell(
      table: 'Fuel Map',
      row: 0,
      column: 0,
      value: 9,
    );
    await _pump(tester, h);
    await _tap(tester, find.byKey(_k('review')));
    await _tap(tester, find.byKey(_k('export')));
    await _tap(tester, find.byKey(_k('export_cancel')));
    expect((h.sink as FakeExportSink).saves, isEmpty);
    expect(find.byKey(_k('save_result')), findsNothing);
  });

  testWidgets('an export is never written over the opened file', (
    tester,
  ) async {
    (h.sink as FakeExportSink).result = const RomStudioSaveFailed(
      RomStudioSaveFailure.targetIsSource,
    );
    await h.ready();
    h.workspaceController.editCell(
      table: 'Fuel Map',
      row: 0,
      column: 0,
      value: 9,
    );
    await _pump(tester, h);
    await _tap(tester, find.byKey(_k('review')));
    await _tap(tester, find.byKey(_k('export')));
    await _tap(tester, find.byKey(_k('export_confirm')));
    // The sink was told which file the image came from.
    expect(
      (h.sink as FakeExportSink).saves.single.sourceId,
      '/storage/roms/stock.bin',
    );
    expect(
      find.text(
        'Nothing was written: the target would be the opened file itself.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a saved export can be continued and stays traced', (
    tester,
  ) async {
    await h.openImage();
    h.picker.willReturn(
      pickedFile('m.json', utf8.encode(manifestFor(baselineImage()).encode())),
    );
    await h.imageController.openManifest();
    await h.importDefinition();
    h.chooseProfile();
    h.workspaceController.editCell(
      table: 'Fuel Map',
      row: 0,
      column: 0,
      value: 9,
    );
    await _pump(tester, h);
    await _tap(tester, find.byKey(_k('review')));
    // Nothing saved yet, so there is nothing to continue from.
    expect(find.byKey(_k('continue_export')), findsNothing);
    await _tap(tester, find.byKey(_k('export')));
    await _tap(tester, find.byKey(_k('export_confirm')));
    final base = (h.sink as FakeExportSink).saves.single.baseName;
    expect(find.text('Continue editing the saved export'), findsOneWidget);

    await _tap(tester, find.byKey(_k('continue_export')));
    // Back on the workspace, now on the saved export, nothing changed yet.
    expect(find.byKey(_k('review_view')), findsNothing);
    // The file summary names the saved files; the exported files panel
    // lists them as well.
    final summary = find.byKey(_k('file_summary'));
    expect(
      find.descendant(of: summary, matching: find.text('$base.bin')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: summary, matching: find.text('$base.manifest.json')),
      findsOneWidget,
    );
    expect(
      find.text(
        'Continued from an export saved in this session. The record of that '
        'edit is kept only while this screen stays open.',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'Origin recorded in the manifest: an edited export of another '
        'image.',
      ),
      findsOneWidget,
    );
    expect(h.workspace.hasChanges, isFalse);

    h.workspaceController.editCell(
      table: 'Fuel Map',
      row: 1,
      column: 2,
      value: 47.3,
    );
    await tester.pumpAndSettle();
    await _tap(tester, find.byKey(_k('review')));
    await _tap(tester, find.byKey(_k('export')));
    expect(find.byKey(_k('export_summary')), findsOneWidget);
    expect(
      find.text('The manifest does not name the ECU profile the file is for.'),
      findsOneWidget,
    );
    expect(
      find.text(
        'This app does not read ROM files from an ECU, so it has not verified '
        'any file as an ECU readback. What a manifest states does not count '
        'for this.',
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining('cannot trace back to an original'),
      findsNothing,
    );
    await _tap(tester, find.byKey(_k('export_cancel')));
  });

  testWidgets('a reopened saved file is not traced to its edit', (
    tester,
  ) async {
    await h.openImage();
    h.picker.willReturn(
      pickedFile('m.json', utf8.encode(manifestFor(baselineImage()).encode())),
    );
    await h.imageController.openManifest();
    await h.importDefinition();
    h.chooseProfile();
    h.workspaceController.editCell(
      table: 'Fuel Map',
      row: 0,
      column: 0,
      value: 9,
    );
    final first = h.workspaceController.prepareExport()! as RomExported;
    await h.openImage(bytes: first.image.toBytes());
    h.picker.willReturn(
      pickedFile('m.json', utf8.encode(first.manifest.encode())),
    );
    await h.imageController.openManifest();
    h.chooseProfile();
    h.workspaceController.editCell(
      table: 'Fuel Map',
      row: 1,
      column: 2,
      value: 47.3,
    );
    await _pump(tester, h);
    expect(find.byKey(_k('continued_export')), findsNothing);
    await _tap(tester, find.byKey(_k('review')));
    await _tap(tester, find.byKey(_k('export')));
    expect(
      find.text(
        'This file is an edited export that this app cannot trace back to an '
        'original with a matching manifest. Only an export continued in this '
        'session can be traced, and only if its original was opened with its '
        'manifest.',
      ),
      findsOneWidget,
    );
    await _tap(tester, find.byKey(_k('export_cancel')));
  });

  testWidgets('a manifest profile reference is a statement, not a match', (
    tester,
  ) async {
    final profile = h.registry.matchableProfiles.single;
    await h.openImage();
    h.picker.willReturn(
      pickedFile(
        'm.json',
        utf8.encode(
          manifestFor(baselineImage(), profile: profileRef(profile)).encode(),
        ),
      ),
    );
    await h.imageController.openManifest();
    await h.importDefinition();
    h.chooseProfile();
    await _pump(tester, h);
    expect(
      find.text(
        "The file length equals the profile's ROM size, and the manifest names "
        'this same profile (ID, revision and hash). That is what the '
        'documents state. It does not show which ECU the file came from.',
      ),
      findsOneWidget,
    );
    // Tables are judged as with a size match alone.
    expect(find.text('Can be edited: 9'), findsOneWidget);

    // The same manifest naming revision 2 of the profile.
    h.picker.willReturn(
      pickedFile(
        'm.json',
        utf8.encode(
          manifestFor(
            baselineImage(),
            profile: profileRef(profile, revision: 2),
          ).encode(),
        ),
      ),
    );
    await _tap(tester, find.byKey(_k('open_manifest')));
    expect(
      find.text(
        'The manifest names a different profile (ID, revision or hash) than '
        'the one chosen, so tables stay view only.',
      ),
      findsOneWidget,
    );
    expect(find.text('Can be edited: 0'), findsOneWidget);
    expect(
      find.text(
        'The manifest names a different ECU profile (ID, revision or hash) '
        'than the one chosen.',
      ),
      findsWidgets,
    );
  });

  testWidgets('a step that reopens the workspace asks before dropping edits', (
    tester,
  ) async {
    await h.ready();
    h.workspaceController.editCell(
      table: 'Fuel Map',
      row: 0,
      column: 0,
      value: 9,
    );
    await _pump(tester, h);
    await _tap(tester, find.byKey(_k('open_another_file')));
    expect(find.text('Discard your edits?'), findsOneWidget);
    await _tap(tester, find.byKey(_k('discard_cancel')));
    expect(h.workspace.hasChanges, isTrue);
    expect(
      h.picker.asked.where((k) => k == RomStudioPickKind.romImage),
      hasLength(1),
    );

    h.picker.willReturn(null);
    await _tap(tester, find.byKey(_k('open_another_file')));
    await _tap(tester, find.byKey(_k('discard_confirm')));
    expect(
      h.picker.asked.where((k) => k == RomStudioPickKind.romImage),
      hasLength(2),
    );
  });

  testWidgets('compare verdicts, counts and attributed ranges', (tester) async {
    await h.openImage();
    await h.importDefinition();
    await _pump(tester, h);
    expect(
      find.text(
        'The comparison uses the file as it was opened, not your edits.',
      ),
      findsOneWidget,
    );
    h.picker.willReturn(pickedFile('same.bin', baselineBytes()));
    await _tap(tester, find.byKey(_k('compare')));
    expect(
      find.text('Identical: the two files have the same bytes.'),
      findsOneWidget,
    );
    expect(
      find.text('Bytes that differ: 0 of the 4096 compared.'),
      findsOneWidget,
    );

    h.picker.willReturn(
      pickedFile(
        'other.bin',
        bytesWith({
          0x305: [0x61],
          0x700: [1],
        }),
      ),
    );
    await _tap(tester, find.byKey(_k('compare')));
    expect(
      find.text('Different: the two files do not have the same bytes.'),
      findsOneWidget,
    );
    expect(
      find.text('Bytes that differ: 2 of the 4096 compared.'),
      findsOneWidget,
    );
    expect(
      find.text('From 0x305 up to, not including, 0x306: 1 bytes'),
      findsOneWidget,
    );
    expect(find.text('Tables that touch this range: Fuel Map'), findsOneWidget);
    expect(
      find.text('No table of the chosen definition covers this range.'),
      findsOneWidget,
    );

    h.picker.willReturn(pickedFile('short.bin', List.filled(16, 0)));
    await _tap(tester, find.byKey(_k('compare')));
    expect(
      find.text(
        'Not comparable: the two files cannot be compared byte by byte.',
      ),
      findsOneWidget,
    );
    expect(find.text('The two files have different lengths.'), findsOneWidget);
  });

  group('320 dp at 2.0x text', () {
    const narrow = Size(320, 640);

    Future<void> scrollThrough(
      WidgetTester tester,
      Finder list,
      Key bottom,
    ) async {
      for (var i = 0; i < 120; i++) {
        expect(tester.takeException(), isNull);
        final position = tester
            .state<ScrollableState>(_scrollableOf(list))
            .position;
        // A lazy list grows while it scrolls: the end is reached only once
        // its bottom widget has been built as well.
        if (position.pixels >= position.maxScrollExtent &&
            find.byKey(bottom).evaluate().isNotEmpty) {
          break;
        }
        await tester.drag(_scrollableOf(list), const Offset(0, -400));
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
      expect(find.byKey(bottom), findsOneWidget);
    }

    for (final locale in const [_en, Locale('de'), testUiLocale]) {
      testWidgets('empty screen ($locale)', (tester) async {
        await _pump(tester, h, locale: locale, size: narrow, textScale: 2.0);
        await scrollThrough(tester, find.byKey(_k('list')), _exportFiles);
      });

      testWidgets('every section with a problem in each ($locale)', (
        tester,
      ) async {
        await h.ready();
        h.picker.willReturn(pickedFile('m.json', utf8.encode('nope')));
        await h.imageController.openManifest();
        h.picker.willReturnMany([
          pickedFile('a-long-name-for-a-file.xml', const []),
        ]);
        await h.definitionController.importFiles();
        h.picker.willReturn(
          pickedFile(
            'second-file-to-compare.bin',
            bytesWith({
              0x305: [1],
            }),
          ),
        );
        await h.compareController.pickAndCompare();
        h.workspaceController.editCell(
          table: 'Rev Limit',
          row: 0,
          column: 0,
          value: 20000,
        );
        await _pump(tester, h, locale: locale, size: narrow, textScale: 2.0);
        await scrollThrough(tester, find.byKey(_k('list')), _exportFiles);
      });

      testWidgets('table page with the advanced view ($locale)', (
        tester,
      ) async {
        await h.ready();
        h.workspaceController.editCell(
          table: 'Fuel Map',
          row: 1,
          column: 2,
          value: 47.3,
        );
        await _pump(tester, h, locale: locale, size: narrow, textScale: 2.0);
        await tester.scrollUntilVisible(
          find.text('Fuel Map'),
          400,
          maxScrolls: 300,
          scrollable: _scrollableOf(find.byKey(_k('list'))),
        );
        await _tap(tester, find.text('Fuel Map'));
        final page = _scrollableOf(find.byKey(_k('table_view')));
        for (final key in ['cell_1_2', 'advanced']) {
          await tester.scrollUntilVisible(
            find.byKey(_k(key)),
            200,
            maxScrolls: 300,
            scrollable: page,
          );
          await _tap(tester, find.byKey(_k(key)));
        }
        expect(find.byKey(_k('cell_address')), findsOneWidget);
        await scrollThrough(tester, find.byKey(_k('table_view')), _k('redo'));
      });

      testWidgets('review page and export summary ($locale)', (tester) async {
        await h.ready();
        h.workspaceController.editCell(
          table: 'Fuel Map',
          row: 1,
          column: 2,
          value: 47.3,
        );
        await _pump(tester, h, locale: locale, size: narrow, textScale: 2.0);
        await tester.scrollUntilVisible(
          find.byKey(_k('review')),
          400,
          maxScrolls: 300,
          scrollable: _scrollableOf(find.byKey(_k('list'))),
        );
        await _tap(tester, find.byKey(_k('review')));
        await scrollThrough(
          tester,
          find.byKey(_k('review_view')),
          _k('export'),
        );
        await _tap(tester, find.byKey(_k('export')));
        await scrollThrough(
          tester,
          find.byKey(_k('export_summary')),
          _k('export_confirm'),
        );
        // After the save: the save result and the continue button, then the
        // workspace on the continued export with its notice.
        await _tap(tester, find.byKey(_k('export_confirm')));
        await scrollThrough(
          tester,
          find.byKey(_k('review_view')),
          _k('export'),
        );
        expect(find.byKey(_k('continue_export')), findsOneWidget);
        await _tap(tester, find.byKey(_k('continue_export')));
        await scrollThrough(tester, find.byKey(_k('list')), _exportFiles);
        await tester.scrollUntilVisible(
          find.byKey(_k('continued_export')),
          -400,
          maxScrolls: 300,
          scrollable: _scrollableOf(find.byKey(_k('list'))),
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('discard dialog ($locale)', (tester) async {
        await h.ready();
        h.workspaceController.editCell(
          table: 'Fuel Map',
          row: 0,
          column: 0,
          value: 9,
        );
        await _pump(tester, h, locale: locale, size: narrow, textScale: 2.0);
        await tester.scrollUntilVisible(
          find.byKey(_k('open_another_file')),
          400,
          maxScrolls: 300,
          scrollable: _scrollableOf(find.byKey(_k('list'))),
        );
        await _tap(tester, find.byKey(_k('open_another_file')));
        expect(find.byKey(_k('discard_dialog')), findsOneWidget);
        expect(tester.takeException(), isNull);
        await _tap(tester, find.byKey(_k('discard_cancel')));
        expect(tester.takeException(), isNull);
      });

      testWidgets('definition chooser ($locale)', (tester) async {
        await h.openImage();
        h.picker.willReturnMany([
          pickedFile(
            'combined.xml',
            utf8.encode(
              '<roms>${[for (var i = 0; i < 40; i++) '<rom><romid><xmlid>A-RATHER-LONG-DEFINITION-ID-$i</xmlid></romid></rom>'].join()}</roms>',
            ),
          ),
        ]);
        await h.definitionController.importFiles();
        await _pump(tester, h, locale: locale, size: narrow, textScale: 2.0);
        await tester.scrollUntilVisible(
          find.byKey(_k('choose_definition')),
          400,
          maxScrolls: 300,
          scrollable: _scrollableOf(find.byKey(_k('list'))),
        );
        await _tap(tester, find.byKey(_k('choose_definition')));
        await scrollThrough(
          tester,
          find.byKey(_k('definition_picker')),
          _k('definition_picker_close'),
        );
      });

      testWidgets('profile picker ($locale)', (tester) async {
        await h.openImage();
        await _pump(tester, h, locale: locale, size: narrow, textScale: 2.0);
        await tester.scrollUntilVisible(
          find.byKey(_k('choose_profile')),
          400,
          maxScrolls: 300,
          scrollable: _scrollableOf(find.byKey(_k('list'))),
        );
        await _tap(tester, find.byKey(_k('choose_profile')));
        await scrollThrough(
          tester,
          find.byKey(_k('profile_picker')),
          _k('profile_picker_close'),
        );
      });
    }
  });

  group('accessibility', () {
    Future<void> expectGuidelines(WidgetTester tester) async {
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    }

    testWidgets('the empty screen', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, h);
      await expectGuidelines(tester);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Open ROM file')),
        isSemantics(
          label: 'Open ROM file',
          isButton: true,
          hasTapAction: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('the full screen with every section', (tester) async {
      final handle = tester.ensureSemantics();
      await h.ready();
      h.picker.willReturn(pickedFile('same.bin', baselineBytes()));
      await h.compareController.pickAndCompare();
      h.workspaceController.editCell(
        table: 'Fuel Map',
        row: 0,
        column: 0,
        value: 9,
      );
      await _pump(tester, h);
      await expectGuidelines(tester);
      // An icon-only control is named by its tooltip.
      expect(find.byTooltip('Copy the full hash'), findsOneWidget);
      expect(
        tester
            .getSemantics(find.byKey(_k('copy_hash')))
            .getSemanticsData()
            .tooltip,
        'Copy the full hash',
      );
      handle.dispose();
    });

    testWidgets('the table page', (tester) async {
      final handle = tester.ensureSemantics();
      await h.ready();
      await _pump(tester, h);
      await _openFuelMap(tester);
      await _tap(tester, find.byKey(_k('cell_0_0')));
      await expectGuidelines(tester);
      expect(
        tester.getSemantics(find.byKey(_k('cell_0_1'))),
        isSemantics(
          label: 'Row 1, column 2',
          value: '16',
          isButton: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('the profile picker, export summary and discard dialog', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await h.ready();
      h.workspaceController.editCell(
        table: 'Fuel Map',
        row: 0,
        column: 0,
        value: 9,
      );
      await _pump(tester, h);

      // The discard dialog is a plain dialog: both guidelines over the tree.
      await _tap(tester, find.byKey(_k('open_another_file')));
      await expectGuidelines(tester);
      for (final label in ['Cancel', 'Discard edits']) {
        expect(
          tester.getSemantics(find.bySemanticsLabel(label)),
          isSemantics(
            label: label,
            isButton: true,
            hasTapAction: true,
            hasEnabledState: true,
            isEnabled: true,
            isFocusable: true,
          ),
        );
      }
      await _tap(tester, find.byKey(_k('discard_cancel')));

      // The adaptive sheets: the shared modal leaves an unlabelled tap node
      // behind the sheet (lib/ui/adaptive), so labels are checked per control.
      await _tap(tester, find.byKey(_k('choose_profile')));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      expect(
        tester.getSemantics(find.byKey(_k('profile_option_0'))).label,
        contains('Your statement: this file is for profile workspace_test_ecu'),
      );
      expect(
        tester.getSemantics(find.byKey(_k('profile_option_none'))).label,
        'No profile',
      );
      expect(find.bySemanticsLabel('Close'), findsOneWidget);
      await _tap(tester, find.byKey(_k('profile_picker_close')));

      await _tap(tester, find.byKey(_k('review')));
      await _tap(tester, find.byKey(_k('export')));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      for (final label in ['Cancel', 'Write the new files']) {
        expect(
          tester.getSemantics(find.bySemanticsLabel(label)),
          isSemantics(
            label: label,
            isButton: true,
            hasTapAction: true,
            hasEnabledState: true,
            isEnabled: true,
            isFocusable: true,
          ),
        );
      }
      handle.dispose();
    });

    testWidgets('the review page', (tester) async {
      final handle = tester.ensureSemantics();
      await h.ready();
      h.workspaceController.editCell(
        table: 'Fuel Map',
        row: 0,
        column: 0,
        value: 9,
      );
      await _pump(tester, h);
      await _tap(tester, find.byKey(_k('review')));
      await expectGuidelines(tester);

      // After a save the page also offers to continue from the export.
      await _tap(tester, find.byKey(_k('export')));
      await _tap(tester, find.byKey(_k('export_confirm')));
      await tester.ensureVisible(find.byKey(_k('continue_export')));
      await tester.pumpAndSettle();
      await expectGuidelines(tester);
      expect(
        tester.getSemantics(
          find.bySemanticsLabel('Continue editing the saved export'),
        ),
        isSemantics(
          label: 'Continue editing the saved export',
          isButton: true,
          hasTapAction: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
        ),
      );
      handle.dispose();
    });
  });
}
