library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/diagnostics/service_recipes/active_test_profile.dart'
    show EvidenceQualificationTier;
import 'package:torque_obd/ecu_studio/core/ecu_operation.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_profile.dart';

import 'support/identity_fixtures.dart';

Matcher _rejects(EcuProfileRejection reason) => throwsA(
  isA<EcuProfileFormatException>().having((e) => e.reason, 'reason', reason),
);

/// Applies [change] to a valid document, reseals it, and parses it.
EcuProfile _parseChanged(void Function(Map<String, Object?> doc) change) {
  final doc = deepCopy(profileDocument());
  change(doc);
  return EcuProfile.fromJsonString(seal(doc));
}

Map<String, Object?> _map(Object? value) =>
    (value! as Map).cast<String, Object?>();

List<Object?> _list(Object? value) => value! as List<Object?>;

String _asset(String name) =>
    File('assets/ecu_studio/profiles/$name').readAsStringSync();

void main() {
  group('canonical hash', () {
    test(
      'raw JSON rejects duplicate decoded keys and noncanonical integers',
      () {
        final text = seal(profileDocument());
        for (final key in ['"revision":1,', r'"revi\u0073ion":1,']) {
          expect(
            () => EcuProfile.fromJsonString(
              text.replaceFirst('"revision":1,', '$key"revision":1,'),
            ),
            _rejects(EcuProfileRejection.duplicateKey),
          );
        }
        for (final n in ['1.0', '1e0', '01', '-0']) {
          expect(
            () => EcuProfile.fromJsonString(
              text.replaceFirst('"revision":1', '"revision":$n'),
            ),
            _rejects(EcuProfileRejection.nonCanonicalInteger),
          );
        }
        for (final n in [
          '9007199254740992',
          '9007199254740993',
          '-9007199254740992',
        ]) {
          expect(
            () => EcuProfile.fromJsonString(
              text.replaceFirst('"revision":1', '"revision":$n'),
            ),
            _rejects(EcuProfileRejection.integerOutOfRange),
          );
        }
        expect(
          EcuProfile.canonicalJson({'n': 9007199254740991}),
          '{"n":9007199254740991}',
        );
      },
    );
    test('sorts keys at every level, drops whitespace and the hash field', () {
      final decoded = _map(
        jsonDecode(
          '{ "b": {"d": "e f", "c": -2}, "canonical_hash": "zz", '
          '"a": [true, null, "x"] }',
        ),
      );
      expect(
        EcuProfile.canonicalJson(decoded),
        '{"a":[true,null,"x"],"b":{"c":-2,"d":"e f"}}',
      );
      // printf '%s' '{"a":[true,null,"x"],"b":{"c":-2,"d":"e f"}}' |
      //   shasum -a 256
      expect(
        EcuProfile.computeCanonicalHash(decoded),
        '012284a0585b9a9fa0e1b845349fc8a6e9b6e1b955c43a74418a408868458297',
      );
    });

    test('only a top-level canonical_hash is left out', () {
      expect(
        EcuProfile.canonicalJson({
          'a': {'canonical_hash': 'kept'},
        }),
        '{"a":{"canonical_hash":"kept"}}',
      );
    });

    test(
      'refuses doubles and non-ASCII text, which have several spellings',
      () {
        expect(
          () => EcuProfile.canonicalJson({'a': 1.5}),
          _rejects(EcuProfileRejection.nonCanonicalContent),
        );
        expect(
          () => EcuProfile.canonicalJson({
            'a': 'caf${String.fromCharCode(0xE9)}',
          }),
          _rejects(EcuProfileRejection.nonCanonicalContent),
        );
        expect(
          () => EcuProfile.canonicalJson({'a': 'line\nbreak'}),
          _rejects(EcuProfileRejection.nonCanonicalContent),
        );
      },
    );

    test('a stored hash that does not match is rejected', () {
      final sealed = _map(jsonDecode(seal(profileDocument())));
      final hash = sealed['canonical_hash']! as String;
      // Flip the first hex digit.
      sealed['canonical_hash'] =
          (hash.startsWith('0') ? '1' : '0') + hash.substring(1);
      expect(
        () => EcuProfile.fromJson(sealed),
        _rejects(EcuProfileRejection.hashMismatch),
      );
    });

    test('content changed after sealing is rejected', () {
      final sealed = _map(jsonDecode(seal(profileDocument())));
      sealed['revision'] = 2;
      expect(
        () => EcuProfile.fromJson(sealed),
        _rejects(EcuProfileRejection.hashMismatch),
      );
      // The grant itself: raising a tier without resealing.
      final raised = _map(jsonDecode(seal(profileDocument())));
      _map(_map(raised['operations'])['live_program'])['qualification'] =
          'vehicleQualified';
      expect(
        () => EcuProfile.fromJson(raised),
        _rejects(EcuProfileRejection.hashMismatch),
      );
    });

    test('a hash that is not 64 lowercase hex characters is rejected', () {
      final sealed = _map(jsonDecode(seal(profileDocument())));
      sealed['canonical_hash'] = (sealed['canonical_hash']! as String)
          .toUpperCase();
      expect(
        () => EcuProfile.fromJson(sealed),
        _rejects(EcuProfileRejection.hashMismatch),
      );
    });
  });

  group('strict parse', () {
    test('a valid document parses and round-trips', () {
      final text = seal(profileDocument());
      final profile = EcuProfile.fromJsonString(text);
      expect(profile.profileId, 'test_ecu');
      expect(profile.revision, 1);
      expect(profile.schemaVersion, 1);
      expect(profile.family, 'test_family');
      expect(profile.hardware.mcu, 'SYNTH-MCU-1');
      expect(profile.calibrationIds, ['SYNTHCAL00000001']);
      expect(profile.addressing.requestId, '7E2');
      expect(profile.addressing.responseId, '7EA');
      expect(profile.romGeometry.totalSize, 4096);
      expect(
        profile.romGeometry.regions[1].kind,
        RomRegionKind.calibrationAndCode,
      );
      expect(profile.supersedes, isNull);
      expect(profile.isRevoked, isFalse);
      expect(profile.toJson(), jsonDecode(text));
    });

    test('text that is not JSON, or not an object, is rejected', () {
      expect(
        () => EcuProfile.fromJsonString('{not json'),
        _rejects(EcuProfileRejection.invalidJson),
      );
      expect(
        () => EcuProfile.fromJsonString('[]'),
        _rejects(EcuProfileRejection.notAnObject),
      );
      expect(
        () => EcuProfile.fromJson(null),
        _rejects(EcuProfileRejection.notAnObject),
      );
    });

    test('a document over the size bound is rejected before parsing', () {
      final oversized = ' ' * 262145;
      expect(
        () => EcuProfile.fromJsonString(oversized),
        _rejects(EcuProfileRejection.inputTooLarge),
      );
    });

    test('any schema_version but 1 is rejected', () {
      for (final version in <Object?>[0, 2, '1', null, 1.0]) {
        final doc = deepCopy(profileDocument())..['schema_version'] = version;
        expect(
          () => EcuProfile.fromJsonString(seal(doc)),
          _rejects(
            version is double
                ? EcuProfileRejection.nonCanonicalInteger
                : EcuProfileRejection.unsupportedSchemaVersion,
          ),
          reason: '$version',
        );
      }
      final missing = deepCopy(profileDocument())..remove('schema_version');
      expect(
        () => EcuProfile.fromJsonString(seal(missing)),
        _rejects(EcuProfileRejection.unsupportedSchemaVersion),
      );
    });

    test('a newer schema with a new key reports the version, not the key', () {
      final doc = deepCopy(profileDocument())
        ..['schema_version'] = 2
        ..['new_field'] = true;
      expect(
        () => EcuProfile.fromJsonString(seal(doc)),
        _rejects(EcuProfileRejection.unsupportedSchemaVersion),
      );
    });

    test('an unknown top-level key is rejected', () {
      expect(
        () => _parseChanged((doc) => doc['grants_everything'] = true),
        _rejects(EcuProfileRejection.unknownKey),
      );
    });

    test('an unknown nested key is rejected', () {
      for (final path in [
        'display',
        'hardware',
        'rom_geometry',
        'addressing',
        'applicability',
      ]) {
        expect(
          () => _parseChanged((doc) => _map(doc[path])['extra'] = 1),
          _rejects(EcuProfileRejection.unknownKey),
          reason: path,
        );
      }
      expect(
        () => _parseChanged(
          (doc) => _map(_map(doc['operations'])['rom_backup'])['force'] = true,
        ),
        _rejects(EcuProfileRejection.unknownKey),
      );
      expect(
        () => _parseChanged(
          (doc) => _map(_list(doc['sources']).first)['extra'] = 1,
        ),
        _rejects(EcuProfileRejection.unknownKey),
      );
      expect(
        () => _parseChanged(
          (doc) => _map(
            _map(_list(_map(doc['rom_geometry'])['regions']).first)['interval'],
          )['end'] = 4,
        ),
        _rejects(EcuProfileRejection.unknownKey),
      );
    });

    test('every top-level key is required', () {
      for (final key in profileDocument().keys) {
        if (key == 'schema_version') continue;
        expect(
          () => _parseChanged((doc) => doc.remove(key)),
          _rejects(EcuProfileRejection.missingKey),
          reason: key,
        );
      }
    });

    test('a wrong type is a typed rejection, never a cast error', () {
      final changes = <String, void Function(Map<String, Object?>)>{
        'profile_id': (doc) => doc['profile_id'] = 7,
        'revision': (doc) => doc['revision'] = '1',
        'family': (doc) => doc['family'] = ['x'],
        'calibration_ids': (doc) => doc['calibration_ids'] = 'SYNTHCAL00000001',
        'calibration_ids item': (doc) => doc['calibration_ids'] = [1],
        'is_revoked': (doc) => doc['is_revoked'] = 'false',
        'sources': (doc) => doc['sources'] = {},
        'part_numbers': (doc) => _map(doc['hardware'])['part_numbers'] = 'x',
        'model_years item': (doc) =>
            _map(doc['applicability'])['model_years'] = ['2000'],
        'total_size': (doc) => _map(doc['rom_geometry'])['total_size'] = '4096',
        'request_id': (doc) => _map(doc['addressing'])['request_id'] = 0x7E2,
      };
      for (final entry in changes.entries) {
        expect(
          () => _parseChanged(entry.value),
          _rejects(EcuProfileRejection.wrongType),
          reason: entry.key,
        );
      }
      for (final key in [
        'display',
        'hardware',
        'rom_geometry',
        'addressing',
        'applicability',
        'operations',
      ]) {
        expect(
          () => _parseChanged((doc) => doc[key] = 'not an object'),
          _rejects(EcuProfileRejection.notAnObject),
          reason: key,
        );
      }
    });

    test('a double anywhere is rejected', () {
      expect(
        () => _parseChanged(
          (doc) => _map(doc['rom_geometry'])['total_size'] = 4096.5,
        ),
        _rejects(EcuProfileRejection.nonCanonicalInteger),
      );
    });

    test('lists and the ROM size are bounded', () {
      // 65 part numbers: one over the list bound of 64.
      expect(
        () => _parseChanged(
          (doc) => _map(doc['hardware'])['part_numbers'] = [
            for (var i = 0; i < 65; i++) 'PN-$i',
          ],
        ),
        _rejects(EcuProfileRejection.invalidValue),
      );
      expect(
        _parseChanged(
          (doc) => _map(doc['hardware'])['part_numbers'] = [
            for (var i = 0; i < 64; i++) 'PN-$i',
          ],
        ).hardware.partNumbers,
        hasLength(64),
      );
      // 64 MiB + 1 byte, tiled correctly: over the size bound of 67108864.
      expect(
        () => _parseChanged((doc) {
          _map(doc['rom_geometry'])['total_size'] = 67108865;
          _map(doc['rom_geometry'])['regions'] = [
            {
              'interval': {'start': 0, 'length': 67108865},
              'kind': 'protected',
            },
          ];
        }),
        _rejects(EcuProfileRejection.invalidGeometry),
      );
      // A URL with no host, and a value with a leading space.
      expect(
        () => _parseChanged(
          (doc) => _map(_list(doc['sources']).first)['url'] = 'https:///path',
        ),
        _rejects(EcuProfileRejection.invalidValue),
      );
      expect(
        () => _parseChanged(
          (doc) => _map(_list(doc['sources']).first)['licence'] = ' GPL',
        ),
        _rejects(EcuProfileRejection.invalidValue),
      );
    });

    test('identifiers, label keys and revision are constrained', () {
      expect(
        () => _parseChanged((doc) => doc['profile_id'] = 'Has Spaces'),
        _rejects(EcuProfileRejection.invalidValue),
      );
      expect(
        () => _parseChanged((doc) => doc['revision'] = 0),
        _rejects(EcuProfileRejection.invalidValue),
      );
      // A display label must be a key, not a sentence.
      expect(
        () => _parseChanged(
          (doc) => _map(doc['display'])['label_key'] = 'Subaru BRZ engine ECU',
        ),
        _rejects(EcuProfileRejection.invalidValue),
      );
      expect(
        () => _parseChanged(
          (doc) => _map(doc['applicability'])['transmissions'] = ['cvt'],
        ),
        _rejects(EcuProfileRejection.invalidValue),
      );
      expect(
        () => _parseChanged(
          (doc) => _map(doc['applicability'])['model_years'] = [1066],
        ),
        _rejects(EcuProfileRejection.invalidValue),
      );
      expect(
        () => _parseChanged(
          (doc) => _map(doc['applicability'])['markets'] = ['eu', 'eu'],
        ),
        _rejects(EcuProfileRejection.duplicateValue),
      );
    });
  });

  group('calibration ids', () {
    test('wildcards, patterns and prefix spellings are rejected', () {
      for (final id in [
        '*',
        'ZA1J*',
        'ZA1J?',
        'ZA1J.*',
        'ZA1J.',
        '^ZA1J',
        'ZA1J\$',
        'ZA1J%',
        'ZA1J[0-9]',
        'ZA1J(A|B)',
        'ZA1J+',
        r'ZA1J\d',
        'ZA1J...',
        '',
        ' ZA1JA01G',
        'ZA1JA01G ',
        'ZA1J  A01G',
        // 17 characters: one more than service 09 can carry.
        'ABCDEFGHIJKLMNOPQ',
      ]) {
        expect(
          () => _parseChanged((doc) => doc['calibration_ids'] = [id]),
          _rejects(EcuProfileRejection.wildcardCalibrationId),
          reason: '"$id"',
        );
      }
    });

    test('exact ids are kept as written, including a single inner space', () {
      final profile = _parseChanged(
        (doc) => doc['calibration_ids'] = ['SYNTH-AB_9', 'SYNTH 0001'],
      );
      expect(profile.calibrationIds, ['SYNTH-AB_9', 'SYNTH 0001']);
    });

    test('a repeated id is rejected', () {
      expect(
        () => _parseChanged(
          (doc) => doc['calibration_ids'] = ['SYNTH1', 'SYNTH1'],
        ),
        _rejects(EcuProfileRejection.duplicateValue),
      );
    });
  });

  group('geometry', () {
    void regions(Map<String, Object?> doc, List<List<int>> spans) {
      _map(doc['rom_geometry'])['regions'] = [
        for (final span in spans)
          {
            'interval': {'start': span[0], 'length': span[1]},
            'kind': 'calibration_and_code',
          },
      ];
    }

    test('regions must tile the image exactly', () {
      final cases = <String, List<List<int>>>{
        'gap': [
          [0, 1024],
          [2048, 2048],
        ],
        'overlap': [
          [0, 2048],
          [1024, 3072],
        ],
        'past the end': [
          [0, 1024],
          [1024, 4096],
        ],
        'short of the end': [
          [0, 1024],
          [1024, 1024],
        ],
        'does not start at zero': [
          [1024, 3072],
        ],
        'out of order': [
          [1024, 3072],
          [0, 1024],
        ],
        'empty region': [
          [0, 0],
          [0, 4096],
        ],
        'no regions': [],
      };
      for (final entry in cases.entries) {
        expect(
          () => _parseChanged((doc) => regions(doc, entry.value)),
          _rejects(EcuProfileRejection.invalidGeometry),
          reason: entry.key,
        );
      }
    });

    test('an unknown region kind and a non-positive size are rejected', () {
      expect(
        () => _parseChanged(
          (doc) =>
              _map(_list(_map(doc['rom_geometry'])['regions']).first)['kind'] =
                  'writable',
        ),
        _rejects(EcuProfileRejection.invalidGeometry),
      );
      expect(
        () =>
            _parseChanged((doc) => _map(doc['rom_geometry'])['total_size'] = 0),
        _rejects(EcuProfileRejection.invalidGeometry),
      );
    });
  });

  group('addressing', () {
    test(
      'functional, identical, malformed and out-of-range ids are rejected',
      () {
        final cases = <String, List<String>>{
          'functional request': ['7DF', '7E8'],
          'functional response': ['7E0', '7DF'],
          'identical': ['7E0', '7E0'],
          'lower case': ['7e0', '7E8'],
          'four digits': ['07E0', '7E8'],
          'above 7FF': ['800', '7E8'],
          'wildcard': ['*', '7E8'],
          'empty': ['', '7E8'],
        };
        for (final entry in cases.entries) {
          expect(
            () => _parseChanged((doc) {
              _map(doc['addressing'])['request_id'] = entry.value[0];
              _map(doc['addressing'])['response_id'] = entry.value[1];
            }),
            _rejects(EcuProfileRejection.invalidAddressing),
            reason: entry.key,
          );
        }
        expect(
          () => _parseChanged(
            (doc) => _map(doc['addressing'])['bus'] = 'can_29bit_500k',
          ),
          _rejects(EcuProfileRejection.invalidAddressing),
        );
      },
    );
  });

  group('operations', () {
    Map<String, Object?> grant(Map<String, Object?> doc, String operation) =>
        _map(_map(doc['operations'])[operation]);

    test('an operation absent from the map is not granted', () {
      final profile = _parseChanged(
        (doc) => _map(doc['operations']).remove('live_program'),
      );
      expect(profile.qualificationFor(EcuStudioOperation.liveProgram), isNull);
      expect(
        profile.qualificationFor(EcuStudioOperation.romBackup),
        EvidenceQualificationTier.needsBench,
      );
      final none = EcuProfile.fromJsonString(seal(profileDocument(tier: null)));
      for (final operation in EcuStudioOperation.values) {
        expect(none.qualificationFor(operation), isNull);
      }
    });

    test('simulator grants on a non-synthetic profile are rejected', () {
      for (final operation in ['simulated_backup', 'simulated_program']) {
        expect(
          () => _parseChanged((doc) {
            final grants = _map(doc['operations']);
            grants[operation] = grants['rom_backup'];
          }),
          _rejects(EcuProfileRejection.invalidValue),
        );
      }
    });

    test('an unknown operation key is rejected', () {
      expect(
        () => _parseChanged(
          (doc) => _map(doc['operations'])['unlock_everything'] = {
            'qualification': 'vehicleQualified',
            'evidence': <Object?>[],
          },
        ),
        _rejects(EcuProfileRejection.unknownOperation),
      );
      // The enum name is not the stable id.
      expect(
        () => _parseChanged(
          (doc) => _map(doc['operations'])['liveProgram'] = {
            'qualification': 'needsSource',
            'evidence': <Object?>[],
          },
        ),
        _rejects(EcuProfileRejection.unknownOperation),
      );
    });

    test('an unknown qualification is rejected', () {
      for (final tier in ['fullyQualified', 'vehicle_qualified', '']) {
        expect(
          () => _parseChanged(
            (doc) => grant(doc, 'rom_backup')['qualification'] = tier,
          ),
          _rejects(EcuProfileRejection.unknownQualification),
          reason: tier,
        );
      }
    });

    test('needsBench and above require evidence', () {
      for (final tier in ['needsBench', 'benchQualified', 'vehicleQualified']) {
        expect(
          () => _parseChanged((doc) {
            grant(doc, 'rom_backup')['qualification'] = tier;
            grant(doc, 'rom_backup')['evidence'] = <Object?>[];
          }),
          _rejects(EcuProfileRejection.missingEvidence),
          reason: tier,
        );
      }
      // needsSource may stand without any.
      final profile = _parseChanged((doc) {
        grant(doc, 'rom_backup')['qualification'] = 'needsSource';
        grant(doc, 'rom_backup')['evidence'] = <Object?>[];
      });
      expect(
        profile.qualificationFor(EcuStudioOperation.romBackup),
        EvidenceQualificationTier.needsSource,
      );
    });

    test('a qualified tier requires at least one confirmed claim', () {
      for (final tier in ['benchQualified', 'vehicleQualified']) {
        for (final status in ['unverified', 'inferred']) {
          expect(
            () => _parseChanged((doc) {
              grant(doc, 'live_program')['qualification'] = tier;
              grant(doc, 'live_program')['evidence'] = [
                evidence(status: status),
              ];
            }),
            _rejects(EcuProfileRejection.missingEvidence),
            reason: '$tier with $status',
          );
        }
        final profile = _parseChanged((doc) {
          grant(doc, 'live_program')['qualification'] = tier;
          grant(doc, 'live_program')['evidence'] = [
            evidence(status: 'inferred'),
            evidence(status: 'confirmed', claim: 'second_claim'),
          ];
        });
        expect(
          profile.qualificationFor(EcuStudioOperation.liveProgram)!.name,
          tier,
        );
      }
    });

    test('evidence must cite a listed source and a known status', () {
      expect(
        () => _parseChanged(
          (doc) => grant(doc, 'rom_backup')['evidence'] = [
            evidence(url: 'https://example.invalid/elsewhere'),
          ],
        ),
        _rejects(EcuProfileRejection.unlistedSource),
      );
      expect(
        () => _parseChanged(
          (doc) => grant(doc, 'rom_backup')['evidence'] = [
            evidence(revision: 'rev-2'),
          ],
        ),
        _rejects(EcuProfileRejection.unlistedSource),
      );
      expect(
        () => _parseChanged(
          (doc) => grant(doc, 'rom_backup')['evidence'] = [
            evidence(status: 'probably'),
          ],
        ),
        _rejects(EcuProfileRejection.invalidValue),
      );
      // A claim is a code, not a sentence.
      expect(
        () => _parseChanged(
          (doc) => grant(doc, 'rom_backup')['evidence'] = [
            evidence(claim: 'This ECU is safe to flash.'),
          ],
        ),
        _rejects(EcuProfileRejection.invalidValue),
      );
    });

    test('sources must be https and distinct', () {
      expect(
        () => _parseChanged(
          (doc) => _map(_list(doc['sources']).first)['url'] =
              'http://example.invalid/synthetic-source',
        ),
        _rejects(EcuProfileRejection.invalidValue),
      );
      expect(
        () => _parseChanged(
          (doc) => _list(doc['sources']).add(_list(doc['sources']).first),
        ),
        _rejects(EcuProfileRejection.duplicateValue),
      );
    });

    test('fixture grants cannot be mixed with real ones', () {
      expect(
        () => _parseChanged(
          (doc) =>
              grant(doc, 'offline_edit')['qualification'] = 'syntheticFixture',
        ),
        _rejects(EcuProfileRejection.mixedSyntheticQualification),
      );
      final real = EcuProfile.fromJsonString(seal(profileDocument()));
      expect(real.isSynthetic, isFalse);
      final fixture = EcuProfile.fromJsonString(
        seal(profileDocument(tier: 'syntheticFixture')),
      );
      expect(fixture.isSynthetic, isTrue);
    });
  });

  group('supersedes', () {
    test('names an older revision or another profile', () {
      final older = EcuProfile.fromJsonString(
        seal(
          profileDocument(
            revision: 3,
            supersedes: {'profile_id': 'test_ecu', 'revision': 2},
          ),
        ),
      );
      expect(
        older.supersedes,
        const ProfileRevisionRef(profileId: 'test_ecu', revision: 2),
      );
      final other = EcuProfile.fromJsonString(
        seal(
          profileDocument(
            supersedes: {'profile_id': 'older_ecu', 'revision': 9},
          ),
        ),
      );
      expect(other.supersedes!.profileId, 'older_ecu');
    });

    test('cannot name itself, a later revision, or revision zero', () {
      for (final target in [
        {'profile_id': 'test_ecu', 'revision': 3},
        {'profile_id': 'test_ecu', 'revision': 4},
        {'profile_id': 'older_ecu', 'revision': 0},
      ]) {
        expect(
          () => EcuProfile.fromJsonString(
            seal(profileDocument(revision: 3, supersedes: target)),
          ),
          _rejects(EcuProfileRejection.invalidSupersedes),
          reason: '$target',
        );
      }
    });
  });

  group('broadensProgrammingRights (GitLab #146)', () {
    EcuProfile build({
      required int revision,
      required String? romBackupTier,
      List<Map<String, Object?>>? romBackupEvidence,
      String loggingTier = 'needsBench',
    }) {
      final doc = deepCopy(profileDocument(revision: revision));
      final operations = _map(doc['operations']);
      if (romBackupTier == null) {
        operations.remove('rom_backup');
      } else {
        operations['rom_backup'] = {
          'qualification': romBackupTier,
          'evidence':
              romBackupEvidence ??
              [evidence(status: 'confirmed', claim: 'bench_run_one')],
        };
      }
      _map(operations['enhanced_logging'])['qualification'] = loggingTier;
      _map(operations['enhanced_logging'])['evidence'] = [
        evidence(status: 'confirmed', claim: 'logging_claim'),
      ];
      return EcuProfile.fromJsonString(seal(doc));
    }

    test('a higher programming tier on the same evidence is broadening', () {
      final previous = build(revision: 1, romBackupTier: 'needsBench');
      final next = build(revision: 2, romBackupTier: 'benchQualified');
      expect(next.broadensProgrammingRights(previous), isTrue);
    });

    test('a higher tier with changed evidence is not silent', () {
      final previous = build(revision: 1, romBackupTier: 'needsBench');
      final next = build(
        revision: 2,
        romBackupTier: 'benchQualified',
        romBackupEvidence: [
          evidence(status: 'confirmed', claim: 'bench_run_one'),
          evidence(status: 'confirmed', claim: 'bench_run_two'),
        ],
      );
      expect(next.broadensProgrammingRights(previous), isFalse);
    });

    test('the same or a lower tier is never broadening', () {
      final previous = build(revision: 1, romBackupTier: 'benchQualified');
      expect(
        build(
          revision: 2,
          romBackupTier: 'benchQualified',
        ).broadensProgrammingRights(previous),
        isFalse,
      );
      expect(
        build(
          revision: 2,
          romBackupTier: 'needsBench',
        ).broadensProgrammingRights(previous),
        isFalse,
      );
      expect(
        build(
          revision: 2,
          romBackupTier: null,
        ).broadensProgrammingRights(previous),
        isFalse,
      );
    });

    test('a newly granted programming operation needs evidence to show', () {
      final previous = build(revision: 1, romBackupTier: null);
      // Granted from nothing with an empty evidence list: nothing changed
      // that a reviewer could see.
      final silent = build(
        revision: 2,
        romBackupTier: 'needsSource',
        romBackupEvidence: [],
      );
      expect(silent.broadensProgrammingRights(previous), isTrue);
      final shown = build(revision: 2, romBackupTier: 'needsBench');
      expect(shown.broadensProgrammingRights(previous), isFalse);
    });

    test('only programming-class operations are judged', () {
      // enhanced_logging is a bounded read; raising it on the same evidence
      // is outside this rule.
      final previous = build(revision: 1, romBackupTier: 'needsBench');
      final next = build(
        revision: 2,
        romBackupTier: 'needsBench',
        loggingTier: 'vehicleQualified',
      );
      expect(next.broadensProgrammingRights(previous), isFalse);
    });

    test('tier order is syntheticFixture < needsSource < needsBench < '
        'benchQualified < vehicleQualified', () {
      expect(
        [
          for (final tier in [
            EvidenceQualificationTier.syntheticFixture,
            EvidenceQualificationTier.needsSource,
            EvidenceQualificationTier.needsBench,
            EvidenceQualificationTier.benchQualified,
            EvidenceQualificationTier.vehicleQualified,
          ])
            qualificationRank(tier),
        ],
        [0, 1, 2, 3, 4],
      );
    });
  });

  group('shipped profiles', () {
    test('the Subaru candidate verifies and claims nothing as confirmed', () {
      final text = _asset('subaru_zn6_fa20_denso_sh72531_candidate.json');
      final profile = EcuProfile.fromJsonString(text);

      // sha256 of the canonical JSON, computed outside Dart with Python
      // json.dumps(sort_keys=True, separators=(',', ':')) + hashlib.sha256.
      expect(
        profile.canonicalHash,
        'f809e97f27011c881c69fb30d3fce9b26160759faafc4fb6e52f4b9b76382b87',
      );

      expect(profile.profileId, 'subaru_zn6_fa20_denso_sh72531_candidate');
      expect(profile.family, 'subaru_zn6_fa20_denso');
      expect(profile.hardware.mcu, 'SH72531');
      expect(profile.hardware.partNumbers, isEmpty);
      // 1280 KiB.
      expect(profile.romGeometry.totalSize, 1310720);
      // FastECU kernelmemorymodels.h:226-230 fblocks_SH72531:
      //   {0x00000000, 0x00008000}, {0x00008000, 0x00137F00},
      //   {0x0013FF00, 0x00000100}
      expect(
        [
          for (final region in profile.romGeometry.regions)
            [region.interval.start, region.interval.length],
        ],
        [
          [0x000000, 0x8000],
          [0x008000, 0x137F00],
          [0x13FF00, 0x100],
        ],
      );
      expect(
        profile.romGeometry.regions.first.kind,
        RomRegionKind.unreadableOverObd,
      );
      expect(
        profile.romGeometry.regions[1].kind,
        RomRegionKind.calibrationAndCode,
      );
      expect(profile.romGeometry.regions[2].kind, RomRegionKind.protected);
      // FastECU flash_ecu_subaru_denso_sh72531_can.cpp:72-73.
      expect(profile.addressing.bus, EcuBus.can11Bit500k);
      expect(profile.addressing.requestId, '7E0');
      expect(profile.addressing.responseId, '7E8');
      // Nothing verified: unknown, never "all".
      expect(profile.calibrationIds, isEmpty);
      expect(profile.applicability.markets, isEmpty);
      expect(profile.applicability.modelYears, isEmpty);
      expect(profile.applicability.transmissions, isEmpty);

      expect(
        {
          for (final entry in profile.operations.entries)
            entry.key: entry.value.qualification,
        },
        {
          EcuStudioOperation.genericObdRead:
              EvidenceQualificationTier.needsBench,
          EcuStudioOperation.enhancedLogging:
              EvidenceQualificationTier.needsBench,
          EcuStudioOperation.romBackup: EvidenceQualificationTier.needsSource,
          EcuStudioOperation.offlineEdit: EvidenceQualificationTier.needsSource,
          EcuStudioOperation.benchProgram:
              EvidenceQualificationTier.needsSource,
          EcuStudioOperation.liveProgram: EvidenceQualificationTier.needsSource,
        },
      );
      for (final grant in profile.operations.values) {
        expect(grant.evidence, isNotEmpty);
        for (final claim in grant.evidence) {
          expect(claim.status, isNot(EvidenceStatus.confirmed));
        }
      }
      expect(profile.isSynthetic, isFalse);
      expect(profile.isRevoked, isFalse);
      expect([
        for (final source in profile.sources) source.revision,
      ], contains('7361fafc6583ed0772b2c8e5b3a10bcbad09d590'));
    });

    test(
      'the synthetic reference ECU verifies and is a fixture throughout',
      () {
        final text = _asset('synthetic_reference_ecu.json');
        final profile = EcuProfile.fromJsonString(text);
        // Computed outside Dart, as above.
        expect(
          profile.canonicalHash,
          '2b0442551b5282ce4d9bc7cddbfea34302e8eac04135e495af3136e851463ad3',
        );
        expect(profile.family, 'synthetic_reference');
        expect(profile.hardware.mcu, 'SYNTH-MCU-1');
        expect(profile.romGeometry.totalSize, 65536);
        expect(profile.calibrationIds, ['SYNTHCAL00000001']);
        expect(
          profile.operations.keys.toSet(),
          EcuStudioOperation.values.toSet(),
        );
        for (final grant in profile.operations.values) {
          expect(
            grant.qualification,
            EvidenceQualificationTier.syntheticFixture,
          );
        }
        expect(profile.isSynthetic, isTrue);
      },
    );

    test('the profile directory holds JSON only', () {
      final entries = Directory('assets/ecu_studio/profiles').listSync();
      expect(entries, hasLength(2));
      for (final entry in entries) {
        expect(entry.path.endsWith('.json'), isTrue);
      }
    });
  });
}
