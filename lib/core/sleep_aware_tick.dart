/// Process uptime that notices when the process was not running.
///
/// For a host with no native clock that counts sleep and an app that may be
/// suspended while a session is live: iOS, reading with the screen locked.
/// There a [Stopwatch] stands still through deep sleep, so a value read
/// before an hour's suspension came back looking one second old.
///
/// Every reading compares how far the wall clock and the stopwatch have moved
/// since the last one. A wall clock more than [tolerance] ahead is time this
/// process slept through, and is added. A wall clock set back, or corrected
/// by less, changes nothing: this only ever ages a value further.
class SleepAwareTick {
  SleepAwareTick({Duration Function()? uptime, DateTime Function()? wall})
    : _uptime = uptime ?? _stopwatchUptime(),
      _wall = wall ?? DateTime.now {
    _lastUptime = _uptime();
    _lastWall = _wall();
  }

  static const Duration tolerance = Duration(seconds: 3);

  static Duration Function() _stopwatchUptime() {
    final stopwatch = Stopwatch()..start();
    return () => stopwatch.elapsed;
  }

  final Duration Function() _uptime;
  final DateTime Function() _wall;
  late Duration _lastUptime;
  late DateTime _lastWall;
  Duration _slept = Duration.zero;

  Duration call() {
    final uptime = _uptime();
    final wall = _wall();
    final missed = wall.difference(_lastWall) - (uptime - _lastUptime);
    if (missed > tolerance) _slept += missed;
    _lastUptime = uptime;
    _lastWall = wall;
    return uptime + _slept;
  }
}
