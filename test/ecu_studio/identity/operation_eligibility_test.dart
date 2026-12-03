library;

import 'dart:convert';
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
enum _Origin { none, liveVehicle, rigNetwork, demo, replay, imported }

const _confirmed = OperatorConfirmedFacts(
  hardwarePartNumber: ConfirmedFact(
    'SYNTH-PN-0001',
    FactProvenance.ecuLabelInspection,
  ),
  market: ConfirmedFact('synthetic_market', FactProvenance.vehicleDocument),
  modelYear: ConfirmedFact(2000, FactProvenance.vehicleDocument),
  transmission: ConfirmedFact(
    EcuTransmission.manual,
    FactProvenance.operatorStatement,
  ),
);

EcuProfileRegistry _registry(
  _Match kind,
  _Tier tier, {
  bool revoked = false,
  bool trust = true,
}) {
  final documents = [
    if (kind != _Match.unknown)
      seal(
        profileDocument(
          tier: tier == _Tier.notGranted ? null : tier.name,
          revoked: revoked,
        ),
      ),
    if (kind == _Match.ambiguous)
      seal(
        profileDocument(
          id: 'other_ecu',
          tier: tier == _Tier.notGranted ? null : tier.name,
        ),
      ),
  ];
  // The test authored these documents. Production trust pins come from a
  // separately distributed allowlist.
  return EcuProfileRegistry.fromJsonStrings(
    documents,
    trustedHashes: {
      if (trust)
        for (final text in documents)
          (jsonDecode(text) as Map)['canonical_hash'] as String,
    },
  );
}

ProfileMatch _match(
  EcuProfileRegistry registry,
  _Match kind,
  VehicleIdentitySnapshot identity,
) => registry.match(
  identity,
  confirmed: kind == _Match.exact ? _confirmed : OperatorConfirmedFacts.none,
);

VehicleIdentitySnapshot? _identityOf(_Origin origin) => switch (origin) {
  _Origin.none => null,
  _Origin.liveVehicle => snapshotWith(),
  _Origin.rigNetwork => snapshotWith(origin: IdentityOrigin.rigNetwork),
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
  _Origin.rigNetwork,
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
  // Legislated reads need a snapshot of this connection, with any match.
  EcuStudioOperation.genericObdRead: [
    (
      matches: {
        _Match.unknown,
        _Match.ambiguous,
        _Match.candidate,
        _Match.exact,
      },
      tiers: _anyTier,
      origins: {
        _Origin.liveVehicle,
        _Origin.rigNetwork,
        _Origin.demo,
        _Origin.replay,
        _Origin.imported,
      },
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
  // Unknown connected peers may log. These test profiles are vehicle profiles.
  EcuStudioOperation.enhancedLogging: [
    (
      matches: {_Match.unknown},
      tiers: _anyTier,
      origins: {_Origin.liveVehicle, _Origin.rigNetwork},
    ),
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
) => _allowed[operation]!.any(
  (row) =>
      row.matches.contains(match) &&
      row.tiers.contains(tier) &&
      row.origins.contains(origin),
);

void main() {
  for (final operation in [
    EcuStudioOperation.simulatedBackup,
    EcuStudioOperation.simulatedProgram,
  ]) {
    test(
      '${operation.stableId} requires its own current trusted fixture grant and a demo identity',
      () {
        final asset = _asset('synthetic_reference_ecu.json');
        for (final origin in IdentityOrigin.values) {
          final identity = snapshotWith(origin: origin);
          final registry = EcuProfileRegistry.fromJsonStrings([asset]);
          final match = registry.match(identity);
          expect(
            evaluateOperation(
              operation: operation,
              match: match,
              identity: identity,
              registry: registry,
            ).allowed,
            origin == IdentityOrigin.demo,
            reason: origin.name,
          );
          final untrusted = EcuProfileRegistry.fromJsonStrings([
            asset,
          ], trustedHashes: {});
          expect(
            evaluateOperation(
              operation: operation,
              match: untrusted.match(identity),
              identity: identity,
              registry: untrusted,
            ).allowed,
            isFalse,
          );
        }
        final doc = jsonDecode(asset) as Map<String, Object?>;
        doc.remove('canonical_hash');
        (doc['operations'] as Map).remove(operation.stableId);
        final raw = seal(doc);
        final registry = EcuProfileRegistry.fromJsonStrings(
          [raw],
          trustedHashes: {(jsonDecode(raw) as Map)['canonical_hash'] as String},
        );
        final demo = snapshotWith(origin: IdentityOrigin.demo);
        expect(
          evaluateOperation(
            operation: operation,
            match: registry.match(demo),
            identity: demo,
            registry: registry,
          ).blockers,
          contains(EligibilityBlocker.operationNotGranted),
        );
      },
    );
  }

  test('the table covers every operation', () {
    expect(_allowed.keys.toSet(), EcuStudioOperation.realOperations.toSet());
  });

  test(
    'every operation x match kind x tier x origin agrees with the table',
    () {
      var checked = 0;
      var allowedCount = 0;
      for (final operation in EcuStudioOperation.realOperations) {
        for (final match in _Match.values) {
          for (final tier in _Tier.values) {
            for (final origin in _Origin.values) {
              final registry = _registry(match, tier);
              final identity = _identityOf(origin);
              final observed = _match(
                registry,
                match,
                identity ?? snapshotWith(),
              );
              final result = evaluateOperation(
                operation: operation,
                match: observed,
                identity: identity,
                registry: registry,
                liveConnectionGeneration: 1,
              );
              final expected = _expectedAllowed(operation, match, tier, origin);
              expect(
                result.allowed,
                expected,
                reason:
                    '${operation.name} / ${match.name} / ${tier.name} / '
                    '${origin.name}: blockers ${result.blockers}',
              );
              expect(result.blockers, expected ? isEmpty : isNotEmpty);
              checked++;
              if (result.allowed) allowedCount++;
            }
          }
        }
      }
      // 6 operations x 4 match kinds x 6 tiers x 6 origins.
      expect(checked, 864);
      // Hand count of the table above:
      //   genericObdRead  4 x 6 x 5             = 120
      //   offlineEdit     2 x 6 x 6 + 2 x 5 x 6 = 132
      //   enhancedLogging 1 x 6 x 2 + 2 x 3 x 1 =  18
      //   romBackup       1 x 2 x 1            =   2
      //   benchProgram    1 x 2 x 1            =   2
      //   liveProgram     1 x 1 x 1            =   1
      expect(allowedCount, 275);
    },
  );

  test('the function takes four required inputs and the live generation', () {
    // The static type is the whole parameter list: anything added, optional
    // or not, changes it and breaks this assignment or the text check.
    const OperationEligibility Function({
      required EcuStudioOperation operation,
      required ProfileMatch match,
      required EcuProfileRegistry registry,
      required VehicleIdentitySnapshot? identity,
      int? liveConnectionGeneration,
    })
    evaluator = evaluateOperation;
    final signature = evaluator.runtimeType.toString();
    for (final name in [
      'operation',
      'match',
      'identity',
      'registry',
      'liveConnectionGeneration',
    ]) {
      expect(signature.contains(name), isTrue, reason: signature);
    }
    expect('required'.allMatches(signature), hasLength(4), reason: signature);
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
      match: ProfileMatch.notEvaluated,
      registry: EcuProfileRegistry.fromJsonStrings(const []),
      identity: null,
    );
    expect(refused.allowed, isFalse);
    expect(() => refused.blockers.clear(), throwsUnsupportedError);
  });

  final live = snapshotWith();
  final reg = _registry(_Match.exact, _Tier.vehicleQualified);
  final exact = reg.match(live, confirmed: _confirmed);
  const strict = [
    EcuStudioOperation.romBackup,
    EcuStudioOperation.benchProgram,
    EcuStudioOperation.liveProgram,
  ];

  test('a matching snapshot and exact match alone cannot authorize wire operations', () {
    expect(exact, isA<ProfileExact>());
    expect(exact.identity, same(live));
    for (final operation in [
      ...strict,
      EcuStudioOperation.genericObdRead,
      EcuStudioOperation.enhancedLogging,
    ]) {
      final decision = evaluateOperation(
        operation: operation,
        match: exact,
        identity: live,
        registry: reg,
      );
      expect(decision.allowed, isFalse, reason: operation.name);
      expect(decision.blockers, [EligibilityBlocker.noLiveIdentity]);
    }
  });

  test('a matching generation-1 pair expires on connection 2 for every wire operation', () {
    for (final operation in [
      ...strict,
      EcuStudioOperation.genericObdRead,
      EcuStudioOperation.enhancedLogging,
    ]) {
      OperationEligibility onConnection(int generation) => evaluateOperation(
        operation: operation,
        match: exact,
        identity: live,
        registry: reg,
        liveConnectionGeneration: generation,
      );
      expect(onConnection(1).blockers, isEmpty, reason: operation.name);
      expect(onConnection(2).blockers, [
        EligibilityBlocker.noLiveIdentity,
      ], reason: operation.name);
    }
    expect(
      evaluateOperation(
        operation: EcuStudioOperation.offlineEdit,
        match: exact,
        identity: live,
        registry: reg,
        liveConnectionGeneration: 2,
      ).allowed,
      isTrue,
    );
  });

  test(
    'eligibility returns the specified blockers for individual table rows',
    () {
      for (final (operation, kind, tier, origin, blockers) in [
        (
          EcuStudioOperation.genericObdRead,
          _Match.unknown,
          _Tier.notGranted,
          _Origin.none,
          [EligibilityBlocker.noLiveIdentity],
        ),
        (
          EcuStudioOperation.offlineEdit,
          _Match.unknown,
          _Tier.notGranted,
          _Origin.none,
          <EligibilityBlocker>[],
        ),
        (
          EcuStudioOperation.romBackup,
          _Match.unknown,
          _Tier.notGranted,
          _Origin.liveVehicle,
          [EligibilityBlocker.profileUnknown],
        ),
        (
          EcuStudioOperation.enhancedLogging,
          _Match.candidate,
          _Tier.needsSource,
          _Origin.liveVehicle,
          [EligibilityBlocker.qualificationBelowRequired],
        ),
        (
          EcuStudioOperation.liveProgram,
          _Match.candidate,
          _Tier.needsBench,
          _Origin.demo,
          [
            EligibilityBlocker.identityNotFromLiveVehicle,
            EligibilityBlocker.profileCandidateOnly,
            EligibilityBlocker.qualificationBelowRequired,
          ],
        ),
      ]) {
        final registry = _registry(kind, tier);
        final identity = _identityOf(origin);
        final decision = evaluateOperation(
          operation: operation,
          match: _match(registry, kind, identity ?? snapshotWith()),
          identity: identity,
          registry: registry,
          liveConnectionGeneration: 1,
        );
        expect(
          decision.blockers,
          unorderedEquals(blockers),
          reason: operation.name,
        );
      }
    },
  );

  test('an exact match is bound to this snapshot and the active registry', () {
    for (final op in strict) {
      for (final other in [
        snapshotWith(),
        snapshotWith(source: '7E8'),
        snapshotWith(calibrationPdu: null, vinPdus: []),
      ]) {
        final blocks = evaluateOperation(
          operation: op,
          match: exact,
          identity: other,
          registry: reg,
          liveConnectionGeneration: 1,
        ).blockers;
        expect(blocks, contains(EligibilityBlocker.matchNotForThisIdentity));
        if (other.vin == null) {
          expect(
            blocks,
            containsAll([
              EligibilityBlocker.vinNotRead,
              EligibilityBlocker.calibrationIdNotObserved,
            ]),
          );
        }
      }
      final withdrawn = _registry(
        _Match.exact,
        _Tier.vehicleQualified,
        revoked: true,
      );
      expect(
        evaluateOperation(
          operation: op,
          match: exact,
          identity: live,
          registry: withdrawn,
          liveConnectionGeneration: 1,
        ).blockers,
        contains(EligibilityBlocker.profileNotCurrent),
      );
      expect(
        evaluateOperation(
          operation: op,
          match: withdrawn.match(live),
          identity: live,
          registry: withdrawn,
          liveConnectionGeneration: 1,
        ).blockers,
        contains(EligibilityBlocker.profileRevoked),
      );
    }
  });

  test(
    'a re-sealed profile needs an independent trust pin for wire grants',
    () {
      final untrusted = _registry(
        _Match.exact,
        _Tier.vehicleQualified,
        trust: false,
      );
      final match = untrusted.match(live, confirmed: _confirmed);
      expect(match, isA<ProfileExact>());
      for (final op in [...strict, EcuStudioOperation.enhancedLogging]) {
        expect(
          evaluateOperation(
            operation: op,
            match: match,
            identity: live,
            registry: untrusted,
            liveConnectionGeneration: 1,
          ).allowed,
          isFalse,
        );
      }
    },
  );

  test('a pinned revision also requires independently pinned ancestors', () {
    final root = seal(profileDocument(tier: 'vehicleQualified'));
    final head = seal(
      profileDocument(
        tier: 'vehicleQualified',
        revision: 2,
        supersedes: {'profile_id': 'test_ecu', 'revision': 1},
      ),
    );
    final headHash = (jsonDecode(head) as Map)['canonical_hash'] as String;
    final rootHash = (jsonDecode(root) as Map)['canonical_hash'] as String;
    for (final trustRoot in [false, true]) {
      final registry = EcuProfileRegistry.fromJsonStrings(
        [head, root],
        trustedHashes: {headHash, if (trustRoot) rootHash},
      );
      final match = registry.match(live, confirmed: _confirmed);
      final decision = evaluateOperation(
        operation: EcuStudioOperation.liveProgram,
        match: match,
        identity: live,
        registry: registry,
        liveConnectionGeneration: 1,
      );
      expect(match, isA<ProfileExact>());
      expect(
        decision.blockers,
        trustRoot ? isEmpty : [EligibilityBlocker.profileNotTrusted],
      );
    }
  });

  test(
    'live exact matches require a single attributed VIN and a consistent read',
    () {
      for (final (snapshot, reason) in [
        (snapshotWith(vinPdus: []), EligibilityBlocker.vinNotRead),
        (
          snapshotWith(vinPdus: [vin1Pdu, vin2Pdu]),
          EligibilityBlocker.vinConflict,
        ),
        (
          snapshotWith(
            interruption: IdentityReadInterruption.inconsistentResponse,
          ),
          EligibilityBlocker.identityReadInterrupted,
        ),
      ]) {
        final match = reg.match(snapshot, confirmed: _confirmed);
        expect(match, isA<ProfileExact>());
        for (final op in strict) {
          expect(
            evaluateOperation(
              operation: op,
              match: match,
              identity: snapshot,
              registry: reg,
              liveConnectionGeneration: 1,
            ).blockers,
            [reason],
          );
        }
      }
    },
  );

  test('stored profile selection is restricted to offline editing in the active registry', () {
    final profile = reg.profiles.single;
    expect(
      evaluateOfflineEdit(registry: reg, profile: profile).allowed,
      isTrue,
    );
    final withdrawn = _registry(
      _Match.exact,
      _Tier.vehicleQualified,
      revoked: true,
    );
    expect(
      evaluateOfflineEdit(registry: withdrawn, profile: profile).blockers,
      contains(EligibilityBlocker.profileNotCurrent),
    );
    expect(
      evaluateOfflineEdit(
        registry: withdrawn,
        profile: withdrawn.profiles.single,
      ).blockers,
      contains(EligibilityBlocker.profileRevoked),
    );
  });

  test(
    'shipped Subaru and synthetic profiles have no eligible live grants',
    () {
      for (final (file, source, blocker) in [
        (
          'subaru_zn6_fa20_denso_sh72531_candidate.json',
          '7E8',
          EligibilityBlocker.profileUnknown,
        ),
        (
          'synthetic_reference_ecu.json',
          '7EA',
          EligibilityBlocker.syntheticProfile,
        ),
      ]) {
        final registry = EcuProfileRegistry.fromJsonStrings([_asset(file)]);
        final snapshot = snapshotWith(source: source);
        final match = registry.match(snapshot, confirmed: _confirmed);
        for (final op in [
          if (match is! ProfileUnknown) EcuStudioOperation.enhancedLogging,
          ...strict,
        ]) {
          expect(
            evaluateOperation(
              operation: op,
              match: match,
              identity: snapshot,
              registry: registry,
              liveConnectionGeneration: 1,
            ).blockers,
            contains(blocker),
          );
        }
      }
    },
  );

  test('rig identity has only the two connected read grants on the reference profile', () {
    final registry = EcuProfileRegistry.fromJsonStrings([
      _asset('synthetic_reference_ecu.json'),
    ]);
    final snapshot = snapshotWith(origin: IdentityOrigin.rigNetwork);
    final match = registry.match(snapshot, confirmed: _confirmed);
    expect(match, isA<ProfileExact>());
    for (final (op, allowed) in [
      (EcuStudioOperation.genericObdRead, true),
      (EcuStudioOperation.enhancedLogging, true),
      (EcuStudioOperation.romBackup, false),
      (EcuStudioOperation.benchProgram, false),
      (EcuStudioOperation.liveProgram, false),
      (EcuStudioOperation.simulatedBackup, false),
      (EcuStudioOperation.simulatedProgram, false),
    ]) {
      expect(
        evaluateOperation(
          operation: op,
          match: match,
          identity: snapshot,
          registry: registry,
          liveConnectionGeneration: 1,
        ).allowed,
        allowed,
        reason: op.name,
      );
    }
  });

  test('an apparent unknown cannot hide revocation, a different snapshot or an unloaded registry', () {
    final unknown = _registry(_Match.unknown, _Tier.notGranted);
    final revoked = _registry(
      _Match.candidate,
      _Tier.vehicleQualified,
      revoked: true,
    );
    for (final (match, registry, blocker) in [
      (revoked.match(live), revoked, EligibilityBlocker.profileRevoked),
      (
        unknown.match(snapshotWith()),
        unknown,
        EligibilityBlocker.matchNotForThisIdentity,
      ),
      (unknown.match(live), revoked, EligibilityBlocker.profileNotCurrent),
      (ProfileMatch.notEvaluated, unknown, EligibilityBlocker.profileUnknown),
    ]) {
      expect(
        evaluateOperation(
          operation: EcuStudioOperation.enhancedLogging,
          match: match,
          identity: live,
          registry: registry,
          liveConnectionGeneration: 1,
        ).blockers,
        contains(blocker),
      );
    }
  });
}
