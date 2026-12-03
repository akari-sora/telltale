library;

import 'package:torque_obd/ecu_studio/ssm/ssm_logger.dart';

class _Pending implements SsmScheduledCall {
  _Pending(this.dueAt, this.order, this.callback);

  final int dueAt;
  final int order;
  final void Function() callback;
  bool cancelled = false;

  @override
  void cancel() => cancelled = true;
}

/// A clock and scheduler the test moves by hand. No real timer is involved:
/// callbacks run only inside [advance], in due-time order.
class FakeTime implements SsmScheduler {
  int nowMicros = 0;
  int _order = 0;
  final List<_Pending> _pending = [];

  int clock() => nowMicros;

  int get pendingCount => _pending.where((p) => !p.cancelled).length;

  @override
  SsmScheduledCall schedule(Duration delay, void Function() callback) {
    final pending = _Pending(
      nowMicros + delay.inMicroseconds,
      _order++,
      callback,
    );
    _pending.add(pending);
    return pending;
  }

  /// Lets already-completed futures run their continuations.
  Future<void> flush() async {
    for (var i = 0; i < 40; i++) {
      await null;
    }
  }

  /// Moves the clock forward by [duration], running every callback that falls
  /// due on the way at its own due time.
  Future<void> advance(Duration duration) async {
    final target = nowMicros + duration.inMicroseconds;
    while (true) {
      await flush();
      _pending.removeWhere((p) => p.cancelled);
      _Pending? next;
      for (final candidate in _pending) {
        if (candidate.dueAt > target) continue;
        if (next == null ||
            candidate.dueAt < next.dueAt ||
            (candidate.dueAt == next.dueAt && candidate.order < next.order)) {
          next = candidate;
        }
      }
      if (next == null) break;
      _pending.remove(next);
      if (next.dueAt > nowMicros) nowMicros = next.dueAt;
      next.callback();
    }
    nowMicros = target;
    await flush();
  }
}
