// The exported logs panel on the logger screen. The panel itself is the
// ROM workspace's (test/ecu_studio/ui/rom/rom_export_files_panel_test.dart);
// these pin that the logger shows it with or without an adapter session,
// over the real logs folder, and that a deleted log is no longer named.
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:torque_obd/state/ecu_studio/logger_export_controller.dart';
import 'package:torque_obd/ui/screens/ecu_studio/ecu_studio_routes.dart';
import 'package:torque_obd/ui/screens/ecu_studio/logger/ecu_studio_logger_screen.dart';

import '../../../support/localized_app.dart';
import '../../state/logger/support/logger_harness.dart';
import '../../state/rom/support/fake_file_picker_platform.dart';

const _en = Locale('en');

Key _k(String name) => Key('ecu_studio_export_$name');

const _notice =
    "Exported logs stay in this app's private storage until you delete them. "
    'Save a copy hands one CSV file to the place you choose in the system '
    'dialog: its logged values, and the ECU ID if you included it. A copy '
    'saved to a cloud folder leaves this phone.';

Future<void> _pump(
  WidgetTester tester,
  LoggerHarness h, {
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
    initialLocation: EcuStudioRoutes.logger,
    routes: [
      GoRoute(
        path: EcuStudioRoutes.logger,
        builder: (_, _) => const EcuStudioLoggerScreen(),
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
  await tester.pump();
}

/// Lets the real file system answer, then draws the result.
///
/// The listing was started inside the test's fake clock, so each answer of
/// the real file system is delivered to it only by the next pump: real time
/// and pumps alternate until the folder is listed and no action is running.
Future<void> _settleFiles(WidgetTester tester, LoggerHarness h) async {
  for (var i = 0; i < 200; i++) {
    final files = h.container.read(ecuStudioLoggerExportFilesProvider);
    final value = files.value;
    if (!files.isLoading && value != null && !value.working) break;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump();
  }
  // The last answer may have landed after the last frame.
  await tester.pump();
}

void main() {
  late Directory root;
  late Directory logs;
  late LoggerHarness h;
  late FilePickerPlatform original;
  late FakeFilePickerPlatform platform;

  setUp(() {
    root = Directory.systemTemp.createTempSync('logger_files_screen_test');
    logs = Directory('${root.path}/logs')..createSync();
    h = LoggerHarness(exportDirectory: logs);
    original = FilePickerPlatform.instance;
    platform = FakeFilePickerPlatform();
    FilePickerPlatform.instance = platform;
  });

  tearDown(() {
    FilePickerPlatform.instance = original;
    expect(h.link.unscripted, 0);
    h.dispose();
    root.deleteSync(recursive: true);
  });

  testWidgets('a log on storage is reachable without an adapter session', (
    tester,
  ) async {
    File('${logs.path}/ssm-log-20260101T000000Z.csv').writeAsStringSync('x\n');
    await _pump(tester, h);
    await _settleFiles(tester, h);
    expect(find.byKey(const Key('ecu_studio_logger_no_link')), findsOneWidget);
    expect(find.text('EXPORTED LOGS IN THIS APP'), findsOneWidget);
    expect(find.text(_notice), findsOneWidget);
    expect(find.text('ssm-log-20260101T000000Z.csv'), findsOneWidget);
    expect(find.text('Size in bytes: 2'), findsOneWidget);

    await tester.tap(find.byKey(_k('save_0')));
    await tester.pump();
    await _settleFiles(tester, h);
    expect(platform.saves.single.fileName, 'ssm-log-20260101T000000Z.csv');
    expect(platform.saves.single.mimeType, 'text/csv');
    expect(
      find.text(
        'ssm-log-20260101T000000Z.csv was handed to the place you chose. '
        'This app cannot read it back there, and a cloud folder may still be uploading it.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('the offline export list identifies rig network logs', (tester) async {
    const name = 'ssm-log-simulated-rig-network-20260101T000000Z.csv';
    File('${logs.path}/$name').writeAsStringSync(
      '# Source: simulated adapter (rig build, network simulator)\n',
    );
    await _pump(tester, h);
    await _settleFiles(tester, h);
    expect(find.text(name), findsOneWidget);
    expect(find.textContaining('network simulator in the rig build'), findsOneWidget);
  });

  testWidgets('a deleted log is no longer named as the last export', (
    tester,
  ) async {
    await h.ready();
    h.select(['P1', 'P2']);
    await h.start();
    await _pump(tester, h);
    h.link.script.add(LinkStep.reply([0xE8, 0x80, 0x3C]));
    await h.time.advance(Duration.zero);
    h.runController.stop();
    await tester.pump();
    await tester.runAsync(() async {
      await tester.tap(
        find.byKey(const Key('ecu_studio_logger_export_button')),
      );
      for (var i = 0; i < 50 && h.export.path == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    await _settleFiles(tester, h);
    const name = 'ssm-log-20261202T101530Z.csv';
    expect(
      find.text('Exported 1 samples to: ${logs.path}/$name'),
      findsOneWidget,
    );
    expect(find.text(name), findsOneWidget);

    await tester.ensureVisible(find.byKey(_k('delete_0')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(_k('delete_0')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(_k('delete_confirm')));
    await tester.pumpAndSettle();
    await _settleFiles(tester, h);
    expect(File('${logs.path}/$name').existsSync(), isFalse);
    expect(find.text('$name was deleted from this app.'), findsOneWidget);
    expect(find.textContaining('Exported 1 samples to:'), findsNothing);
  });

  for (final locale in const [_en, Locale('de'), testUiLocale]) {
    testWidgets('320 dp at 2.0x text with a listed log ($locale)', (
      tester,
    ) async {
      File('${logs.path}/ssm-log-20260101T000000Z.csv').writeAsStringSync('x');
      await _pump(
        tester,
        h,
        locale: locale,
        size: const Size(320, 640),
        textScale: 2.0,
      );
      final list = find
          .descendant(
            of: find.byKey(const Key('ecu_studio_logger_list')),
            matching: find.byType(Scrollable),
          )
          .first;
      // The lazy list builds the panel, and so starts the listing, only
      // once it is scrolled to.
      await tester.scrollUntilVisible(
        find.byKey(_k('files')),
        400,
        maxScrolls: 300,
        scrollable: list,
      );
      await _settleFiles(tester, h);
      await tester.scrollUntilVisible(
        find.byKey(_k('delete_0')),
        400,
        maxScrolls: 300,
        scrollable: list,
      );
      expect(find.text('ssm-log-20260101T000000Z.csv'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
