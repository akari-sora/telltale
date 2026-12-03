library;

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/core/address_interval.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_backup_manifest.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_compare.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_image.dart';

import 'support/manifest_record.dart';

// FIPS 180-2 appendix B.1 and B.2 digests, used here only as two distinct
// well-formed profile hashes.
const _hashOne =
    'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad';
const _hashTwo =
    '248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1';

const _when = '2026-01-02T03:04:05Z';

const _read = RomCoverageKind.readFromEcu;
const _fill = RomCoverageKind.syntheticFill;
const _notRead = RomCoverageKind.notRead;
const _unknown = RomCoverageKind.unknownProvenance;

AddressInterval _iv(int start, int end) =>
    AddressInterval.fromBounds(start, end);

RomCoverageSegment _seg(
  int start,
  int end,
  RomCoverageKind kind, [
  int? fill,
]) => RomCoverageSegment(interval: _iv(start, end), kind: kind, fillByte: fill);

/// 64 bytes: offsets 0..15 hold [prefix], offsets 16..63 hold their own
/// offset, then [edits] are applied.
RomImage _image({int prefix = 0x00, Map<int, int> edits = const {}}) {
  final bytes = Uint8List(64);
  for (var i = 0; i < 64; i++) {
    bytes[i] = i < 16 ? prefix : i;
  }
  edits.forEach((offset, value) => bytes[offset] = value);
  return RomImage.fromBytes(bytes);
}

RomProfileRef _profile(String hash) => RomProfileRef(
  profileId: 'synthetic_profile',
  revision: 1,
  canonicalHash: hash,
);

RomBackup _backup(
  RomImage image,
  List<RomCoverageSegment> coverage, {
  RomProfileRef? profile,
  String? calibration,
}) => RomBackup(
  image: image,
  manifest: storedManifest(
    imageSha256: image.sha256,
    imageLength: image.length,
    origin: RomImageOrigin.ecuReadback,
    coverage: coverage,
    tool: RomToolInfo(name: 'telltale-test', version: '0.0.0'),
    capturedAt: _when,
    profile: profile,
    calibrationFingerprint: calibration,
  ),
);

List<RomCoverageSegment> _filledPrefix([int fill = 0x00]) => [
  _seg(0, 16, _fill, fill),
  _seg(16, 64, _read),
];

void main() {
  group('compareImages', () {
    test('equal images are identical over every byte', () {
      final result = compareImages(_image(), _image());
      expect(result.verdict, RomCompareVerdict.identical);
      expect(result.notComparableReason, isNull);
      expect(result.differingIntervals, isEmpty);
      expect(result.differingByteCount, 0);
      expect(result.comparedByteCount, 64);
    });

    test('adjacent differing bytes merge, separate ones do not', () {
      // Differences at 19, 20, 21 and at 25; 22..24 are equal.
      final other = _image(edits: {19: 0xAA, 20: 0xAA, 21: 0xAA, 25: 0xAA});
      final result = compareImages(_image(), other);
      expect(result.verdict, RomCompareVerdict.different);
      expect(result.differingIntervals, [_iv(19, 22), _iv(25, 26)]);
      expect(result.differingByteCount, 4);
      expect(result.comparedByteCount, 64);
      expect(result.differingIntervalsTruncated, isFalse);
    });

    test('differences at the first and last byte are found', () {
      final other = _image(edits: {0: 0x01, 63: 0x00});
      final result = compareImages(_image(), other);
      expect(result.differingIntervals, [_iv(0, 1), _iv(63, 64)]);
      expect(result.differingByteCount, 2);
    });

    test('different lengths are not comparable, not "different"', () {
      final shorter = RomImage.fromBytes(_image().bytes.sublist(0, 63));
      final result = compareImages(_image(), shorter);
      expect(result.verdict, RomCompareVerdict.notComparable);
      expect(result.notComparableReason, RomNotComparableReason.lengthMismatch);
      expect(result.comparedByteCount, 0);
    });

    test('restrictTo limits what is compared and counted', () {
      final other = _image(edits: {20: 0xAA});
      final outside = compareImages(
        _image(),
        other,
        restrictTo: [_iv(0, 20), _iv(21, 64)],
      );
      expect(outside.verdict, RomCompareVerdict.identical);
      expect(outside.comparedByteCount, 63);

      final inside = compareImages(_image(), other, restrictTo: [_iv(20, 21)]);
      expect(inside.verdict, RomCompareVerdict.different);
      expect(inside.differingIntervals, [_iv(20, 21)]);
      expect(inside.comparedByteCount, 1);
    });

    test('overlapping restrictions are not counted twice', () {
      final other = _image(edits: {20: 0xAA});
      final result = compareImages(
        _image(),
        other,
        restrictTo: [_iv(16, 24), _iv(20, 32)],
      );
      expect(result.comparedByteCount, 16);
      expect(result.differingByteCount, 1);
    });

    test('a difference run does not bridge a gap between restrictions', () {
      // 20 and 22 differ, 21 differs too but is outside the restriction.
      final other = _image(edits: {20: 0xAA, 21: 0xAA, 22: 0xAA});
      final result = compareImages(
        _image(),
        other,
        restrictTo: [_iv(16, 21), _iv(22, 32)],
      );
      expect(result.differingIntervals, [_iv(20, 21), _iv(22, 23)]);
      expect(result.differingByteCount, 2);
    });

    test('an empty restriction is not "identical"', () {
      final result = compareImages(_image(), _image(), restrictTo: []);
      expect(result.verdict, RomCompareVerdict.notComparable);
      expect(
        result.notComparableReason,
        RomNotComparableReason.nothingToCompare,
      );
    });

    test('a restriction outside the image throws', () {
      expect(
        () => compareImages(_image(), _image(), restrictTo: [_iv(60, 65)]),
        throwsA(isA<RomRangeError>()),
      );
      expect(
        compareImages(
          _image(),
          _image(),
          restrictTo: [_iv(60, 64)],
        ).comparedByteCount,
        4,
      );
    });

    test('the interval list is bounded while the counts stay exact', () {
      // Differences at 16, 18, 20: three separate runs.
      final other = _image(edits: {16: 0xAA, 18: 0xAA, 20: 0xAA});
      final result = compareImages(_image(), other, maxDifferingIntervals: 2);
      expect(result.differingIntervals, [_iv(16, 17), _iv(18, 19)]);
      expect(result.differingIntervalsTruncated, isTrue);
      expect(result.differingByteCount, 3);
      expect(
        () => compareImages(_image(), other, maxDifferingIntervals: 0),
        throwsArgumentError,
      );
    });
  });

  group('compareBackups', () {
    test('compares only bytes read from the ECU in both files', () {
      final a = _backup(_image(), _filledPrefix());
      final b = _backup(_image(), _filledPrefix());
      final result = compareBackups(a, b);
      expect(result.verdict, RomBackupCompareVerdict.comparableBytesIdentical);
      expect(result.comparableIntervals, [_iv(16, 64)]);
      expect(result.excludedIntervals, [
        RomExcludedInterval(
          interval: _iv(0, 16),
          kindInA: _fill,
          kindInB: _fill,
        ),
      ]);
      // 48, not 64: the shared filler proved nothing.
      expect(result.comparison?.comparedByteCount, 48);
    });

    test('two files equal only through the same filler match nothing', () {
      final whole = [_seg(0, 64, _fill, 0x00)];
      final zeros = RomImage.fromBytes(Uint8List(64));
      final result = compareBackups(
        _backup(zeros, whole),
        _backup(zeros, whole),
      );
      expect(result.verdict, RomBackupCompareVerdict.noComparableBytes);
      expect(result.comparison, isNull);
      expect(result.comparableIntervals, isEmpty);
      expect(result.excludedIntervals, [
        RomExcludedInterval(
          interval: _iv(0, 64),
          kindInA: _fill,
          kindInB: _fill,
        ),
      ]);
    });

    test('a difference inside an excluded region does not count', () {
      // A never read the prefix (0xFF placeholder); B read it as zeros.
      final a = _backup(_image(prefix: 0xFF), [
        _seg(0, 16, _notRead),
        _seg(16, 64, _read),
      ]);
      final b = _backup(_image(), [_seg(0, 64, _read)]);
      final result = compareBackups(a, b);
      expect(result.verdict, RomBackupCompareVerdict.comparableBytesIdentical);
      expect(result.comparableIntervals, [_iv(16, 64)]);
      expect(result.excludedIntervals, [
        RomExcludedInterval(
          interval: _iv(0, 16),
          kindInA: _notRead,
          kindInB: _read,
        ),
      ]);
    });

    test('a difference in a comparable region is reported with its place', () {
      final a = _backup(_image(), _filledPrefix());
      final b = _backup(_image(edits: {40: 0xAA, 41: 0xAA}), _filledPrefix());
      final result = compareBackups(a, b);
      expect(result.verdict, RomBackupCompareVerdict.comparableBytesDifferent);
      expect(result.comparison?.differingIntervals, [_iv(40, 42)]);
      expect(result.comparison?.differingByteCount, 2);
    });

    test('unknown provenance is never comparable', () {
      final a = _backup(_image(), [_seg(0, 64, _unknown)]);
      final b = _backup(_image(), [_seg(0, 64, _read)]);
      final result = compareBackups(a, b);
      expect(result.verdict, RomBackupCompareVerdict.noComparableBytes);
      expect(result.excludedIntervals, [
        RomExcludedInterval(
          interval: _iv(0, 64),
          kindInA: _unknown,
          kindInB: _read,
        ),
      ]);
    });

    test('exclusions are split by reason and merged within one reason', () {
      final a = _backup(_image(), [
        _seg(0, 8, _fill, 0x00),
        _seg(8, 16, _fill, 0x00),
        _seg(16, 32, _read),
        _seg(32, 64, _notRead),
      ]);
      final b = _backup(_image(), [
        _seg(0, 16, _fill, 0x00),
        _seg(16, 24, _read),
        _seg(24, 48, _unknown),
        _seg(48, 64, _read),
      ]);
      final result = compareBackups(a, b);
      expect(result.comparableIntervals, [_iv(16, 24)]);
      expect(result.excludedIntervals, [
        RomExcludedInterval(
          interval: _iv(0, 16),
          kindInA: _fill,
          kindInB: _fill,
        ),
        RomExcludedInterval(
          interval: _iv(24, 32),
          kindInA: _read,
          kindInB: _unknown,
        ),
        RomExcludedInterval(
          interval: _iv(32, 48),
          kindInA: _notRead,
          kindInB: _unknown,
        ),
        RomExcludedInterval(
          interval: _iv(48, 64),
          kindInA: _notRead,
          kindInB: _read,
        ),
      ]);
      expect(result.comparison?.comparedByteCount, 8);
    });

    test('a same-size wrong image is named, with its side', () {
      final good = _backup(_image(), _filledPrefix());
      // The manifest describes the unedited image; the file paired with it
      // has the same length and one different byte.
      final wrong = RomBackup(
        manifest: good.manifest,
        image: _image(edits: {40: 0xAA}),
      );
      final result = compareBackups(good, wrong);
      expect(result.verdict, RomBackupCompareVerdict.imageDoesNotMatchManifest);
      expect(result.mismatchedSide, RomBackupSide.b);
      expect(result.mismatchReason, RomManifestImageMismatchReason.shaMismatch);
      expect(result.comparison, isNull);

      final swapped = compareBackups(wrong, good);
      expect(swapped.mismatchedSide, RomBackupSide.a);
    });

    test('a broken fill claim is an image mismatch, not a comparison', () {
      // Declares a 0x00 fill over a prefix that holds 0xFF.
      final lying = _backup(_image(prefix: 0xFF), _filledPrefix());
      final result = compareBackups(_backup(_image(), _filledPrefix()), lying);
      expect(result.verdict, RomBackupCompareVerdict.imageDoesNotMatchManifest);
      expect(
        result.mismatchReason,
        RomManifestImageMismatchReason.fillByteMismatch,
      );
    });

    test('different lengths get their own verdict', () {
      final short = RomImage.fromBytes(Uint8List(32));
      final result = compareBackups(
        _backup(_image(), [_seg(0, 64, _read)]),
        _backup(short, [_seg(0, 32, _read)]),
      );
      expect(result.verdict, RomBackupCompareVerdict.lengthMismatch);
      expect(result.comparison, isNull);
    });

    test('a wrong profile stops the comparison even for equal bytes', () {
      final result = compareBackups(
        _backup(_image(), _filledPrefix(), profile: _profile(_hashOne)),
        _backup(_image(), _filledPrefix(), profile: _profile(_hashTwo)),
      );
      expect(result.verdict, RomBackupCompareVerdict.profileMismatch);
      expect(result.profileRelation, RomIdentityRelation.different);
      expect(result.comparison, isNull);
      expect(result.comparableIntervals, isEmpty);
    });

    test('the same profile is reported as same', () {
      final result = compareBackups(
        _backup(_image(), _filledPrefix(), profile: _profile(_hashOne)),
        _backup(_image(), _filledPrefix(), profile: _profile(_hashOne)),
      );
      expect(result.verdict, RomBackupCompareVerdict.comparableBytesIdentical);
      expect(result.profileRelation, RomIdentityRelation.same);
    });

    test('an unknown profile is unknown, never same', () {
      final oneSide = compareBackups(
        _backup(_image(), _filledPrefix(), profile: _profile(_hashOne)),
        _backup(_image(), _filledPrefix()),
      );
      expect(oneSide.profileRelation, RomIdentityRelation.unknown);
      expect(oneSide.verdict, RomBackupCompareVerdict.comparableBytesIdentical);

      final neither = compareBackups(
        _backup(_image(), _filledPrefix()),
        _backup(_image(), _filledPrefix()),
      );
      expect(neither.profileRelation, RomIdentityRelation.unknown);
    });

    test('calibration fingerprints are related but do not block', () {
      RomBackupComparison run(String? a, String? b) => compareBackups(
        _backup(_image(), _filledPrefix(), calibration: a),
        _backup(_image(), _filledPrefix(), calibration: b),
      );
      expect(
        run('CAL-A', 'CAL-A').calibrationRelation,
        RomIdentityRelation.same,
      );
      expect(
        run('CAL-A', 'CAL-B').calibrationRelation,
        RomIdentityRelation.different,
      );
      expect(
        run('CAL-A', null).calibrationRelation,
        RomIdentityRelation.unknown,
      );
      expect(
        run('CAL-A', 'CAL-B').verdict,
        RomBackupCompareVerdict.comparableBytesIdentical,
      );
    });
  });
}
