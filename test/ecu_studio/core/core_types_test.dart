library;

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/diagnostics/availability.dart';
import 'package:torque_obd/ecu_studio/core/address_interval.dart';
import 'package:torque_obd/ecu_studio/core/content_hash.dart';
import 'package:torque_obd/ecu_studio/core/ecu_operation.dart';

AddressInterval _iv(int start, int end) =>
    AddressInterval.fromBounds(start, end);

void main() {
  group('AddressInterval', () {
    test('rejects empty, negative and out-of-range intervals', () {
      expect(() => AddressInterval(start: 0, length: 0), throwsArgumentError);
      expect(() => AddressInterval(start: -1, length: 1), throwsArgumentError);
      expect(() => AddressInterval(start: 0, length: -4), throwsArgumentError);
      expect(
        () => AddressInterval(start: 0xFFFFFFFF, length: 2),
        throwsArgumentError,
      );
      // The last byte of the address space is addressable.
      expect(AddressInterval(start: 0xFFFFFFFF, length: 1).end, 0x100000000);
    });

    test('rejects signed overflow before interval arithmetic', () {
      expect(
        () => AddressInterval(start: 1, length: 0x7fffffffffffffff),
        throwsArgumentError,
      );
      expect(
        () => AddressInterval.fromBounds(1, -0x7fffffffffffffff - 1),
        throwsArgumentError,
      );
      expect(
        () => AddressInterval.fromJson({
          'start': 1,
          'length': 0x7fffffffffffffff,
        }),
        throwsFormatException,
      );
      expect(AddressInterval.fromBounds(0, 0x100000000).length, 0x100000000);
    });

    test('end is exclusive', () {
      final interval = _iv(0x8000, 0x8004);
      expect(interval.contains(0x7FFF), isFalse);
      expect(interval.contains(0x8000), isTrue);
      expect(interval.contains(0x8003), isTrue);
      expect(interval.contains(0x8004), isFalse);
    });

    test('touching intervals do not overlap but do merge', () {
      final a = _iv(0, 16);
      final b = _iv(16, 32);
      expect(a.overlaps(b), isFalse);
      expect(a.intersection(b), isNull);
      expect(AddressInterval.normalise([b, a]), [_iv(0, 32)]);
    });

    test('normalise sorts and merges overlaps, keeps real gaps', () {
      final merged = AddressInterval.normalise([
        _iv(40, 50),
        _iv(0, 10),
        _iv(5, 20),
        _iv(45, 47),
      ]);
      expect(merged, [_iv(0, 20), _iv(40, 50)]);
      expect(AddressInterval.totalLength([_iv(0, 10), _iv(5, 20)]), 20);
    });

    test('gaps reports exactly the uncovered parts of the whole', () {
      // Hand-worked: whole [0,100), covered [10,20) and [20,30) and [90,120).
      final gaps = AddressInterval.gaps(_iv(0, 100), [
        _iv(20, 30),
        _iv(10, 20),
        _iv(90, 120),
      ]);
      expect(gaps, [_iv(0, 10), _iv(30, 90)]);
      expect(AddressInterval.gaps(_iv(0, 100), const []), [_iv(0, 100)]);
      expect(AddressInterval.gaps(_iv(0, 100), [_iv(0, 100)]), isEmpty);
      // Coverage entirely outside the whole covers nothing.
      expect(AddressInterval.gaps(_iv(0, 100), [_iv(200, 300)]), [_iv(0, 100)]);
    });

    test('json round-trips and rejects malformed input', () {
      final interval = _iv(0x8000, 0x140000);
      expect(AddressInterval.fromJson(interval.toJson()), interval);
      expect(() => AddressInterval.fromJson('x'), throwsFormatException);
      expect(
        () => AddressInterval.fromJson({'start': '0', 'length': 4}),
        throwsFormatException,
      );
      expect(
        () => AddressInterval.fromJson({'start': 0, 'length': 0}),
        throwsFormatException,
      );
    });
  });

  group('sha256Hex', () {
    test('matches the FIPS 180-2 published vectors', () {
      // Appendix B.1 ("abc") and the empty-message digest.
      expect(
        sha256Hex('abc'.codeUnits),
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      );
      expect(
        sha256Hex(const []),
        'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
      );
    });

    test('isSha256Hex accepts only canonical lowercase digests', () {
      expect(isSha256Hex(sha256Hex(const [1, 2, 3])), isTrue);
      expect(isSha256Hex(null), isFalse);
      expect(isSha256Hex('abc'), isFalse);
      expect(isSha256Hex(sha256Hex(const []).toUpperCase()), isFalse);
      expect(isSha256Hex('${sha256Hex(const [])}0'), isFalse);
    });
  });

  group('EcuStudioOperation', () {
    test('stable ids are fixed, unique and round-trip', () {
      // Hand-typed: these strings are persisted in profiles and journals.
      const expected = {
        EcuStudioOperation.genericObdRead: 'generic_obd_read',
        EcuStudioOperation.enhancedLogging: 'enhanced_logging',
        EcuStudioOperation.romBackup: 'rom_backup',
        EcuStudioOperation.offlineEdit: 'offline_edit',
        EcuStudioOperation.benchProgram: 'bench_program',
        EcuStudioOperation.liveProgram: 'live_program',
        EcuStudioOperation.simulatedBackup: 'simulated_backup',
        EcuStudioOperation.simulatedProgram: 'simulated_program',
      };
      expect(EcuStudioOperation.values.toSet(), expected.keys.toSet());
      for (final entry in expected.entries) {
        expect(entry.key.stableId, entry.value);
        expect(EcuStudioOperation.fromStableId(entry.value), entry.key);
      }
      expect(EcuStudioOperation.fromStableId('flash'), isNull);
      expect(EcuStudioOperation.fromStableId(null), isNull);
    });

    test('a flash read is classified as programming, not as a read', () {
      expect(EcuStudioOperation.romBackup.risk, OperationRisk.program);
      expect(EcuStudioOperation.benchProgram.risk, OperationRisk.program);
      expect(EcuStudioOperation.liveProgram.risk, OperationRisk.program);
      expect(
        EcuStudioOperation.enhancedLogging.risk,
        OperationRisk.boundedRead,
      );
      expect(EcuStudioOperation.genericObdRead.risk, OperationRisk.boundedRead);
    });

    test('only the two programming operations write flash', () {
      expect(EcuStudioOperation.values.where((op) => op.writesFlash).toSet(), {
        EcuStudioOperation.benchProgram,
        EcuStudioOperation.liveProgram,
      });
      expect(EcuStudioOperation.values.where((op) => !op.touchesWire).toSet(), {
        EcuStudioOperation.offlineEdit,
        EcuStudioOperation.simulatedBackup,
        EcuStudioOperation.simulatedProgram,
      });
    });
  });
}
