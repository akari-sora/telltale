library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../diagnostics/diagnostic_link.dart';
import '../../ecu_studio/ssm/logger_definition.dart';
import '../../ecu_studio/ssm/ssm_logger.dart';
import 'ecu_studio_active_link.dart';
import 'logger_profile.dart';

enum LoggerEngineActivity {
  idle,

  /// One ECU init to learn the ECU id and what it supports.
  probing,
  starting,
  logging,
}

/// Owns the single [SsmLogger] of the logger screen and serialises its users.
///
/// The OpenPort link refuses overlapping exchanges, and only an [SsmLogger]
/// knows whether a request it cancelled is still held by the link. So the ECU
/// probe and the logging run go through the same instance, always by
/// `reconfigure`, and one instance lives for as long as the link and the
/// definition stay the same. At most one operation is active at a time.
final class EcuStudioLoggerEngine {
  EcuStudioLoggerEngine({
    required this.profile,
    required this.clock,
    required this.scheduler,
    required this.addressGate,
  });

  final EcuStudioLoggerProfile profile;
  final SsmMonotonicMicros clock;
  final SsmScheduler scheduler;

  /// Opens the link's read gate for a run's addresses and closes it again.
  final EcuStudioLoggerAddressGate addressGate;

  SsmLogger? _logger;
  EcuStudioActiveLink? _active;
  SsmLoggerDefinition? _definition;
  LoggerEngineActivity _activity = LoggerEngineActivity.idle;
  bool _muted = false;
  void Function(SsmSample sample)? _onSample;
  void Function(SsmStopReason reason)? _onStopped;
  bool _gateRefused = false;
  int _startRevision = 0;

  /// Set when the run's addresses were withdrawn while the link still held
  /// one of its reads; completes once that read can no longer go out.
  Future<void>? _withdrawal;

  /// The report of a stop held back for [_withdrawal], while it is pending.
  Future<void>? _stopReport;

  LoggerEngineActivity get activity => _activity;

  /// Whether the last [start] was ended because the read gate refused the
  /// run's addresses. Nothing was read in that case.
  bool get lastStartGateRefused => _gateRefused;

  /// Statistics of the current or last logging run, or null before any.
  SsmLoggerStats? get stats => _logger?.stats;

  SsmLogger _loggerFor(
    EcuStudioActiveLink active,
    SsmLoggerDefinition definition,
  ) {
    final existing = _logger;
    if (existing != null &&
        identical(_active, active) &&
        identical(_definition, definition)) {
      return existing;
    }
    existing?.stop();
    _active = active;
    _definition = definition;
    final target = profile.targets.first.target;
    late final SsmLogger logger;
    logger = SsmLogger(
      link: active.link,
      target: target,
      ownership: active.ownership,
      definition: definition,
      selections: const [],
      budget: profile.budget(),
      clock: clock,
      scheduler: scheduler,
      statsWindow: profile.statsWindow,
      onSample: (sample) {
        if (_muted) return;
        // The logger treats a throwing consumer as a reason to stop; a
        // display problem must not end a run.
        try {
          _onSample?.call(sample);
        } on Object {
          // Dropped on purpose.
        }
      },
      onStopped: _stopped,
      // Bound to this logger's own link, so a logger replaced after a link
      // change still withdraws its addresses from the link it opened.
      onAuthorizedAddresses: (addresses) =>
          _gate(logger, active, target, addresses),
    );
    return _logger = logger;
  }

  /// The logger announces the run's addresses after ECU init and before the
  /// first read, and the empty set when the run ends. Withdrawal is never
  /// skipped, not even while muted or disposed.
  void _gate(
    SsmLogger logger,
    EcuStudioActiveLink active,
    PhysicalCanDiagnosticTarget target,
    Set<int> addresses,
  ) {
    if (addresses.isEmpty) {
      try {
        _withdrawal = addressGate.revoke(active);
      } on Object {
        // The link's own gate also closes when its session ends.
      }
      return;
    }
    // A probe resolves every entry to learn what the ECU supports but reads
    // none of them, so it opens nothing.
    if (_activity != LoggerEngineActivity.starting) return;
    try {
      addressGate.authorize(active, target, addresses);
    } on Object {
      // Refused: the run must not read. Stopping here ends it before its
      // first cycle is scheduled.
      _gateRefused = true;
      logger.stop();
    }
  }

  /// Sends one ECU init and resolves every entry of [definition] against the
  /// answer, without reading any address. Returns null when another
  /// operation is active.
  Future<SsmStartResult?> probe(
    EcuStudioActiveLink active,
    SsmLoggerDefinition definition,
  ) async {
    if (_activity != LoggerEngineActivity.idle) return null;
    _activity = LoggerEngineActivity.probing;
    final logger = _loggerFor(active, definition);
    _muted = true;
    try {
      final result = await logger.reconfigure([
        for (final entry in definition.entries) SsmSelection(entry.id),
      ]);
      // Ends the run before its first cycle is due, so no address is read.
      logger.stop();
      return result;
    } finally {
      _muted = false;
      _activity = LoggerEngineActivity.idle;
    }
  }

  /// Starts logging [selections]. Returns null when another operation is
  /// active. [onStopped] fires once when the run ends for any reason,
  /// including during start.
  Future<SsmStartResult?> start(
    EcuStudioActiveLink active,
    SsmLoggerDefinition definition,
    List<SsmSelection> selections, {
    required void Function(SsmSample sample) onSample,
    required void Function(SsmStopReason reason) onStopped,
  }) async {
    if (_activity != LoggerEngineActivity.idle) return null;
    final revision = ++_startRevision;
    _activity = LoggerEngineActivity.starting;
    _gateRefused = false;
    final logger = _loggerFor(active, definition);
    _onSample = onSample;
    _onStopped = onStopped;
    final result = await logger.reconfigure(selections);
    // A cancelled init may finish while its replacement is waiting for the
    // link. Only the replacement may update its activity and callbacks.
    if (revision != _startRevision) return result;
    if (result is SsmStarted) {
      // A stop during start has already returned the engine to idle.
      if (_activity == LoggerEngineActivity.starting) {
        _activity = LoggerEngineActivity.logging;
      }
    } else if (_activity == LoggerEngineActivity.starting) {
      _activity = LoggerEngineActivity.idle;
      _onSample = null;
      _onStopped = null;
    }
    return result;
  }

  /// Ends whatever is active. Safe to call at any time. Returns the stop's
  /// pending report when it waits for the link to withdraw a read it still
  /// held (r11 row 6); null when the stop was reported, or nothing was
  /// active.
  Future<void>? stop() {
    final revision = _startRevision;
    _logger?.stop();
    // Reconfigure can still be draining a cancelled send before its init.
    // At that point the underlying logger is stopped and emits no callback.
    if (_activity == LoggerEngineActivity.starting &&
        revision == _startRevision) {
      _stopped(SsmStopReason.requested);
    }
    // One report through repeated stops: a later stop waits for the same
    // withdrawal (r13 item 7).
    return _stopReport;
  }

  void _stopped(SsmStopReason reason) {
    final withdrawal = _withdrawal;
    _withdrawal = null;
    if (_muted) return;
    _activity = LoggerEngineActivity.idle;
    final handler = _onStopped;
    _onSample = null;
    _onStopped = null;
    if (withdrawal == null) {
      handler?.call(reason);
      return;
    }
    // Reported once the link has confirmed that no read of this run can
    // still go out, or has released the cable; a failure to confirm is the
    // pipe's closure, which the session reports.
    late final Future<void> report;
    report = withdrawal.then<void>((_) {}, onError: (Object _) {}).then((_) {
      if (identical(_stopReport, report)) _stopReport = null;
      if (!_muted) handler?.call(reason);
    });
    _stopReport = report;
  }

  /// Abandons a probe in flight and leaves a logging run alone.
  void abortProbe() {
    if (_activity == LoggerEngineActivity.probing) _logger?.stop();
  }

  void dispose() {
    _muted = true;
    _logger?.stop();
    _logger = null;
    _onSample = null;
    _onStopped = null;
  }
}

final ecuStudioLoggerEngineProvider = Provider<EcuStudioLoggerEngine>((ref) {
  final engine = EcuStudioLoggerEngine(
    profile: ref.watch(ecuStudioLoggerProfileProvider),
    clock: ref.watch(ecuStudioLoggerClockProvider),
    scheduler: ref.watch(ecuStudioLoggerSchedulerProvider),
    addressGate: ref.watch(ecuStudioLoggerAddressGateProvider),
  );
  ref.onDispose(engine.dispose);
  return engine;
});
