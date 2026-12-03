library;

// The set of exact-ECU profiles the app knows, and matching a vehicle
// identity against it.
//
// Matching is by exact calibration id from the profile's own response
// address and nothing looser. Service 09 cannot observe the hardware part
// number, market, model year or transmission, so a calibration id alone
// never yields more than a candidate (GitLab #138: a calibration id cannot
// identify hardware or prove a calibration is original).

import 'ecu_identity_reader.dart';
import 'ecu_profile.dart';

/// Why a set of profiles could not be loaded together.
enum EcuProfileRegistryRejection {
  tooManyProfiles,
  duplicateProfileRevision,

  /// A revision widens programming rights over the revision it supersedes
  /// without adding evidence for the operation (GitLab #146).
  silentlyBroadenedProgrammingRights,

  /// A later revision of a profile id does not name the revision before it
  /// in `supersedes`. Without the link the two would never be compared.
  missingSupersedes,

  /// `supersedes` names a profile that is not in the set, so there is
  /// nothing to compare the revision against.
  supersededProfileMissing,

  /// A profile descends from a fixture and is not a fixture itself.
  fixtureStatusShed,
  cyclicAncestry,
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
  /// No match was computed. The reason carried by [ProfileMatch.notEvaluated].
  notEvaluated,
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

/// The outcome of [EcuProfileRegistry.match].
///
/// No subclass has a public constructor. A match is evidence that one
/// registry looked at one identity snapshot, and it carries both, so the
/// eligibility evaluator can refuse a match made for another vehicle or by
/// a registry that has since been replaced. Code that could construct a
/// match directly could assert an exact profile for a vehicle nobody read.
sealed class ProfileMatch {
  const ProfileMatch._(this.identity, this.registry);

  /// The snapshot this match was computed from. Null only for
  /// [notEvaluated].
  final VehicleIdentitySnapshot? identity;

  /// The registry that computed this match. Null only for [notEvaluated].
  final EcuProfileRegistry? registry;

  /// The placeholder for "nothing has been matched yet". It names no
  /// profile, so it can grant nothing a profile is needed for.
  static final ProfileMatch notEvaluated = ProfileUnknown._(
    const [ProfileUnknownReason.notEvaluated],
    null,
    null,
  );
}

final class ProfileUnknown extends ProfileMatch {
  final List<ProfileUnknownReason> reasons;

  ProfileUnknown._(
    Iterable<ProfileUnknownReason> reasons,
    super.identity,
    super.registry,
  ) : reasons = List.unmodifiable(reasons),
      super._();
}

/// The calibration id matches, and at least one unobservable fact is open.
final class ProfileCandidate extends ProfileMatch {
  final EcuProfile profile;
  final List<UnresolvedFact> unresolved;

  ProfileCandidate._(
    this.profile,
    Iterable<UnresolvedFact> unresolved,
    VehicleIdentitySnapshot super.identity,
    EcuProfileRegistry super.registry,
  ) : unresolved = List.unmodifiable(unresolved),
      super._();
}

/// More than one profile matches. None is chosen.
final class ProfileAmbiguous extends ProfileMatch {
  final List<EcuProfile> candidates;

  ProfileAmbiguous._(
    Iterable<EcuProfile> candidates,
    VehicleIdentitySnapshot super.identity,
    EcuProfileRegistry super.registry,
  ) : candidates = List.unmodifiable(candidates),
      super._();
}

/// The calibration id matches and every unobservable fact was confirmed by
/// the operator against a value the profile lists.
final class ProfileExact extends ProfileMatch {
  final EcuProfile profile;
  final OperatorConfirmedFacts confirmedFacts;

  const ProfileExact._(
    this.profile,
    this.confirmedFacts,
    VehicleIdentitySnapshot identity,
    EcuProfileRegistry registry,
  ) : super._(identity, registry);
}

final class EcuProfileRegistry {
  /// Upper bound on profiles in one registry.
  static const int maxProfiles = 512;

  // Reviewed release artifacts, computed independently from the JSON.
  static const _shippedHashes = {
    'f809e97f27011c881c69fb30d3fce9b26160759faafc4fb6e52f4b9b76382b87',
    '2b0442551b5282ce4d9bc7cddbfea34302e8eac04135e495af3136e851463ad3',
  };
  final Set<EcuProfile> _trustedProfiles;

  /// The current revision and its whole predecessor chain have independently
  /// pinned digests. A supersedes reference names a revision, not its hash.
  bool isTrusted(EcuProfile profile) =>
      isCurrent(profile) && _trustedProfiles.contains(profile);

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
    required Set<EcuProfile> trustedProfiles,
    required List<EcuProfile> profiles,
    required List<EcuProfile> revoked,
    required List<EcuProfile> superseded,
    required List<EcuProfile> matchable,
  }) : _trustedProfiles = Set.unmodifiable(trustedProfiles),
       profiles = List.unmodifiable(profiles),
       revokedProfiles = List.unmodifiable(revoked),
       supersededProfiles = List.unmodifiable(superseded),
       matchableProfiles = List.unmodifiable(matchable);

  /// Validates every document. Throws [EcuProfileFormatException] for an
  /// invalid profile and [EcuProfileRegistryException] for a set that cannot
  /// stand together. One bad profile rejects the whole set: loading the rest
  /// would hide that a revocation or a superseding revision went missing.
  factory EcuProfileRegistry.fromJsonStrings(
    Iterable<String> documents, {
    Set<String> trustedHashes = _shippedHashes,
  }) {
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

    // Every later revision of a profile id must name the revision before
    // it. Otherwise leaving `supersedes` out would be a way to skip the
    // comparison below.
    final revisionsById = <String, List<int>>{};
    for (final profile in profiles) {
      revisionsById
          .putIfAbsent(profile.profileId, () => [])
          .add(profile.revision);
    }
    for (final entry in revisionsById.entries) {
      final revisions = entry.value..sort();
      for (var i = 0; i < revisions.length; i++) {
        final current =
            byRef[ProfileRevisionRef(
              profileId: entry.key,
              revision: revisions[i],
            )]!;
        if (i == 0 && (current.revision == 1 || current.supersedes != null)) {
          continue;
        }
        final previous = i == 0
            ? null
            : ProfileRevisionRef(
                profileId: entry.key,
                revision: revisions[i - 1],
              );
        if (previous == null || current.supersedes != previous) {
          throw EcuProfileRegistryException(
            EcuProfileRegistryRejection.missingSupersedes,
            current.ref,
          );
        }
      }
    }

    final trustedProfiles = {
      for (final profile in profiles)
        if (trustedHashes.contains(profile.canonicalHash)) profile,
    };
    final supersededRefs = <ProfileRevisionRef>{};
    for (final profile in profiles) {
      final target = profile.supersedes;
      if (target == null) continue;
      supersededRefs.add(target);
      final seen = {profile.ref};
      final ancestry = <EcuProfile>[];
      var child = profile;
      while (child.supersedes != null) {
        final ancestor = byRef[child.supersedes];
        if (ancestor == null) {
          throw EcuProfileRegistryException(
            EcuProfileRegistryRejection.supersededProfileMissing,
            child.ref,
          );
        }
        if (!trustedHashes.contains(ancestor.canonicalHash)) {
          trustedProfiles.remove(profile);
        }
        if (!seen.add(ancestor.ref)) {
          throw EcuProfileRegistryException(
            EcuProfileRegistryRejection.cyclicAncestry,
            profile.ref,
          );
        }
        if (!profile.isSynthetic && ancestor.isSynthetic) {
          throw EcuProfileRegistryException(
            EcuProfileRegistryRejection.fixtureStatusShed,
            profile.ref,
          );
        }
        ancestry.add(ancestor);
        child = ancestor;
      }
      if (profile.broadensProgrammingRights(
        ancestry.first,
        earlierAncestors: ancestry.skip(1),
      )) {
        throw EcuProfileRegistryException(
          EcuProfileRegistryRejection.silentlyBroadenedProgrammingRights,
          profile.ref,
        );
      }
    }

    return EcuProfileRegistry._(
      trustedProfiles: trustedProfiles,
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

  /// Whether [profile] is one of this registry's own profiles and can be
  /// matched: loaded here, not revoked, not superseded. Compared by
  /// identity, so an equal-looking profile parsed elsewhere does not count.
  bool isCurrent(EcuProfile profile) =>
      matchableProfiles.any((candidate) => identical(candidate, profile));

  /// Matches [identity] against the registry. [confirmed] is the only way to
  /// reach [ProfileExact]. This is the only place a [ProfileMatch] naming a
  /// profile is created.
  ProfileMatch match(
    VehicleIdentitySnapshot identity, {
    OperatorConfirmedFacts confirmed = OperatorConfirmedFacts.none,
  }) {
    if (profiles.isEmpty) {
      return ProfileUnknown._(
        const [ProfileUnknownReason.noProfilesLoaded],
        identity,
        this,
      );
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
      return ProfileUnknown._(
        const [ProfileUnknownReason.noCalibrationIdRead],
        identity,
        this,
      );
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

    if (hits.length > 1) return ProfileAmbiguous._(hits, identity, this);
    if (hits.isEmpty) {
      final reasons = <ProfileUnknownReason>[
        if (revokedHit) ProfileUnknownReason.matchingProfileRevoked,
        if (supersededHit) ProfileUnknownReason.matchingProfileSuperseded,
        if (wrongResponder)
          ProfileUnknownReason.calibrationIdFromUnexpectedResponder,
      ];
      return ProfileUnknown._(
        reasons.isEmpty
            ? const [ProfileUnknownReason.calibrationIdNotListed]
            : reasons,
        identity,
        this,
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
    if (mismatches.isNotEmpty) {
      return ProfileUnknown._(mismatches, identity, this);
    }
    if (unresolved.isNotEmpty) {
      return ProfileCandidate._(profile, unresolved, identity, this);
    }
    return ProfileExact._(profile, confirmed, identity, this);
  }
}
