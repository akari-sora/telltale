library;

// Subaru/Denso 32-bit checksum table: verify and recompute.
//
// What a result means: a table whose entries all verify says the image is
// internally consistent with its own checksum table. It does not say the
// image is safe to run, authentic, unmodified or stock; anyone who edits a
// ROM can recompute the table, which is exactly what [recomputeChecksumTable]
// does. It is also unrelated to the Calibration Verification Number (CVN)
// an ECU reports over OBD: that is a different value computed by the ECU by
// a different method, and nothing here predicts it.
//
// Model, as implemented by the upstream tools below: the table is a run of
// 12-byte entries `{start, end, value}`, each a big-endian u32. For an
// entry, the big-endian 32-bit words of the range are added modulo 2^32 and
// `value` must equal `0x5AA5A55A - sum` modulo 2^32.
//
// Logic adapted (re-implemented, not copied) from:
//  * RomRaider/RomRaider@9ee89f863c653105c673c694216128b8a426c352,
//    `src/main/java/com/romraider/maps/RomChecksum.java` (GPL-2.0-or-later):
//    word loop `for (i = start; i < end; i += 4)`, the constant, the
//    12-byte entry layout.
//  * miikasyvanen/FastECU@7361fafc6583ed0772b2c8e5b3a10bcbad09d590,
//    `modules/checksum/checksum_ecu_subaru_denso_sh7xxx.cpp` (GPL-3.0): the
//    same loop and entry layout.
//  * firefighter-19/tuneforge@2c384000883c9ec84e8834e1973208faa2616b30,
//    `crates/tuneforge-rom/src/checksum/subaru_classic.rs`
//    (GPL-2.0-or-later): word loop `while i + 4 <= end + 1`.
//
// The `end` field. RomRaider and FastECU sum every word whose first byte is
// below `end`; tuneforge sums every word whose last byte is at or below
// `end`. The two rules select the same words when `end - start` is a
// multiple of 4 (`end` is one past the last byte) or one less than a
// multiple of 4 (`end` is the last byte), and different words otherwise.
// Both agreeing spellings are accepted here and every other one is refused
// as malformed, so no entry is ever summed under a reading one of the
// upstreams contradicts.
//
// Deliberately not carried over: FastECU skips the sum when `start` or
// `end` is zero or the stored value equals the constant; RomRaider and
// FastECU both apply a per-ROM address offset to the entry fields. This
// module has no offset: entries are file offsets, and an entry pointing
// outside the image is refused.

import 'dart:typed_data';

import '../../core/address_interval.dart';
import 'rom_image.dart';

/// The total every summed range plus its stored value must reach.
const int checksumTarget = 0x5AA5A55A;

/// Size of one `{start, end, value}` entry.
const int checksumEntryLength = 12;

const int _mask32 = 0xFFFFFFFF;

/// Why a checksum operation was refused outright.
enum RomChecksumRefusalReason {
  /// The layout itself is not usable (negative address, entry count outside
  /// `1..ChecksumTableLayout.maxEntryCount`, table not word aligned).
  invalidLayout,

  /// The table does not lie inside the image.
  tableOutOfBounds,

  /// Recompute only: an entry is malformed or overlaps the table, so no
  /// value can be written for it without guessing.
  entryNotComputable,
}

/// A checksum operation that was not carried out.
final class RomChecksumRefusal implements Exception {
  final RomChecksumRefusalReason reason;

  /// The first entry at fault for
  /// [RomChecksumRefusalReason.entryNotComputable].
  final ChecksumEntryReport? entry;

  const RomChecksumRefusal(this.reason, [this.entry]);

  @override
  String toString() =>
      'RomChecksumRefusal($reason'
      '${entry == null ? '' : ', entry ${entry!.index}: ${entry!.status}'})';
}

/// Where the checksum table is and how many entries it has.
///
/// Always stated by the caller from an ECU profile or definition. Nothing in
/// this library derives it: a table "found" by scanning for the constant, by
/// file name or by calibration id is a guess, and a recompute against a
/// guessed table writes into arbitrary calibration bytes.
final class ChecksumTableLayout {
  /// Bounds the entry loop.
  static const int maxEntryCount = 64;

  final int tableAddress;
  final int entryCount;

  /// Throws [RomChecksumRefusal] with
  /// [RomChecksumRefusalReason.invalidLayout].
  ChecksumTableLayout({required this.tableAddress, required this.entryCount}) {
    if (tableAddress < 0 ||
        tableAddress % 4 != 0 ||
        entryCount < 1 ||
        entryCount > maxEntryCount ||
        tableAddress + entryCount * checksumEntryLength >
            AddressInterval.maxAddress + 1) {
      throw const RomChecksumRefusal(RomChecksumRefusalReason.invalidLayout);
    }
  }

  /// The bytes the table occupies.
  AddressInterval get interval => AddressInterval(
    start: tableAddress,
    length: entryCount * checksumEntryLength,
  );
}

/// State of one table entry.
enum ChecksumEntryStatus {
  /// The stored value matches the range.
  ok,

  /// The range is well formed and the stored value is not its checksum.
  mismatch,

  /// Exactly `{0, 0, 0x5AA5A55A}`: the slot is switched off.
  disabled,

  /// The range cannot be summed; see [ChecksumEntryReport.rangeDefect].
  malformedRange,

  /// The range includes bytes of the checksum table itself.
  overlapsTable,
}

/// What is wrong with a malformed range.
enum ChecksumRangeDefect {
  /// `start >= end`, and the entry is not the disabled sentinel. Covers
  /// `{0, 0, other}`, which the upstream tools do not agree on.
  emptyOrInverted,

  /// `start` is not a multiple of 4.
  startNotWordAligned,

  /// `end - start` is 1 or 2 modulo 4: the upstream tools sum different
  /// words for such an entry.
  endNotOnWordBoundary,

  /// A summed word would lie outside the image.
  outOfBounds,
}

/// Which of the two accepted spellings an entry's `end` field uses.
enum ChecksumEndForm {
  /// `end` is the address one past the last summed byte.
  onePastLastByte,

  /// `end` is the address of the last summed byte.
  lastByte,
}

/// Verification detail for one entry.
final class ChecksumEntryReport {
  final int index;

  /// File offset of the entry; its value field is 8 bytes further.
  final int entryAddress;
  final int start;
  final int end;
  final int storedValue;
  final ChecksumEntryStatus status;

  /// Set exactly for [ChecksumEntryStatus.malformedRange].
  final ChecksumRangeDefect? rangeDefect;

  /// How `end` was read. Null for disabled and malformed entries.
  final ChecksumEndForm? endForm;

  /// The bytes that are summed. Null for disabled and malformed entries.
  final AddressInterval? summedInterval;

  /// The value the range requires. Set for [ChecksumEntryStatus.ok] and
  /// [ChecksumEntryStatus.mismatch] only.
  final int? expectedValue;

  const ChecksumEntryReport._({
    required this.index,
    required this.entryAddress,
    required this.start,
    required this.end,
    required this.storedValue,
    required this.status,
    this.rangeDefect,
    this.endForm,
    this.summedInterval,
    this.expectedValue,
  });

  int get valueAddress => entryAddress + 8;
}

/// Summary of a whole table.
enum ChecksumTableVerdict {
  /// At least one entry is active and every active entry verifies.
  ///
  /// This means the image agrees with its own checksum table and nothing
  /// more. It is not evidence that the image is safe, authentic or stock:
  /// anyone who edits a ROM can recompute the table.
  allActiveEntriesOk,

  /// Every entry is the disabled sentinel. Nothing was checked, which is
  /// not the same as "valid".
  allDisabled,

  /// No entry is refused and at least one does not match.
  hasMismatch,

  /// At least one entry is malformed or overlaps the table.
  hasUncomputableEntry,
}

/// Result of [verifyChecksumTable].
final class ChecksumTableReport {
  final ChecksumTableLayout layout;
  final List<ChecksumEntryReport> entries;

  const ChecksumTableReport._(this.layout, this.entries);

  int _count(ChecksumEntryStatus status) =>
      entries.where((entry) => entry.status == status).length;

  ChecksumTableVerdict get verdict {
    if (_count(ChecksumEntryStatus.malformedRange) > 0 ||
        _count(ChecksumEntryStatus.overlapsTable) > 0) {
      return ChecksumTableVerdict.hasUncomputableEntry;
    }
    if (_count(ChecksumEntryStatus.mismatch) > 0) {
      return ChecksumTableVerdict.hasMismatch;
    }
    return _count(ChecksumEntryStatus.ok) > 0
        ? ChecksumTableVerdict.allActiveEntriesOk
        : ChecksumTableVerdict.allDisabled;
  }

  /// Whether the first entry is the disabled sentinel.
  ///
  /// An observation only. RomRaider's validation and FastECU treat this as
  /// "all checksums disabled" and stop looking at the remaining entries;
  /// RomRaider's recompute and tuneforge do not. This report always
  /// evaluates every entry and leaves that reading to the caller.
  bool get firstEntryDisabled =>
      entries.first.status == ChecksumEntryStatus.disabled;
}

/// One value [recomputeChecksumTable] rewrote.
final class ChecksumEntryChange {
  final int index;
  final int valueAddress;
  final int oldValue;
  final int newValue;

  const ChecksumEntryChange._({
    required this.index,
    required this.valueAddress,
    required this.oldValue,
    required this.newValue,
  });
}

/// Result of [recomputeChecksumTable].
final class ChecksumRecomputeResult {
  /// The image with corrected values. The input image itself when nothing
  /// needed changing.
  final RomImage image;

  /// Entries whose value was rewritten, in table order.
  final List<ChecksumEntryChange> changed;

  const ChecksumRecomputeResult._(this.image, this.changed);
}

void _checkTableInside(RomImage image, ChecksumTableLayout layout) {
  if (layout.interval.end > image.length) {
    throw const RomChecksumRefusal(RomChecksumRefusalReason.tableOutOfBounds);
  }
}

ChecksumEntryReport _inspect(
  RomImage image,
  ChecksumTableLayout layout,
  int index,
) {
  final entryAddress = layout.tableAddress + index * checksumEntryLength;
  final start = image.readU32(entryAddress, Endian.big);
  final end = image.readU32(entryAddress + 4, Endian.big);
  final stored = image.readU32(entryAddress + 8, Endian.big);

  ChecksumEntryReport report(
    ChecksumEntryStatus status, {
    ChecksumRangeDefect? defect,
    ChecksumEndForm? endForm,
    AddressInterval? summed,
    int? expected,
  }) => ChecksumEntryReport._(
    index: index,
    entryAddress: entryAddress,
    start: start,
    end: end,
    storedValue: stored,
    status: status,
    rangeDefect: defect,
    endForm: endForm,
    summedInterval: summed,
    expectedValue: expected,
  );
  ChecksumEntryReport malformed(ChecksumRangeDefect defect) =>
      report(ChecksumEntryStatus.malformedRange, defect: defect);

  if (start == 0 && end == 0 && stored == checksumTarget) {
    return report(ChecksumEntryStatus.disabled);
  }
  if (start >= end) return malformed(ChecksumRangeDefect.emptyOrInverted);
  if (start % 4 != 0) return malformed(ChecksumRangeDefect.startNotWordAligned);
  final ChecksumEndForm endForm;
  final int summedEnd;
  switch ((end - start) % 4) {
    case 0:
      endForm = ChecksumEndForm.onePastLastByte;
      summedEnd = end;
    case 3:
      endForm = ChecksumEndForm.lastByte;
      summedEnd = end + 1;
    default:
      return malformed(ChecksumRangeDefect.endNotOnWordBoundary);
  }
  if (summedEnd > image.length) {
    return malformed(ChecksumRangeDefect.outOfBounds);
  }
  final summed = AddressInterval.fromBounds(start, summedEnd);
  // A range that covers the table depends on the values being written, and
  // the upstream tools then disagree (RomRaider rewrites in place entry by
  // entry, FastECU and tuneforge compute everything first). Refusing every
  // overlap keeps recompute independent of entry order.
  if (summed.overlaps(layout.interval)) {
    return report(
      ChecksumEntryStatus.overlapsTable,
      endForm: endForm,
      summed: summed,
    );
  }
  var sum = 0;
  for (var address = start; address < summedEnd; address += 4) {
    sum = (sum + image.readU32(address, Endian.big)) & _mask32;
  }
  final expected = (checksumTarget - sum) & _mask32;
  return report(
    expected == stored ? ChecksumEntryStatus.ok : ChecksumEntryStatus.mismatch,
    endForm: endForm,
    summed: summed,
    expected: expected,
  );
}

/// Checks every entry of the checksum table at [layout].
///
/// A clean result means the image is internally consistent with its own
/// checksum table. It does not mean the image is safe to run, authentic,
/// unmodified or stock, since [recomputeChecksumTable] makes any edited
/// image pass. It is also not the Calibration Verification Number (CVN):
/// that is a different value, computed by the ECU by a different method and
/// reported over OBD, and nothing here predicts it.
///
/// Throws [RomChecksumRefusal] when the table does not fit in [image].
ChecksumTableReport verifyChecksumTable(
  RomImage image,
  ChecksumTableLayout layout,
) {
  _checkTableInside(image, layout);
  return ChecksumTableReport._(
    layout,
    List.unmodifiable([
      for (var i = 0; i < layout.entryCount; i++) _inspect(image, layout, i),
    ]),
  );
}

/// Returns [image] with the value of every active entry at [layout] made
/// consistent with its range.
///
/// The result passes [verifyChecksumTable] by construction, which is why a
/// passing table proves nothing about where an image came from.
///
/// Disabled entries are left as they are. Only value fields change; `start`
/// and `end` are never written.
///
/// Throws [RomChecksumRefusal] when the table does not fit in [image], or
/// when any entry is malformed or overlaps the table: in that case nothing
/// is recomputed, because a partly corrected table would look deliberate.
ChecksumRecomputeResult recomputeChecksumTable(
  RomImage image,
  ChecksumTableLayout layout,
) {
  final report = verifyChecksumTable(image, layout);
  for (final entry in report.entries) {
    if (entry.status == ChecksumEntryStatus.malformedRange ||
        entry.status == ChecksumEntryStatus.overlapsTable) {
      throw RomChecksumRefusal(
        RomChecksumRefusalReason.entryNotComputable,
        entry,
      );
    }
  }
  final changed = <ChecksumEntryChange>[];
  Uint8List? bytes;
  for (final entry in report.entries) {
    final expected = entry.expectedValue;
    if (entry.status != ChecksumEntryStatus.mismatch || expected == null) {
      continue;
    }
    bytes ??= image.toBytes();
    ByteData.sublistView(bytes).setUint32(entry.valueAddress, expected);
    changed.add(
      ChecksumEntryChange._(
        index: entry.index,
        valueAddress: entry.valueAddress,
        oldValue: entry.storedValue,
        newValue: expected,
      ),
    );
  }
  return ChecksumRecomputeResult._(
    bytes == null ? image : RomImage.fromBytes(bytes),
    List.unmodifiable(changed),
  );
}
