library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/core/ecu_operation.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_identity_reader.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_profile.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_profile_registry.dart';
import 'package:torque_obd/ecu_studio/identity/operation_eligibility.dart';

import 'support/identity_fixtures.dart';

String _asset(String name) =>
    File('assets/ecu_studio/profiles/$name').readAsStringSync();

enum _Match { unknown, ambiguous, candidate, exact }

/// The tier every operation of the profile is granted at. `notGranted` is a
/// profile with an empty operations map.
enum _Tier {
  notGranted,
  syntheticFixture,
  needsSource,
  needsBench,
  benchQualified,
  vehicleQualified,
}

/// `none` is "no identity at all" (a null snapshot).
enum _Origin { none, liveVehicle, demo, replay, imported }

EcuProfile _profile(_Tier tier, {String id = 'test_ecu', bool revoked = false}) =>
    EcuProfile.fromJsonString(
      seal(
        profileDocument(
          id: id,
          tier: tier == _Tier.notGranted ? null : tier.name,
          revoked: revoked,
        ),
      ),
    );

const _confirmed = OperatorConfirmedFacts(
  hardwarePartNumber:
      ConfirmedFact('SYNTH-PN-0001', FactProvenance.ecuLabelInspection),
  market: ConfirmedFact('synthetic_market', FactProvenance.vehicleDocument),
  modelYear: ConfirmedFact(2000, FactProvenance.vehicleDocument),
  transmission:
      ConfirmedFact(EcuTransmission.manual, FactProvenance.operatorStatement),
);

ProfileMatch _matchOf(_Match kind, _Tier tier) => switch (kind) {
      _Match.unknown =>
        ProfileUnknown(const [ProfileUnknownReason.calibrationIdNotListed]),
      _Match.ambiguous => ProfileAmbiguous([
          _profile(tier, id: 'first_ecu'),
          _profile(tier, id: 'second_ecu'),
        ]),
      _Match.candidate => ProfileCandidate(
          _profile(tier),
          unresolved: const [
            UnresolvedFact(ProfileFactKind.market, UnresolvedCause.notConfirmed),
          ],
        ),
      _Match.exact => ProfileExact(_profile(tier), confirmedFacts: _confirmed),
    };

VehicleIdentitySnapshot? _identityOf(_Origin origin) => switch (origin) {
      _Origin.none => null,
      _Origin.liveVehicle => snapshotWith(),
      _Origin.demo => snapshotWith(origin: IdentityOrigin.demo),
      _Origin.replay => snapshotWith(origin: IdentityOrigin.replay),
      _Origin.imported => snapshotWith(origin: IdentityOrigin.imported),
    };

// ---------------------------------------------------------------------------
// The expectation table, written by hand from the packet's rules and not
// derived from the evaluator. For each operation: the complete list of
// (match kind, tier) pairs and the origins under which it is ALLOWED. Every
// combination not listed here must be refused.

const _anyOrigin = {
  _Origin.none,
  _Origin.liveVehicle,
  _Origin.demo,
  _Origin.replay,
  _Origin.imported,
};
const _liveOnly = {_Origin.liveVehicle};

const _anyTier = {
  _Tier.notGranted,
  _Tier.syntheticFixture,
  _Tier.needsSource,
  _Tier.needsBench,
  _Tier.benchQualified,
  _Tier.vehicleQualified,
};
const _grantedTiers = {
  _Tier.syntheticFixture,
  _Tier.needsSource,
  _Tier.needsBench,
  _Tier.benchQualified,
  _Tier.vehicleQualified,
};

typedef _Row = ({Set<_Match> matches, Set<_Tier> tiers, Set<_Origin> origins});

const Map<EcuStudioOperation, List<_Row>> _allowed = {
  // Legislated reads: always, with no profile and no identity.
  EcuStudioOperation.genericObdRead: [
    (
      matches: {
        _Match.unknown,
        _Match.ambiguous,
        _Match.candidate,
        _Match.exact,
      },
      tiers: _anyTier,
      origins: _anyOrigin,
    ),
  ],
  // File-only. No vehicle needed. With no single profile identified there is
  // no grant to consult; with one, it must grant offline_edit (at any tier).
  EcuStudioOperation.offlineEdit: [
    (
      matches: {_Match.unknown, _Match.ambiguous},
      tiers: _anyTier,
      origins: _anyOrigin,
    ),
    (
      matches: {_Match.candidate, _Match.exact},
      tiers: _grantedTiers,
      origins: _anyOrigin,
    ),
  ],
  // At least a candidate, needsBench or better, live identity.
  EcuStudioOperation.enhancedLogging: [
    (
      matches: {_Match.candidate, _Match.exact},
      tiers: {_Tier.needsBench, _Tier.benchQualified, _Tier.vehicleQualified},
      origins: _liveOnly,
    ),
  ],
  // Exact, benchQualified or better, live identity.
  EcuStudioOperation.romBackup: [
    (
      matches: {_Match.exact},
      tiers: {_Tier.benchQualified, _Tier.vehicleQualified},
      origins: _liveOnly,
    ),
  ],
  EcuStudioOperation.benchProgram: [
    (
      matches: {_Match.exact},
      tiers: {_Tier.benchQualified, _Tier.vehicleQualified},
      origins: _liveOnly,
    ),
  ],
  // Exact, vehicleQualified only, live identity.
  EcuStudioOperation.liveProgram: [
    (
      matches: {_Match.exact},
      tiers: {_Tier.vehicleQualified},
      origins: _liveOnly,
    ),
  ],
};

bool _expectedAllowed(
  EcuStudioOperation operation,
  _Match match,
  _Tier tier,
  _Origin origin,
) =>
    _allowed[operation]!.any(
      (row) =>
          row.matches.contains(match) &&
          row.tiers.contains(tier) &&
          row.origins.contains(origin),
    );

void main() {
  test('the table covers every operation', () {
    expect(_allowed.keys.toSet(), EcuStudioOperation.values.toSet());
  });

  test('every operation x match kind x tier x origin agrees with the table',
      () {
    var checked = 0;
    var allowedCount = 0;
    for (final operation in EcuStudioOperation.values) {
      for (final match in _Match.values) {
        for (final tier in _Tier.values) {
          for (final origin in _Origin.values) {
            final result = evaluateOperation(
              operation: operation,
              match: _matchOf(match, tier),
              identity: _identityOf(origin),
            );
            final expected = _expectedAllowed(operation, match, tier, origin);
            expect(
              result.allowed,
              expected,
              reason: '${operation.name} / ${match.name} / ${tier.name} / '
                  '${origin.name}: blockers ${result.blockers}',
            );
            expect(result.blockers.isEmpty, result.allowed);
            checked++;
            if (result.allowed) allowedCount++;
          }
        }
      }
    }
    // 6 operations x 4 match kinds x 6 tiers x 5 origins.
    expect(checked, 720);
    // Hand count of the table above:
    //   genericObdRead  4 x 6 x 5            = 120
    //   offlineEdit     2 x 6 x 5 + 2 x 5 x 5 = 110
    //   enhancedLogging 2 x 3 x 1            =   6
    //   romBackup       1 x 2 x 1            =   2
    //   benchProgram    1 x 2 x 1            =   2
    //   liveProgram     1 x 1 x 1            =   1
    expect(allowedCount, 241);
  });

  test('the function takes exactly three inputs and no escape hatch', () {
    // The static type is the whole parameter list: anything added, optional
    // or not, changes it and breaks this assignment or the text check.
    const OperationEligibility Function({
      required EcuStudioOperation operation,
      required ProfileMatch match,
      required VehicleIdentitySnapshot? identity,
    }) evaluator = evaluateOperation;
    final signature = evaluator.runtimeType.toString();
    for (final name in ['operation', 'match', 'identity']) {
      expect(signature.contains(name), isTrue, reason: signature);
    }
    expect('required'.allMatches(signature), hasLength(3), reason: signature);
    expect(signature.contains('{'), isTrue);
    for (final escape in [
      'override',
      'force',
      'bypass',
      'risk',
      'acknowledge',
      'unsafe',
      'skip',
      'allow',
    ]) {
      expect(
        signature.toLowerCase().contains(escape),
        isFalse,
        reason: signature,
      );
    }
    // The result cannot be built from outside with `allowed` set by hand:
    // it is derived from the blocker list.
    final refused = evaluateOperation(
      operation: EcuStudioOperation.liveProgram,
      match: ProfileUnknown(const [ProfileUnknownReason.noProfilesLoaded]),
      identity: null,
    );
    expect(refused.allowed, isFalse);
    expect(() => refused.blockers.clear(), throwsUnsupportedError);
  });

  group('blockers', () {
    OperationEligibility evaluate(
      EcuStudioOperation operation,
      ProfileMatch match,
      VehicleIdentitySnapshot? identity,
    ) =>
        evaluateOperation(
          operation: operation,
          match: match,
          identity: identity,
        );

    final live = snapshotWith();
    final exactVehicle = _matchOf(_Match.exact, _Tier.vehicleQualified);

    test('a fully qualified exact profile on a live vehicle has none', () {
      for (final operation in EcuStudioOperation.values) {
        expect(evaluate(operation, exactVehicle, live).blockers, isEmpty);
      }
    });

    test('no identity', () {
      expect(
        evaluate(EcuStudioOperation.liveProgram, exactVehicle, null).blockers,
        [EligibilityBlocker.noLiveIdentity],
      );
    });

    test('demo, replay and imported identities', () {
      for (final origin in [
        IdentityOrigin.demo,
        IdentityOrigin.replay,
        IdentityOrigin.imported,
      ]) {
        for (final operation in [
          EcuStudioOperation.enhancedLogging,
          EcuStudioOperation.romBackup,
          EcuStudioOperation.benchProgram,
          EcuStudioOperation.liveProgram,
        ]) {
          expect(
            evaluate(operation, exactVehicle, snapshotWith(origin: origin))
                .blockers,
            [EligibilityBlocker.identityNotFromLiveVehicle],
            reason: '${origin.name} ${operation.name}',
          );
        }
      }
    });

    test('a VIN conflict blocks every wire operation above generic reads', () {
      final conflicted = snapshotWith(vinPdus: const [vin1Pdu, vin2Pdu]);
      expect(conflicted.vinVerdict, VinVerdict.conflictingVins);
      for (final operation in [
        EcuStudioOperation.enhancedLogging,
        EcuStudioOperation.romBackup,
        EcuStudioOperation.benchProgram,
        EcuStudioOperation.liveProgram,
      ]) {
        expect(
          evaluate(operation, exactVehicle, conflicted).blockers,
          [EligibilityBlocker.vinConflict],
          reason: operation.name,
        );
      }
      expect(
        evaluate(EcuStudioOperation.genericObdRead, exactVehicle, conflicted)
            .allowed,
        isTrue,
      );
      expect(
        evaluate(EcuStudioOperation.offlineEdit, exactVehicle, conflicted)
            .allowed,
        isTrue,
      );
    });

    test('unknown and ambiguous profiles', () {
      expect(
        evaluate(
          EcuStudioOperation.enhancedLogging,
          _matchOf(_Match.unknown, _Tier.vehicleQualified),
          live,
        ).blockers,
        [EligibilityBlocker.profileUnknown],
      );
      expect(
        evaluate(
          EcuStudioOperation.liveProgram,
          _matchOf(_Match.ambiguous, _Tier.vehicleQualified),
          live,
        ).blockers,
        [EligibilityBlocker.profileAmbiguous],
      );
    });

    test('a candidate is enough for logging and not for programming', () {
      final candidate = _matchOf(_Match.candidate, _Tier.vehicleQualified);
      expect(
        evaluate(EcuStudioOperation.enhancedLogging, candidate, live).blockers,
        isEmpty,
      );
      for (final operation in [
        EcuStudioOperation.romBackup,
        EcuStudioOperation.benchProgram,
        EcuStudioOperation.liveProgram,
      ]) {
        expect(
          evaluate(operation, candidate, live).blockers,
          [EligibilityBlocker.profileCandidateOnly],
          reason: operation.name,
        );
      }
    });

    test('an operation missing from the profile is not granted', () {
      final nothing = _matchOf(_Match.exact, _Tier.notGranted);
      for (final operation in [
        EcuStudioOperation.offlineEdit,
        EcuStudioOperation.enhancedLogging,
        EcuStudioOperation.romBackup,
        EcuStudioOperation.benchProgram,
        EcuStudioOperation.liveProgram,
      ]) {
        expect(
          evaluate(operation, nothing, live).blockers,
          [EligibilityBlocker.operationNotGranted],
          reason: operation.name,
        );
      }
    });

    test('a tier below the requirement', () {
      expect(
        evaluate(
          EcuStudioOperation.enhancedLogging,
          _matchOf(_Match.exact, _Tier.needsSource),
          live,
        ).blockers,
        [EligibilityBlocker.qualificationBelowRequired],
      );
      expect(
        evaluate(
          EcuStudioOperation.romBackup,
          _matchOf(_Match.exact, _Tier.needsBench),
          live,
        ).blockers,
        [EligibilityBlocker.qualificationBelowRequired],
      );
      // benchQualified is enough for the bench, not for a vehicle.
      final bench = _matchOf(_Match.exact, _Tier.benchQualified);
      expect(
        evaluate(EcuStudioOperation.benchProgram, bench, live).blockers,
        isEmpty,
      );
      expect(
        evaluate(EcuStudioOperation.liveProgram, bench, live).blockers,
        [EligibilityBlocker.qualificationBelowRequired],
      );
    });

    test('a fixture profile never reaches a live wire operation', () {
      final fixture = _matchOf(_Match.exact, _Tier.syntheticFixture);
      for (final operation in [
        EcuStudioOperation.enhancedLogging,
        EcuStudioOperation.romBackup,
        EcuStudioOperation.benchProgram,
        EcuStudioOperation.liveProgram,
      ]) {
        expect(
          evaluate(operation, fixture, live).blockers,
          [
            EligibilityBlocker.qualificationBelowRequired,
            EligibilityBlocker.syntheticProfile,
          ],
          reason: operation.name,
        );
      }
      // It still serves the simulator's file-only path.
      expect(
        evaluate(EcuStudioOperation.offlineEdit, fixture, null).allowed,
        isTrue,
      );
    });

    test('a revoked profile, however it arrives', () {
      final revoked = _profile(_Tier.vehicleQualified, revoked: true);
      // Handed in directly, bypassing the registry.
      for (final match in [
        ProfileExact(revoked, confirmedFacts: _confirmed),
        ProfileCandidate(revoked, unresolved: const []),
      ]) {
        expect(
          evaluate(EcuStudioOperation.enhancedLogging, match, live).blockers,
          [EligibilityBlocker.profileRevoked],
        );
        expect(
          evaluate(EcuStudioOperation.offlineEdit, match, live).blockers,
          [EligibilityBlocker.profileRevoked],
        );
      }
      // As the registry reports it.
      final asReported = ProfileUnknown(
        const [ProfileUnknownReason.matchingProfileRevoked],
      );
      expect(
        evaluate(EcuStudioOperation.liveProgram, asReported, live).blockers,
        [EligibilityBlocker.profileUnknown, EligibilityBlocker.profileRevoked],
      );
      expect(
        evaluate(EcuStudioOperation.offlineEdit, asReported, live).blockers,
        [EligibilityBlocker.profileRevoked],
      );
      expect(
        evaluate(EcuStudioOperation.genericObdRead, asReported, live).allowed,
        isTrue,
      );
    });

    test('every reason is reported, in a stable order', () {
      final result = evaluate(
        EcuStudioOperation.liveProgram,
        ProfileCandidate(
          _profile(_Tier.syntheticFixture, revoked: true),
          unresolved: const [],
        ),
        snapshotWith(
          origin: IdentityOrigin.demo,
          vinPdus: const [vin1Pdu, vin2Pdu],
        ),
      );
      expect(result.blockers, [
        EligibilityBlocker.identityNotFromLiveVehicle,
        EligibilityBlocker.vinConflict,
        EligibilityBlocker.profileCandidateOnly,
        EligibilityBlocker.profileRevoked,
        EligibilityBlocker.qualificationBelowRequired,
        EligibilityBlocker.syntheticProfile,
      ]);
    });
  });

  test('the shipped Subaru candidate grants no wire operation above generic '
      'reads, even if a caller presents it as exact', () {
    // The registry can never match it (no calibration id); this checks the
    // evaluator holds on its own.
    final subaru = EcuProfile.fromJsonString(
      _asset('subaru_zn6_fa20_denso_sh72531_candidate.json'),
    );
    final match = ProfileExact(subaru, confirmedFacts: _confirmed);
    final live = snapshotWith(source: '7E8');
    expect(
      evaluateOperation(
        operation: EcuStudioOperation.genericObdRead,
        match: match,
        identity: live,
      ).allowed,
      isTrue,
    );
    // needsBench: enough for logging by tier.
    expect(
      evaluateOperation(
        operation: EcuStudioOperation.enhancedLogging,
        match: match,
        identity: live,
      ).allowed,
      isTrue,
    );
    for (final operation in [
      EcuStudioOperation.romBackup,
      EcuStudioOperation.benchProgram,
      EcuStudioOperation.liveProgram,
    ]) {
      expect(
        evaluateOperation(operation: operation, match: match, identity: live)
            .blockers,
        [EligibilityBlocker.qualificationBelowRequired],
        reason: operation.name,
      );
    }
  });

  test('the shipped synthetic ECU is never eligible for a live operation', () {
    final synthetic =
        EcuProfile.fromJsonString(_asset('synthetic_reference_ecu.json'));
    final match = ProfileExact(synthetic, confirmedFacts: _confirmed);
    for (final operation in [
      EcuStudioOperation.enhancedLogging,
      EcuStudioOperation.romBackup,
      EcuStudioOperation.benchProgram,
      EcuStudioOperation.liveProgram,
    ]) {
      final result = evaluateOperation(
        operation: operation,
        match: match,
        identity: snapshotWith(),
      );
      expect(result.allowed, isFalse, reason: operation.name);
      expect(result.blockers, contains(EligibilityBlocker.syntheticProfile));
    }
  });
}
