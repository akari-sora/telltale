import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/core/licenses/ecu_studio_licenses.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Hand-typed from the source ledger: every adopted source with its commit.
  const adopted = {
    'https://github.com/bisak/openport-j2534':
        '343fc1b56691c7a28d098c065386459676ab68a0',
    'https://github.com/miikasyvanen/FastECU':
        '7361fafc6583ed0772b2c8e5b3a10bcbad09d590',
    'https://github.com/RomRaider/RomRaider':
        '9ee89f863c653105c673c694216128b8a426c352',
    'https://github.com/firefighter-19/tuneforge':
        '2c384000883c9ec84e8834e1973208faa2616b30',
  };

  test('bundles every adopted source, its commit and the GPL text', () async {
    final text = await loadEcuStudioLicenseText();
    expect(text, contains('ECU Studio third-party notices'));
    for (final entry in adopted.entries) {
      expect(text, contains(entry.key));
      expect(text, contains(entry.value), reason: entry.key);
    }
    expect(text, contains('Copyright 2026 Biser Atanasov'));
    expect(text, contains('GNU GENERAL PUBLIC LICENSE'));
    expect(text, contains('Version 3, 29 June 2007'));
  });

  test('the notices and the ledger name the same adopted sources', () {
    final ledger = File('docs/ecu-studio/source-ledger.md').readAsStringSync();
    final adoptedRows = ledger
        .split('\n')
        .where((line) => RegExp(r'^\| S-\d+ ').hasMatch(line))
        .where((line) => line.contains('| adopted'))
        .toList();
    expect(adoptedRows, hasLength(adopted.length));
    for (final url in adopted.keys) {
      expect(
        adoptedRows.where((row) => row.contains('($url)')),
        hasLength(1),
        reason: url,
      );
    }
  });

  test('registers one licence page entry, once', () async {
    registerEcuStudioLicenses();
    registerEcuStudioLicenses();
    final entries = await LicenseRegistry.licenses
        .where((entry) => entry.packages.contains('Telltale ECU Studio sources'))
        .toList();
    expect(entries, hasLength(1));
  });
}
