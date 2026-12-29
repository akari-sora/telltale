/// Reading on with the screen locked, and picking a dropped link up again.
///
/// iOS, Bluetooth LE. The session keeps its periodic reader when the app
/// leaves the screen and closes everything else, waits for an adapter that
/// drops, and says afterwards what it read. No host this runs on may do any
/// of that by default, so the capability is switched on by hand, and the
/// first group holds the hosts that do not have it to what they did before.
///
/// What this cannot show is iOS: whether the process is woken, for how long,
/// and whether a held connection request survives. Only a phone can.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:torque_obd/obd/elm327_client.dart';
import 'package:torque_obd/obd/pid/pid_library.dart';
import 'package:torque_obd/obd/polling_engine.dart';
import 'package:torque_obd/obd/telemetry.dart';
import 'package:torque_obd/obd/transport/demo_transport.dart';
import 'package:torque_obd/obd/transport/obd_transport.dart';
import 'package:torque_obd/state/background_monitoring.dart';
import 'package:torque_obd/state/obd_session.dart';
import 'package:torque_obd/state/pid_registry.dart';
import 'package:torque_obd/state/settings.dart';

const _adapter = LastAdapter(
  id: '5F3A1C52-0000-4000-8000-000000000001',
  name: 'OBDBLE',
  kind: TransportKind.bluetoothLe,
);

/// A session whose wait for the adapter is observable and scriptable.
///
/// Still goes through `connectForTest`, so the real `_connect` claims its
/// generation as `reconnectWhenAdapterReturns` would.
class _Session extends ObdSession {
  final waits = <({LastAdapter adapter, Duration linkTimeout})>[];
  final oneShots = <LastAdapter>[];
  bool Function()? stillWanted;

  /// What the next attempt connects through.
  ObdTransport Function() nextTransport = _RecordingTransport.new;

  @override
  Future<bool> reconnectWhenAdapterReturns(
    LastAdapter adapter, {
    required Duration linkTimeout,
    required bool Function() stillWanted,
  }) {
    waits.add((adapter: adapter, linkTimeout: linkTimeout));
    this.stillWanted = stillWanted;
    return connectForTest(nextTransport(), adapter.kind, adapter: adapter);
  }

  @override
  Future<bool> reconnectRememberedAdapter(LastAdapter adapter) {
    oneShots.add(adapter);
    return connectForTest(nextTransport(), adapter.kind, adapter: adapter);
  }
}

/// The simulator, keeping every command it was sent.
class _RecordingTransport extends DemoTransport {
  final written = <String>[];

  /// Commands that get no answer.
  final silent = <String>{};

  /// Reports the link closed, as a peripheral carried out of range does.
  void drop() => setConnected(false);

  @override
  Future<void> write(List<int> data) async {
    final command = ascii.decode(data, allowInvalid: true).trim().toUpperCase();
    written.add(command);
    if (silent.contains(command)) return;
    await super.write(data);
  }
}

/// Opens only when the test says so: an adapter that is out of range.
class _HeldTransport extends _RecordingTransport {
  final gate = Completer<void>();

  @override
  Future<void> connect() async {
    await gate.future;
    await super.connect();
  }
}

class _RefusingTransport extends _RecordingTransport {
  @override
  Future<void> connect() async => throw const TransportException(
    'The link did not open.',
    issue: TransportIssue.bleLinkFailed,
  );
}

Future<void> _eventually(
  bool Function() condition, {
  String? reason,
  Duration timeout = const Duration(seconds: 12),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) {
      fail(reason ?? 'condition did not become true before $timeout');
    }
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}

/// Long enough for something unwanted to have started and published.
Future<void> _settle() =>
    Future<void>.delayed(const Duration(milliseconds: 300));

final class _Rig {
  _Rig(this.container, this.session);

  final ProviderContainer container;
  final _Session session;
  final states = <ObdConnectionState>[];
  final snapshots = <TelemetrySnapshot>[];

  /// Process uptime, for how long a session has lasted.
  Duration uptime = Duration.zero;

  /// How far the wall clock is ahead of the test's own.
  Duration ahead = Duration.zero;

  ObdConnectionState get state => container.read(obdSessionProvider);

  BackgroundMonitoringReport? get report =>
      container.read(backgroundMonitoringReportProvider);

  Future<_RecordingTransport> connect({
    _RecordingTransport? transport,
    TransportKind kind = TransportKind.bluetoothLe,
  }) async {
    final link = transport ?? _RecordingTransport();
    expect(
      await session.connectForTest(link, kind, adapter: _adapter),
      isTrue,
    );
    return link;
  }

  /// Connected for long enough to count, and past the questions asked once.
  Future<_RecordingTransport> settled({
    TransportKind kind = TransportKind.bluetoothLe,
  }) async {
    final link = await connect(kind: kind);
    await _eventually(
      () => session.engine!.supportDiscoveryComplete,
      reason: 'the first questions never finished',
    );
    await reading();
    uptime += const Duration(seconds: 11);
    return link;
  }

  /// Waits for a reading taken after now.
  Future<void> reading() async {
    final since = DateTime.now();
    await _eventually(
      () => snapshots.any(
        (s) => s.readings.values.any((r) => r.timestamp.isAfter(since)),
      ),
      reason: 'nothing was read',
    );
  }

  Iterable<String> get exportedNotes => session
      .exportableRecord!
      .transcript
      .entries
      .map((e) => e.note)
      .whereType<String>();
}

void _lock(TestWidgetsFlutterBinding binding) => binding
  ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
  ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
  ..handleAppLifecycleStateChanged(AppLifecycleState.paused);

void _unlock(TestWidgetsFlutterBinding binding) => binding
  ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
  ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
  ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);

Future<_Rig> _rig({bool capable = true}) async {
  SharedPreferences.setMockInitialValues({
    'last_adapter_v1': _adapter.encode(),
  });
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      obdSessionProvider.overrideWith(_Session.new),
    ],
  );
  addTearDown(container.dispose);
  final session = container.read(obdSessionProvider.notifier) as _Session;
  final rig = _Rig(container, session);
  if (capable) session.monitorsInBackground = true;
  session.automaticReconnectClock = () => rig.uptime;
  session.wallClock = () => DateTime.now().add(rig.ahead);
  container.listen(obdSessionProvider, (_, next) => rig.states.add(next));
  final sub = session.telemetryStream.listen(rig.snapshots.add);
  addTearDown(sub.cancel);
  return rig;
}

Reading _value(DateTime at, {String pid = 'rpm'}) => Reading(
  pid: pid == 'rpm' ? PidLibrary.engineRpm : PidLibrary.vehicleSpeed,
  value: 1,
  rawBytes: const [1],
  timestamp: at,
);

TelemetrySnapshot _snapshot(List<Reading> readings) => TelemetrySnapshot(
  readings: {for (final reading in readings) reading.pid.id: reading},
);

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });

  tearDown(() {
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });

  group('a host or a link that cannot', () {
    test('no host running this test has it by default', () async {
      final rig = await _rig(capable: false);
      expect(rig.session.monitorsInBackground, isFalse);
    });

    test('stops reading when the app leaves the screen', () async {
      final rig = await _rig(capable: false);
      await rig.settled();
      _lock(binding);
      await _eventually(() => !rig.session.engine!.isRunning);
      _unlock(binding);
      await _eventually(() => rig.session.isForeground);
      expect(rig.report, isNull);
    });

    test('stops reading over Wi-Fi even where Bluetooth LE would go on',
        () async {
      final rig = await _rig();
      await rig.settled(kind: TransportKind.wifi);
      _lock(binding);
      await _eventually(() => !rig.session.engine!.isRunning);
      expect(rig.report, isNull);
    });

    test('does not wait for an adapter whose link closed', () async {
      final rig = await _rig(capable: false);
      final link = await rig.settled();
      link.drop();
      await _settle();
      expect(rig.state.phase, ConnectionPhase.failed);
      expect(rig.session.waits, isEmpty);
      expect(rig.session.oneShots, isEmpty);
    });
  });

  group('with the screen locked', () {
    test('the car goes on being read, and the unlock says so', () async {
      final rig = await _rig();
      final link = await rig.settled();
      final session = rig.session;

      _lock(binding);
      expect(session.isForeground, isFalse);
      await rig.reading();
      await _settle();
      await rig.reading();
      expect(session.engine!.isRunning, isTrue);
      expect(
        session.engine!.voltageRefreshInterval,
        BackgroundMonitoringLimits.keepAlive,
      );
      final before = link.written.length;

      _unlock(binding);
      // At once: the link was heard from a moment ago, so there is nothing to
      // check before the gauges are believed.
      expect(session.isForeground, isTrue);
      expect(session.engine!.isRunning, isTrue);
      expect(
        session.engine!.voltageRefreshInterval,
        PollingEngine.voltageInterval,
      );
      expect(before, greaterThan(0));

      final report = rig.report!;
      expect(report.readings, greaterThan(0));
      expect(report.drops, 0);
      expect(report.stop, isNull);
      expect(report.longestGap, lessThan(const Duration(seconds: 5)));
      expect(rig.exportedNotes, contains(report.transcriptNote));
    });

    test('nothing but the periodic reader may reach the car', () async {
      final rig = await _rig();
      final link = await rig.settled();
      final lease = rig.session.pauseEpoch;

      _lock(binding);
      await rig.reading();
      await expectLater(
        rig.session.client!.send('ATI'),
        throwsA(isA<TransportException>()),
      );
      await expectLater(
        rig.session.client!.send('04', owner: lease),
        throwsA(isA<TransportException>()),
      );
      expect(link.written, isNot(contains('04')));
      expect(rig.session.engine!.isRunning, isTrue);
    });

    test('half an hour without the car answering stops the reading, and the '
        'unlock starts it again', () async {
      final rig = await _rig();
      await rig.settled();
      _lock(binding);
      await rig.reading();

      rig.ahead = const Duration(minutes: 29);
      rig.session.superviseBackgroundMonitoring();
      await _settle();
      expect(rig.session.engine!.isRunning, isTrue);

      rig.ahead = const Duration(minutes: 31);
      rig.session.superviseBackgroundMonitoring();
      await _eventually(() => !rig.session.engine!.isRunning);

      _unlock(binding);
      expect(rig.report!.stop, BackgroundMonitoringStop.noVehicleData);
      await _eventually(() => rig.session.isForeground);
      await rig.reading();
      expect(rig.session.engine!.isRunning, isTrue);
    });

    test('a process that was suspended checks the link before believing it',
        () async {
      final rig = await _rig();
      final link = await rig.settled();
      _lock(binding);
      await rig.reading();
      rig.session.client!.lastByteAt = DateTime.now().subtract(
        const Duration(minutes: 10),
      );
      link.written.clear();
      _unlock(binding);
      expect(
        rig.session.isForeground,
        isFalse,
        reason: 'the gate opens once the adapter has answered',
      );
      await _eventually(() => rig.session.isForeground);
      expect(link.written, contains('ATRV'));
      await rig.reading();
    });
  });

  group('an adapter that drops', () {
    test('while locked is waited for, and read again when it is back',
        () async {
      final rig = await _rig();
      final link = await rig.settled();
      final held = _HeldTransport();
      rig.session.nextTransport = () => held;
      _lock(binding);
      await rig.reading();

      link.drop();
      await _eventually(() => rig.session.waits.length == 1);
      expect(rig.session.waits.single.adapter.encode(), _adapter.encode());
      expect(
        rig.session.waits.single.linkTimeout,
        greaterThan(const Duration(minutes: 29)),
      );
      expect(rig.state.isBusy, isTrue);
      expect(rig.state.activity, ObdConnectionActivity.waitingForAdapter);
      await _settle();
      expect(rig.session.waits, hasLength(1), reason: 'one request is enough');

      held.gate.complete();
      await _eventually(() => rig.state.isConnected);
      expect(rig.state.activity, isNull);
      await rig.reading();
      expect(rig.session.isForeground, isFalse);
      expect(
        rig.session.engine!.supportDiscoveryComplete,
        isFalse,
        reason: 'which PIDs exist is not the periodic reader\'s to ask',
      );

      _unlock(binding);
      expect(rig.session.isForeground, isTrue);
      final report = rig.report!;
      expect((report.drops, report.returns), (1, 1));
      expect(report.stop, isNull);
      await _eventually(
        () => rig.session.engine!.supportDiscoveryComplete,
        reason: 'the questions the lock put off are asked on the unlock',
      );
      await rig.reading();
    });

    test('is asked for again when the link opens and goes', () async {
      final rig = await _rig();
      final link = await rig.settled();
      var attempts = 0;
      rig.session.nextTransport = () =>
          ++attempts < 3 ? _RefusingTransport() : _RecordingTransport();
      _lock(binding);

      link.drop();
      await _eventually(
        () => rig.session.waits.length == 3 && rig.state.isConnected,
      );
      expect(
        rig.states
            .skipWhile((s) => s.phase != ConnectionPhase.failed)
            .skip(1)
            .where((s) => s.phase == ConnectionPhase.failed),
        isEmpty,
        reason: 'only the drop itself is a failure; the wait is a wait',
      );
      await rig.reading();
    });

    test('is not waited for past the half hour', () async {
      final rig = await _rig();
      final link = await rig.settled();
      final held = _HeldTransport();
      rig.session.nextTransport = () => held;
      _lock(binding);
      link.drop();
      await _eventually(() => rig.session.waits.length == 1);
      expect(rig.session.stillWanted!(), isTrue);

      rig.ahead = const Duration(minutes: 31);
      expect(
        rig.session.stillWanted!(),
        isFalse,
        reason: 'an answer that comes later is handed straight back',
      );
      held.gate.completeError(
        const TransportException('late', issue: TransportIssue.bleLinkFailed),
      );
      await _eventually(() => rig.state.phase == ConnectionPhase.failed);
      expect(rig.state.issue, ObdConnectionIssue.adapterStoppedResponding);
      expect(rig.session.waits, hasLength(1));

      _unlock(binding);
      expect(
        rig.report!.stop,
        BackgroundMonitoringStop.connectionNotRestored,
      );
      expect((rig.report!.drops, rig.report!.returns), (1, 0));
    });

    test('in front of the user is waited for too, and a disconnect ends it',
        () async {
      final rig = await _rig();
      final link = await rig.settled();
      final held = _HeldTransport();
      rig.session.nextTransport = () => held;
      link.drop();
      await _eventually(() => rig.session.waits.length == 1);
      expect(rig.state.activity, ObdConnectionActivity.waitingForAdapter);

      await rig.session.disconnect();
      expect(rig.state.phase, ConnectionPhase.disconnected);
      held.gate.complete();
      await _settle();
      expect(rig.state.phase, ConnectionPhase.disconnected);
      expect(rig.session.waits, hasLength(1));
      expect(held.written, isEmpty, reason: 'nobody wanted that link any more');
    });

    test('is still waited for when the phone is locked meanwhile', () async {
      final rig = await _rig();
      final link = await rig.settled();
      final held = _HeldTransport();
      rig.session.nextTransport = () => held;
      link.drop();
      await _eventually(() => rig.session.waits.length == 1);

      _lock(binding);
      await _settle();
      expect(rig.state.activity, ObdConnectionActivity.waitingForAdapter);
      held.gate.complete();
      await _eventually(() => rig.state.isConnected);
      await rig.reading();
      _unlock(binding);
      expect((rig.report!.drops, rig.report!.returns), (1, 1));
    });

    test('keeps the dropped session as the record until one connects',
        () async {
      final rig = await _rig();
      final link = await rig.settled();
      rig.session.client!.transcript.recordNote('the session that dropped');
      final held = _HeldTransport();
      rig.session.nextTransport = () => held;
      _lock(binding);
      link.drop();
      await _eventually(() => rig.session.waits.length == 1);
      await _settle();
      expect(rig.exportedNotes, contains('the session that dropped'));
      held.gate.complete();
      await _eventually(() => rig.state.isConnected);
      expect(
        rig.exportedNotes,
        contains(startsWith('Waiting for the adapter, attempt 1')),
      );
    });

    for (final cause in [
      ConnectionLossCause.adapterSilent,
      ConnectionLossCause.writeStalled,
    ]) {
      test('by $cause is waited for, not tried once', () async {
        final rig = await _rig();
        await rig.settled();
        _lock(binding);
        rig.session.client!.reportConnectionLostForTest(cause);
        await _eventually(() => rig.state.isConnected);
        expect(rig.session.waits, hasLength(1));
        expect(rig.session.oneShots, isEmpty);
      });
    }

    test('after reporting a reset is not', () async {
      final rig = await _rig();
      await rig.settled();
      _lock(binding);
      rig.session.client!.reportConnectionLostForTest(
        ConnectionLossCause.adapterError,
      );
      await _settle();
      expect(rig.state.phase, ConnectionPhase.failed);
      expect(rig.session.waits, isEmpty);
      _unlock(binding);
      expect(
        rig.report!.stop,
        BackgroundMonitoringStop.connectionNotRestored,
      );
    });

    test('before the session had settled is not', () async {
      final rig = await _rig();
      final link = await rig.connect();
      rig.uptime += const Duration(seconds: 4);
      link.drop();
      await _settle();
      expect(rig.state.phase, ConnectionPhase.failed);
      expect(rig.session.waits, isEmpty);
    });

    test('after a fault-code clear is not', () async {
      final rig = await _rig();
      final link = await rig.settled();
      await rig.session.clearDtcs();
      link.drop();
      await _settle();
      expect(rig.state.phase, ConnectionPhase.failed);
      expect(rig.session.waits, isEmpty);
    });
  });

  test('a session opened after a failed resume check reads on past its first '
      'questions', () async {
    // The poller of the session that failed the check was still parked, and
    // the flag saying so outlived it. The next session's census paused its
    // poller and, being told the app was paused, never started it again.
    final rig = await _rig(capable: false);
    final link = await rig.settled(kind: TransportKind.wifi);
    _lock(binding);
    await _eventually(() => !rig.session.engine!.isRunning);
    link.silent.add('ATRV');
    _unlock(binding);
    await _eventually(() => rig.state.phase == ConnectionPhase.failed);

    await rig.connect(kind: TransportKind.wifi);
    await _eventually(() => rig.session.engine!.supportDiscoveryComplete);
    await rig.reading();
    expect(rig.session.engine!.isRunning, isTrue);
  });

  group('the account of a locked stretch', () {
    final start = DateTime(2026, 12, 29, 12);
    DateTime at(int seconds) => start.add(Duration(seconds: seconds));

    test('counts values that arrived, not snapshots', () {
      final tracker = BackgroundMonitoringTracker(startedAt: start)
        ..prime(_snapshot([_value(at(-1))]))
        ..observe(_snapshot([_value(at(-1))]))
        ..observe(_snapshot([_value(at(1))]))
        ..observe(_snapshot([_value(at(1)), _value(at(2), pid: 'speed')]))
        ..observe(_snapshot([_value(at(1)), _value(at(2), pid: 'speed')]));
      expect(tracker.finish(at(3)).readings, 2);
    });

    test('the longest gap includes the ends', () {
      final early = BackgroundMonitoringTracker(startedAt: start)
        ..observe(_snapshot([_value(at(40))]))
        ..observe(_snapshot([_value(at(41))]));
      expect(early.finish(at(42)).longestGap, const Duration(seconds: 40));

      final late = BackgroundMonitoringTracker(startedAt: start)
        ..observe(_snapshot([_value(at(1))]));
      expect(late.finish(at(600)).longestGap, const Duration(seconds: 599));
    });

    test('a link that has just come back has not been silent for the time it '
        'was gone', () {
      final tracker = BackgroundMonitoringTracker(startedAt: start)
        ..observe(_snapshot([_value(at(1))]))
        ..linkDropped()
        ..linkReturned(at(29 * 60));
      expect(tracker.noVehicleDataAt(at(31 * 60)), isFalse);
      expect(tracker.noVehicleDataAt(at(59 * 60)), isTrue);
    });

    test('the first reason to stop is the one reported', () {
      final report = (BackgroundMonitoringTracker(startedAt: start)
            ..linkDropped()
            ..stopped(BackgroundMonitoringStop.noVehicleData)
            ..stopped(BackgroundMonitoringStop.connectionNotRestored))
          .finish(at(90));
      expect(report.stop, BackgroundMonitoringStop.noVehicleData);
      expect(
        report.transcriptNote,
        'Locked-screen monitoring: 90 s, 0 readings, longest gap 90.0 s, '
        '1 link drops, 0 reconnects; stopped after 30 minutes without '
        'vehicle data',
      );
    });
  });
}
