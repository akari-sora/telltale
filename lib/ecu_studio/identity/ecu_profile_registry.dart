/// The set of exact-ECU profiles the app knows, and matching a vehicle
/// identity against it.
///
/// Matching is by exact calibration id from the profile's own response
/// address and nothing looser. Service 09 cannot observe the hardware part
/// number, market, model year or transmission, so a calibration id alone
/// never yields more than a candidate (GitLab #138: a calibration id cannot
/// identify hardware or prove a calibration is original).
library;

import 'ecu_identity_reader.dart';
import 'ecu_profile.dart';

/// Why a set of profiles could not be loaded together.
enum EcuProfileRegistryRejection {
  tooManyProfiles,
  duplicateProfileRevision,

  /// A revision raises a programming-class tier over the revision it
  /// supersedes without changing that operation's evidence (GitLab #146).
  silentlyBroadenedProgrammingRights,
}

final class EcuProfileRegistryException implements Exception {
  final EcuProfileRegistryRejection reason;
  final ProfileRevisionRef? profile;

  const EcuProfileRegistryException(this.reason, [this.profile]);

  @override
  String toString() => 'EcuProfileRegistryException(${reason.name}, $profile)';
}

/// The facts about a vehicle that service 09 cannot report.
enum ProfileFactKind { hardwarePartNumber, market, modelYear, transmission }

/// Why a fact is still open for a candidate profile.
enum UnresolvedCause {
  /// The operator has not confirmed it.
  notConfirmed,

  /// The profile itself lists no value, so nothing can be confirmed against
  /// it. An empty list is unknown, never "all".
  profileValueUnknown,
}

final class UnresolvedFact {
  final ProfileFactKind kind;
  final UnresolvedCause cause;

  const UnresolvedFact(this.kind, this.cause);

  @override
  bool operator ==(Object other) =>
      other is UnresolvedFact && kind == other.kind && cause == other.cause;

  @override
  int get hashCode => Object.hash(kind, cause);

  @override
  String toString() => 'UnresolvedFact(${kind.name}, ${cause.name})';
}

/// How the operator came to know a fact.
enum FactProvenance {
  ecuLabelInspection,
  vehicleDocument,
  manufacturerRecord,
  operatorStatement,
}

final class ConfirmedFact<T extends Object> {
  final T value;
  final FactProvenance provenance;

  const ConfirmedFact(this.value, this.provenance);
}

/// Facts supplied by the operator, each with its own provenance. Nothing in
/// the engine fills these in.
final class OperatorConfirmedFacts {
  final ConfirmedFact<String>? hardwarePartNumber;
  final ConfirmedFact<String>? market;
  final ConfirmedFact<int>? modelYear;
  final ConfirmedFact<EcuTransmission>? transmission;

  const OperatorConfirmedFacts({
    this.hardwarePartNumber,
    this.market,
    this.modelYear,
    this.transmission,
  });

  static const OperatorConfirmedFacts none = OperatorConfirmedFacts();
}

/// Why no profile was matched.
enum ProfileUnknownReason {
  noProfilesLoaded,
  noCalibrationIdRead,
  calibrationIdNotListed,

  /// A listed calibration id was reported, but not by the profile's response
  /// address (or by a responder the link could not name).
  calibrationIdFromUnexpectedResponder,
  matchingProfileRevoked,
  matchingProfileSuperseded,
  hardwarePartNumberMismatch,
  marketMismatch,
  modelYearMismatch,
  transmissionMismatch,
}

sealed class ProfileMatch {
  const ProfileMatch();
}

final class ProfileUnknown extends ProfileMatch {
  final List<ProfileUnknownReason> reasons;

  ProfileUnknown(Iterable<ProfileUnknownReason> reasons)
      : reasons = List.unmodifiable(reasons);
}

/// The calibration id matches, and at least one unobservable fact is open.
final class ProfileCandidate extends ProfileMatch {
  final EcuProfile profile;
  final List<UnresolvedFact> unresolved;

  ProfileCandidate(this.profile, {required Iterable<UnresolvedFact> unresolved})
      : unresolved = List.unmodifiable(unresolved);
}

/// More than one profile matches. None is chosen.
final class ProfileAmbiguous extends ProfileMatch {
  final List<EcuProfile> candidates;

  ProfileAmbiguous(Iterable<EcuProfile> candidates)
      : candidates = List.unmodifiable(candidates);
}

/// The calibration id matches and every unobservable fact was confirmed by
/// the operator against a value the profile lists.
final class ProfileExact extends ProfileMatch {
  final EcuProfile profile;
  final OperatorConfirmedFacts confirmedFacts;

  const ProfileExact(this.profile, {required this.confirmedFacts});
}

final class EcuProfileRegistry {
  /// Upper bound on profiles in one registry.
  static const int maxProfiles = 512;

  /// Every loaded profile, in load order.
  final List<EcuProfile> profiles;

  /// Loaded and revoked. Listed, never matched.
  final List<EcuProfile> revokedProfiles;

  /// Loaded and named by another loaded profile's `supersedes`. Listed,
  /// never matched. This holds even when the superseding revision is itself
  /// revoked: withdrawing a revision must not bring back the one it replaced.
  final List<EcuProfile> supersededProfiles;

  /// Profiles a vehicle can be matched to.
  final List<EcuProfile> matchableProfiles;

  EcuProfileRegistry._({
    required List<EcuProfile> profiles,
    required List<EcuProfile> revoked,
    required List<EcuProfile> superseded,
    required List<EcuProfile> matchable,
  })  : profiles = List.unmodifiable(profiles),
        revokedProfiles = List.unmodifiable(revoked),
        supersededProfiles = List.unmodifiable(superseded),
        matchableProfiles = List.unmodifiable(matchable);

  /// Validates every document. Throws [EcuProfileFormatException] for an
  /// invalid profile and [EcuProfileRegistryException] for a set that cannot
  /// stand together. One bad profile rejects the whole set: loading the rest
  /// would hide that a revocation or a superseding revision went missing.
  factory EcuProfileRegistry.fromJsonStrings(Iterable<String> documents) {
    final profiles = <EcuProfile>[];
    final byRef = <ProfileRevisionRef, EcuProfile>{};
    for (final document in documents) {
      if (profiles.length >= maxProfiles) {
        throw const EcuProfileRegistryException(
          EcuProfileRegistryRejection.tooManyProfiles,
        );
      }
      final profile = EcuProfile.fromJsonString(document);
      if (byRef.containsKey(profile.ref)) {
        throw EcuProfileRegistryException(
          EcuProfileRegistryRejection.duplicateProfileRevision,
          profile.ref,
        );
      }
      byRef[profile.ref] = profile;
      profiles.add(profile);
    }

    final supersededRefs = <ProfileRevisionRef>{};
    for (final profile in profiles) {
      final target = profile.supersedes;
      if (target == null) continue;
      supersededRefs.add(target);
      final previous = byRef[target];
      if (previous != null && profile.broadensProgrammingRights(previous)) {
        throw EcuProfileRegistryException(
          EcuProfileRegistryRejection.silentlyBroadenedProgrammingRights,
          profile.ref,
        );
      }
    }

    return EcuProfileRegistry._(
      profiles: profiles,
      revoked: [
        for (final p in profiles)
          if (p.isRevoked) p,
      ],
      superseded: [
        for (final p in profiles)
          if (supersededRefs.contains(p.ref)) p,
      ],
      matchable: [
        for (final p in profiles)
          if (!p.isRevoked && !supersededRefs.contains(p.ref)) p,
      ],
    );
  }

  /// Matches [identity] against the registry. [confirmed] is the only way to
  /// reach [ProfileExact].
  ProfileMatch match(
    VehicleIdentitySnapshot identity, {
    OperatorConfirmedFacts confirmed = OperatorConfirmedFacts.none,
  }) {
    if (profiles.isEmpty) {
      return ProfileUnknown(const [ProfileUnknownReason.noProfilesLoaded]);
    }

    // Reported calibration ids, each with the address that reported it.
    final observed = <({String? address, String id})>[];
    for (final responder in identity.responders) {
      if (!responder.calibrationIds.isOk) continue;
      for (final id in responder.calibrationIds.value!) {
        final display = id.display;
        if (display != null) {
          observed.add((address: responder.sourceAddress?.value, id: display));
        }
      }
    }
    if (observed.isEmpty) {
      return ProfileUnknown(const [ProfileUnknownReason.noCalibrationIdRead]);
    }

    final hits = <EcuProfile>[];
    var revokedHit = false;
    var supersededHit = false;
    var wrongResponder = false;
    for (final profile in profiles) {
      var hit = false;
      for (final entry in observed) {
        if (!profile.calibrationIds.contains(entry.id)) continue;
        if (entry.address == profile.addressing.responseId) {
          hit = true;
        } else {
          wrongResponder = true;
        }
      }
      if (!hit) continue;
      if (profile.isRevoked) {
        revokedHit = true;
      } else if (supersededProfiles.contains(profile)) {
        supersededHit = true;
      } else {
        hits.add(profile);
      }
    }

    if (hits.length > 1) return ProfileAmbiguous(hits);
    if (hits.isEmpty) {
      final reasons = <ProfileUnknownReason>[
        if (revokedHit) ProfileUnknownReason.matchingProfileRevoked,
        if (supersededHit) ProfileUnknownReason.matchingProfileSuperseded,
        if (wrongResponder)
          ProfileUnknownReason.calibrationIdFromUnexpectedResponder,
      ];
      return ProfileUnknown(
        reasons.isEmpty
            ? const [ProfileUnknownReason.calibrationIdNotListed]
            : reasons,
      );
    }

    final profile = hits.single;
    final unresolved = <UnresolvedFact>[];
    final mismatches = <ProfileUnknownReason>[];

    void check<T extends Object>(
      ProfileFactKind kind,
      List<T> listed,
      ConfirmedFact<T>? fact,
      ProfileUnknownReason mismatch,
    ) {
      if (fact != null && listed.isNotEmpty && !listed.contains(fact.value)) {
        mismatches.add(mismatch);
      } else if (listed.isEmpty) {
        unresolved.add(
          UnresolvedFact(kind, UnresolvedCause.profileValueUnknown),
        );
      } else if (fact == null) {
        unresolved.add(UnresolvedFact(kind, UnresolvedCause.notConfirmed));
      }
    }

    check(
      ProfileFactKind.hardwarePartNumber,
      profile.hardware.partNumbers,
      confirmed.hardwarePartNumber,
      ProfileUnknownReason.hardwarePartNumberMismatch,
    );
    check(
      ProfileFactKind.market,
      profile.applicability.markets,
      confirmed.market,
      ProfileUnknownReason.marketMismatch,
    );
    check(
      ProfileFactKind.modelYear,
      profile.applicability.modelYears,
      confirmed.modelYear,
      ProfileUnknownReason.modelYearMismatch,
    );
    check(
      ProfileFactKind.transmission,
      profile.applicability.transmissions,
      confirmed.transmission,
      ProfileUnknownReason.transmissionMismatch,
    );

    // A confirmed fact the profile contradicts means this is a different
    // ECU tuple that happens to share a calibration id. It is not a
    // candidate with one item open.
    if (mismatches.isNotEmpty) return ProfileUnknown(mismatches);
    if (unresolved.isNotEmpty) {
      return ProfileCandidate(profile, unresolved: unresolved);
    }
    return ProfileExact(profile, confirmedFacts: confirmed);
  }
}
