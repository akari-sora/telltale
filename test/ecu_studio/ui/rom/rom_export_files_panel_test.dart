// The exported files panel on the ROM workspace and its review page: what is
// listed, what a copy hands over, and deletion. The folder and the system
// dialog are the harness's fakes; their production versions are pinned in
// test/ecu_studio/state/rom/rom_studio_exports_test.dart.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_exports.dart';
import 'package:torque_obd/ui/screens/ecu_studio/ecu_studio_routes.dart';
import 'package:torque_obd/ui/screens/ecu_studio/rom/ecu_studio_rom_screen.dart';

import '../../../support/localized_app.dart';
import '../../state/rom/support/rom_studio_harness.dart';

const _en = Locale('en');

Key _k(String name) => Key('ecu_studio_export_$name');
Key _rom(String name) => Key('ecu_studio_rom_$name');

const _imageName = 'stock-edited-0123abcd.bin';
const _manifestName = 'stock-edited-0123abcd.manifest.json';

const _notice =
    "Exported files stay in this app's private storage until you delete "
    'them. Save a copy hands one file to the place you choose in the system '
    'dialog. An edited ROM image is your private data: a copy saved to a '
    'cloud folder leaves this phone.';

Future<void> _pump(
  WidgetTester tester,
  RomHarness h, {
  Locale locale = _en,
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
  await tester.pump(Duration.zero);
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// One export on storage, an image and its manifest; the manifest is the
/// newer file.
void _twoFiles(RomHarness h) {
  h.exportStore.addPair('stock-edited-0123abcd', List.filled(4096, 1), [
    123,
    125,
  ]);
}

void main() {
  late RomHarness h;

  setUp(() => h = RomHarness());
  tearDown(() {
    expect(h.picker.answers, isEmpty, reason: 'unused dialog answers');
    h.dispose();
  });

  testWidgets('exports on storage are listed, newest first, with the notice', (
    tester,
  ) async {
    _twoFiles(h);
    await _pump(tester, h);
    // Shown before any ROM file is open: earlier exports stay reachable.
    expect(find.byKey(_rom('file_empty')), findsOneWidget);
    expect(find.text('EXPORTED FILES IN THIS APP'), findsOneWidget);
    expect(find.text(_notice), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(_k('file_0')),
        matching: find.text(_manifestName),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(_k('file_1')),
        matching: find.text(_imageName),
      ),
      findsOneWidget,
    );
    expect(find.text('Size in bytes: 4096'), findsOneWidget);
    expect(find.text('Size in bytes: 2'), findsOneWidget);
    expect(find.byKey(_k('empty')), findsNothing);
  });

  testWidgets('an empty folder says so', (tester) async {
    await _pump(tester, h);
    expect(
      find.text('No exported files are stored in this app.'),
      findsOneWidget,
    );
    expect(find.byKey(_k('list_failed')), findsNothing);
  });

  testWidgets('a folder that cannot be read is not called empty', (
    tester,
  ) async {
    h.exportStore.failListing = true;
    await _pump(tester, h);
    expect(
      find.text('The list of exported files could not be read.'),
      findsOneWidget,
    );
    expect(
      find.text('No exported files are stored in this app.'),
      findsNothing,
    );
  });

  testWidgets('a copy hands that one file to the dialog and says so', (
    tester,
  ) async {
    _twoFiles(h);
    await _pump(tester, h);
    await _tap(tester, find.byKey(_k('save_1')));
    final save = h.saver.saved.single;
    expect(save.fileName, _imageName);
    expect(save.bytes, List.filled(4096, 1));
    expect(save.mimeType, 'application/octet-stream');
    expect(
      find.text(
        '$_imageName was handed to the place you chose. This app cannot read '
        'it back there, and a cloud folder may still be uploading it.',
      ),
      findsOneWidget,
    );

    h.saver.answer = false;
    await _tap(tester, find.byKey(_k('save_0')));
    expect(
      find.text(
        'No copy of $_manifestName was saved: the dialog was closed without '
        'choosing a place.',
      ),
      findsOneWidget,
    );
    // Copies never remove the app's own file.
    expect(h.exportStore.files.keys, [_imageName, _manifestName]);
  });

  testWidgets('deleting asks first, and cancelling keeps the file', (
    tester,
  ) async {
    _twoFiles(h);
    await _pump(tester, h);
    await _tap(tester, find.byKey(_k('delete_1')));
    expect(find.byKey(_k('delete_dialog')), findsOneWidget);
    expect(find.text('Delete from this app?'), findsOneWidget);
    // An export is two files and goes as one: the question names both.
    expect(
      find.text(
        '$_imageName and $_manifestName, the two files of this export, will '
        "be removed from this app's storage. Copies you saved elsewhere are "
        'not affected. This cannot be undone.',
      ),
      findsOneWidget,
    );
    await _tap(tester, find.byKey(_k('delete_cancel')));
    expect(h.exportStore.deleted, isEmpty);
    expect(find.text(_imageName), findsOneWidget);

    await _tap(tester, find.byKey(_k('delete_1')));
    await _tap(tester, find.byKey(_k('delete_confirm')));
    expect(h.exportStore.deleted, [_imageName, _manifestName]);
    expect(
      find.text(
        '$_imageName and the other file of its export were deleted from this '
        'app.',
      ),
      findsOneWidget,
    );
    expect(find.text(_imageName), findsNothing);
    expect(find.text(_manifestName), findsNothing);
  });

  testWidgets('a refusal is named and nothing is handed over', (tester) async {
    _twoFiles(h);
    h.exportStore.refuseWith = EcuStudioExportFileOutcome.busy;
    await _pump(tester, h);
    await _tap(tester, find.byKey(_k('save_0')));
    expect(h.saver.saved, isEmpty);
    expect(
      find.text(
        'Nothing was done: another recording, export or share is in '
        'progress. Try again when it has finished.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('right after an export both files can be taken out or deleted', (
    tester,
  ) async {
    await h.ready();
    h.workspaceController.editCell(
      table: 'Fuel Map',
      row: 1,
      column: 2,
      value: 47.3,
    );
    await _pump(tester, h);
    await _tap(tester, find.byKey(_rom('review')));
    await _tap(tester, find.byKey(_rom('export')));
    await _tap(tester, find.byKey(_rom('export_confirm')));
    final base = (h.sink as FakeExportSink).saves.single.baseName;
    final saved = find.byKey(_rom('saved_files'));
    expect(saved, findsOneWidget);
    expect(find.byKey(_rom('save_result')), findsOneWidget);
    expect(
      find.descendant(of: saved, matching: find.text('$base.bin')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: saved, matching: find.text('$base.manifest.json')),
      findsOneWidget,
    );

    // Newest first: the manifest, then the image.
    await _tap(
      tester,
      find.descendant(of: saved, matching: find.byKey(_k('save_0'))),
    );
    expect(h.saver.saved.single.fileName, '$base.manifest.json');

    await _tap(
      tester,
      find.descendant(of: saved, matching: find.byKey(_k('delete_1'))),
    );
    await _tap(tester, find.byKey(_k('delete_confirm')));
    expect(h.exportStore.deleted, ['$base.bin', '$base.manifest.json']);
    // The result no longer claims both files are in the documents folder.
    expect(find.byKey(_rom('save_result')), findsNothing);
    expect(
      find.text(
        '$base.bin and the other file of its export were deleted from this '
        'app.',
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: saved, matching: find.text('$base.manifest.json')),
      findsNothing,
    );
  });

  group('320 dp at 2.0x text', () {
    for (final locale in const [_en, Locale('de'), testUiLocale]) {
      testWidgets('the panel with files and an outcome ($locale)', (
        tester,
      ) async {
        _twoFiles(h);
        h.exportStore.add(
          'a-rather-long-export-name-without-spaces-edited-89abcdef.bin',
          [1],
        );
        await _pump(
          tester,
          h,
          locale: locale,
          size: const Size(320, 640),
          textScale: 2.0,
        );
        final list = find
            .descendant(
              of: find.byKey(_rom('list')),
              matching: find.byType(Scrollable),
            )
            .first;
        // The lazy list builds the panel only once it is scrolled to.
        Future<void> reach(Key key) => tester.scrollUntilVisible(
          find.byKey(key),
          400,
          maxScrolls: 300,
          scrollable: list,
        );
        await reach(_k('delete_0'));
        await _tap(tester, find.byKey(_k('delete_0')));
        expect(find.byKey(_k('delete_dialog')), findsOneWidget);
        expect(tester.takeException(), isNull);
        await _tap(tester, find.byKey(_k('delete_cancel')));
        expect(tester.takeException(), isNull);
        await reach(_k('save_2'));
        await _tap(tester, find.byKey(_k('save_2')));
        await reach(_k('outcome'));
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('every control is labelled, large enough and names its file', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    _twoFiles(h);
    await _pump(tester, h);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    expect(
      tester.getSemantics(find.byKey(_k('save_1'))),
      isSemantics(
        label: 'Save a copy of $_imageName',
        isButton: true,
        hasTapAction: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
      ),
    );
    expect(
      tester.getSemantics(find.byKey(_k('delete_1'))),
      isSemantics(
        label: 'Delete $_imageName from this app',
        isButton: true,
        hasTapAction: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
      ),
    );
    await _tap(tester, find.byKey(_k('delete_1')));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await _tap(tester, find.byKey(_k('delete_cancel')));
    handle.dispose();
  });
}
