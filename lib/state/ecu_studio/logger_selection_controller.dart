library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ecu_studio/ssm/logger_definition.dart';
import 'logger_ecu_controller.dart';
import 'logger_engine.dart';
import 'logger_profile.dart';

/// How many read requests one cycle needs for parameters spanning
/// [addressCounts] addresses each, with at most [cap] addresses per request.
///
/// The same first-fit-decreasing rule the logger applies when it starts; a
/// test pins the two against each other. Returns null when one parameter
/// alone exceeds [cap].
int? loggerRequestsPerCycle(List<int> addressCounts, int cap) {
  final ordered = List<int>.of(addressCounts)..sort((a, b) => b.compareTo(a));
  final batches = <int>[];
  for (final size in ordered) {
    if (size > cap) return null;
    var placed = false;
    for (var i = 0; i < batches.length; i++) {
      if (batches[i] + size <= cap) {
        batches[i] += size;
        placed = true;
        break;
      }
    }
    if (!placed) batches.add(size);
  }
  return batches.length;
}

enum LoggerSelectionChange {
  added,
  removed,

  /// The selection already holds the most parameters a run may log.
  capReached,

  /// The connected ECU is not known to support this entry.
  notAvailable,

  /// The selection cannot change while a run is starting or active.
  locked,
}

final class LoggerSelectionState {
  const LoggerSelectionState({
    this.ids = const [],
    this.cap = 0,
    this.requestsPerCycle,
  });

  /// Selected entry ids, in the order they were chosen.
  final List<String> ids;

  /// Most parameters one run may log.
  final int cap;

  /// Read requests one cycle will send for [ids]; null when nothing is
  /// selected.
  final int? requestsPerCycle;

  bool get isFull => ids.length >= cap;
}

/// The parameters the next run will log. Emptied whenever the ECU answer it
/// was chosen against is replaced.
class LoggerSelectionController extends Notifier<LoggerSelectionState> {
  @override
  LoggerSelectionState build() {
    final cap = ref.watch(ecuStudioLoggerProfileProvider).maxSelectedParameters;
    ref.listen(ecuStudioLoggerEcuProvider, (_, _) {
      state = LoggerSelectionState(cap: cap);
    });
    return LoggerSelectionState(cap: cap);
  }

  LoggerSelectionChange toggle(String id) {
    final engine = ref.read(ecuStudioLoggerEngineProvider);
    if (engine.activity == LoggerEngineActivity.starting ||
        engine.activity == LoggerEngineActivity.logging) {
      return LoggerSelectionChange.locked;
    }
    final current = state.ids;
    if (current.contains(id)) {
      _set([
        for (final other in current)
          if (other != id) other,
      ]);
      return LoggerSelectionChange.removed;
    }
    final available = ref.read(ecuStudioLoggerEcuProvider).available;
    if (!available.any((p) => p.id == id)) {
      return LoggerSelectionChange.notAvailable;
    }
    if (current.length >= state.cap) return LoggerSelectionChange.capReached;
    _set([...current, id]);
    return LoggerSelectionChange.added;
  }

  void clear() {
    final engine = ref.read(ecuStudioLoggerEngineProvider);
    if (engine.activity == LoggerEngineActivity.starting ||
        engine.activity == LoggerEngineActivity.logging) {
      return;
    }
    _set(const []);
  }

  void _set(List<String> ids) {
    final byId = <String, SsmResolvedParameter>{
      for (final p in ref.read(ecuStudioLoggerEcuProvider).available) p.id: p,
    };
    state = LoggerSelectionState(
      ids: List.unmodifiable(ids),
      cap: state.cap,
      requestsPerCycle: ids.isEmpty
          ? null
          : loggerRequestsPerCycle([
              for (final id in ids) byId[id]!.addresses.length,
            ], ref.read(ecuStudioLoggerProfileProvider).maxAddressesPerRequest),
    );
  }
}

final ecuStudioLoggerSelectionProvider =
    NotifierProvider<LoggerSelectionController, LoggerSelectionState>(
      LoggerSelectionController.new,
    );
