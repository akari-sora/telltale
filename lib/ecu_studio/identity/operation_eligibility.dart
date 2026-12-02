/// Whether one ECU Studio operation may proceed for a vehicle identity and a
/// profile match.
///
/// The function takes exactly three inputs and has no override, force or
/// acknowledgement input of any kind. Eligibility comes from evidence in a
/// profile and from a live identity, and a caller cannot assert its way past
/// either.
library;

import '../../diagnostics/service_recipes/active_test_profile.dart'
    show EvidenceQualificationTier;
import '../core/ecu_operation.dart';
import 'ecu_identity_reader.dart';
import 'ecu_profile.dart';
import 'ecu_profile_registry.dart';

/// Every reason an operation can be refused. Closed: UI text maps from these.
enum EligibilityBlocker {
  noLiveIdentity,
  identityNotFromLiveVehicle,
  vinConflict,
  profileUnknown,
  profileAmbiguous,
  profileCandidateOnly,
  profileRevoked,
  operationNotGranted,
  qualificationBelowRequired,
  syntheticProfile,
}

final class OperationEligibility {
  /// Empty exactly when the operation is allowed.
  final List<EligibilityBlocker> blockers;

  OperationEligibility._(Set<EligibilityBlocker> blockers)
      : blockers = List.unmodifiable([
          for (final blocker in EligibilityBlocker.values)
            if (blockers.contains(blocker)) blocker,
        ]);

  /// Derived from [blockers], so an allowed result with a blocker in it
  /// cannot be constructed.
  bool get allowed => blockers.isEmpty;

  @override
  String toString() => 'OperationEligibility(${allowed ? 'allowed' : blockers})';
}

enum _RequiredMatch { none, candidate, exact }

/// Evaluates [operation].
///
///  * `genericObdRead` is always allowed: legislated reads stay available on
///    an unknown ECU and need no profile.
///  * `offlineEdit` touches no wire and needs no vehicle. When a single
///    profile is identified it must grant the operation and not be revoked.
///  * `enhancedLogging` needs a live identity and at least a candidate
///    profile granting it at `needsBench` or above.
///  * `romBackup` and `benchProgram` need a live identity and an exact
///    profile granting them at `benchQualified` or above.
///  * `liveProgram` needs a live identity and an exact profile granting it at
///    `vehicleQualified`.
///  * A fixture profile, a revoked profile, a demo, replay or imported
///    identity, or a VIN conflict blocks every wire operation above
///    `genericObdRead`.
OperationEligibility evaluateOperation({
  required EcuStudioOperation operation,
  required ProfileMatch match,
  required VehicleIdentitySnapshot? identity,
}) {
  final blockers = <EligibilityBlocker>{};

  final _RequiredMatch requiredMatch;
  final EvidenceQualificationTier? requiredTier;
  switch (operation) {
    case EcuStudioOperation.genericObdRead:
      return OperationEligibility._(const {});
    case EcuStudioOperation.offlineEdit:
      requiredMatch = _RequiredMatch.none;
      requiredTier = null;
    case EcuStudioOperation.enhancedLogging:
      requiredMatch = _RequiredMatch.candidate;
      requiredTier = EvidenceQualificationTier.needsBench;
    case EcuStudioOperation.romBackup:
    case EcuStudioOperation.benchProgram:
      requiredMatch = _RequiredMatch.exact;
      requiredTier = EvidenceQualificationTier.benchQualified;
    case EcuStudioOperation.liveProgram:
      requiredMatch = _RequiredMatch.exact;
      requiredTier = EvidenceQualificationTier.vehicleQualified;
  }
  final needsVehicle = requiredMatch != _RequiredMatch.none;

  if (needsVehicle) {
    if (identity == null) {
      blockers.add(EligibilityBlocker.noLiveIdentity);
    } else {
      if (identity.origin != IdentityOrigin.liveVehicle) {
        blockers.add(EligibilityBlocker.identityNotFromLiveVehicle);
      }
      if (identity.vinVerdict == VinVerdict.conflictingVins) {
        blockers.add(EligibilityBlocker.vinConflict);
      }
    }
  }

  final EcuProfile? profile;
  switch (match) {
    case ProfileUnknown(:final reasons):
      profile = null;
      if (reasons.contains(ProfileUnknownReason.matchingProfileRevoked)) {
        blockers.add(EligibilityBlocker.profileRevoked);
      }
      if (needsVehicle) blockers.add(EligibilityBlocker.profileUnknown);
    case ProfileAmbiguous():
      profile = null;
      if (needsVehicle) blockers.add(EligibilityBlocker.profileAmbiguous);
    case ProfileCandidate(profile: final matched):
      profile = matched;
      if (requiredMatch == _RequiredMatch.exact) {
        blockers.add(EligibilityBlocker.profileCandidateOnly);
      }
    case ProfileExact(profile: final matched):
      profile = matched;
  }

  if (profile != null) {
    if (profile.isRevoked) blockers.add(EligibilityBlocker.profileRevoked);
    final granted = profile.qualificationFor(operation);
    if (granted == null) {
      blockers.add(EligibilityBlocker.operationNotGranted);
    } else if (requiredTier != null &&
        qualificationRank(granted) < qualificationRank(requiredTier)) {
      blockers.add(EligibilityBlocker.qualificationBelowRequired);
    }
    if (needsVehicle && profile.isSynthetic) {
      blockers.add(EligibilityBlocker.syntheticProfile);
    }
  }

  return OperationEligibility._(blockers);
}
