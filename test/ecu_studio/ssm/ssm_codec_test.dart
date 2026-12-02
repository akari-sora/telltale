library;

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/ssm/ssm_codec.dart';

import 'support/synthetic_logger_xml.dart';

void main() {
  group('requests', () {
    test('ECU init is the single byte AA', () {
      // RomRaider SSMProtocol.java line 63: "000007E0 AA".
      expect(ssmBuildEcuInitRequest().bytes, [0xAA]);
    });

    test('address read is A8 00 then three big-endian bytes per address', () {
      // tuneforge crates/tuneforge-protocol/src/ssm.rs test
      // read_addresses_round_trip_via_mock: address 0x123456 with pad 0x00
      // gives payload A8 00 12 34 56.
      expect(ssmBuildReadAddressRequest([0x123456]).bytes, [
        0xA8, 0x00, 0x12, 0x34, 0x56, //
      ]);
      // RomRaider docs/ssm_info.txt line 111 reads 0x000008 and 0x00001C as
      // "A8 01 00 00 08 00 00 1C" on K-line; the only byte that differs here
      // is the read-once padding 00 in place of the continuous-read 01.
      expect(ssmBuildReadAddressRequest([0x000008, 0x00001C]).bytes, [
        0xA8, 0x00, 0x00, 0x00, 0x08, 0x00, 0x00, 0x1C, //
      ]);
    });

    test('a repeated address is sent twice', () {
      expect(ssmBuildReadAddressRequest([0x10, 0x10]).bytes, [
        0xA8, 0x00, 0x00, 0x00, 0x10, 0x00, 0x00, 0x10, //
      ]);
    });

    test('rejects empty, out-of-range and over-cap address lists', () {
      SsmRequestRejection? reasonOf(List<int> addresses) {
        try {
          ssmBuildReadAddressRequest(addresses);
          return null;
        } on SsmRequestException catch (e) {
          return e.reason;
        }
      }

      expect(reasonOf([]), SsmRequestRejection.noAddresses);
      expect(reasonOf([-1]), SsmRequestRejection.addressOutOfRange);
      expect(reasonOf([0x1000000]), SsmRequestRejection.addressOutOfRange);
      expect(reasonOf([0xFFFFFF]), isNull);
      expect(
        reasonOf(List.filled(1365, 0)),
        SsmRequestRejection.tooManyAddresses,
      );
    });

    test('the cap is what one ISO-TP payload holds', () {
      // (4095 - 2) ~/ 3 = 1364; 2 + 3 * 1364 = 4094 bytes.
      expect(ssmMaxAddressesPerReadRequest, 1364);
      expect(ssmBuildReadAddressRequest(List.filled(1364, 0)).length, 4094);
    });
  });

  group('ECU init response', () {
    test('decodes the RomRaider example', () {
      final result = ssmDecodeEcuInitResponse(romRaiderInitVector);
      final init = (result as SsmEcuInitOk).init;
      expect(init.ecuId, '5B125A4007');
      expect(init.data.sublist(0, 3), [0xA2, 0x10, 0x11]);
      expect(init.capabilityBytes, [
        0xF3, 0xFA, 0xC9, 0x8E, 0x0B, 0x81, 0xFE, 0xAC, 0x00, 0x82, 0x00, //
        0x46, 0xCE, 0x54,
      ]);
    });

    test('capability bits index the data after EA, first flag byte at 8', () {
      final init =
          (ssmDecodeEcuInitResponse(romRaiderInitVector) as SsmEcuInitOk).init;
      // Index 8 is 0xF3 = 1111 0011.
      expect(
        [for (var bit = 7; bit >= 0; bit--) init.capabilityBit(8, bit)],
        [true, true, true, true, false, false, true, true],
      );
      // Index 9 is 0xFA = 1111 1010.
      expect(init.capabilityBit(9, 0), isFalse);
      expect(init.capabilityBit(9, 1), isTrue);
      // The last byte present is index 21 (0x54 = 0101 0100).
      expect(init.capabilityBit(21, 2), isTrue);
      expect(init.capabilityBit(22, 0), isNull);
      // Indexes 0..7 are the prefix and the ECU id, never flags.
      expect(init.capabilityBit(7, 0), isNull);
      expect(init.capabilityBit(8, 8), isNull);
      expect(init.capabilityBit(8, -1), isNull);
    });

    test('accepts an answer with no capability bytes', () {
      final result = ssmDecodeEcuInitResponse(
        romRaiderInitVector.sublist(0, 9),
      );
      final init = (result as SsmEcuInitOk).init;
      expect(init.ecuId, '5B125A4007');
      expect(init.capabilityBytes, isEmpty);
      expect(init.capabilityBit(8, 0), isNull);
    });

    test('a short id is malformed, not padded', () {
      final result = ssmDecodeEcuInitResponse(
        romRaiderInitVector.sublist(0, 8),
      );
      expect(
        (result as SsmEcuInitMalformed).reason,
        SsmMalformedReason.wrongLength,
      );
    });

    test('wrong service id, empty and oversize are malformed', () {
      SsmMalformedReason reasonOf(List<int> bytes) =>
          (ssmDecodeEcuInitResponse(bytes) as SsmEcuInitMalformed).reason;
      expect(reasonOf([]), SsmMalformedReason.empty);
      expect(
        reasonOf([0xE8, ...romRaiderInitVector.sublist(1)]),
        SsmMalformedReason.unexpectedServiceId,
      );
      // The K-line init response id is not accepted on CAN.
      expect(
        reasonOf([0xFF, ...romRaiderInitVector.sublist(1)]),
        SsmMalformedReason.unexpectedServiceId,
      );
      expect(
        reasonOf([0xEA, ...List.filled(4095, 0)]),
        SsmMalformedReason.tooLong,
      );
    });

    test('negative response', () {
      expect(
        (ssmDecodeEcuInitResponse([
          0x7F,
          0xAA,
          0x13,
        ]) as SsmEcuInitNegative).code,
        0x13,
      );
      expect(
        (ssmDecodeEcuInitResponse([
          0x7F,
          0xA8,
          0x13,
        ]) as SsmEcuInitMalformed).reason,
        SsmMalformedReason.negativeForOtherService,
      );
      expect(
        (ssmDecodeEcuInitResponse([0x7F, 0xAA]) as SsmEcuInitMalformed).reason,
        SsmMalformedReason.wrongLength,
      );
    });
  });

  group('address read response', () {
    test('returns exactly one byte per address in order', () {
      // RomRaider docs/ssm_info.txt lines 108-114: reading 0x000008 and
      // 0x00001C returns "E8 7D B1".
      final result = ssmDecodeReadAddressResponse([0xE8, 0x7D, 0xB1], 2);
      expect((result as SsmReadOk).data, [0x7D, 0xB1]);
      // tuneforge ssm.rs read_addresses_round_trip_via_mock: "E8 42".
      expect(
        (ssmDecodeReadAddressResponse([0xE8, 0x42], 1) as SsmReadOk).data,
        [0x42],
      );
    });

    test('short and long answers are refused whole', () {
      SsmMalformedReason reasonOf(List<int> bytes, int count) =>
          (ssmDecodeReadAddressResponse(
            bytes,
            count,
          ) as SsmReadMalformed).reason;
      expect(reasonOf([0xE8, 0x7D], 2), SsmMalformedReason.wrongLength);
      expect(
        reasonOf([0xE8, 0x7D, 0xB1, 0x00], 2),
        SsmMalformedReason.wrongLength,
      );
      expect(reasonOf([0xE8], 1), SsmMalformedReason.wrongLength);
      expect(reasonOf([], 1), SsmMalformedReason.empty);
    });

    test('other service ids are malformed, including write responses', () {
      SsmMalformedReason reasonOf(List<int> bytes) =>
          (ssmDecodeReadAddressResponse(bytes, 1) as SsmReadMalformed).reason;
      expect(reasonOf([0xEA, 0x00]), SsmMalformedReason.unexpectedServiceId);
      // F8 and F0 answer the write services this library cannot request.
      expect(reasonOf([0xF8, 0x40]), SsmMalformedReason.unexpectedServiceId);
      expect(reasonOf([0xF0, 0x40]), SsmMalformedReason.unexpectedServiceId);
      expect(reasonOf([0xE0, 0x40]), SsmMalformedReason.unexpectedServiceId);
    });

    test('negative response', () {
      // RomRaider SSMResponseProcessor.java lines 77-82 name codes 0x13
      // (invalid format or length) and 0x22 (address not allowed).
      expect(
        (ssmDecodeReadAddressResponse([
          0x7F,
          0xA8,
          0x22,
        ], 3) as SsmReadNegative).code,
        0x22,
      );
      expect(
        (ssmDecodeReadAddressResponse([
          0x7F,
          0xAA,
          0x22,
        ], 3) as SsmReadMalformed).reason,
        SsmMalformedReason.negativeForOtherService,
      );
      expect(
        (ssmDecodeReadAddressResponse([
          0x7F,
          0xA8,
          0x22,
          0x00,
        ], 3) as SsmReadMalformed).reason,
        SsmMalformedReason.wrongLength,
      );
    });

    test('a 7F data byte in a three-byte frame is not taken for data', () {
      // Two addresses whose answer would be "7F A8": the frame is E8 7F A8,
      // which starts with E8 and so is a normal read answer.
      expect(
        (ssmDecodeReadAddressResponse([0xE8, 0x7F, 0xA8], 2) as SsmReadOk).data,
        [0x7F, 0xA8],
      );
    });

    test('address count outside the request bounds is a caller error', () {
      expect(
        () => ssmDecodeReadAddressResponse([0xE8], 0),
        throwsArgumentError,
      );
      expect(
        () => ssmDecodeReadAddressResponse([0xE8], 1365),
        throwsArgumentError,
      );
    });
  });
}
