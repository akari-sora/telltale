/// The dashboard says what was read while nobody was looking.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:torque_obd/obd/telemetry.dart';
import 'package:torque_obd/state/background_monitoring.dart';
import 'package:torque_obd/ui/screens/dashboard/dashboard_screen.dart';
import 'package:torque_obd/ui/widgets/background_monitoring_notice.dart';

import 'support/dashboard_harness.dart';
import 'support/localized_app.dart';

final _start = DateTime(2026, 12, 29, 12);

BackgroundMonitoringReport _report({
  int drops = 0,
  int returns = 0,
  BackgroundMonitoringStop? stop,
}) => BackgroundMonitoringReport(
  startedAt: _start,
  endedAt: _start.add(const Duration(minutes: 2, seconds: 5)),
  readings: 1234,
  longestGap: const Duration(milliseconds: 1240),
  drops: drops,
  returns: returns,
  stop: stop,
);

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  Locale locale = testUiLocale,
}) async {
  final container = ProviderContainer();
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: localizedMaterialApp(
        locale: locale,
        home: const Scaffold(
          body: SingleChildScrollView(child: BackgroundMonitoringNotice()),
        ),
      ),
    ),
  );
  return container;
}

void main() {
  const notice = Key('background_monitoring_notice');

  testWidgets('says nothing until there is something to say', (tester) async {
    await _pump(tester);
    expect(find.byKey(notice), findsNothing);
  });

  testWidgets('gives the length, the count and the longest gap', (
    tester,
  ) async {
    final container = await _pump(tester);
    container
        .read(backgroundMonitoringReportProvider.notifier)
        .show(_report());
    await tester.pump();
    expect(find.text('背景監看 2:05'), findsOneWidget);
    expect(find.text('讀到 1234 筆 · 最長間隔 1.2 秒'), findsOneWidget);
    expect(
      find.textContaining('藍牙斷線'),
      findsNothing,
      reason: 'a link that held is not news',
    );

    await tester.tap(find.byKey(const Key('background_monitoring_dismiss')));
    await tester.pump();
    expect(find.byKey(notice), findsNothing);
  });

  testWidgets('names the drops, and why the reading ended', (tester) async {
    final container = await _pump(tester, locale: const Locale('en'));
    final controller = container.read(
      backgroundMonitoringReportProvider.notifier,
    );
    controller.show(
      _report(
        drops: 2,
        returns: 1,
        stop: BackgroundMonitoringStop.connectionNotRestored,
      ),
    );
    await tester.pump();
    expect(find.text('Bluetooth drops: 2 · reconnected: 1'), findsOneWidget);
    expect(
      find.text('The connection ended and was not restored.'),
      findsOneWidget,
    );

    controller.show(_report(stop: BackgroundMonitoringStop.noVehicleData));
    await tester.pump();
    expect(
      find.text('The car sent no data for 30 minutes, so reading stopped.'),
      findsOneWidget,
    );
  });

  testWidgets('is on the dashboard', (tester) async {
    await pumpDashboard(tester, snapshot: const TelemetrySnapshot());
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DashboardScreen)),
    );
    expect(find.byKey(notice), findsNothing);
    container
        .read(backgroundMonitoringReportProvider.notifier)
        .show(_report());
    await tester.pump();
    expect(find.byKey(notice), findsOneWidget);
  });

  test('the clock grows an hours place only when it needs one', () {
    expect(backgroundMonitoringClock(const Duration(seconds: 7)), '0:07');
    expect(
      backgroundMonitoringClock(const Duration(minutes: 59, seconds: 59)),
      '59:59',
    );
    expect(
      backgroundMonitoringClock(const Duration(hours: 1, seconds: 3)),
      '1:00:03',
    );
  });
}
