library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ecu_studio/core/ecu_operation.dart';
import '../../ecu_studio/identity/operation_eligibility.dart';
import '../../ecu_studio/ssm/logger_definition.dart';
import '../../ecu_studio/ssm/ssm_logger.dart';
import 'ecu_studio_active_link.dart';
import 'ecu_studio_identity.dart';
import 'logger_definition_controller.dart';
import 'logger_engine.dart';

enum LoggerEcuPhase {
  /// No ECU init has been done for the current link and definition.
  idle,
  connecting,

  /// The ECU answered the init.
  ready,
  failed,
}

/// What one ECU init told the screen.
final class LoggerEcuState {
  const LoggerEcuState({
    this.phase = LoggerEcuPhase.idle,
    this.ecuId,
    this.failure,
    this.eligibilityBlockers = const [],
    this.available = const [],
    this.unavailable = const {},
  });

  final LoggerEcuPhase phase;

  /// Ten hex digits from the init answer. Null while unknown, which includes
  /// the case where the ECU answered but supports nothing in the definition:
  /// the engine reports no id then.
  final String? ecuId;

  /// Why the init failed, when [phase] is [LoggerEcuPhase.failed].
  final SsmStartFailure? failure;
  final List<EligibilityBlocker> eligibilityBlockers;

  /// Entries this ECU is known to support, in definition order.
  final List<SsmResolvedParameter> available;

  /// Every other entry of the definition, with the reason.
  final Map<String, SsmUnavailableReason> unavailable;

  bool get isReady => phase == LoggerEcuPhase.ready;

  /// Ids per reason, each list in definition order.
  Map<SsmUnavailableReason, List<String>> get unavailableByReason {
    final grouped = <SsmUnavailableReason, List<String>>{};
    for (final entry in unavailable.entries) {
      (grouped[entry.value] ??= []).add(entry.key);
    }
    return grouped;
  }
}

/// Performs the SSM ECU init through the active link and keeps the answer
/// for as long as that link and the imported definition stay the same.
class LoggerEcuController extends Notifier<LoggerEcuState> {
  int _token = 0;
  EcuStudioLoggerEngine? _pendingProbe;

  @override
  LoggerEcuState build() {
    ref.onDispose(_abortPending);
    ref.listen(ecuStudioActiveLinkProvider, (_, _) => invalidate());
    ref.listen(ecuStudioIdentityProvider, (_, _) {
      if (state.phase != LoggerEcuPhase.idle) invalidate();
    });
    ref.listen(
      ecuStudioLoggerDefinitionProvider.select((s) => s.loaded?.definition),
      (_, _) => invalidate(),
    );
    return const LoggerEcuState();
  }

  /// Forgets the answer. A probe in flight is abandoned.
  void invalidate() {
    _token++;
    _abortPending();
    state = const LoggerEcuState();
  }

  void _abortPending() {
    _pendingProbe?.abortProbe();
    _pendingProbe = null;
  }

  /// Withdraws transmission synchronously, even during widget teardown.
  void cancelPendingProbe({bool screenRemoved = false}) {
    if (!ref.mounted || _pendingProbe == null) return;
    final token = ++_token;
    _abortPending();
    void clear() {
      if (ref.mounted && token == _token) state = const LoggerEcuState();
    }
    if (screenRemoved) {
      scheduleMicrotask(clear);
    } else {
      clear();
    }
  }

  /// One explicit ECU init. Never repeated automatically.
  Future<void> connect() async {
    if (state.phase == LoggerEcuPhase.connecting) return;
    final active = ref.read(ecuStudioActiveLinkProvider);
    final definition = ref.read(ecuStudioLoggerDefinitionProvider).loaded;
    if (active == null || definition == null) return;
    final decision = ref.read(ecuStudioIdentityProvider)
        .eligibility(EcuStudioOperation.enhancedLogging);
    if (!decision.allowed) {
      state = LoggerEcuState(phase: LoggerEcuPhase.failed, eligibilityBlockers: decision.blockers);
      return;
    }
    final engine = ref.read(ecuStudioLoggerEngineProvider);
    if (engine.activity != LoggerEngineActivity.idle) {
      state = const LoggerEcuState(
        phase: LoggerEcuPhase.failed,
        failure: SsmStartFailure.alreadyActive,
      );
      return;
    }
    final token = ++_token;
    _pendingProbe = engine;
    state = const LoggerEcuState(phase: LoggerEcuPhase.connecting);
    if (!ref.mounted || token != _token) return;
    final result = await engine.probe(active, definition.definition);
    if (!ref.mounted || token != _token) return;
    _pendingProbe = null;
    switch (result) {
      case null:
        state = const LoggerEcuState(
          phase: LoggerEcuPhase.failed,
          failure: SsmStartFailure.alreadyActive,
        );
      case SsmStarted():
        state = LoggerEcuState(
          phase: LoggerEcuPhase.ready,
          ecuId: result.ecuId,
          available: result.parameters,
          unavailable: result.unavailable,
        );
      case SsmStartRejected(reason: SsmStartFailure.nothingAvailable):
        state = LoggerEcuState(
          phase: LoggerEcuPhase.ready,
          unavailable: result.unavailable,
        );
      case SsmStartRejected():
        state = LoggerEcuState(
          phase: LoggerEcuPhase.failed,
          failure: result.reason,
        );
    }
  }
}

final ecuStudioLoggerEcuProvider =
    NotifierProvider<LoggerEcuController, LoggerEcuState>(
      LoggerEcuController.new,
    );
