import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/core/address_interval.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_checksum.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_image.dart';

// Upstream fixtures cited below, all read at
// firefighter-19/tuneforge@2c384000883c9ec84e8834e1973208faa2616b30:
//   [TF-unit]  crates/tuneforge-rom/src/checksum/subaru_classic.rs
//   [TF-integ] crates/tuneforge-rom/tests/checksum.rs
// The constant 0x5AA5A55A is `Settings.CHECK_TOTAL` in
// RomRaider/RomRaider@9ee89f863c653105c673c694216128b8a426c352,
// src/main/java/com/romraider/Settings.java:131.

AddressInterval _iv(int start, int end) =>
    AddressInterval.fromBounds(start, end);

/// Writes [value] as four big-endian bytes. Fixture construction only.
void _put32(Uint8List bytes, int offset, int value) {
  bytes[offset] = (value >> 24) & 0xFF;
  bytes[offset + 1] = (value >> 16) & 0xFF;
  bytes[offset + 2] = (value >> 8) & 0xFF;
  bytes[offset + 3] = value & 0xFF;
}

void _putEntry(Uint8List bytes, int address, int start, int end, int value) {
  _put32(bytes, address, start);
  _put32(bytes, address + 4, end);
  _put32(bytes, address + 8, value);
}

/// [length] zero bytes with big-endian [words] placed at the given offsets.
Uint8List _bytes(int length, Map<int, int> words) {
  final bytes = Uint8List(length);
  words.forEach((offset, word) => _put32(bytes, offset, word));
  return bytes;
}

ChecksumTableLayout _layout(int address, [int count = 1]) =>
    ChecksumTableLayout(tableAddress: address, entryCount: count);

/// Data words 1, 2, 3, 4, 5 at 0x00..0x13, one table entry at 0x20, 0x2C
/// bytes in total.
///   words 0x00..0x0B: 1 + 2 + 3         = 6   -> 0x5AA5A55A - 6  = 0x5AA5A554
///   words 0x00..0x0F: 1 + 2 + 3 + 4     = 10  -> 0x5AA5A55A - 10 = 0x5AA5A550
///   words 0x00..0x13: 1 + 2 + 3 + 4 + 5 = 15  -> 0x5AA5A55A - 15 = 0x5AA5A54B
ChecksumEntryReport _fiveWords(int start, int end, int stored) {
  final bytes = _bytes(0x2C, {0x00: 1, 0x04: 2, 0x08: 3, 0x0C: 4, 0x10: 5});
  _putEntry(bytes, 0x20, start, end, stored);
  return verifyChecksumTable(
    RomImage.fromBytes(bytes),
    _layout(0x20),
  ).entries.single;
}

Matcher _refused(RomChecksumRefusalReason reason) => throwsA(
  isA<RomChecksumRefusal>().having((e) => e.reason, 'reason', reason),
);

void main() {
  group('upstream vectors', () {
    test('tuneforge known sum: words 1,2,3,4 with end = last byte', () {
      // [TF-unit]:185-194 calculate_diff_known_sum: 16 bytes holding the
      // BE words 1, 2, 3, 4, start 0, end 15, expects CHECK_TOTAL - 10.
      // 0x5AA5A55A - 0x0A = 0x5AA5A550.
      final bytes = _bytes(0x1C, {0x00: 1, 0x04: 2, 0x08: 3, 0x0C: 4});
      _putEntry(bytes, 0x10, 0, 15, 0x5AA5A550);
      final entry = verifyChecksumTable(
        RomImage.fromBytes(bytes),
        _layout(0x10),
      ).entries.single;
      expect(entry.status, ChecksumEntryStatus.ok);
      expect(entry.expectedValue, 0x5AA5A550);
      expect(entry.endForm, ChecksumEndForm.lastByte);
      expect(entry.summedInterval, _iv(0, 16));
    });

    test('tuneforge integration fixture: end = one past the last byte', () {
      // [TF-integ]:26-49: 0x30 bytes, offsets 0..15 hold the BE u16 values
      // 1..8, entry at 0x10 with start 0x00, end 0x10. The upstream test
      // computes the value with its own code, so it is worked out here:
      //   words 0x00010002 + 0x00030004 = 0x00040006
      //         0x00040006 + 0x00050006 = 0x0009000C
      //         0x0009000C + 0x00070008 = 0x00100014
      //   0x5AA5A55A - 0x00100014 = 0x5A95A546
      final bytes = _bytes(0x30, {
        0x00: 0x00010002,
        0x04: 0x00030004,
        0x08: 0x00050006,
        0x0C: 0x00070008,
      });
      _putEntry(bytes, 0x10, 0x00, 0x10, 0x5A95A546);
      final report = verifyChecksumTable(
        RomImage.fromBytes(bytes),
        _layout(0x10),
      );
      final entry = report.entries.single;
      expect(entry.status, ChecksumEntryStatus.ok);
      expect(entry.expectedValue, 0x5A95A546);
      expect(entry.endForm, ChecksumEndForm.onePastLastByte);
      expect(entry.summedInterval, _iv(0, 16));
      expect(entry.entryAddress, 0x10);
      expect(entry.valueAddress, 0x18);
      expect(report.verdict, ChecksumTableVerdict.allActiveEntriesOk);
      expect(report.firstEntryDisabled, isFalse);
    });

    test('tuneforge wrap: 0xFFFFFFFF + 1 sums to zero', () {
      // [TF-unit]:197-201 calculate_diff_wraps_on_overflow: bytes
      // FF FF FF FF 00 00 00 01, start 0, end 7, expects CHECK_TOTAL.
      final bytes = _bytes(0x14, {0x00: 0xFFFFFFFF, 0x04: 0x00000001});
      _putEntry(bytes, 0x08, 0, 7, 0x5AA5A55A);
      final entry = verifyChecksumTable(
        RomImage.fromBytes(bytes),
        _layout(0x08),
      ).entries.single;
      // Not the disabled sentinel: `end` is 7, not 0.
      expect(entry.status, ChecksumEntryStatus.ok);
      expect(entry.expectedValue, 0x5AA5A55A);
    });
  });

  group('32-bit arithmetic', () {
    ChecksumEntryReport run(Map<int, int> words) {
      final bytes = _bytes(0x14, words);
      _putEntry(bytes, 0x08, 0, 8, 0);
      return verifyChecksumTable(
        RomImage.fromBytes(bytes),
        _layout(0x08),
      ).entries.single;
    }

    test('the sum wraps modulo 2^32', () {
      // 0x80000000 + 0x80000001 = 0x1_00000001 -> 0x00000001.
      // 0x5AA5A55A - 1 = 0x5AA5A559.
      final entry = run({0x00: 0x80000000, 0x04: 0x80000001});
      expect(entry.expectedValue, 0x5AA5A559);
      expect(entry.status, ChecksumEntryStatus.mismatch);
    });

    test('the subtraction wraps when the sum exceeds the target', () {
      // 0x5AA5A55B + 0 = 0x5AA5A55B.
      // 0x5AA5A55A - 0x5AA5A55B = -1 -> 0xFFFFFFFF.
      expect(run({0x00: 0x5AA5A55B}).expectedValue, 0xFFFFFFFF);
      // 0xFFFFFFFF + 0xFFFFFFFF = 0x1_FFFFFFFE -> 0xFFFFFFFE.
      // 0x5AA5A55A - 0xFFFFFFFE = 0x5AA5A55A + 2 = 0x5AA5A55C.
      expect(
        run({0x00: 0xFFFFFFFF, 0x04: 0xFFFFFFFF}).expectedValue,
        0x5AA5A55C,
      );
    });
  });

  group('range boundary', () {
    test('both spellings of end cover the same words', () {
      for (final end in [0x0F, 0x10]) {
        final entry = _fiveWords(0, end, 0x5AA5A550);
        expect(entry.status, ChecksumEntryStatus.ok, reason: 'end $end');
        expect(entry.summedInterval, _iv(0, 0x10));
      }
      expect(_fiveWords(0, 0x0F, 0).endForm, ChecksumEndForm.lastByte);
      expect(_fiveWords(0, 0x10, 0).endForm, ChecksumEndForm.onePastLastByte);
    });

    test('the word that starts at end is not summed', () {
      // If the word at 0x10 (value 5) were included the value would be
      // 0x5AA5A54B, and 0x5AA5A550 would be a mismatch.
      expect(_fiveWords(0, 0x10, 0x5AA5A550).status, ChecksumEntryStatus.ok);
      expect(
        _fiveWords(0, 0x10, 0x5AA5A54B).status,
        ChecksumEntryStatus.mismatch,
      );
    });

    test('the word that ends at a last-byte end is summed', () {
      // If the word at 0x0C (value 4) were dropped the value would be
      // 0x5AA5A554.
      expect(_fiveWords(0, 0x0F, 0x5AA5A550).status, ChecksumEntryStatus.ok);
      expect(
        _fiveWords(0, 0x0F, 0x5AA5A554).status,
        ChecksumEntryStatus.mismatch,
      );
    });

    test('one word either side moves the value', () {
      expect(_fiveWords(0, 0x0C, 0x5AA5A554).status, ChecksumEntryStatus.ok);
      expect(_fiveWords(0, 0x0B, 0x5AA5A554).status, ChecksumEntryStatus.ok);
      expect(_fiveWords(0, 0x14, 0x5AA5A54B).status, ChecksumEntryStatus.ok);
      expect(_fiveWords(0, 0x13, 0x5AA5A54B).status, ChecksumEntryStatus.ok);
    });

    test('words before start are not summed', () {
      // start 4, end 0x0C: words 2 + 3 = 5 -> 0x5AA5A55A - 5 = 0x5AA5A555.
      final entry = _fiveWords(4, 0x0C, 0x5AA5A555);
      expect(entry.status, ChecksumEntryStatus.ok);
      expect(entry.summedInterval, _iv(4, 0x0C));
    });

    test('an end the upstream tools read differently is refused', () {
      // end - start of 1 or 2 modulo 4: RomRaider and FastECU would sum the
      // word that straddles end, tuneforge would drop it.
      for (final end in [0x0D, 0x0E, 0x11, 0x12]) {
        final entry = _fiveWords(0, end, 0x5AA5A550);
        expect(
          entry.status,
          ChecksumEntryStatus.malformedRange,
          reason: 'end $end',
        );
        expect(entry.rangeDefect, ChecksumRangeDefect.endNotOnWordBoundary);
        expect(entry.expectedValue, isNull);
        expect(entry.summedInterval, isNull);
      }
    });

    test('a start that is not word aligned is refused', () {
      for (final start in [1, 2, 3]) {
        final entry = _fiveWords(start, start + 8, 0);
        expect(entry.status, ChecksumEntryStatus.malformedRange);
        expect(entry.rangeDefect, ChecksumRangeDefect.startNotWordAligned);
      }
    });
  });

  group('disabled and empty entries', () {
    test('exactly {0, 0, 0x5AA5A55A} is disabled', () {
      final entry = _fiveWords(0, 0, 0x5AA5A55A);
      expect(entry.status, ChecksumEntryStatus.disabled);
      expect(entry.expectedValue, isNull);
      expect(entry.rangeDefect, isNull);
    });

    test('{0, 0, other} is malformed, not disabled and not a mismatch', () {
      // [TF-integ]:104-123 treats {0, 0, 0xCAFEBABE} as disabled and valid;
      // RomRaider and FastECU would rewrite it. Neither reading is taken.
      for (final value in [0xCAFEBABE, 0x00000000]) {
        final entry = _fiveWords(0, 0, value);
        expect(entry.status, ChecksumEntryStatus.malformedRange);
        expect(entry.rangeDefect, ChecksumRangeDefect.emptyOrInverted);
      }
    });

    test('start equal to or above end is malformed', () {
      expect(
        _fiveWords(8, 8, 0x5AA5A55A).rangeDefect,
        ChecksumRangeDefect.emptyOrInverted,
      );
      expect(
        _fiveWords(8, 4, 0x5AA5A55A).rangeDefect,
        ChecksumRangeDefect.emptyOrInverted,
      );
    });

    test('an all-disabled table is reported as such, not as valid', () {
      final bytes = _bytes(0x30, {0x00: 0x12345678});
      for (final address in [0x0C, 0x18, 0x24]) {
        _putEntry(bytes, address, 0, 0, 0x5AA5A55A);
      }
      final image = RomImage.fromBytes(bytes);
      final report = verifyChecksumTable(image, _layout(0x0C, 3));
      expect(report.entries.map((entry) => entry.status), [
        ChecksumEntryStatus.disabled,
        ChecksumEntryStatus.disabled,
        ChecksumEntryStatus.disabled,
      ]);
      expect(report.verdict, ChecksumTableVerdict.allDisabled);
      expect(report.firstEntryDisabled, isTrue);

      final result = recomputeChecksumTable(image, _layout(0x0C, 3));
      expect(result.changed, isEmpty);
      expect(identical(result.image, image), isTrue);
    });

    test('a disabled first entry does not hide the entries after it', () {
      // Entry 1 covers word 0x00000007: 0x5AA5A55A - 7 = 0x5AA5A553.
      final bytes = _bytes(0x30, {0x00: 7});
      _putEntry(bytes, 0x0C, 0, 0, 0x5AA5A55A);
      _putEntry(bytes, 0x18, 0, 4, 0x11111111);
      final image = RomImage.fromBytes(bytes);
      final report = verifyChecksumTable(image, _layout(0x0C, 2));
      expect(report.firstEntryDisabled, isTrue);
      expect(report.entries[1].status, ChecksumEntryStatus.mismatch);
      expect(report.entries[1].expectedValue, 0x5AA5A553);
      expect(report.verdict, ChecksumTableVerdict.hasMismatch);

      final result = recomputeChecksumTable(image, _layout(0x0C, 2));
      expect(result.changed.map((change) => change.index), [1]);
      // The disabled entry is byte-for-byte what it was.
      expect(result.image.bytes.sublist(0x0C, 0x18), bytes.sublist(0x0C, 0x18));
      expect(result.image.readU32(0x20, Endian.big), 0x5AA5A553);
    });
  });

  group('multiple entries and recompute', () {
    // [TF-integ]:127-166 multiple_entries_in_one_fix_table: 0x40 bytes,
    // offsets 0..15 hold the BE u16 values 1..8, table of two entries at
    // 0x10: {0x00, 0x08, 0} and {0x08, 0x10, 0}.
    //   entry 0: 0x00010002 + 0x00030004 = 0x00040006
    //            0x5AA5A55A - 0x00040006 = 0x5AA1A554
    //   entry 1: 0x00050006 + 0x00070008 = 0x000C000E
    //            0x5AA5A55A - 0x000C000E = 0x5A99A54C
    Uint8List fixture() {
      final bytes = _bytes(0x40, {
        0x00: 0x00010002,
        0x04: 0x00030004,
        0x08: 0x00050006,
        0x0C: 0x00070008,
      });
      _putEntry(bytes, 0x10, 0x00, 0x08, 0);
      _putEntry(bytes, 0x1C, 0x08, 0x10, 0);
      return bytes;
    }

    test('each entry is checked against its own range', () {
      final report = verifyChecksumTable(
        RomImage.fromBytes(fixture()),
        _layout(0x10, 2),
      );
      expect(report.entries.map((entry) => entry.status), [
        ChecksumEntryStatus.mismatch,
        ChecksumEntryStatus.mismatch,
      ]);
      expect(report.entries.map((entry) => entry.expectedValue), [
        0x5AA1A554,
        0x5A99A54C,
      ]);
      expect(report.entries.map((entry) => entry.index), [0, 1]);
      expect(report.verdict, ChecksumTableVerdict.hasMismatch);
    });

    test('recompute writes exactly the value fields', () {
      final original = fixture();
      final image = RomImage.fromBytes(original);
      final result = recomputeChecksumTable(image, _layout(0x10, 2));

      expect(result.changed, hasLength(2));
      expect(result.changed[0].index, 0);
      expect(result.changed[0].valueAddress, 0x18);
      expect(result.changed[0].oldValue, 0);
      expect(result.changed[0].newValue, 0x5AA1A554);
      expect(result.changed[1].index, 1);
      expect(result.changed[1].valueAddress, 0x24);
      expect(result.changed[1].newValue, 0x5A99A54C);

      // The whole expected image, typed by hand: the fixture with the two
      // value fields filled in and nothing else touched.
      final expected = Uint8List.fromList(original);
      expected.setRange(0x18, 0x1C, [0x5A, 0xA1, 0xA5, 0x54]);
      expected.setRange(0x24, 0x28, [0x5A, 0x99, 0xA5, 0x4C]);
      expect(result.image.bytes, expected);

      // The input image is immutable.
      expect(image.bytes, original);
      expect(
        verifyChecksumTable(result.image, _layout(0x10, 2)).verdict,
        ChecksumTableVerdict.allActiveEntriesOk,
      );
    });

    test('recompute is idempotent', () {
      final once = recomputeChecksumTable(
        RomImage.fromBytes(fixture()),
        _layout(0x10, 2),
      );
      final twice = recomputeChecksumTable(once.image, _layout(0x10, 2));
      expect(twice.changed, isEmpty);
      expect(identical(twice.image, once.image), isTrue);
    });

    test('only the entries that were wrong are listed as changed', () {
      final bytes = fixture();
      _put32(bytes, 0x18, 0x5AA1A554);
      final result = recomputeChecksumTable(
        RomImage.fromBytes(bytes),
        _layout(0x10, 2),
      );
      expect(result.changed.map((change) => change.index), [1]);
    });

    test('a corrupted data byte is detected and attributed', () {
      // [TF-integ]:68-79 verify_detects_edit_without_fix writes 0xFF over
      // byte 0. Word 0 becomes 0xFF010002, so for entry 0:
      //   0xFF010002 + 0x00030004 = 0xFF040006
      //   0x5AA5A55A - 0xFF040006 = 0x5AA5A55A + 0x00FBFFFA = 0x5BA1A554
      final bytes = fixture();
      _put32(bytes, 0x18, 0x5AA1A554);
      _put32(bytes, 0x24, 0x5A99A54C);
      final clean = RomImage.fromBytes(bytes);
      expect(
        verifyChecksumTable(clean, _layout(0x10, 2)).verdict,
        ChecksumTableVerdict.allActiveEntriesOk,
      );

      bytes[0] = 0xFF;
      final report = verifyChecksumTable(
        RomImage.fromBytes(bytes),
        _layout(0x10, 2),
      );
      expect(report.entries[0].status, ChecksumEntryStatus.mismatch);
      expect(report.entries[0].storedValue, 0x5AA1A554);
      expect(report.entries[0].expectedValue, 0x5BA1A554);
      // The other entry does not cover byte 0.
      expect(report.entries[1].status, ChecksumEntryStatus.ok);
      expect(report.verdict, ChecksumTableVerdict.hasMismatch);
    });

    test('a corrupted byte in the last summed word is detected', () {
      final bytes = fixture();
      _put32(bytes, 0x18, 0x5AA1A554);
      _put32(bytes, 0x24, 0x5A99A54C);
      bytes[0x0F] ^= 0x01;
      final report = verifyChecksumTable(
        RomImage.fromBytes(bytes),
        _layout(0x10, 2),
      );
      expect(report.entries[0].status, ChecksumEntryStatus.ok);
      expect(report.entries[1].status, ChecksumEntryStatus.mismatch);
    });
  });

  group('refusals', () {
    test('an unusable layout is refused at construction', () {
      expect(() => _layout(-4), _refused(.invalidLayout));
      expect(() => _layout(0x12), _refused(.invalidLayout));
      expect(() => _layout(0x10, 0), _refused(.invalidLayout));
      expect(() => _layout(0x10, 65), _refused(.invalidLayout));
      expect(() => _layout(0xFFFFFFFC, 1), _refused(.invalidLayout));
      expect(_layout(0x10, 64).interval, _iv(0x10, 0x10 + 64 * 12));
    });

    test('a table that does not fit the image is refused', () {
      // 0x1C bytes: one entry at 0x10 ends exactly at the end.
      final image = RomImage.fromBytes(Uint8List(0x1C));
      expect(verifyChecksumTable(image, _layout(0x10)).entries, hasLength(1));
      expect(
        () => verifyChecksumTable(image, _layout(0x10, 2)),
        _refused(.tableOutOfBounds),
      );
      expect(
        () => verifyChecksumTable(image, _layout(0x14)),
        _refused(.tableOutOfBounds),
      );
      expect(
        () => recomputeChecksumTable(image, _layout(0x10, 2)),
        _refused(.tableOutOfBounds),
      );
    });

    // 0x30 bytes, one entry at 0x10: the table occupies [0x10, 0x1C).
    ChecksumEntryReport around(int start, int end) {
      final bytes = Uint8List(0x30);
      _putEntry(bytes, 0x10, start, end, 0);
      return verifyChecksumTable(
        RomImage.fromBytes(bytes),
        _layout(0x10),
      ).entries.single;
    }

    test('a range may end at the image end but not past it', () {
      expect(around(0x1C, 0x30).status, ChecksumEntryStatus.mismatch);
      expect(around(0x1C, 0x2F).status, ChecksumEntryStatus.mismatch);
      for (final end in [0x34, 0x33, 0xFFFFFFFF, 0xFFFFFFFC]) {
        final entry = around(0x1C, end);
        expect(
          entry.status,
          ChecksumEntryStatus.malformedRange,
          reason: 'end $end',
        );
        expect(entry.rangeDefect, ChecksumRangeDefect.outOfBounds);
      }
    });

    test('a range may touch the table but not include any of it', () {
      // Ends where the table starts, in both spellings.
      expect(around(0x00, 0x10).status, ChecksumEntryStatus.mismatch);
      expect(around(0x00, 0x0F).status, ChecksumEntryStatus.mismatch);
      // Starts where the table ends.
      expect(around(0x1C, 0x20).status, ChecksumEntryStatus.mismatch);
      // One word into the table from either side, and the whole image.
      for (final (start, end) in [
        (0x00, 0x14),
        (0x00, 0x13),
        (0x18, 0x20),
        (0x10, 0x1C),
        (0x00, 0x30),
      ]) {
        final entry = around(start, end);
        expect(
          entry.status,
          ChecksumEntryStatus.overlapsTable,
          reason: '$start..$end',
        );
        expect(entry.expectedValue, isNull);
      }
    });

    test('recompute refuses the whole table when one entry is unusable', () {
      // Entry 0 is a plain mismatch (word 7, value 0); entry 1 is unusable.
      Uint8List table(int start, int end) {
        final bytes = _bytes(0x40, {0x00: 7});
        _putEntry(bytes, 0x10, 0x00, 0x04, 0);
        _putEntry(bytes, 0x1C, start, end, 0);
        return bytes;
      }

      for (final (start, end, status) in [
        (0x00, 0x00, ChecksumEntryStatus.malformedRange),
        (0x00, 0x06, ChecksumEntryStatus.malformedRange),
        (0x28, 0x44, ChecksumEntryStatus.malformedRange),
        (0x00, 0x14, ChecksumEntryStatus.overlapsTable),
      ]) {
        final image = RomImage.fromBytes(table(start, end));
        expect(
          verifyChecksumTable(image, _layout(0x10, 2)).verdict,
          ChecksumTableVerdict.hasUncomputableEntry,
        );
        expect(
          () => recomputeChecksumTable(image, _layout(0x10, 2)),
          throwsA(
            isA<RomChecksumRefusal>()
                .having(
                  (e) => e.reason,
                  'reason',
                  RomChecksumRefusalReason.entryNotComputable,
                )
                .having((e) => e.entry?.index, 'entry index', 1)
                .having((e) => e.entry?.status, 'entry status', status),
          ),
          reason: '$start..$end',
        );
      }

      // The same table with a usable second entry is recomputed.
      final usable = RomImage.fromBytes(table(0x00, 0x04));
      expect(
        recomputeChecksumTable(usable, _layout(0x10, 2)).changed,
        hasLength(2),
      );
    });
  });

  group('the layout always comes from the caller', () {
    test('the verdict follows the stated layout, not the bytes', () {
      // A valid one-entry table sits at 0x10 ([TF-integ] fixture). Asked
      // about 0x20, where there are only zeros, the code must not go and
      // find the real one.
      final bytes = _bytes(0x30, {
        0x00: 0x00010002,
        0x04: 0x00030004,
        0x08: 0x00050006,
        0x0C: 0x00070008,
      });
      _putEntry(bytes, 0x10, 0x00, 0x10, 0x5A95A546);
      final image = RomImage.fromBytes(bytes);
      expect(
        verifyChecksumTable(image, _layout(0x10)).verdict,
        ChecksumTableVerdict.allActiveEntriesOk,
      );
      final elsewhere = verifyChecksumTable(image, _layout(0x20));
      expect(elsewhere.verdict, ChecksumTableVerdict.hasUncomputableEntry);
      expect(elsewhere.entries.single.entryAddress, 0x20);
      expect(
        () => recomputeChecksumTable(image, _layout(0x20)),
        _refused(.entryNotComputable),
      );
    });

    test('every public function takes the layout as a required argument', () {
      final source = File('lib/ecu_studio/rom/image/rom_checksum.dart')
          .readAsStringSync();
      final code = source
          .split('\n')
          .where((line) => !line.trimLeft().startsWith('//'))
          .join('\n');

      // Top-level functions: a declaration that starts in column 0 and
      // whose parameter list closes on a line starting with `)`.
      final functions = RegExp(
        r'^[A-Za-z][\w<>?, ]* (\w+)\(([^)]*)\)',
        multiLine: true,
      ).allMatches(code).toList();
      final public = {
        for (final match in functions)
          if (!match.group(1)!.startsWith('_'))
            match.group(1)!: match.group(2)!,
      };
      expect(public.keys.toSet(), {
        'verifyChecksumTable',
        'recomputeChecksumTable',
      });
      for (final entry in public.entries) {
        final parameters = entry.value;
        expect(
          parameters,
          contains('ChecksumTableLayout layout'),
          reason: entry.key,
        );
        // No optional or named section a layout could hide in.
        expect(parameters, isNot(contains('[')), reason: entry.key);
        expect(parameters, isNot(contains('{')), reason: entry.key);
      }

      expect(code, isNot(contains('ChecksumTableLayout?')));
      expect(
        code,
        contains(
          'ChecksumTableLayout({required this.tableAddress, '
          'required this.entryCount})',
        ),
      );
      // Nothing that looks for a table, and no way to read a file name.
      expect(
        RegExp(
          r'\w*(find|locate|scan|detect|guess|search)\w*\s*\(',
          caseSensitive: false,
        ).hasMatch(code),
        isFalse,
      );
      expect(code, isNot(contains('dart:io')));
    });
  });
}
