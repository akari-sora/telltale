library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/core/address_interval.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_profile_registry.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_checksum.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_image.dart';

import '../workspace/support/workspace_fixtures.dart'
    show fixtureProfile, romRaiderDefinition;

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
    ChecksumTableLayout(
      tableAddress: address,
      entryCount: count,
      convention: const TuneforgeChecksumConvention(),
    );

// The hand-built images used for writes have ID 00 at 0x0A. Their matched
// RomRaider definition declares all 12 bytes of each slot.
ChecksumTableLayout _bound(RomImage baseline, int address, [int slots = 1]) {
  final profile = fixtureProfile(
    totalSize: baseline.length,
    regions: [
      {
        'interval': {'start': 0, 'length': baseline.length},
        'kind': 'calibration_and_code',
      },
    ],
  );
  final registry = EcuProfileRegistry.fromJsonStrings([
    jsonEncode(profile.toJson()),
  ]);
  final definition = romRaiderDefinition(
    romId: '<internalidaddress>A</internalidaddress><internalidstring>0x00</internalidstring>',
    tables:
        '<table name="Checksum Fix" type="2D" storagetype="uint8" '
        'storageaddress="${address.toRadixString(16)}" sizey="${slots * 12}"/>',
  );
  return ChecksumTableLayout.fromMatchedDefinition(
    baseline: baseline,
    definition: definition,
    profile: registry.profiles.single,
    registry: registry,
  );
}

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
  test(
    'round 2 R2 N1 a caller offset cannot rewrite the valid shifted checksum',
    () {
      final bytes = _bytes(64, {4: 1, 8: 1, 12: 1, 16: 1});
      _putEntry(bytes, 32, 4, 10, 0x5AA5A558);
      final baseline = RomImage.fromBytes(bytes);
      _put32(bytes, 4, 3);
      final edited = RomImage.fromBytes(bytes);
      ChecksumTableLayout at(int offset) => ChecksumTableLayout(
        tableAddress: 32,
        entryCount: 1,
        convention: FastEcuChecksumConvention(offset: offset),
      );
      expect(
        verifyChecksumTable(baseline, at(0)).verdict,
        ChecksumTableVerdict.allActiveEntriesOk,
      );
      expect(
        verifyChecksumTable(edited, at(8)).verdict,
        ChecksumTableVerdict.allActiveEntriesOk,
      );
      expect(
        verifyChecksumTable(edited, at(0)).entries.single.expectedValue,
        0x5AA5A556,
      );
      expect(
        () => recomputeChecksumTable(edited, at(0), baseline: baseline),
        _refused(RomChecksumRefusalReason.layoutUnconfirmed),
      );
      expect(edited.readU32(40, Endian.big), 0x5AA5A558);
    },
  );
  test('round 2 N3 a skipped active checksum is explicit even alongside a verified slot', () {
    final bytes = _bytes(64, {4: 2});
    _putEntry(bytes, 32, 4, 8, 0x5AA5A55A);
    _putEntry(bytes, 44, 4, 8, 0x5AA5A558);
    for (final count in [1, 2]) {
      final result = verifyChecksumTable(
        RomImage.fromBytes(bytes),
        ChecksumTableLayout(
          tableAddress: 32,
          entryCount: count,
          convention: const FastEcuChecksumConvention(offset: 0),
        ),
      );
      expect(result.entries.first.status, ChecksumEntryStatus.skipped);
      expect(result.entries.first.summedInterval, isNull);
      expect(result.verdict, ChecksumTableVerdict.hasUncomputableEntry);
    }
  });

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
      expect(entry.endForm, ChecksumEndForm.lastByte);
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
      expect(_fiveWords(0, 0x10, 0).endForm, ChecksumEndForm.lastByte);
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

    test('a partial end word is dropped by tuneforge', () {
      for (final end in [0x0D, 0x0E]) {
        expect(_fiveWords(0, end, 0x5AA5A554).summedInterval, _iv(0, 12));
        expect(_fiveWords(0, end, 0x5AA5A554).status, ChecksumEntryStatus.ok);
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

    test('tuneforge ignores every zero pair, even a nonstandard value', () {
      expect(_fiveWords(0, 0, 0xCAFEBABE).status, ChecksumEntryStatus.disabled);
      expect(_fiveWords(8, 8, 0x5AA5A55A).status, ChecksumEntryStatus.skipped);
      expect(
        _fiveWords(8, 4, 0).rangeDefect,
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

      expect(
        () => recomputeChecksumTable(image, _layout(0x0C, 3), baseline: image),
        _refused(.layoutUnconfirmed),
      );
      expect(
        () =>
            recomputeChecksumTable(image, _bound(image, 0x0C), baseline: image),
        _refused(.baselineNotConsistent),
      );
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

      expect(
        () => recomputeChecksumTable(image, _layout(0x0C, 2), baseline: image),
        _refused(.layoutUnconfirmed),
      );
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

    test('recompute writes only value words invalidated by an edit', () {
      final original = fixture();
      _put32(original, 0x18, 0x5AA1A554);
      _put32(original, 0x24, 0x5A99A54C);
      final clean = RomImage.fromBytes(original);
      final edited = Uint8List.fromList(original)..[0] = 0xFF;
      final image = RomImage.fromBytes(edited);
      final layout = _bound(clean, 0x10, 2);
      final result = recomputeChecksumTable(image, layout, baseline: clean);
      expect(result.changed, hasLength(1));
      final change = result.changed.single;
      expect(
        [change.index, change.valueAddress, change.oldValue, change.newValue],
        [0, 0x18, 0x5AA1A554, 0x5BA1A554],
      );
      final expected = Uint8List.fromList(edited)
        ..setAll(0x18, [0x5B, 0xA1, 0xA5, 0x54]);
      expect(result.image.bytes, expected);
      expect(image.bytes, edited);
      expect(
        () => recomputeChecksumTable(
          result.image,
          layout,
          baseline: result.image,
        ),
        _refused(.layoutUnconfirmed),
      );
      // Copying the fields does not copy the matched documents' binding.
      final copy = ChecksumTableLayout(
        tableAddress: layout.tableAddress,
        entryCount: layout.entryCount,
        convention: layout.convention,
      );
      expect(
        () => recomputeChecksumTable(image, copy, baseline: clean),
        _refused(.layoutUnconfirmed),
      );
      final again = recomputeChecksumTable(
        result.image,
        _bound(result.image, 0x10, 2),
        baseline: result.image,
      );
      expect(again.changed, isEmpty);
      expect(again.image, same(result.image));
    });

    test(
      'already wrong, changed table and unequal lengths refuse recomputation',
      () {
        final bad = RomImage.fromBytes(fixture());
        final layout = _bound(bad, 0x10, 2);
        expect(
          () => recomputeChecksumTable(bad, layout, baseline: bad),
          _refused(.baselineNotConsistent),
        );
        expect(
          () => recomputeChecksumTable(
            RomImage.fromBytes(fixture()..[0x18] = 1),
            layout,
            baseline: bad,
          ),
          _refused(.tableChangedByEdit),
        );
        expect(
          () => recomputeChecksumTable(
            RomImage.fromBytes([1]),
            layout,
            baseline: bad,
          ),
          _refused(.baselineLengthMismatch),
        );
      },
    );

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
      expect(() => _bound(image, 0x10, 2), _refused(.tableOutOfBounds));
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
      expect(around(0x1C, 0x30).rangeDefect, ChecksumRangeDefect.outOfBounds);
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
        (0x00, 0x2F),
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
        (0x30, 0x0F, ChecksumEntryStatus.malformedRange),
        (0x01, 0x06, ChecksumEntryStatus.malformedRange),
        (0x28, 0x44, ChecksumEntryStatus.malformedRange),
        (0x00, 0x14, ChecksumEntryStatus.overlapsTable),
      ]) {
        final image = RomImage.fromBytes(table(start, end));
        expect(
          verifyChecksumTable(image, _layout(0x10, 2)).verdict,
          ChecksumTableVerdict.hasUncomputableEntry,
        );
        expect(
          () => recomputeChecksumTable(
            image,
            _bound(image, 0x10, 2),
            baseline: image,
          ),
          throwsA(
            isA<RomChecksumRefusal>()
                .having(
                  (e) => e.reason,
                  'reason',
                  RomChecksumRefusalReason.entryNotComputable,
                )
                .having((e) => e.entry?.index, 'entry index', 1)
                .having(
                  (e) => e.entry?.status,
                  'entry status',
                  start > end ? ChecksumEntryStatus.skipped : status,
                ),
          ),
          reason: '$start..$end',
        );
      }
    });
  });

  group('inspection with a caller-provided layout', () {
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
      expect(elsewhere.verdict, ChecksumTableVerdict.allDisabled);
      expect(elsewhere.entries.single.entryAddress, 0x20);
      expect(
        () => recomputeChecksumTable(image, _layout(0x20), baseline: image),
        _refused(.layoutUnconfirmed),
      );
    });
  });

  group('declared upstream conventions', () {
    const rr = RomRaiderChecksumConvention(ramOffset: 0);
    const fast = FastEcuChecksumConvention(offset: 0);
    const tf = TuneforgeChecksumConvention();
    ChecksumTableLayout layout(
      ChecksumConvention rule, {
      int address = 32,
      int count = 1,
    }) => ChecksumTableLayout(
      tableAddress: address,
      entryCount: count,
      convention: rule,
    );
    test('RomRaider translates the table and ranges; FastECU translates only ranges', () {
      // First physical word at 4 is 2; next word is 3. End +5 takes both.
      final bytes = _bytes(64, {4: 2, 8: 3});
      _putEntry(bytes, 32, 0x104, 0x109, 0x5AA5A555);
      final image = RomImage.fromBytes(bytes);
      for (final l in [
        layout(
          const RomRaiderChecksumConvention(ramOffset: 256),
          address: 0x120,
        ),
        layout(const FastEcuChecksumConvention(offset: -256)),
      ]) {
        expect(l.interval, _iv(32, 44));
        final entry = verifyChecksumTable(image, l).entries.single;
        expect(entry.status, ChecksumEntryStatus.ok);
        expect(entry.summedInterval, _iv(4, 12));
      }
    });
    test('disabled first slot ends RomRaider and FastECU verification', () {
      final bytes = _bytes(64, {4: 2});
      _putEntry(bytes, 32, 0, 0, 0x5AA5A55A);
      _putEntry(bytes, 44, 4, 8, 1);
      for (final convention in [rr, fast]) {
        final l = layout(convention, count: 2);
        final image = RomImage.fromBytes(bytes);
        expect(verifyChecksumTable(image, l).entries.map((e) => e.status), [
          ChecksumEntryStatus.disabled,
          ChecksumEntryStatus.notEvaluated,
        ]);
        expect(
          () => recomputeChecksumTable(image, l, baseline: image),
          _refused(.layoutUnconfirmed),
        );
      }
    });
    test('a FastECU K slot stays intact even when the summed bytes change', () {
      final bytes = _bytes(64, {4: 2});
      _putEntry(bytes, 32, 4, 8, 0x5AA5A55A);
      final original = RomImage.fromBytes(bytes);
      final edited = RomImage.fromBytes(bytes..[7] = 5);
      expect(
        () => recomputeChecksumTable(edited, layout(fast), baseline: original),
        _refused(.layoutUnconfirmed),
      );
      expect(
        () => recomputeChecksumTable(
          edited,
          _bound(original, 32),
          baseline: original,
        ),
        _refused(.baselineNotConsistent),
      );
    });
    test('FastECU clears its offset after a zero pair; RomRaider restores it per slot', () {
      final bytes = _bytes(80, {4: 2, 8: 3});
      _putEntry(bytes, 32, 0x104, 0x108, 0x5AA5A558);
      _putEntry(bytes, 44, 0, 0, 0x5AA5A55A);
      _putEntry(bytes, 56, 8, 12, 0x5AA5A557);
      final image = RomImage.fromBytes(bytes);
      final fe = verifyChecksumTable(
        image,
        layout(const FastEcuChecksumConvention(offset: -256), count: 3),
      );
      expect(fe.entries.last.summedInterval, _iv(8, 12));
      expect(fe.verdict, ChecksumTableVerdict.allActiveEntriesOk);
      final r = verifyChecksumTable(
        image,
        layout(
          const RomRaiderChecksumConvention(ramOffset: 256),
          address: 0x120,
          count: 3,
        ),
      );
      expect(r.entries.last.rangeDefect, ChecksumRangeDefect.outOfBounds);
    });
    test('another convention explaining a partial end or skipped slot refuses rewriting', () {
      final bytes = _bytes(64, {4: 2, 8: 3});
      _putEntry(bytes, 32, 4, 9, 0x5AA5A558); // TF sums 2; RR sums 2+3.
      final image = RomImage.fromBytes(bytes);
      expect(
        verifyChecksumTable(image, layout(tf)).entries.single.expectedValue,
        0x5AA5A558,
      );
      expect(
        verifyChecksumTable(image, layout(rr)).entries.single.expectedValue,
        0x5AA5A555,
      );
      expect(
        () => recomputeChecksumTable(image, _bound(image, 32), baseline: image),
        _refused(.conventionMismatch),
      );
      _putEntry(bytes, 32, 0, 0, 0xCAFEBABE);
      final skipped = RomImage.fromBytes(bytes);
      expect(
        () => recomputeChecksumTable(
          skipped,
          _bound(skipped, 32),
          baseline: skipped,
        ),
        _refused(.entryNotComputable),
      );
    });
  });
}
