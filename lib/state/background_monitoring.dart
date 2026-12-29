/// Reading on while the phone is locked, and saying afterwards what was read.
///
/// The app is foreground-only by design: leaving the screen closes the phone
/// UI, recording and every diagnostic or destructive path. Android Auto is one
/// exception, and keeps only the periodic read poller. This is the other: on
/// iOS, over Bluetooth LE, the same periodic read poller keeps running with
/// the screen locked, and a dropped link is picked up again when the adapter
/// comes back.
///
/// iOS lets it, under conditions that shape everything here. With the
/// `bluetooth-central` background mode a suspended app is woken for Bluetooth
/// events and given around ten seconds each time. A poller is a chain of such
/// events, every reply buying the time to send the next request, so it runs
/// for as long as nothing in the chain goes quiet for ten seconds. Nothing
/// else runs: no timer fires in a suspended process.
library;

import 'dart:io' show Platform;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../obd/telemetry.dart';

/// Whether this host can keep a Bluetooth LE session reading while locked.
///
/// `dart:io`, not `defaultTargetPlatform`: the flutter_test harness pretends
/// every host is Android, and an ordinary test must not acquire this.
bool get backgroundMonitoringHost => Platform.isIOS;

/// The limits, together because each one is a promise about somebody's
/// battery.
abstract final class BackgroundMonitoringLimits {
  /// Without a reading for this long the reading stops until the app is
  /// opened again.
  ///
  /// The ignition is off by then. Many OBD sockets stay powered, so the
  /// adapter goes on answering for itself all night, and asking a sleeping
  /// car questions is how a battery is found flat in the morning.
  static const Duration noVehicleData = Duration(minutes: 30);

  /// How long a dropped adapter is waited for.
  ///
  /// The wait itself is free: iOS holds the connection request. What ends is
  /// the user's reason to expect it. An adapter that turns up the next
  /// morning should not find the phone reading a car nobody asked about.
  static const Duration adapterReturn = Duration(minutes: 30);

  /// Handshakes in a row the car or adapter may fail after coming back.
  ///
  /// A link that drops again mid-handshake is not counted: that is a phone at
  /// the edge of range, and the wait above bounds it.
  static const int failedHandshakes = 3;

  /// How often the adapter is asked for its supply voltage while locked.
  ///
  /// The normal fifteen seconds is longer than iOS leaves the process awake
  /// for. A dashboard of slow gauges would go quiet, be suspended, and have
  /// nothing outstanding to wake it.
  static const Duration keepAlive = Duration(seconds: 4);

  /// Silence after which iOS is asked for more time.
  ///
  /// Giving up on an adapter takes up to eight seconds, close to the whole
  /// allowance. If the process is suspended first, the link stays up, says
  /// nothing, and nothing ever happens again.
  static const Duration quietBeforeAskingForTime = Duration(seconds: 2);
}

/// Why a locked session stopped reading before the phone was unlocked.
enum BackgroundMonitoringStop {
  /// [BackgroundMonitoringLimits.noVehicleData] passed without a reading.
  noVehicleData,

  /// The connection ended and was not picked up again: the adapter was not
  /// back within [BackgroundMonitoringLimits.adapterReturn], or came back and
  /// failed its handshake, or had reported something no reconnect helps with.
  connectionNotRestored,
}

/// What happened between the screen locking and somebody looking again.
class BackgroundMonitoringReport {
  const BackgroundMonitoringReport({
    required this.startedAt,
    required this.endedAt,
    required this.readings,
    required this.longestGap,
    required this.drops,
    required this.returns,
    this.stop,
  });

  final DateTime startedAt;
  final DateTime endedAt;

  /// Values the car returned, one per PID per answer.
  final int readings;

  /// The longest stretch without one, including the stretch before the first
  /// and after the last. Wall time: a process iOS suspended was not reading,
  /// and its own timers cannot say so.
  final Duration longestGap;

  /// Links lost, and links that came back and finished their handshake.
  final int drops;
  final int returns;

  /// Null when the reading was still going at the end.
  final BackgroundMonitoringStop? stop;

  Duration get duration => endedAt.difference(startedAt);

  /// For the session transcript. English and fixed, like every other note:
  /// two exports have to be comparable whatever language the phones use.
  String get transcriptNote {
    final tail = switch (stop) {
      null => '',
      BackgroundMonitoringStop.noVehicleData =>
        '; stopped after ${BackgroundMonitoringLimits.noVehicleData.inMinutes} '
            'minutes without vehicle data',
      BackgroundMonitoringStop.connectionNotRestored =>
        '; stopped because the connection was not restored',
    };
    return 'Locked-screen monitoring: ${duration.inSeconds} s, '
        '$readings readings, longest gap '
        '${(longestGap.inMilliseconds / 1000).toStringAsFixed(1)} s, '
        '$drops link drops, $returns reconnects$tail';
  }
}

/// Counts what arrives while the phone is locked.
class BackgroundMonitoringTracker {
  BackgroundMonitoringTracker({required DateTime startedAt})
    : _startedAt = startedAt,
      _lastReadingAt = startedAt,
      _dataDueSince = startedAt;

  final DateTime _startedAt;
  DateTime _lastReadingAt;

  /// Since when a car could have answered and has not. Not [_lastReadingAt]:
  /// a link that was gone for most of the half hour has only just started.
  DateTime _dataDueSince;
  final Map<String, DateTime> _seen = {};
  int _readings = 0;
  Duration _longestGap = Duration.zero;
  int _drops = 0;
  int _returns = 0;
  BackgroundMonitoringStop? _stop;

  BackgroundMonitoringStop? get stop => _stop;

  /// Takes the values already on screen as seen, so they are not counted as
  /// having arrived while locked.
  void prime(TelemetrySnapshot snapshot) {
    for (final reading in snapshot.readings.values) {
      _seen[reading.pid.id] = reading.timestamp;
    }
  }

  /// A snapshot carries every PID's latest value, so only the ones that moved
  /// since the last look are new.
  void observe(TelemetrySnapshot snapshot) {
    for (final reading in snapshot.readings.values) {
      final before = _seen[reading.pid.id];
      if (before != null && !reading.timestamp.isAfter(before)) continue;
      _seen[reading.pid.id] = reading.timestamp;
      _readings++;
      _closeGap(reading.timestamp);
      _dataDueSince = _lastReadingAt;
    }
  }

  void _closeGap(DateTime at) {
    final gap = at.difference(_lastReadingAt);
    if (gap > _longestGap) _longestGap = gap;
    if (at.isAfter(_lastReadingAt)) _lastReadingAt = at;
  }

  void linkDropped() => _drops++;

  void linkReturned(DateTime at) {
    _returns++;
    _dataDueSince = at;
  }

  /// Records the first reason only. What follows a stop is its consequence.
  void stopped(BackgroundMonitoringStop reason) => _stop ??= reason;

  bool noVehicleDataAt(DateTime now) =>
      now.difference(_dataDueSince) >=
      BackgroundMonitoringLimits.noVehicleData;

  BackgroundMonitoringReport finish(DateTime now) {
    final open = now.difference(_lastReadingAt);
    return BackgroundMonitoringReport(
      startedAt: _startedAt,
      endedAt: now,
      readings: _readings,
      longestGap: open > _longestGap ? open : _longestGap,
      drops: _drops,
      returns: _returns,
      stop: _stop,
    );
  }
}

/// The last locked stretch worth telling the user about, until dismissed.
final backgroundMonitoringReportProvider =
    NotifierProvider<
      BackgroundMonitoringReportController,
      BackgroundMonitoringReport?
    >(BackgroundMonitoringReportController.new);

class BackgroundMonitoringReportController
    extends Notifier<BackgroundMonitoringReport?> {
  @override
  BackgroundMonitoringReport? build() => null;

  void show(BackgroundMonitoringReport report) => state = report;

  void dismiss() => state = null;
}
