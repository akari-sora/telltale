library;

// Whether one ECU Studio operation may proceed for a vehicle identity and a
// profile match.
//
// Wire eligibility binds the snapshot to the live connection generation.
// Profile-dependent operations also bind the match to the active registry.

import '../../diagnostics/availability.dart' show OperationRisk;
import '../../diagnostics/service_recipes/active_test_profile.dart'
    show EvidenceQualificationTier;
import '../core/ecu_operation.dart';
import 'ecu_identity_reader.dart';
import 'ecu_profile.dart';
import 'ecu_profile_registry.dart';

/// Every reason an operation can be refused. Closed: UI text maps from these.
enum EligibilityBlocker {
  /// No snapshot of the active connection is available.
  noLiveIdentity,
  identityNotFromLiveVehicle,
  vinConflict,
  identityReadInterrupted,
  profileNotTrusted,

  /// A flash-class operation needs exactly one valid VIN from a responder
  /// the link could name. None was read.
  vinNotRead,
  profileUnknown,
  profileAmbiguous,
  profileCandidateOnly,
  profileRevoked,

  /// The match was computed from a different identity snapshot than the one
  /// presented, so it says nothing about this vehicle.
  matchNotForThisIdentity,

  /// The match was computed by another registry, or the active registry no
  /// longer lists that profile revision as current.
  profileNotCurrent,

  /// The identity presented holds no listed calibration id from the
  /// profile's response address.
  calibrationIdNotObserved,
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
  String toString() =>
      'OperationEligibility(${allowed ? 'allowed' : blockers})';
}

enum _RequiredMatch { none, candidate, exact }

/// Evaluates [operation] against the active [registry].
///
///  * Every wire or programming-class operation needs a snapshot stamped
///    with [liveConnectionGeneration], supplied by the active connection.
///    An absent generation cannot establish that binding. Legislated reads
///    (`genericObdRead`) then need no profile.
///  * `offlineEdit` touches no wire and needs no vehicle. When a single
///    profile is identified it must be current in [registry], grant the
///    operation and not be revoked.
///  * `enhancedLogging` needs a complete, consistent observation of this
///    connection and an actual registry lookup. An unknown ECU may log
///    the SSM signals its reviewed definition and address gate admit. A
///    matched live profile must grant logging at `needsBench` or above.
///    The rig's network peer may read under its synthetic reference grant.
///  * `romBackup` and `benchProgram` need a live identity and an exact
///    profile granting them at `benchQualified` or above.
///  * `liveProgram` needs a live identity and an exact profile granting it at
///    `vehicleQualified`.
///  * Every profile-dependent vehicle operation also needs [match] to have been
///    computed by [registry] from this very [identity] object, and the
///    identity to hold a listed calibration id from the profile's response
///    address. The three flash-class operations further need exactly one
///    valid, attributed VIN.
///  * A rig identity never qualifies a backup or programming operation.
///    A demo, replay or imported identity cannot authorize enhanced logging.
OperationEligibility evaluateOperation({
  required EcuStudioOperation operation,
  required ProfileMatch match,
  required VehicleIdentitySnapshot? identity,
  required EcuProfileRegistry registry,
  int? liveConnectionGeneration,
}) {
  final blockers = <EligibilityBlocker>{};
  final logging = operation == EcuStudioOperation.enhancedLogging;
  final rigLogging = logging && identity?.origin == IdentityOrigin.rigNetwork;
  if ((operation.touchesWire || operation.risk == OperationRisk.program) &&
      (liveConnectionGeneration == null ||
          identity?.connectionGeneration != liveConnectionGeneration)) {
    blockers.add(EligibilityBlocker.noLiveIdentity);
  }

  final _RequiredMatch requiredMatch;
  final EvidenceQualificationTier? requiredTier;
  switch (operation) {
    case EcuStudioOperation.simulatedBackup:
    case EcuStudioOperation.simulatedProgram:
      requiredMatch = _RequiredMatch.candidate;
      requiredTier = EvidenceQualificationTier.syntheticFixture;
    case EcuStudioOperation.genericObdRead:
      return OperationEligibility._(blockers);
    case EcuStudioOperation.offlineEdit:
      requiredMatch = _RequiredMatch.none;
      requiredTier = null;
    case EcuStudioOperation.enhancedLogging:
      requiredMatch = _RequiredMatch.candidate;
      requiredTier = rigLogging
          ? EvidenceQualificationTier.syntheticFixture
          : EvidenceQualificationTier.needsBench;
    case EcuStudioOperation.romBackup:
    case EcuStudioOperation.benchProgram:
      requiredMatch = _RequiredMatch.exact;
      requiredTier = EvidenceQualificationTier.benchQualified;
    case EcuStudioOperation.liveProgram:
      requiredMatch = _RequiredMatch.exact;
      requiredTier = EvidenceQualificationTier.vehicleQualified;
  }
  final needsVehicle = requiredMatch != _RequiredMatch.none;
  final needsExact = requiredMatch == _RequiredMatch.exact;

  if (needsVehicle) {
    if (identity == null) {
      blockers.add(EligibilityBlocker.noLiveIdentity);
    } else {
      if (!rigLogging &&
          identity.origin !=
              (operation.isSimulated
                  ? IdentityOrigin.demo
                  : IdentityOrigin.liveVehicle)) {
        blockers.add(
          operation.isSimulated
              ? EligibilityBlocker.operationNotGranted
              : EligibilityBlocker.identityNotFromLiveVehicle,
        );
      }
      if (!identity.isComplete) {
        blockers.add(EligibilityBlocker.identityReadInterrupted);
      }
      switch (identity.vinVerdict) {
        case VinVerdict.conflictingVins:
          blockers.add(EligibilityBlocker.vinConflict);
        case VinVerdict.noVin:
          if (needsExact) blockers.add(EligibilityBlocker.vinNotRead);
        case VinVerdict.singleVin:
          break;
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
      if (needsVehicle) {
        if (!logging) {
          blockers.add(EligibilityBlocker.profileUnknown);
        } else if (reasons.contains(ProfileUnknownReason.notEvaluated)) {
          if (identity != null) blockers.add(EligibilityBlocker.profileUnknown);
        } else {
          // A fabricated or stale "unknown" must never hide a current veto.
          if (!identical(match.identity, identity)) {
            blockers.add(EligibilityBlocker.matchNotForThisIdentity);
          }
          if (!identical(match.registry, registry) ||
              reasons.contains(
                ProfileUnknownReason.matchingProfileSuperseded,
              )) {
            blockers.add(EligibilityBlocker.profileNotCurrent);
          }
        }
      }
    case ProfileAmbiguous():
      profile = null;
      if (needsVehicle) blockers.add(EligibilityBlocker.profileAmbiguous);
    case ProfileCandidate(profile: final matched):
      profile = matched;
      if (needsExact) blockers.add(EligibilityBlocker.profileCandidateOnly);
    case ProfileExact(profile: final matched):
      profile = matched;
  }

  if (profile != null) {
    _judgeProfile(
      blockers,
      profile: profile,
      operation: operation,
      requiredTier: requiredTier,
      registry: registry,
      matchRegistry: match.registry,
    );
    if (needsVehicle) {
      if (!registry.isTrusted(profile)) {
        blockers.add(EligibilityBlocker.profileNotTrusted);
      }
      if (rigLogging) {
        if (!profile.isSynthetic ||
            profile.profileId != 'synthetic_reference_ecu') {
          blockers.add(EligibilityBlocker.operationNotGranted);
        }
      } else if (operation.isSimulated && !profile.isSynthetic) {
        blockers.add(EligibilityBlocker.operationNotGranted);
      } else if (!operation.isSimulated && profile.isSynthetic) {
        blockers.add(EligibilityBlocker.syntheticProfile);
      }
      if (identity != null) {
        // The match is a statement about one snapshot. The same profile
        // matched on another vehicle, or on this one before a reconnect,
        // proves nothing about what is on the wire now.
        if (!identical(match.identity, identity)) {
          blockers.add(EligibilityBlocker.matchNotForThisIdentity);
        }
        // Checked here as well as in the registry, so the decision does
        // not rest on the match alone.
        if (!_observesCalibrationId(identity, profile)) {
          blockers.add(EligibilityBlocker.calibrationIdNotObserved);
        }
      }
    }
  }

  return OperationEligibility._(blockers);
}

/// Evaluates `offlineEdit` for a [profile] chosen without a vehicle, for
/// example the profile a ROM file on the phone belongs to. Allowed only for
/// a profile that is current in [registry], not revoked, and grants
/// `offline_edit`. It answers for no other operation.
OperationEligibility evaluateOfflineEdit({
  required EcuProfileRegistry registry,
  required EcuProfile profile,
}) {
  final blockers = <EligibilityBlocker>{};
  _judgeProfile(
    blockers,
    profile: profile,
    operation: EcuStudioOperation.offlineEdit,
    requiredTier: null,
    registry: registry,
    matchRegistry: registry,
  );
  return OperationEligibility._(blockers);
}

void _judgeProfile(
  Set<EligibilityBlocker> blockers, {
  required EcuProfile profile,
  required EcuStudioOperation operation,
  required EvidenceQualificationTier? requiredTier,
  required EcuProfileRegistry registry,
  required EcuProfileRegistry? matchRegistry,
}) {
  if (profile.isRevoked) blockers.add(EligibilityBlocker.profileRevoked);
  // A registry is immutable; revocation and supersession arrive as a new
  // registry. A match made by the old one is therefore stale by definition.
  if (!identical(matchRegistry, registry) || !registry.isCurrent(profile)) {
    blockers.add(EligibilityBlocker.profileNotCurrent);
  }
  final granted = profile.qualificationFor(operation);
  if (granted == null) {
    blockers.add(EligibilityBlocker.operationNotGranted);
  } else if (requiredTier != null &&
      qualificationRank(granted) < qualificationRank(requiredTier)) {
    blockers.add(EligibilityBlocker.qualificationBelowRequired);
  }
}

bool _observesCalibrationId(
  VehicleIdentitySnapshot identity,
  EcuProfile profile,
) {
  for (final responder in identity.responders) {
    if (responder.sourceAddress?.value != profile.addressing.responseId) {
      continue;
    }
    if (!responder.calibrationIds.isOk) continue;
    for (final id in responder.calibrationIds.value!) {
      if (id.display != null && profile.calibrationIds.contains(id.display)) {
        return true;
      }
    }
  }
  return false;
}
