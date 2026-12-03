import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/state/ecu_studio/logger_selection_controller.dart';

import 'support/logger_harness.dart';

void main() {
  LoggerSelectionController controller(LoggerHarness h) =>
      h.container.read(ecuStudioLoggerSelectionProvider.notifier);

  test('requests per cycle follow first-fit decreasing', () {
    expect(loggerRequestsPerCycle([], 4), 0);
    expect(loggerRequestsPerCycle([1], 4), 1);
    // [4] [2,1,1]
    expect(loggerRequestsPerCycle([1, 1, 2, 4], 4), 2);
    // [4] [4] [2,2] [1]
    expect(loggerRequestsPerCycle([2, 4, 1, 2, 4], 4), 4);
    // [2,1] [2] with a cap of 3
    expect(loggerRequestsPerCycle([1, 2, 2], 3), 2);
    expect(loggerRequestsPerCycle([4], 3), isNull);
  });

  test('the selection keeps the order of choice and reports the cap', () async {
    final h = LoggerHarness(profile: testProfile(maxSelectedParameters: 2));
    addTearDown(h.dispose);
    await h.ready();
    expect(h.selection.cap, 2);
    expect(controller(h).toggle('P8'), LoggerSelectionChange.added);
    expect(controller(h).toggle('P1'), LoggerSelectionChange.added);
    expect(h.selection.ids, ['P8', 'P1']);
    expect(h.selection.isFull, isTrue);
    expect(controller(h).toggle('P2'), LoggerSelectionChange.capReached);
    expect(h.selection.ids, ['P8', 'P1']);
    expect(controller(h).toggle('P8'), LoggerSelectionChange.removed);
    expect(controller(h).toggle('P2'), LoggerSelectionChange.added);
    expect(h.selection.ids, ['P1', 'P2']);
  });

  test('an entry the ECU does not support cannot be selected', () async {
    final h = LoggerHarness();
    addTearDown(h.dispose);
    await h.ready();
    expect(controller(h).toggle('P_OFF'), LoggerSelectionChange.notAvailable);
    expect(
      controller(h).toggle('P_DERIVED'),
      LoggerSelectionChange.notAvailable,
    );
    expect(controller(h).toggle('nope'), LoggerSelectionChange.notAvailable);
    expect(h.selection.ids, isEmpty);
    expect(h.selection.requestsPerCycle, isNull);
  });

  test(
    'the predicted request count is the one the logger starts with',
    () async {
      final h = LoggerHarness(profile: testProfile(maxAddressesPerRequest: 4));
      addTearDown(h.dispose);
      await h.ready();
      // 1 + 1 + 2 + 4 addresses with at most 4 per request: [P_U32] [P8 P1 P2].
      h.select(['P1', 'P2', 'P8', 'P_U32']);
      expect(h.selection.requestsPerCycle, 2);
      await h.start();
      expect(h.run.requestsPerCycle, 2);
      h.runController.stop();
      expect(h.link.unscripted, 0);
    },
  );

  test('the selection is locked while a run is active', () async {
    final h = LoggerHarness();
    addTearDown(h.dispose);
    await h.ready();
    h.select(['P1']);
    await h.start();
    expect(controller(h).toggle('P2'), LoggerSelectionChange.locked);
    expect(controller(h).toggle('P1'), LoggerSelectionChange.locked);
    controller(h).clear();
    expect(h.selection.ids, ['P1']);
    h.runController.stop();
    expect(controller(h).toggle('P2'), LoggerSelectionChange.added);
  });

  test('a new ECU answer empties the selection', () async {
    final h = LoggerHarness();
    addTearDown(h.dispose);
    await h.ready();
    h.select(['P1', 'P2']);
    await h.connect();
    expect(h.selection.ids, isEmpty);
    h.select(['P1']);
    h.retireLink();
    expect(h.selection.ids, isEmpty);
  });
}
