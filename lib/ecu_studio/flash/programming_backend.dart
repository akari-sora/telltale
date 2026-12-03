library;

import 'dart:typed_data';

// The seam between the programming workflow and whatever performs the
// physical steps. It is expressed in outcomes, not bytes: nothing in this
// file names a service, an identifier or a frame, so the workflow above it
// can be proven against a simulator without containing a wire sequence
// (docs/architecture/ecu-studio-decision.md section 2.5).

/// The implementation that produced a workflow result.
///
/// Closed, with ONE value. A second value may only be added together with
/// bench evidence for an exact ECU tuple (GitLab #143, #144) and the human
/// approvals of #22 and #145. The workflow switches on this enum without a
/// default, so adding a value stops compilation at every place that decides
/// whether a result may be called real, and a test pins the list so the
/// addition is a visible, reviewed change.
enum BackendKind {
  /// A model ECU in memory. Its results are never evidence about a device.
  simulated('simulated');

  const BackendKind(this.stableId);

  /// Persisted identifier. Never the enum index or `.name`.
  final String stableId;

  static BackendKind? fromStableId(Object? id) {
    for (final value in values) {
      if (value.stableId == id) return value;
    }
    return null;
  }
}

/// How certain it is that a mutating step left the client.
///
/// The five cases are never collapsed into a success flag: a transport
/// failure is not evidence that nothing was executed (GitLab #86, #10).
enum DispatchCertainty {
  /// Nothing left the client. The only case that proves no execution.
  provenNotSent('proven_not_sent'),

  /// The ECU answered positively. This is acceptance, not completion: an
  /// erase or write additionally needs the later verify step.
  sentAndAcknowledged('sent_and_acknowledged'),

  /// The request left and no answer was seen. It may have been executed.
  sentNoAnswer('sent_no_answer'),

  /// Some or all of the request may have left. It may have been executed in
  /// part.
  partiallySentOrUnknown('partially_sent_or_unknown'),

  /// The ECU answered negatively. What it did before refusing is not known
  /// from the refusal alone.
  refusedByEcu('refused_by_ecu');

  const DispatchCertainty(this.stableId);

  final String stableId;

  static DispatchCertainty? fromStableId(Object? id) {
    for (final value in values) {
      if (value.stableId == id) return value;
    }
    return null;
  }
}

/// What is known about the link after a step.
enum BackendLinkState { up, lost, unknown }

/// The steps a backend offers, named so call logs and fault plans can refer
/// to them.
enum BackendStep {
  identify(false),
  measureSupply(false),
  enterProgramming(true),
  readRegion(false),
  eraseRegion(true),
  writeBlock(true),
  verifyRegion(false),
  leaveProgramming(true),
  observe(false);

  const BackendStep(this.isMutating);

  /// Whether the step can change ECU state. Only these are subject to the
  /// single-dispatch rule.
  final bool isMutating;
}

/// Result of one mutating step.
///
/// There is no boolean success: callers must look at [certainty], and the
/// refusal code exists only on a refusal.
final class BackendStepResult {
  final DispatchCertainty certainty;
  final BackendLinkState linkState;

  /// Set exactly when [certainty] is [DispatchCertainty.refusedByEcu].
  final int? refusalCode;

  const BackendStepResult.provenNotSent({required this.linkState})
    : certainty = DispatchCertainty.provenNotSent,
      refusalCode = null;

  const BackendStepResult.sentAndAcknowledged()
    : certainty = DispatchCertainty.sentAndAcknowledged,
      linkState = BackendLinkState.up,
      refusalCode = null;

  const BackendStepResult.sentNoAnswer({required this.linkState})
    : certainty = DispatchCertainty.sentNoAnswer,
      refusalCode = null;

  const BackendStepResult.partiallySentOrUnknown({required this.linkState})
    : certainty = DispatchCertainty.partiallySentOrUnknown,
      refusalCode = null;

  const BackendStepResult.refusedByEcu(int code)
    : certainty = DispatchCertainty.refusedByEcu,
      linkState = BackendLinkState.up,
      refusalCode = code;

  @override
  String toString() =>
      'BackendStepResult(${certainty.stableId}, ${linkState.name}'
      '${refusalCode == null ? '' : ', code: $refusalCode'})';
}

/// Whether a non-mutating step produced an answer.
enum BackendQueryStatus {
  answered,

  /// Sent, nothing came back.
  noAnswer,

  /// The ECU declined to answer.
  refused,

  /// Nothing left the client.
  notSent,
}

/// What the ECU says it is.
final class BackendIdentityResult {
  final BackendQueryStatus status;
  final BackendLinkState linkState;

  /// Null when unanswered, or when the ECU's answer is not a usable
  /// fingerprint. Unknown stays unknown.
  final String? calibrationFingerprint;

  /// An identifier for the physical unit, when the backend can tell two
  /// units with the same calibration apart.
  final String? ecuInstanceId;

  const BackendIdentityResult.answered({
    required this.calibrationFingerprint,
    required this.ecuInstanceId,
  }) : status = BackendQueryStatus.answered,
       linkState = BackendLinkState.up;

  const BackendIdentityResult.unanswered({
    required this.status,
    required this.linkState,
  }) : calibrationFingerprint = null,
       ecuInstanceId = null;
}

/// One reading of the programming supply.
final class SupplyMeasurement {
  final BackendQueryStatus status;
  final BackendLinkState linkState;
  final int? millivolts;

  /// When the reading was taken, on the same monotonic clock the workflow
  /// uses. A backend that hands out a cached reading must report the time
  /// of the reading, not the time of the call.
  final Duration? measuredAt;

  const SupplyMeasurement.answered({
    required int this.millivolts,
    required Duration this.measuredAt,
  }) : status = BackendQueryStatus.answered,
       linkState = BackendLinkState.up;

  const SupplyMeasurement.unanswered({
    required this.status,
    required this.linkState,
  }) : millivolts = null,
       measuredAt = null;
}

/// Bytes read from one interval.
final class BackendReadResult {
  final BackendQueryStatus status;
  final BackendLinkState linkState;
  final Uint8List? bytes;

  BackendReadResult.answered(Uint8List this.bytes)
    : status = BackendQueryStatus.answered,
      linkState = BackendLinkState.up;

  const BackendReadResult.unanswered({
    required this.status,
    required this.linkState,
  }) : bytes = null;
}

/// The ECU's own check of one interval against a digest.
final class BackendVerifyResult {
  final BackendQueryStatus status;
  final BackendLinkState linkState;

  /// Null when unanswered: an unobserved verification is not a mismatch and
  /// not a match.
  final bool? matches;

  const BackendVerifyResult.answered({required bool this.matches})
    : status = BackendQueryStatus.answered,
      linkState = BackendLinkState.up;

  const BackendVerifyResult.unanswered({
    required this.status,
    required this.linkState,
  }) : matches = null;
}

/// What the ECU reports now. Taking one changes nothing.
final class BackendObservation {
  final BackendQueryStatus status;
  final BackendLinkState linkState;
  final bool? inProgrammingMode;
  final String? calibrationFingerprint;
  final String? ecuInstanceId;

  const BackendObservation.answered({
    required bool this.inProgrammingMode,
    required this.calibrationFingerprint,
    required this.ecuInstanceId,
  }) : status = BackendQueryStatus.answered,
       linkState = BackendLinkState.up;

  const BackendObservation.unanswered({
    required this.status,
    required this.linkState,
  }) : inProgrammingMode = null,
       calibrationFingerprint = null,
       ecuInstanceId = null;
}
