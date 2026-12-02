library;

import '../../core/address_interval.dart';
import 'rom_backup_manifest.dart';
import 'rom_image.dart';

/// Outcome of a byte comparison.
enum RomCompareVerdict { identical, different, notComparable }

/// Why two images could not be compared.
enum RomNotComparableReason {
  lengthMismatch,

  /// The restriction selected no bytes. Zero compared bytes is not
  /// "identical".
  nothingToCompare,
}

/// Result of [compareImages].
final class RomComparison {
  final RomCompareVerdict verdict;

  /// Set exactly when [verdict] is [RomCompareVerdict.notComparable].
  final RomNotComparableReason? notComparableReason;

  /// Differing regions, ascending, adjacent differing bytes merged. Holds at
  /// most the `maxDifferingIntervals` given to [compareImages].
  final List<AddressInterval> differingIntervals;

  /// True when more differing regions exist than [differingIntervals]
  /// holds. The byte counts stay exact.
  final bool differingIntervalsTruncated;
  final int differingByteCount;
  final int comparedByteCount;

  const RomComparison._({
    required this.verdict,
    required this.notComparableReason,
    required this.differingIntervals,
    required this.differingIntervalsTruncated,
    required this.differingByteCount,
    required this.comparedByteCount,
  });

  const RomComparison._notComparable(RomNotComparableReason reason)
    : this._(
        verdict: RomCompareVerdict.notComparable,
        notComparableReason: reason,
        differingIntervals: const [],
        differingIntervalsTruncated: false,
        differingByteCount: 0,
        comparedByteCount: 0,
      );
}

/// Default bound on the list of differing regions.
const int defaultMaxDifferingIntervals = 4096;

/// Compares two images byte by byte, over [restrictTo] when given.
///
/// Images of different length are never compared by prefix: an offset in one
/// need not mean the same address in the other.
///
/// Throws [RomRangeError] when [restrictTo] reaches outside the images and
/// [ArgumentError] when [maxDifferingIntervals] is not positive.
RomComparison compareImages(
  RomImage a,
  RomImage b, {
  List<AddressInterval>? restrictTo,
  int maxDifferingIntervals = defaultMaxDifferingIntervals,
}) {
  if (maxDifferingIntervals <= 0) {
    throw ArgumentError.value(
      maxDifferingIntervals,
      'maxDifferingIntervals',
      'Must be positive.',
    );
  }
  if (a.length != b.length) {
    return const RomComparison._notComparable(
      RomNotComparableReason.lengthMismatch,
    );
  }
  final regions = restrictTo == null
      ? [a.extent]
      : AddressInterval.normalise(restrictTo);
  if (regions.isEmpty) {
    return const RomComparison._notComparable(
      RomNotComparableReason.nothingToCompare,
    );
  }
  for (final region in regions) {
    if (region.end > a.length) {
      throw RomRangeError(
        offset: region.start,
        width: region.length,
        imageLength: a.length,
      );
    }
  }

  final left = a.bytes;
  final right = b.bytes;
  final differing = <AddressInterval>[];
  var truncated = false;
  var differingBytes = 0;
  var comparedBytes = 0;
  // A run of differing bytes continues across two regions only when they
  // touch, and normalise has already merged touching regions.
  for (final region in regions) {
    comparedBytes += region.length;
    var runStart = -1;
    for (var i = region.start; i <= region.end; i++) {
      final differs = i < region.end && left[i] != right[i];
      if (differs) {
        differingBytes++;
        if (runStart < 0) runStart = i;
      } else if (runStart >= 0) {
        if (differing.length < maxDifferingIntervals) {
          differing.add(AddressInterval.fromBounds(runStart, i));
        } else {
          truncated = true;
        }
        runStart = -1;
      }
    }
  }
  return RomComparison._(
    verdict: differingBytes == 0
        ? RomCompareVerdict.identical
        : RomCompareVerdict.different,
    notComparableReason: null,
    differingIntervals: List.unmodifiable(differing),
    differingIntervalsTruncated: truncated,
    differingByteCount: differingBytes,
    comparedByteCount: comparedBytes,
  );
}

/// Outcome of [compareBackups].
enum RomBackupCompareVerdict {
  /// One side's image is not the file its manifest describes (wrong length,
  /// or the same size with a different hash, or a broken fill claim).
  imageDoesNotMatchManifest,

  /// The two images have different lengths.
  lengthMismatch,

  /// Both profiles are known and their canonical hashes differ. Offsets do
  /// not mean the same thing in the two files, so nothing is compared.
  profileMismatch,

  /// No byte was read from an ECU in both files.
  noComparableBytes,

  /// The bytes read from an ECU in both files are equal. Says nothing about
  /// the excluded regions.
  comparableBytesIdentical,
  comparableBytesDifferent,
}

/// Whether two manifests name the same thing. `unknown` is never treated as
/// `same`.
enum RomIdentityRelation { same, different, unknown }

/// Which side of a comparison failed its own manifest check.
enum RomBackupSide { a, b }

/// A region left out of a backup comparison, with each side's kind as the
/// reason.
final class RomExcludedInterval {
  final AddressInterval interval;
  final RomCoverageKind kindInA;
  final RomCoverageKind kindInB;

  const RomExcludedInterval({
    required this.interval,
    required this.kindInA,
    required this.kindInB,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RomExcludedInterval &&
          interval == other.interval &&
          kindInA == other.kindInA &&
          kindInB == other.kindInB;

  @override
  int get hashCode => Object.hash(interval, kindInA, kindInB);

  @override
  String toString() =>
      'RomExcludedInterval($interval, ${kindInA.stableId}, '
      '${kindInB.stableId})';
}

/// Result of [compareBackups].
final class RomBackupComparison {
  final RomBackupCompareVerdict verdict;

  /// Set for [RomBackupCompareVerdict.imageDoesNotMatchManifest].
  final RomBackupSide? mismatchedSide;
  final RomManifestImageMismatchReason? mismatchReason;

  /// `unknown` when either manifest has no profile.
  final RomIdentityRelation profileRelation;

  /// `unknown` when either manifest has no calibration fingerprint.
  final RomIdentityRelation calibrationRelation;

  /// Regions read from an ECU in both files; the only bytes compared.
  final List<AddressInterval> comparableIntervals;

  /// Everything else, with the reason.
  final List<RomExcludedInterval> excludedIntervals;

  /// The byte comparison over [comparableIntervals], when one was made.
  final RomComparison? comparison;

  const RomBackupComparison._({
    required this.verdict,
    required this.profileRelation,
    required this.calibrationRelation,
    this.mismatchedSide,
    this.mismatchReason,
    this.comparableIntervals = const [],
    this.excludedIntervals = const [],
    this.comparison,
  });
}

RomIdentityRelation _relation(String? a, String? b) {
  if (a == null || b == null) return RomIdentityRelation.unknown;
  return a == b ? RomIdentityRelation.same : RomIdentityRelation.different;
}

/// Compares what two backups hold of real device content.
///
/// Only bytes that are `read_from_ecu` in both manifests are compared. Two
/// files that agree on a region only because both carry the same filler,
/// or because neither was read there, have shown nothing about the ECU, so
/// those regions are listed in
/// [RomBackupComparison.excludedIntervals] and do not count towards
/// "identical".
RomBackupComparison compareBackups(RomBackup a, RomBackup b) {
  final profileRelation = _relation(
    a.manifest.profile?.canonicalHash,
    b.manifest.profile?.canonicalHash,
  );
  final calibrationRelation = _relation(
    a.manifest.calibrationFingerprint,
    b.manifest.calibrationFingerprint,
  );
  RomBackupComparison stop(
    RomBackupCompareVerdict verdict, {
    RomBackupSide? side,
    RomManifestImageMismatchReason? reason,
  }) => RomBackupComparison._(
    verdict: verdict,
    profileRelation: profileRelation,
    calibrationRelation: calibrationRelation,
    mismatchedSide: side,
    mismatchReason: reason,
  );

  for (final (side, backup) in [(RomBackupSide.a, a), (RomBackupSide.b, b)]) {
    try {
      backup.manifest.validateAgainst(backup.image);
    } on RomManifestImageMismatch catch (mismatch) {
      return stop(
        RomBackupCompareVerdict.imageDoesNotMatchManifest,
        side: side,
        reason: mismatch.reason,
      );
    }
  }
  if (a.image.length != b.image.length) {
    return stop(RomBackupCompareVerdict.lengthMismatch);
  }
  if (profileRelation == RomIdentityRelation.different) {
    return stop(RomBackupCompareVerdict.profileMismatch);
  }

  // Both coverage lists tile the same extent, so walking them together
  // visits every byte exactly once.
  final comparable = <AddressInterval>[];
  final excluded = <RomExcludedInterval>[];
  final coverageA = a.manifest.coverage;
  final coverageB = b.manifest.coverage;
  var indexA = 0;
  var indexB = 0;
  var cursor = 0;
  final length = a.image.length;
  while (cursor < length) {
    final segmentA = coverageA[indexA];
    final segmentB = coverageB[indexB];
    final endA = segmentA.interval.end;
    final endB = segmentB.interval.end;
    final end = endA < endB ? endA : endB;
    final piece = AddressInterval.fromBounds(cursor, end);
    if (segmentA.kind == RomCoverageKind.readFromEcu &&
        segmentB.kind == RomCoverageKind.readFromEcu) {
      comparable.add(piece);
    } else {
      final last = excluded.isEmpty ? null : excluded.last;
      if (last != null &&
          last.interval.end == piece.start &&
          last.kindInA == segmentA.kind &&
          last.kindInB == segmentB.kind) {
        excluded[excluded.length - 1] = RomExcludedInterval(
          interval: AddressInterval.fromBounds(last.interval.start, end),
          kindInA: last.kindInA,
          kindInB: last.kindInB,
        );
      } else {
        excluded.add(
          RomExcludedInterval(
            interval: piece,
            kindInA: segmentA.kind,
            kindInB: segmentB.kind,
          ),
        );
      }
    }
    cursor = end;
    if (endA == end) indexA++;
    if (endB == end) indexB++;
  }

  final merged = AddressInterval.normalise(comparable);
  if (merged.isEmpty) {
    return RomBackupComparison._(
      verdict: RomBackupCompareVerdict.noComparableBytes,
      profileRelation: profileRelation,
      calibrationRelation: calibrationRelation,
      excludedIntervals: List.unmodifiable(excluded),
    );
  }
  final comparison = compareImages(a.image, b.image, restrictTo: merged);
  return RomBackupComparison._(
    verdict: comparison.verdict == RomCompareVerdict.identical
        ? RomBackupCompareVerdict.comparableBytesIdentical
        : RomBackupCompareVerdict.comparableBytesDifferent,
    profileRelation: profileRelation,
    calibrationRelation: calibrationRelation,
    comparableIntervals: merged,
    excludedIntervals: List.unmodifiable(excluded),
    comparison: comparison,
  );
}
