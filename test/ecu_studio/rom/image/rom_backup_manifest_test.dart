library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/core/address_interval.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_backup_manifest.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_image.dart';

import 'package:torque_obd/ecu_studio/rom/image/rom_readback.dart';

import 'support/manifest_record.dart';

// FIPS 180-2 appendix B.1: SHA-256("abc").
const _shaAbc =
    'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad';

// FIPS 180-2 appendix B.2: SHA-256 of the 56-character message
// "abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq".
const _shaB2 =
    '248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1';

const _when = '2026-01-02T03:04:05Z';

AddressInterval _iv(int start, int end) =>
    AddressInterval.fromBounds(start, end);

RomCoverageSegment _seg(
  int start,
  int end,
  RomCoverageKind kind, [
  int? fill,
]) => RomCoverageSegment(interval: _iv(start, end), kind: kind, fillByte: fill);

RomToolInfo _tool() => RomToolInfo(name: 'telltale-test', version: '0.0.0');

/// The three bytes "abc": the image whose hash is a published vector.
RomImage _abc() => RomImage.fromBytes([0x61, 0x62, 0x63]);

RomBackupManifest _manifest({
  int length = 64,
  RomImageOrigin origin = RomImageOrigin.ecuReadback,
  List<RomCoverageSegment>? coverage,
  RomVerification verification = RomVerification.unverified,
  String? baseline,
  String? parent,
  String capturedAt = _when,
}) => storedManifest(
  imageSha256: _shaAbc,
  imageLength: length,
  origin: origin,
  coverage: coverage ?? [_seg(0, length, RomCoverageKind.readFromEcu)],
  tool: _tool(),
  capturedAt: capturedAt,
  verification: verification,
  baselineSha256: baseline,
  parentImageSha256: parent,
);

Matcher _rejects(RomManifestRejection reason, [String? field]) {
  var matcher = isA<RomManifestRejected>().having(
    (e) => e.reason,
    'reason',
    reason,
  );
  if (field != null) {
    matcher = matcher.having((e) => e.field, 'field', field);
  }
  return throwsA(matcher);
}

Matcher _mismatch(RomManifestImageMismatchReason reason, [int? offset]) =>
    throwsA(
      isA<RomManifestImageMismatch>()
          .having((e) => e.reason, 'reason', reason)
          .having((e) => e.offset, 'offset', offset),
    );

/// Hand-typed canonical encoding of the manifest built in `_golden()`.
const _goldenJson =
    '{"schema_version":1,'
    '"image_sha256":"$_shaAbc",'
    '"image_length":3,'
    '"origin":"ecu_readback",'
    '"coverage":['
    '{"interval":{"start":0,"length":1},"kind":"synthetic_fill","fill_byte":97},'
    '{"interval":{"start":1,"length":2},"kind":"read_from_ecu"}],'
    '"tool":{"name":"telltale-test","version":"0.0.0"},'
    '"adapter":{"model":"test-adapter","firmware":"1.2"},'
    '"profile":{"profile_id":"synthetic_profile","revision":2,'
    '"canonical_hash":"$_shaB2"},'
    '"calibration_fingerprint":"SYNTHETIC-CAL",'
    '"verification":"matches_baseline",'
    '"baseline_sha256":"$_shaAbc",'
    '"captured_at":"2026-01-02T03:04:05Z",'
    '"parent_image_sha256":null,'
    '"notes":"bench fixture"}';

RomBackupManifest _golden() => storedManifest(
  imageSha256: _shaAbc,
  imageLength: 3,
  origin: RomImageOrigin.ecuReadback,
  coverage: [
    // 0x61 = 97, the first byte of "abc".
    _seg(0, 1, RomCoverageKind.syntheticFill, 0x61),
    _seg(1, 3, RomCoverageKind.readFromEcu),
  ],
  tool: _tool(),
  adapter: RomAdapterInfo(model: 'test-adapter', firmware: '1.2'),
  profile: RomProfileRef(
    profileId: 'synthetic_profile',
    revision: 2,
    canonicalHash: _shaB2,
  ),
  calibrationFingerprint: 'SYNTHETIC-CAL',
  verification: RomVerification.matchesBaseline,
  baselineSha256: _shaAbc,
  capturedAt: _when,
  notes: 'bench fixture',
);

/// The golden manifest as a decoded map, with one change applied.
String _edited(void Function(Map<String, dynamic> root) edit) {
  final root = jsonDecode(_goldenJson) as Map<String, dynamic>;
  edit(root);
  return jsonEncode(root);
}

Map<String, dynamic> _child(Map<String, dynamic> root, String key) =>
    root[key] as Map<String, dynamic>;

Map<String, dynamic> _coverageItem(Map<String, dynamic> root, int index) =>
    (root['coverage'] as List<dynamic>)[index] as Map<String, dynamic>;

void main() {
  const read = RomCoverageKind.readFromEcu;
  const fill = RomCoverageKind.syntheticFill;
  const notRead = RomCoverageKind.notRead;
  const unknown = RomCoverageKind.unknownProvenance;

  group('stable identifiers', () {
    test('are the schema strings, not enum names', () {
      expect(RomCoverageKind.values.map((kind) => kind.stableId), [
        'read_from_ecu',
        'synthetic_fill',
        'not_read',
        'unknown_provenance',
      ]);
      expect(RomImageOrigin.values.map((origin) => origin.stableId), [
        'desktop_tool_import',
        'ecu_readback',
        'synthetic_fixture',
        'edited_export',
      ]);
      expect(RomVerification.values.map((value) => value.stableId), [
        'unverified',
        'read_twice_identical',
        'matches_baseline',
      ]);
      expect(RomCoverageKind.fromStableId('readFromEcu'), isNull);
    });
  });

  group('coverage tiling', () {
    test('accepts segments that tile the image exactly', () {
      final manifest = _manifest(
        coverage: [_seg(0, 16, fill, 0), _seg(16, 64, read)],
      );
      expect(manifest.coverage, hasLength(2));
      expect(() => manifest.coverage.add(_seg(0, 1, read)), throwsA(anything));
    });

    test('rejects a gap at the start', () {
      expect(
        () => _manifest(coverage: [_seg(1, 64, read)]),
        _rejects(.coverageGap, 'coverage[0]'),
      );
    });

    test('rejects a gap in the middle', () {
      expect(
        () => _manifest(coverage: [_seg(0, 16, read), _seg(17, 64, read)]),
        _rejects(.coverageGap, 'coverage[1]'),
      );
    });

    test('rejects coverage that stops before the end', () {
      expect(
        () => _manifest(coverage: [_seg(0, 63, read)]),
        _rejects(.coverageGap, 'coverage'),
      );
    });

    test('rejects an overlap of a single byte', () {
      expect(
        () => _manifest(coverage: [_seg(0, 17, read), _seg(16, 64, read)]),
        _rejects(.coverageOverlap, 'coverage[1]'),
      );
    });

    test('rejects unsorted segments even when they would tile', () {
      expect(
        () => _manifest(coverage: [_seg(16, 64, read), _seg(0, 16, read)]),
        _rejects(.coverageGap, 'coverage[0]'),
      );
    });

    test('rejects coverage past the end of the image', () {
      expect(
        () => _manifest(coverage: [_seg(0, 65, read)]),
        _rejects(.coveragePastEnd, 'coverage[0]'),
      );
    });

    test('rejects an empty list', () {
      expect(() => _manifest(coverage: []), _rejects(.coverageEmpty));
    });

    test('bounds the number of segments at 4096', () {
      List<RomCoverageSegment> oneByteEach(int count) => [
        for (var i = 0; i < count; i++) _seg(i, i + 1, read),
      ];
      expect(
        _manifest(length: 4096, coverage: oneByteEach(4096)).coverage,
        hasLength(4096),
      );
      expect(
        () => _manifest(length: 4097, coverage: oneByteEach(4097)),
        _rejects(.coverageTooManySegments),
      );
    });
  });

  group('segment fill byte', () {
    test('is required for a synthetic fill', () {
      expect(() => _seg(0, 16, fill), _rejects(.invalidFillByte));
    });

    test('is refused on every other kind', () {
      for (final kind in [read, notRead, unknown]) {
        expect(() => _seg(0, 16, kind, 0xFF), _rejects(.invalidFillByte));
      }
    });

    test('must be a byte', () {
      expect(() => _seg(0, 16, fill, 256), _rejects(.invalidFillByte));
      expect(() => _seg(0, 16, fill, -1), _rejects(.invalidFillByte));
      expect(_seg(0, 16, fill, 255).fillByte, 255);
    });
  });

  group('isCompleteDeviceReadback', () {
    test(
      'a file claiming every byte is never in-process acquisition evidence',
      () {
        expect(_manifest().isCompleteDeviceReadback, isFalse);
      },
    );

    test('is false with a filled prefix (#140)', () {
      final manifest = _manifest(
        coverage: [_seg(0, 16, fill, 0), _seg(16, 64, read)],
      );
      expect(manifest.isCompleteDeviceReadback, isFalse);
      expect(manifest.byteCountOfKind(fill), 16);
      expect(manifest.byteCountOfKind(read), 48);
      expect(manifest.intervalsOfKind(fill), [_iv(0, 16)]);
    });

    test('is false with a single unread byte', () {
      final manifest = _manifest(
        coverage: [_seg(0, 63, read), _seg(63, 64, notRead)],
      );
      expect(manifest.isCompleteDeviceReadback, isFalse);
    });

    test('is false with a single byte of unknown provenance', () {
      final manifest = _manifest(
        coverage: [_seg(0, 1, unknown), _seg(1, 64, read)],
      );
      expect(manifest.isCompleteDeviceReadback, isFalse);
    });

    test('is false for a fixture or an edited export whatever they cover', () {
      expect(
        _manifest(origin: RomImageOrigin.syntheticFixture)
            .isCompleteDeviceReadback,
        isFalse,
      );
      expect(
        _manifest(
          origin: RomImageOrigin.editedExport,
          parent: _shaB2,
        ).isCompleteDeviceReadback,
        isFalse,
      );
    });

    test('adjacent segments of one kind are merged when listed', () {
      final manifest = _manifest(
        coverage: [_seg(0, 8, read), _seg(8, 16, read), _seg(16, 64, notRead)],
      );
      expect(manifest.intervalsOfKind(read), [_iv(0, 16)]);
      expect(manifest.intervalsOfKind(notRead), [_iv(16, 64)]);
      expect(manifest.intervalsOfKind(fill), isEmpty);
    });
  });

  group('verification', () {
    final partial = [_seg(0, 63, read), _seg(63, 64, notRead)];

    test('cannot be claimed over unread bytes', () {
      expect(
        () => _manifest(
          coverage: partial,
          verification: RomVerification.readTwiceIdentical,
        ),
        _rejects(.verificationWithUnreadBytes),
      );
      expect(
        () => _manifest(
          coverage: partial,
          verification: RomVerification.matchesBaseline,
          baseline: _shaB2,
        ),
        _rejects(.verificationWithUnreadBytes),
      );
      expect(
        _manifest(coverage: partial).verification,
        RomVerification.unverified,
      );
    });

    RomReadbackAccumulator pass(List<int> bytes) =>
        RomReadbackAccumulator.simulated(bytes.length)
          ..addChunk(offset: 0, requestedLength: bytes.length, bytes: bytes);
    CompleteReadback finish(RomReadbackAccumulator accumulator) =>
        accumulator.finish(tool: _tool(), capturedAt: _when)
            as CompleteReadback;
    RomBackup backup(CompleteReadback read) =>
        RomBackup(manifest: read.manifest, image: read.image);

    test(
      'round 2 R1 two caller-filled abc buffers cannot establish a device read',
      () {
        final first = finish(pass(ascii.encode('abc')));
        final second = finish(pass(ascii.encode('abc')));
        expect(first.manifest.imageSha256, _shaAbc);
        expect(
          () => RomBackupManifest.verifyReadTwice(first, second),
          _rejects(.comparisonUnproven),
        );
        expect(
          () => RomBackupManifest.verifyAgainstBaseline(first, backup(second)),
          _rejects(.comparisonUnproven),
        );
        expect(first.manifest.origin, RomImageOrigin.syntheticFixture);
        expect(first.manifest.isCompleteDeviceReadback, isFalse);
        expect(first.manifest.verifiedInProcess, isFalse);
        expect(first.manifest.byteCountOfKind(read), 0);
        final desk = RomBackupManifest.forDesktopImport(
          image: second.image,
          tool: _tool(),
          capturedAt: _when,
        );
        expect(desk.origin, RomImageOrigin.desktopToolImport);
        expect(desk.verifiedInProcess, isFalse);
        expect(
          () => RomBackupManifest.verifyAgainstBaseline(
            first,
            RomBackup(image: second.image, manifest: desk),
          ),
          _rejects(.comparisonUnproven),
        );
      },
    );

    test('round 2 R1 imported device claims have desktop origin', () {
      final imported = RomBackupManifest.parse(_goldenJson);
      expect(imported.origin, RomImageOrigin.desktopToolImport);
      expect(imported.isCompleteDeviceReadback, isFalse);
      expect(imported.verifiedInProcess, isFalse);
    });

    test('each schema-v1 origin and historical verification stays offline on reopen and export', () {
      final image = _abc();
      for (final origin in RomImageOrigin.values) {
        for (final claim in RomVerification.values) {
          final record = _manifest(
            length: 3,
            origin: origin,
            verification: claim,
            baseline: claim == RomVerification.matchesBaseline ? _shaAbc : null,
            parent: origin == RomImageOrigin.editedExport ? _shaAbc : null,
          );
          final loaded = RomBackupManifest.parse(record.encode());
          expect(
            loaded.origin,
            origin == RomImageOrigin.ecuReadback
                ? RomImageOrigin.desktopToolImport
                : origin,
          );
          expect(loaded.verification, claim);
          final child = RomBackupManifest.forEditedExport(
            image: image,
            parent: image,
            parentManifest: loaded,
            tool: _tool(),
            capturedAt: _when,
          );
          for (final manifest in [loaded, child]) {
            expect(manifest.origin, isNot(RomImageOrigin.ecuReadback));
            expect(manifest.verifiedInProcess, isFalse);
            expect(manifest.isCompleteDeviceReadback, isFalse);
          }
          expect(child.verification, RomVerification.unverified);
          expect(child.byteCountOfKind(read), 0);
        }
      }
    });

    test('round 2 N2 checks the original desktop coverage for both verification claims', () {
      for (final verification in [
        RomVerification.readTwiceIdentical,
        RomVerification.matchesBaseline,
      ]) {
        expect(
          () => _manifest(
            origin: RomImageOrigin.desktopToolImport,
            coverage: partial,
            verification: verification,
            baseline: verification == RomVerification.matchesBaseline
                ? _shaAbc
                : null,
          ),
          _rejects(.verificationWithUnreadBytes, 'verification'),
        );
      }
    });

    test('a chain of edits on a fixture keeps device provenance unknown', () {
      final read = finish(pass([0x61, 0x62, 0x63]));
      final edited = RomImage.fromBytes([0x61, 0xFF, 0x63]);
      final first = RomBackupManifest.forEditedExport(
        image: edited,
        parent: read.image,
        parentManifest: read.manifest,
        tool: _tool(),
        capturedAt: _when,
      );
      final next = RomBackupManifest.forEditedExport(
        image: edited,
        parent: edited,
        parentManifest: first,
        tool: _tool(),
        capturedAt: _when,
      );
      expect(next.origin, RomImageOrigin.editedExport);
      expect(next.verifiedInProcess, isFalse);
      expect(next.isCompleteDeviceReadback, isFalse);
      expect(next.byteCountOfKind(RomCoverageKind.readFromEcu), 0);
      final record = RomBackupManifest.parse(first.encode());
      final fromRecord = RomBackupManifest.forEditedExport(
        image: edited,
        parent: edited,
        parentManifest: record,
        tool: _tool(),
        capturedAt: _when,
      );
      expect(fromRecord.byteCountOfKind(RomCoverageKind.readFromEcu), 0);
      expect(fromRecord.byteCountOfKind(RomCoverageKind.unknownProvenance), 3);
    });

    test('matches_baseline needs a baseline hash', () {
      expect(
        () => _manifest(verification: RomVerification.matchesBaseline),
        _rejects(.baselineRequired),
      );
    });

    test('a baseline hash is refused without matches_baseline', () {
      expect(() => _manifest(baseline: _shaB2), _rejects(.baselineNotAllowed));
      expect(
        () => _manifest(
          verification: RomVerification.readTwiceIdentical,
          baseline: _shaB2,
        ),
        _rejects(.baselineNotAllowed),
      );
    });
  });

  group('field validation', () {
    test(
      'an edited export needs its parent hash, nothing else may have one',
      () {
        expect(
          () => _manifest(origin: RomImageOrigin.editedExport),
          _rejects(.parentRequired),
        );
        expect(() => _manifest(parent: _shaB2), _rejects(.parentNotAllowed));
      },
    );

    test('hashes must be 64 lowercase hex characters', () {
      RomBackupManifest withSha(String sha) => storedManifest(
        imageSha256: sha,
        imageLength: 3,
        origin: RomImageOrigin.ecuReadback,
        coverage: [_seg(0, 3, read)],
        tool: _tool(),
        capturedAt: _when,
      );
      expect(withSha(_shaAbc).imageSha256, _shaAbc);
      expect(
        () => withSha(_shaAbc.toUpperCase()),
        _rejects(.invalidSha256, 'image_sha256'),
      );
      expect(
        () => withSha(_shaAbc.substring(1)),
        _rejects(.invalidSha256, 'image_sha256'),
      );
      expect(
        () => RomProfileRef(
          profileId: 'p',
          revision: 1,
          canonicalHash: 'not-a-hash',
        ),
        _rejects(.invalidSha256, 'profile.canonical_hash'),
      );
    });

    test('image length must be positive and within the import cap', () {
      expect(
        () => _manifest(length: 0, coverage: [_seg(0, 1, read)]),
        _rejects(.invalidLength),
      );
      expect(() => _manifest(length: 8388609), _rejects(.invalidLength));
    });

    test('text fields are bounded and free of control characters', () {
      expect(
        () => RomToolInfo(name: '', version: '1'),
        _rejects(.invalidText, 'tool.name'),
      );
      expect(
        () => RomToolInfo(name: 'a' * 129, version: '1'),
        _rejects(.invalidText, 'tool.name'),
      );
      expect(RomToolInfo(name: 'a' * 128, version: '1').name, hasLength(128));
      expect(
        () => RomAdapterInfo(model: 'ok', firmware: 'line\nbreak'),
        _rejects(.invalidText, 'adapter.firmware'),
      );
      // 0x7F (DEL) is a control character outside the 0x00..0x1F block.
      expect(
        () => RomAdapterInfo(model: 'del\x7F', firmware: '1'),
        _rejects(.invalidText, 'adapter.model'),
      );
      // 0x1F is refused, 0x20 (space) is the first accepted character.
      expect(
        () => RomAdapterInfo(model: 'unit\x1F', firmware: '1'),
        _rejects(.invalidText, 'adapter.model'),
      );
      expect(RomAdapterInfo(model: 'a b', firmware: '1').model, 'a b');
      RomBackupManifest withNotes(String notes) => storedManifest(
        imageSha256: _shaAbc,
        imageLength: 3,
        origin: RomImageOrigin.ecuReadback,
        coverage: [_seg(0, 3, read)],
        tool: _tool(),
        capturedAt: _when,
        notes: notes,
      );
      expect(withNotes('n' * 4096).notes, hasLength(4096));
      expect(() => withNotes('n' * 4097), _rejects(.invalidText, 'notes'));
      expect(() => withNotes(''), _rejects(.invalidText, 'notes'));
      RomBackupManifest withCal(String cal) => storedManifest(
        imageSha256: _shaAbc,
        imageLength: 3,
        origin: RomImageOrigin.ecuReadback,
        coverage: [_seg(0, 3, read)],
        tool: _tool(),
        capturedAt: _when,
        calibrationFingerprint: cal,
      );
      expect(
        () => withCal('c' * 129),
        _rejects(.invalidText, 'calibration_fingerprint'),
      );
      expect(
        () =>
            RomProfileRef(profileId: 'p', revision: -1, canonicalHash: _shaB2),
        _rejects(.invalidRevision),
      );
    });

    test('captured_at must be a real ISO-8601 instant with a zone', () {
      for (final good in [
        '2026-01-02T03:04:05Z',
        '2024-02-29T23:59:59.123Z',
        '2026-01-02T03:04:05+08:00',
      ]) {
        expect(_manifest(capturedAt: good).capturedAt, good);
      }
      for (final bad in [
        '2026-01-02T03:04:05', // no zone
        '2026-01-02 03:04:05Z', // space separator
        '2026-13-01T00:00:00Z', // month 13
        '2026-02-30T00:00:00Z', // 30 February
        '2025-02-29T00:00:00Z', // 2025 is not a leap year
        '2026-01-02T24:00:00Z', // hour 24
        '2026-01-02T03:60:00Z', // minute 60
        '2026-01-02T03:04:60Z', // second 60
        '2026-01-02T03:04:05+24:00', // zone hour 24
        '2026-01-02T03:04:05+08:60', // zone minute 60
        '2026-01-02T03:04:05.Z', // empty fraction
        '',
      ]) {
        expect(
          () => _manifest(capturedAt: bad),
          _rejects(.invalidTimestamp),
          reason: bad,
        );
      }
    });
  });

  group('validateAgainst', () {
    test('passes for the described image', () {
      expect(() => _golden().validateAgainst(_abc()), returnsNormally);
    });

    test('a truncated file is a length mismatch', () {
      expect(
        () => _golden().validateAgainst(RomImage.fromBytes([0x61, 0x62])),
        _mismatch(.lengthMismatch),
      );
    });

    test('a same-size wrong image is a hash mismatch', () {
      expect(
        () => _golden().validateAgainst(RomImage.fromBytes([0x61, 0x62, 0x64])),
        _mismatch(.shaMismatch),
      );
    });

    test('a declared fill that is not uniform is refused', () {
      // 16 bytes declared as a 0x00 fill, but offset 5 holds 0x01.
      final bytes = Uint8List(32);
      bytes[5] = 0x01;
      final image = RomImage.fromBytes(bytes);
      RomBackupManifest claiming(int fillLength) => storedManifest(
        imageSha256: image.sha256,
        imageLength: 32,
        origin: RomImageOrigin.ecuReadback,
        coverage: [_seg(0, fillLength, fill, 0x00), _seg(fillLength, 32, read)],
        tool: _tool(),
        capturedAt: _when,
      );
      expect(
        () => claiming(16).validateAgainst(image),
        _mismatch(.fillByteMismatch, 5),
      );
      // The same image with the fill claim stopping before offset 5 is fine.
      expect(() => claiming(5).validateAgainst(image), returnsNormally);
    });
  });

  group('desktop import', () {
    test(
      'a desktop statement cannot attest physical bytes or a false fill',
      () {
        final imported = RomBackupManifest.forDesktopImport(
          image: _abc(),
          tool: _tool(),
          capturedAt: _when,
          statedCoverage: [_seg(0, 3, read)],
        );
        expect(imported.coverage, [_seg(0, 3, unknown)]);
        expect(imported.isCompleteDeviceReadback, isFalse);
        expect(
          () => RomBackupManifest.forDesktopImport(
            image: _abc(),
            tool: _tool(),
            capturedAt: _when,
            statedCoverage: [_seg(0, 3, fill, 0x61)],
          ),
          _mismatch(.fillByteMismatch, 1),
        );
      },
    );
    test('without a statement the whole file is of unknown provenance', () {
      final manifest = RomBackupManifest.forDesktopImport(
        image: _abc(),
        tool: _tool(),
        capturedAt: _when,
      );
      expect(manifest.origin, RomImageOrigin.desktopToolImport);
      expect(manifest.coverage, [_seg(0, 3, unknown)]);
      expect(manifest.isCompleteDeviceReadback, isFalse);
      expect(manifest.verification, RomVerification.unverified);
      expect(manifest.imageSha256, _shaAbc);
      expect(manifest.profile, isNull);
    });

    test('a zero-looking prefix does not become a fill by itself', () {
      final bytes = Uint8List(64);
      for (var i = 32; i < 64; i++) {
        bytes[i] = i;
      }
      final image = RomImage.fromBytes(bytes);
      // The observation sees the run...
      expect(observeUniformRuns(image, minLength: 32), [
        UniformRun(_iv(0, 32), 0),
      ]);
      // ...and the manifest still says nothing about it.
      final manifest = RomBackupManifest.forDesktopImport(
        image: image,
        tool: _tool(),
        capturedAt: _when,
      );
      expect(manifest.coverage, [_seg(0, 64, unknown)]);
      expect(manifest.byteCountOfKind(fill), 0);
    });

    test('the caller may state coverage, which is validated', () {
      final manifest = RomBackupManifest.forDesktopImport(
        image: _abc(),
        tool: _tool(),
        capturedAt: _when,
        statedCoverage: [_seg(0, 1, fill, 0x61), _seg(1, 3, read)],
      );
      expect(manifest.isCompleteDeviceReadback, isFalse);
      expect(
        () => RomBackupManifest.forDesktopImport(
          image: _abc(),
          tool: _tool(),
          capturedAt: _when,
          statedCoverage: [_seg(0, 2, read)],
        ),
        _rejects(.coverageGap),
      );
    });
  });

  group('JSON', () {
    test('encodes to the hand-typed canonical text', () {
      expect(_golden().encode(), _goldenJson);
    });

    test('parse then encode reproduces the text exactly', () {
      final parsed = RomBackupManifest.parse(_goldenJson);
      expect(parsed.encode(), _goldenJson);
      expect(parsed.imageLength, 3);
      expect(parsed.coverage, [_seg(0, 1, fill, 0x61), _seg(1, 3, read)]);
      expect(parsed.adapter?.firmware, '1.2');
      expect(parsed.profile?.revision, 2);
      expect(parsed.verification, RomVerification.matchesBaseline);
      expect(parsed.parentImageSha256, isNull);
      expect(parsed.isCompleteDeviceReadback, isFalse);
    });

    test('key order of the input does not change the output', () {
      final root = jsonDecode(_goldenJson) as Map<String, dynamic>;
      final reversed = <String, dynamic>{
        for (final key in root.keys.toList().reversed) key: root[key],
      };
      expect(
        RomBackupManifest.parse(jsonEncode(reversed)).encode(),
        _goldenJson,
      );
    });

    test('nullable sections may be null', () {
      final text = _edited((root) {
        root['adapter'] = null;
        root['profile'] = null;
        root['calibration_fingerprint'] = null;
        root['notes'] = null;
      });
      final parsed = RomBackupManifest.parse(text);
      expect(parsed.adapter, isNull);
      expect(parsed.profile, isNull);
      expect(parsed.encode(), text);
    });

    test('rejects text that is not JSON or not an object', () {
      expect(() => RomBackupManifest.parse('{'), _rejects(.notJson));
      expect(() => RomBackupManifest.parse('[]'), _rejects(.notAnObject));
      expect(() => RomBackupManifest.parse('null'), _rejects(.notAnObject));
    });

    test('rejects oversize text before decoding it', () {
      // 1 MiB + 1 characters of whitespace followed by nothing parseable.
      expect(
        () => RomBackupManifest.parse(' ' * (1024 * 1024 + 1)),
        _rejects(.inputTooLarge),
      );
    });

    test('rejects an unknown key at every level', () {
      expect(
        () => RomBackupManifest.parse(_edited((r) => r['is_full_dump'] = true)),
        _rejects(.unknownKey, 'is_full_dump'),
      );
      expect(
        () => RomBackupManifest.parse(
          _edited((r) => _child(r, 'tool')['vendor'] = 'x'),
        ),
        _rejects(.unknownKey, 'tool.vendor'),
      );
      expect(
        () => RomBackupManifest.parse(
          _edited((r) => _child(r, 'adapter')['serial'] = 'x'),
        ),
        _rejects(.unknownKey, 'adapter.serial'),
      );
      expect(
        () => RomBackupManifest.parse(
          _edited((r) => _child(r, 'profile')['label'] = 'x'),
        ),
        _rejects(.unknownKey, 'profile.label'),
      );
      expect(
        () => RomBackupManifest.parse(
          _edited((r) => _coverageItem(r, 1)['complete'] = true),
        ),
        _rejects(.unknownKey, 'coverage[1].complete'),
      );
      expect(
        () => RomBackupManifest.parse(
          _edited((r) => _child(_coverageItem(r, 1), 'interval')['end'] = 3),
        ),
        _rejects(.unknownKey, 'coverage[1].interval.end'),
      );
    });

    test('rejects a missing key rather than defaulting it', () {
      for (final key in [
        'schema_version',
        'image_sha256',
        'image_length',
        'origin',
        'coverage',
        'tool',
        'adapter',
        'profile',
        'calibration_fingerprint',
        'verification',
        'baseline_sha256',
        'captured_at',
        'parent_image_sha256',
        'notes',
      ]) {
        expect(
          () => RomBackupManifest.parse(_edited((r) => r.remove(key))),
          _rejects(.missingKey, key),
          reason: key,
        );
      }
      expect(
        () => RomBackupManifest.parse(
          _edited((r) => _child(r, 'tool').remove('version')),
        ),
        _rejects(.missingKey, 'tool.version'),
      );
    });

    test('rejects any schema_version but the integer 1', () {
      for (final version in <Object?>[2, 0, '1', 1.0, null]) {
        expect(
          () => RomBackupManifest.parse(
            _edited((r) => r['schema_version'] = version),
          ),
          _rejects(.unsupportedSchemaVersion),
          reason: '$version',
        );
      }
    });

    test('rejects a bad hash', () {
      expect(
        () => RomBackupManifest.parse(
          _edited((r) => r['image_sha256'] = _shaAbc.toUpperCase()),
        ),
        _rejects(.invalidSha256, 'image_sha256'),
      );
      expect(
        () => RomBackupManifest.parse(
          _edited((r) => r['baseline_sha256'] = 'abc'),
        ),
        _rejects(.invalidSha256, 'baseline_sha256'),
      );
    });

    test('rejects coverage that does not tile', () {
      expect(
        () => RomBackupManifest.parse(
          _edited((r) => _child(_coverageItem(r, 1), 'interval')['start'] = 2),
        ),
        _rejects(.coverageGap),
      );
      expect(
        () => RomBackupManifest.parse(
          _edited((r) => _child(_coverageItem(r, 1), 'interval')['start'] = 0),
        ),
        _rejects(.coverageOverlap),
      );
      expect(
        () => RomBackupManifest.parse(_edited((r) => r['image_length'] = 4)),
        _rejects(.coverageGap),
      );
      expect(
        () => RomBackupManifest.parse(_edited((r) => r['image_length'] = 2)),
        _rejects(.coveragePastEnd),
      );
    });

    test('rejects an interval that is not a valid range', () {
      expect(
        () => RomBackupManifest.parse(
          _edited((r) => _child(_coverageItem(r, 1), 'interval')['length'] = 0),
        ),
        _rejects(.invalidInterval, 'coverage[1].interval'),
      );
    });

    test('rejects wrong types', () {
      expect(
        () => RomBackupManifest.parse(_edited((r) => r['image_length'] = '3')),
        _rejects(.wrongType, 'image_length'),
      );
      expect(
        () => RomBackupManifest.parse(_edited((r) => r['image_length'] = 3.0)),
        _rejects(.wrongType, 'image_length'),
      );
      expect(
        () => RomBackupManifest.parse(_edited((r) => r['coverage'] = {})),
        _rejects(.wrongType, 'coverage'),
      );
      expect(
        () => RomBackupManifest.parse(_edited((r) => r['notes'] = 7)),
        _rejects(.wrongType, 'notes'),
      );
      expect(
        () => RomBackupManifest.parse(_edited((r) => r['tool'] = 'x')),
        _rejects(.notAnObject, 'tool'),
      );
      expect(
        () => RomBackupManifest.parse(_edited((r) => r['captured_at'] = 7)),
        _rejects(.wrongType, 'captured_at'),
      );
      expect(
        () => RomBackupManifest.parse(_edited((r) => r['image_sha256'] = 7)),
        _rejects(.wrongType, 'image_sha256'),
      );
      expect(
        () => RomBackupManifest.parse(
          _edited((r) => _child(r, 'tool')['name'] = 7),
        ),
        _rejects(.wrongType, 'tool.name'),
      );
      expect(
        () => RomBackupManifest.parse(
          _edited((r) => _child(r, 'profile')['revision'] = '2'),
        ),
        _rejects(.wrongType, 'profile.revision'),
      );
      expect(
        () => RomBackupManifest.parse(
          _edited((r) => (r['coverage'] as List<dynamic>)[1] = 'all'),
        ),
        _rejects(.notAnObject, 'coverage[1]'),
      );
      expect(
        () => RomBackupManifest.parse(
          _edited((r) => _coverageItem(r, 1)['interval'] = [1, 2]),
        ),
        _rejects(.notAnObject, 'coverage[1].interval'),
      );
      expect(
        () => RomBackupManifest.parse(
          _edited(
            (r) => _child(_coverageItem(r, 1), 'interval')['start'] = '1',
          ),
        ),
        _rejects(.wrongType, 'coverage[1].interval.start'),
      );
      expect(
        () => RomBackupManifest.parse(_edited((r) => r['adapter'] = 'x')),
        _rejects(.notAnObject, 'adapter'),
      );
      expect(
        () => RomBackupManifest.parse(_edited((r) => r['profile'] = 3)),
        _rejects(.notAnObject, 'profile'),
      );
    });

    test('rejects unknown enum values', () {
      expect(
        () =>
            RomBackupManifest.parse(_edited((r) => r['origin'] = 'full_dump')),
        _rejects(.unknownEnumValue, 'origin'),
      );
      expect(
        () => RomBackupManifest.parse(
          _edited((r) => r['verification'] = 'verified'),
        ),
        _rejects(.unknownEnumValue, 'verification'),
      );
      expect(
        () => RomBackupManifest.parse(
          _edited((r) => _coverageItem(r, 1)['kind'] = 'readFromEcu'),
        ),
        _rejects(.unknownEnumValue, 'coverage[1].kind'),
      );
    });

    test('fill_byte belongs to synthetic_fill only', () {
      expect(
        () => RomBackupManifest.parse(
          _edited((r) => _coverageItem(r, 1)['fill_byte'] = 255),
        ),
        _rejects(.invalidFillByte, 'coverage[1].fill_byte'),
      );
      expect(
        () => RomBackupManifest.parse(
          _edited((r) => _coverageItem(r, 0).remove('fill_byte')),
        ),
        _rejects(.invalidFillByte, 'coverage[0].fill_byte'),
      );
      expect(
        () => RomBackupManifest.parse(
          _edited((r) => _coverageItem(r, 0)['fill_byte'] = '97'),
        ),
        _rejects(.invalidFillByte, 'coverage[0].fill_byte'),
      );
      expect(
        () => RomBackupManifest.parse(
          _edited((r) => _coverageItem(r, 0)['fill_byte'] = 256),
        ),
        _rejects(.invalidFillByte),
      );
    });

    test('invariants hold at parse as well as at construction', () {
      // not_read plus a verification claim.
      expect(
        () => RomBackupManifest.parse(
          _edited((r) => _coverageItem(r, 1)['kind'] = 'not_read'),
        ),
        _rejects(.verificationWithUnreadBytes),
      );
      // matches_baseline without the baseline.
      expect(
        () => RomBackupManifest.parse(
          _edited((r) => r['baseline_sha256'] = null),
        ),
        _rejects(.baselineRequired),
      );
      // parent hash on something that is not an edited export.
      expect(
        () => RomBackupManifest.parse(
          _edited((r) => r['parent_image_sha256'] = _shaB2),
        ),
        _rejects(.parentNotAllowed),
      );
      expect(
        () => RomBackupManifest.parse(
          _edited((r) => r['captured_at'] = 'yesterday'),
        ),
        _rejects(.invalidTimestamp),
      );
    });

    test('a parsed manifest cannot be made complete by any field', () {
      // All bytes read, but the origin says fixture.
      final text = _edited((r) {
        r['origin'] = 'synthetic_fixture';
        (r['coverage'] as List<dynamic>)
          ..clear()
          ..add({
            'interval': {'start': 0, 'length': 3},
            'kind': 'read_from_ecu',
          });
      });
      expect(RomBackupManifest.parse(text).isCompleteDeviceReadback, isFalse);
    });
  });
}
