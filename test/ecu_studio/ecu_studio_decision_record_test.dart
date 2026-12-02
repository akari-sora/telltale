import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Pins the statements of the ECU Studio ADR and source ledger that other
/// work relies on, so they cannot be reworded into a stronger claim without a
/// failing test.
void main() {
  late String adr;
  late String ledger;

  setUpAll(() {
    final adrFile = File('docs/architecture/ecu-studio-decision.md');
    final ledgerFile = File('docs/ecu-studio/source-ledger.md');
    expect(adrFile.existsSync(), isTrue);
    expect(ledgerFile.existsSync(), isTrue);
    adr = adrFile.readAsStringSync();
    ledger = ledgerFile.readAsStringSync();
  });

  group('ECU Studio decision record', () {
    test('adopts software development and no live programming', () {
      expect(
        adr,
        contains(
          'Accepted for software development. No live ECU programming '
          'capability is adopted.',
        ),
      );
      expect(adr, contains('[#135]'));
      expect(adr, contains('[#136]'));
      expect(
        adr,
        contains('**The only backend in this repository is a simulated ECU.**'),
      );
    });

    test('never states that live programming or flashing is adopted', () {
      final overclaim = RegExp(
        r'live (ECU )?(programming|flashing)[^.\n]*\bis (now )?'
        r'(adopted|enabled|supported|qualified)\b',
        caseSensitive: false,
      );
      // The one sentence that mentions adoption is the refusal itself. It is
      // removed before the scan so the scan cannot be satisfied by it.
      const refusal = 'No live ECU programming capability is adopted';
      expect(refusal.allMatches(adr).length, 1);
      expect(overclaim.hasMatch(adr.replaceAll(refusal, '')), isFalse);
      // The guard itself fires on the wording it exists to stop.
      expect(overclaim.hasMatch('Live flashing is now enabled.'), isTrue);
      expect(
        overclaim.hasMatch('live ECU programming capability is adopted'),
        isTrue,
      );
    });

    test('marks unmeasured performance as NOT MEASURED', () {
      // Platform-channel cost for each of the three layouts, plus the two
      // research figures (logging rate, flash duration).
      expect('NOT MEASURED'.allMatches(adr).length, greaterThanOrEqualTo(5));
      expect(adr, contains('| 100 Hz logging, 45-52 s flash.'));
      expect(
        adr,
        contains(
          'No adapter, ECU or vehicle was connected while this record was '
          'written.',
        ),
      );
    });

    test('keeps OpenPort out of the ELM path and lib/obd unchanged', () {
      expect(
        adr,
        contains(
          '**Rejected: adding OpenPort as an `ObdTransport` under '
          '`Elm327Client`.**',
        ),
      );
      expect(adr, contains('Nothing under `lib/obd/` is changed.'));
      expect(adr, contains('### 2.4 The link is not a raw-transmit console'));
    });

    test('names what is deliberately not implemented', () {
      expect(adr, contains('the security-access exchange'));
      expect(adr, contains('the erase, write and verify wire sequences'));
      expect(adr, contains('a readback of flash memory from a real ECU'));
    });
  });

  group('ECU Studio source ledger', () {
    test('pins every source to a full commit id', () {
      // Hand-typed from the review: the repositories cloned on 2026-12-02.
      const pinned = {
        'bisak/openport-j2534': '343fc1b56691c7a28d098c065386459676ab68a0',
        'roffe/libj2534_openport2': 'c3afa71636e0d3694d0e2387ed050a48eefd4e49',
        'miikasyvanen/FastECU': '7361fafc6583ed0772b2c8e5b3a10bcbad09d590',
        'RomRaider/RomRaider': '9ee89f863c653105c673c694216128b8a426c352',
        'firefighter-19/tuneforge': '2c384000883c9ec84e8834e1973208faa2616b30',
        'mik3y/usb-serial-for-android':
            '18be5076eac9609e05fc6f8eb8364c4c97a34695',
        'MCU-Innovations/opta-j2534-rs':
            '97745698a8acafd055288a842c07b5b15ab0709f',
        'dschultzca/j2534': '678252bbd0492f48df5e2d94e89cb5485b76d02f',
        'TD-D/SubaruDefs': 'c6f66c952aad2ce1884baa7f4d454acca8713feb',
        'callistoprime/brz-defs': '9652a58f1dddbaac167f50dece7b5f5fb1af1d09',
      };
      for (final entry in pinned.entries) {
        final row = ledger
            .split('\n')
            .where((line) => line.contains('[${entry.key}]'))
            .toList();
        expect(row, hasLength(1), reason: 'one row for ${entry.key}');
        expect(row.single, contains(entry.value), reason: entry.key);
      }
    });

    test('unlicensed sources are excluded, never adopted', () {
      for (final repo in const [
        'MCU-Innovations/opta-j2534-rs',
        'dschultzca/j2534',
        'TD-D/SubaruDefs',
        'callistoprime/brz-defs',
      ]) {
        final row =
            ledger.split('\n').singleWhere((line) => line.contains('[$repo]'));
        expect(row, contains('| excluded |'), reason: repo);
        expect(row, isNot(contains('| adopted')), reason: repo);
      }
    });

    test('records that nothing was measured on project hardware', () {
      expect(
        ledger,
        contains(
          "Nothing below was measured on Telltale's own hardware: no adapter, "
          'ECU or vehicle was connected.',
        ),
      );
      expect(ledger, contains('Recovery after an interrupted write.'));
      expect(ledger, contains('not established. Blocks direct flashing (#144)'));
    });

    test('states the legal section is not legal advice and was not read '
        'line by line', () {
      expect(ledger, contains('Not legal advice.'));
      expect(ledger, contains('were **not** read line by line'));
    });
  });
}
