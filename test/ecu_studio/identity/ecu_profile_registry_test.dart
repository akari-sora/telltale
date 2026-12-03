library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_identity_reader.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_profile.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_profile_registry.dart';

import 'support/identity_fixtures.dart';

Matcher _registryRejects(EcuProfileRegistryRejection reason) => throwsA(
  isA<EcuProfileRegistryException>().having((e) => e.reason, 'reason', reason),
);

EcuProfileRegistry _registry(List<Map<String, Object?>> documents) =>
    EcuProfileRegistry.fromJsonStrings([for (final d in documents) seal(d)]);

List<String> _shippedProfiles() => [
  for (final name in [
    'subaru_zn6_fa20_denso_sh72531_candidate.json',
    'synthetic_reference_ecu.json',
  ])
    File('assets/ecu_studio/profiles/$name').readAsStringSync(),
];

/// Every fact the default test profile lists, confirmed.
const _allConfirmed = OperatorConfirmedFacts(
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

const _fourOpen = [
  UnresolvedFact(
    ProfileFactKind.hardwarePartNumber,
    UnresolvedCause.notConfirmed,
  ),
  UnresolvedFact(ProfileFactKind.market, UnresolvedCause.notConfirmed),
  UnresolvedFact(ProfileFactKind.modelYear, UnresolvedCause.notConfirmed),
  UnresolvedFact(ProfileFactKind.transmission, UnresolvedCause.notConfirmed),
];

void main() {
  group('loading', () {
    test('the two shipped profiles load and are matchable', () {
      final registry = EcuProfileRegistry.fromJsonStrings(_shippedProfiles());
      expect(
        [for (final p in registry.profiles) p.profileId],
        ['subaru_zn6_fa20_denso_sh72531_candidate', 'synthetic_reference_ecu'],
      );
      expect(registry.matchableProfiles, hasLength(2));
      expect(registry.revokedProfiles, isEmpty);
      expect(registry.supersededProfiles, isEmpty);
    });

    test('one invalid profile rejects the set', () {
      final broken = deepCopy(profileDocument(id: 'broken'))
        ..['unexpected'] = 1;
      expect(
        () => _registry([profileDocument(), broken]),
        throwsA(isA<EcuProfileFormatException>()),
      );
    });

    test('a duplicate profile id and revision is rejected', () {
      expect(
        () => _registry([profileDocument(), profileDocument()]),
        _registryRejects(EcuProfileRegistryRejection.duplicateProfileRevision),
      );
      // Same id, different revision is not a duplicate.
      expect(
        _registry([
          profileDocument(),
          profileDocument(
            revision: 2,
            supersedes: {'profile_id': 'test_ecu', 'revision': 1},
          ),
        ]).profiles,
        hasLength(2),
      );
    });

    test('more profiles than the bound are rejected', () {
      // maxProfiles is 512; 513 distinct valid profiles is one too many.
      final documents = [
        for (var i = 0; i < 513; i++) seal(profileDocument(id: 'ecu_$i')),
      ];
      expect(
        () => EcuProfileRegistry.fromJsonStrings(documents),
        _registryRejects(EcuProfileRegistryRejection.tooManyProfiles),
      );
      expect(
        EcuProfileRegistry.fromJsonStrings(documents.take(512)).profiles,
        hasLength(512),
      );
    });

    test('an empty registry knows nothing', () {
      final match = EcuProfileRegistry.fromJsonStrings(const [])
          .match(snapshotWith());
      expect(match, isA<ProfileUnknown>());
      expect((match as ProfileUnknown).reasons, [
        ProfileUnknownReason.noProfilesLoaded,
      ]);
    });
  });

  group('matching', () {
    test(
      'a calibration id match alone is a candidate with four facts open',
      () {
        final match = _registry([profileDocument()]).match(snapshotWith());
        expect(match, isA<ProfileCandidate>());
        final candidate = match as ProfileCandidate;
        expect(candidate.profile.profileId, 'test_ecu');
        expect(candidate.unresolved, _fourOpen);
      },
    );

    test('exact requires every fact confirmed against the profile', () {
      final registry = _registry([profileDocument()]);
      final match = registry.match(snapshotWith(), confirmed: _allConfirmed);
      expect(match, isA<ProfileExact>());
      final exact = match as ProfileExact;
      expect(exact.profile.profileId, 'test_ecu');
      // Each confirmation keeps its own provenance.
      expect(
        exact.confirmedFacts.hardwarePartNumber!.provenance,
        FactProvenance.ecuLabelInspection,
      );
      expect(
        exact.confirmedFacts.transmission!.provenance,
        FactProvenance.operatorStatement,
      );
    });

    test('leaving any one fact unconfirmed stays a candidate', () {
      final registry = _registry([profileDocument()]);
      final partial = <ProfileFactKind, OperatorConfirmedFacts>{
        ProfileFactKind.hardwarePartNumber: OperatorConfirmedFacts(
          market: _allConfirmed.market,
          modelYear: _allConfirmed.modelYear,
          transmission: _allConfirmed.transmission,
        ),
        ProfileFactKind.market: OperatorConfirmedFacts(
          hardwarePartNumber: _allConfirmed.hardwarePartNumber,
          modelYear: _allConfirmed.modelYear,
          transmission: _allConfirmed.transmission,
        ),
        ProfileFactKind.modelYear: OperatorConfirmedFacts(
          hardwarePartNumber: _allConfirmed.hardwarePartNumber,
          market: _allConfirmed.market,
          transmission: _allConfirmed.transmission,
        ),
        ProfileFactKind.transmission: OperatorConfirmedFacts(
          hardwarePartNumber: _allConfirmed.hardwarePartNumber,
          market: _allConfirmed.market,
          modelYear: _allConfirmed.modelYear,
        ),
      };
      for (final entry in partial.entries) {
        final match = registry.match(snapshotWith(), confirmed: entry.value);
        expect(match, isA<ProfileCandidate>(), reason: entry.key.name);
        expect((match as ProfileCandidate).unresolved, [
          UnresolvedFact(entry.key, UnresolvedCause.notConfirmed),
        ]);
      }
    });

    test('a confirmed fact the profile contradicts is a different ECU', () {
      final registry = _registry([profileDocument()]);
      final cases = <ProfileUnknownReason, OperatorConfirmedFacts>{
        ProfileUnknownReason.hardwarePartNumberMismatch: OperatorConfirmedFacts(
          hardwarePartNumber: const ConfirmedFact(
            'SYNTH-PN-0002',
            FactProvenance.ecuLabelInspection,
          ),
          market: _allConfirmed.market,
          modelYear: _allConfirmed.modelYear,
          transmission: _allConfirmed.transmission,
        ),
        ProfileUnknownReason.marketMismatch: OperatorConfirmedFacts(
          hardwarePartNumber: _allConfirmed.hardwarePartNumber,
          market: const ConfirmedFact(
            'another_market',
            FactProvenance.vehicleDocument,
          ),
          modelYear: _allConfirmed.modelYear,
          transmission: _allConfirmed.transmission,
        ),
        ProfileUnknownReason.modelYearMismatch: OperatorConfirmedFacts(
          hardwarePartNumber: _allConfirmed.hardwarePartNumber,
          market: _allConfirmed.market,
          modelYear: const ConfirmedFact(2001, FactProvenance.vehicleDocument),
          transmission: _allConfirmed.transmission,
        ),
        ProfileUnknownReason.transmissionMismatch: OperatorConfirmedFacts(
          hardwarePartNumber: _allConfirmed.hardwarePartNumber,
          market: _allConfirmed.market,
          modelYear: _allConfirmed.modelYear,
          transmission: const ConfirmedFact(
            EcuTransmission.automatic,
            FactProvenance.operatorStatement,
          ),
        ),
      };
      for (final entry in cases.entries) {
        final match = registry.match(snapshotWith(), confirmed: entry.value);
        expect(match, isA<ProfileUnknown>(), reason: entry.key.name);
        expect((match as ProfileUnknown).reasons, [entry.key]);
      }
      // A mismatch outranks facts that are merely unconfirmed.
      final lone = registry.match(
        snapshotWith(),
        confirmed: const OperatorConfirmedFacts(
          transmission: ConfirmedFact(
            EcuTransmission.automatic,
            FactProvenance.operatorStatement,
          ),
        ),
      );
      expect((lone as ProfileUnknown).reasons, [
        ProfileUnknownReason.transmissionMismatch,
      ]);
    });

    test('an empty list is unknown: it can never be confirmed into exact', () {
      final registry = _registry([
        profileDocument(
          partNumbers: const [],
          markets: const [],
          modelYears: const [],
          transmissions: const [],
        ),
      ]);
      final match = registry.match(snapshotWith(), confirmed: _allConfirmed);
      expect(match, isA<ProfileCandidate>());
      expect((match as ProfileCandidate).unresolved, const [
        UnresolvedFact(
          ProfileFactKind.hardwarePartNumber,
          UnresolvedCause.profileValueUnknown,
        ),
        UnresolvedFact(
          ProfileFactKind.market,
          UnresolvedCause.profileValueUnknown,
        ),
        UnresolvedFact(
          ProfileFactKind.modelYear,
          UnresolvedCause.profileValueUnknown,
        ),
        UnresolvedFact(
          ProfileFactKind.transmission,
          UnresolvedCause.profileValueUnknown,
        ),
      ]);
      // One empty list is enough to hold it at candidate.
      final oneEmpty = _registry([profileDocument(markets: const [])])
          .match(snapshotWith(), confirmed: _allConfirmed);
      expect((oneEmpty as ProfileCandidate).unresolved, const [
        UnresolvedFact(
          ProfileFactKind.market,
          UnresolvedCause.profileValueUnknown,
        ),
      ]);
    });

    test('matching is exact: a prefix, a longer id or another case miss', () {
      final registry = _registry([
        profileDocument(calibrationIds: const ['SYNTHCAL0000000']),
        profileDocument(
          id: 'lower',
          calibrationIds: const ['synthcal00000001'],
        ),
        profileDocument(id: 'short', calibrationIds: const ['SYNTHCAL']),
      ]);
      // The vehicle reports SYNTHCAL00000001.
      final match = registry.match(snapshotWith());
      expect(match, isA<ProfileUnknown>());
      expect((match as ProfileUnknown).reasons, [
        ProfileUnknownReason.calibrationIdNotListed,
      ]);
    });

    test('no calibration id read is unknown', () {
      final registry = _registry([profileDocument()]);
      final absent = registry.match(snapshotWith(calibrationPdu: null));
      expect((absent as ProfileUnknown).reasons, [
        ProfileUnknownReason.noCalibrationIdRead,
      ]);
      // A reply that failed validation is not a calibration id.
      final malformed = registry.match(
        snapshotWith(calibrationPdu: calibrationSynthPdu.take(18).toList()),
      );
      expect((malformed as ProfileUnknown).reasons, [
        ProfileUnknownReason.noCalibrationIdRead,
      ]);
      // Nor is one that holds a control byte.
      final unprintable = registry.match(
        snapshotWith(calibrationPdu: [...calibrationSynthPdu]..[5] = 0x01),
      );
      expect((unprintable as ProfileUnknown).reasons, [
        ProfileUnknownReason.noCalibrationIdRead,
      ]);
    });

    test('the id must come from the profile response address', () {
      final registry = _registry([profileDocument()]);
      for (final source in ['7E8', '7EC', null]) {
        final match = registry.match(snapshotWith(source: source));
        expect(match, isA<ProfileUnknown>(), reason: '$source');
        expect((match as ProfileUnknown).reasons, [
          ProfileUnknownReason.calibrationIdFromUnexpectedResponder,
        ]);
      }
    });

    test('two profiles listing the same id are ambiguous, even confirmed', () {
      final registry = _registry([
        profileDocument(id: 'first_ecu'),
        profileDocument(id: 'second_ecu'),
      ]);
      for (final confirmed in [OperatorConfirmedFacts.none, _allConfirmed]) {
        final match = registry.match(snapshotWith(), confirmed: confirmed);
        expect(match, isA<ProfileAmbiguous>());
        expect(
          [for (final p in (match as ProfileAmbiguous).candidates) p.profileId],
          ['first_ecu', 'second_ecu'],
        );
      }
    });

    test('matching ignores where the identity came from', () {
      // Origin is judged by the eligibility evaluator, not here.
      final match = _registry([profileDocument()])
          .match(snapshotWith(origin: IdentityOrigin.demo));
      expect(match, isA<ProfileCandidate>());
    });
  });

  group('revocation', () {
    test('a revoked profile stays listed and is never matched', () {
      final registry = _registry([profileDocument(revoked: true)]);
      expect(registry.profiles, hasLength(1));
      expect(registry.revokedProfiles.single.profileId, 'test_ecu');
      expect(registry.matchableProfiles, isEmpty);

      final match = registry.match(snapshotWith(), confirmed: _allConfirmed);
      expect(match, isA<ProfileUnknown>());
      expect((match as ProfileUnknown).reasons, [
        ProfileUnknownReason.matchingProfileRevoked,
      ]);
    });

    test('a revoked profile does not make a live one ambiguous', () {
      final registry = _registry([
        profileDocument(id: 'withdrawn', revoked: true),
        profileDocument(id: 'current'),
      ]);
      final match = registry.match(snapshotWith());
      expect((match as ProfileCandidate).profile.profileId, 'current');
    });
  });

  group('supersession', () {
    const supersedesOne = {'profile_id': 'test_ecu', 'revision': 1};

    test('only the superseding revision is matched', () {
      final registry = _registry([
        profileDocument(),
        profileDocument(revision: 2, supersedes: supersedesOne),
      ]);
      expect(registry.supersededProfiles.single.revision, 1);
      expect(registry.matchableProfiles.single.revision, 2);
      final match = registry.match(snapshotWith());
      expect((match as ProfileCandidate).profile.revision, 2);
    });

    test('revoking the newer revision does not revive the older one', () {
      final registry = _registry([
        profileDocument(),
        profileDocument(revision: 2, supersedes: supersedesOne, revoked: true),
      ]);
      expect(registry.matchableProfiles, isEmpty);
      final match = registry.match(snapshotWith());
      expect((match as ProfileUnknown).reasons, [
        ProfileUnknownReason.matchingProfileRevoked,
        ProfileUnknownReason.matchingProfileSuperseded,
      ]);
    });

    test('every later revision must identify its loaded predecessor', () {
      expect(
        () => _registry([profileDocument(), profileDocument(revision: 2)]),
        _registryRejects(EcuProfileRegistryRejection.missingSupersedes),
      );
      expect(
        () => _registry([
          profileDocument(revision: 2, supersedes: supersedesOne),
        ]),
        _registryRejects(EcuProfileRegistryRejection.supersededProfileMissing),
      );
      expect(
        () => _registry([profileDocument(revision: 2)]),
        _registryRejects(EcuProfileRegistryRejection.missingSupersedes),
      );
    });

    test('fixture ancestry survives a new profile name and fresh evidence', () {
      expect(
        () => _registry([
          profileDocument(tier: 'syntheticFixture'),
          profileDocument(
            id: 'replacement',
            tier: 'vehicleQualified',
            supersedes: supersedesOne,
          ),
        ]),
        _registryRejects(EcuProfileRegistryRejection.fixtureStatusShed),
      );
    });

    test('same-tier expansion needs new confirmed evidence for every programming grant', () {
      final one = profileDocument(tier: 'benchQualified');
      final two = profileDocument(
        revision: 2,
        supersedes: supersedesOne,
        tier: 'benchQualified',
        calibrationIds: ['SYNTHCAL00000001', 'CAL2'],
        markets: ['synthetic_market', 'second'],
      );
      for (final op in ['rom_backup', 'bench_program', 'live_program']) {
        final grant1 = (one['operations']! as Map)[op] as Map;
        final grant2 = (two['operations']! as Map)[op] as Map;
        final a = evidence(status: 'confirmed', claim: 'first');
        final b = evidence(status: 'confirmed', claim: 'second');
        grant1['evidence'] = [a, b];
        grant2['evidence'] = [b, a];
      }
      Matcher blocked() => _registryRejects(
        EcuProfileRegistryRejection.silentlyBroadenedProgrammingRights,
      );
      expect(() => _registry([one, two]), blocked());
      for (final op in ['rom_backup', 'bench_program', 'live_program']) {
        (((two['operations']! as Map)[op] as Map)['evidence'] as List).add(
          evidence(claim: 'unreviewed'),
        );
      }
      expect(() => _registry([one, two]), blocked());
    });

    Map<String, Object?> withRomBackup(
      Map<String, Object?> document,
      String tier,
      List<Map<String, Object?>> claims,
    ) {
      final copy = deepCopy(document);
      (copy['operations']! as Map)['rom_backup'] = {
        'qualification': tier,
        'evidence': claims,
      };
      return copy;
    }

    test(
      'a claim dropped in revision 2 cannot qualify a new CALID in revision 3',
      () {
        final retained = evidence(status: 'confirmed', claim: 'retained');
        final dropped = evidence(status: 'confirmed', claim: 'dropped');
        final one = withRomBackup(
          profileDocument(tier: null),
          'benchQualified',
          [retained, dropped],
        );
        final two = withRomBackup(
          profileDocument(tier: null, revision: 2, supersedes: supersedesOne),
          'benchQualified',
          [retained],
        );
        final expanded = profileDocument(
          tier: null,
          revision: 3,
          supersedes: {'profile_id': 'test_ecu', 'revision': 2},
          calibrationIds: ['SYNTHCAL00000001', 'CAL2'],
        );
        for (final claims in [
          [retained, dropped],
          [
            retained,
            {...dropped, 'source_path': 'another_record'},
          ],
          [retained, dropped, evidence(claim: 'unconfirmed_run')],
        ]) {
          final three = withRomBackup(expanded, 'benchQualified', claims);
          expect(
            () => _registry([three, one, two]),
            _registryRejects(
              EcuProfileRegistryRejection.silentlyBroadenedProgrammingRights,
            ),
          );
        }
        final three = withRomBackup(expanded, 'benchQualified', [
          retained,
          evidence(status: 'confirmed', claim: 'new_cal2_run'),
        ]);
        final registry = _registry([three, one, two]);
        expect(registry.matchableProfiles.single.revision, 3);
        final [head, root, parent] = registry.profiles;
        expect(
          head.broadensProgrammingRights(parent, earlierAncestors: [root]),
          isFalse,
        );
        expect(head.broadensProgrammingRights(parent), isTrue);
        expect(head.broadensProgrammingRights(root), isTrue);
        final four = deepCopy(three)
          ..['revision'] = 4
          ..['supersedes'] = {'profile_id': 'test_ecu', 'revision': 3};
        expect(
          _registry([four, three, one, two]).matchableProfiles.single.revision,
          4,
        );
      },
    );

    test('a new programming grant needs a confirmed ID unused by any ancestor operation', () {
      final one = profileDocument(tier: null);
      (one['operations']! as Map)['enhanced_logging'] = {
        'qualification': 'needsBench',
        'evidence': [evidence(claim: 'existing_run')],
      };
      final two = profileDocument(
        tier: null,
        revision: 2,
        supersedes: supersedesOne,
      );
      for (final claim in [
        evidence(claim: 'existing_run', status: 'confirmed'),
        evidence(claim: 'fresh_unconfirmed'),
      ]) {
        expect(
          () => _registry([
            one,
            withRomBackup(two, 'needsBench', [claim]),
          ]),
          _registryRejects(
            EcuProfileRegistryRejection.silentlyBroadenedProgrammingRights,
          ),
        );
      }
      final qualified = withRomBackup(two, 'needsBench', [
        evidence(claim: 'fresh_run', status: 'confirmed'),
      ]);
      expect(_registry([one, qualified]).matchableProfiles.single.revision, 2);
    });

    test('GitLab #146: a revision that silently raises a programming tier '
        'is refused at load', () {
      final claims = [evidence(status: 'confirmed', claim: 'bench_run_one')];
      final previous = withRomBackup(profileDocument(), 'needsBench', claims);
      final silent = withRomBackup(
        profileDocument(revision: 2, supersedes: supersedesOne),
        'benchQualified',
        claims,
      );
      expect(
        () => _registry([previous, silent]),
        _registryRejects(
          EcuProfileRegistryRejection.silentlyBroadenedProgrammingRights,
        ),
      );
      // Load order does not matter.
      expect(
        () => _registry([silent, previous]),
        _registryRejects(
          EcuProfileRegistryRejection.silentlyBroadenedProgrammingRights,
        ),
      );
    });

    test('the same raise with new evidence loads', () {
      final previous = withRomBackup(profileDocument(), 'needsBench', [
        evidence(status: 'confirmed', claim: 'bench_run_one'),
      ]);
      final shown = withRomBackup(
        profileDocument(revision: 2, supersedes: supersedesOne),
        'benchQualified',
        [
          evidence(status: 'confirmed', claim: 'bench_run_one'),
          evidence(status: 'confirmed', claim: 'bench_run_two'),
        ],
      );
      expect(_registry([previous, shown]).matchableProfiles.single.revision, 2);
    });
  });

  group('shipped profiles against a vehicle', () {
    test(
      'the Subaru candidate lists no calibration id, so it never matches',
      () {
        final registry = EcuProfileRegistry.fromJsonStrings(_shippedProfiles());
        // An engine controller on 7E8 reporting any calibration id, with every
        // fact "confirmed": still unknown, because no id has been verified.
        for (final pdu in [calibrationPaddedPdu, calibrationSynthPdu]) {
          final match = registry.match(
            snapshotWith(source: '7E8', calibrationPdu: pdu),
            confirmed: _allConfirmed,
          );
          expect(match, isA<ProfileUnknown>());
        }
        final subaru = registry.profiles.first;
        expect(subaru.calibrationIds, isEmpty);
        final alone = EcuProfileRegistry.fromJsonStrings([
          _shippedProfiles().first,
        ]);
        expect(
          (alone.match(snapshotWith(source: '7E8')) as ProfileUnknown).reasons,
          [ProfileUnknownReason.calibrationIdNotListed],
        );
      },
    );

    test('the synthetic reference ECU exercises the second-family path', () {
      final registry = EcuProfileRegistry.fromJsonStrings(_shippedProfiles());
      final candidate = registry.match(snapshotWith());
      expect(
        (candidate as ProfileCandidate).profile.profileId,
        'synthetic_reference_ecu',
      );
      expect(candidate.unresolved, _fourOpen);
      final exact = registry.match(snapshotWith(), confirmed: _allConfirmed);
      expect(
        (exact as ProfileExact).profile.profileId,
        'synthetic_reference_ecu',
      );
      expect(exact.profile.isSynthetic, isTrue);
    });
  });
}
