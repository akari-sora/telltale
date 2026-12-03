library;

import '../core/ecu_operation.dart';

export 'programming_session.dart'
    show ProgrammingAuthorization, AuthorizationIssue;

/// The operator's answer for one session, built by the screen that asked.
///
/// The binding is the exact preflight attempt displayed by the dialog.
final class OperatorConsent {
  final AuthorizationBinding binding;
  final bool granted;
  const OperatorConsent({required this.binding, required this.granted});
}

/// The facts an authorization is valid for. Any difference invalidates it.
final class AuthorizationBinding {
  final String sessionId;
  final EcuStudioOperation operation;
  final String targetBinding;
  final String requirementsHash;
  final String profileId;
  final int profileRevision;
  final String profileHash;

  /// Null for an operation that writes nothing.
  final String? imageSha256;

  /// Null when the operation has no prior backup (taking one).
  final String? backupSha256;

  /// Changes on every reconnect.
  final int connectionGeneration;

  /// Changes whenever the app is paused and resumed.
  final int lifecycleEpoch;

  const AuthorizationBinding({
    required this.sessionId,
    required this.operation,
    required this.targetBinding,
    required this.requirementsHash,
    required this.profileId,
    required this.profileRevision,
    required this.profileHash,
    required this.imageSha256,
    required this.backupSha256,
    required this.connectionGeneration,
    required this.lifecycleEpoch,
  });

  @override
  bool operator ==(Object other) =>
      other is AuthorizationBinding &&
      sessionId == other.sessionId &&
      operation == other.operation &&
      targetBinding == other.targetBinding &&
      requirementsHash == other.requirementsHash &&
      profileId == other.profileId &&
      profileRevision == other.profileRevision &&
      profileHash == other.profileHash &&
      imageSha256 == other.imageSha256 &&
      backupSha256 == other.backupSha256 &&
      connectionGeneration == other.connectionGeneration &&
      lifecycleEpoch == other.lifecycleEpoch;

  @override
  int get hashCode => Object.hash(
    sessionId,
    operation,
    targetBinding,
    requirementsHash,
    profileId,
    profileRevision,
    profileHash,
    imageSha256,
    backupSha256,
    connectionGeneration,
    lifecycleEpoch,
  );
}

/// Why no authorization was issued.
enum AuthorizationIssueRefusal {
  consentDenied,
  consentBindingMismatch,
  alreadyIssued,
  notPreflighted,
}

/// Verdict on a presented authorization.
enum AuthorizationVerdict {
  valid,
  missing,

  /// Not created by the session accepting the grant.
  notIssuedHere,

  /// Withdrawn when the session ended or required a fresh preflight.
  retired,
  alreadyConsumed,

  /// Asked to stand for a dispatch after the first, but never consumed.
  notConsumed,
  expired,

  /// A bound fact differs from the current one.
  bindingMismatch,
}
