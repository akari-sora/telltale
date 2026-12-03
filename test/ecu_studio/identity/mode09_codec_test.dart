library;

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/diagnostics/diagnostic_link.dart';
import 'package:torque_obd/ecu_studio/identity/mode09_codec.dart';

import 'support/identity_fixtures.dart';

ApplicationPdu _pdu(List<int> bytes) => ApplicationPdu(bytes);

void _expectMalformed(
  IdentityField<Object> field,
  Mode09MalformedReason reason,
  List<int> raw,
) {
  expect(field.status, IdentityFieldStatus.malformed);
  expect(field.malformedReason, reason);
  expect(field.value, isNull);
  expect(field.rawBytes, raw);
}

void main() {
  group('requests', () {
    test('are the two-byte J1979 service 09 requests', () {
      expect(Mode09Codec.request(Mode09InfoType.supportBitmap).bytes, [9, 0]);
      expect(Mode09Codec.request(Mode09InfoType.vin).bytes, [9, 2]);
      expect(Mode09Codec.request(Mode09InfoType.calibrationIds).bytes, [9, 4]);
      expect(Mode09Codec.request(Mode09InfoType.cvns).bytes, [9, 6]);
      expect(Mode09Codec.request(Mode09InfoType.ecuName).bytes, [9, 0x0A]);
    });
  });

  group('support bitmap', () {
    test('decodes the info types a real vehicle answered', () {
      final field = Mode09Codec.decodeSupport(_pdu(supportAllPdu));
      expect(field.status, IdentityFieldStatus.ok);
      // Hand calculation next to the fixture: 0x55 -> 02 04 06 08, 0x40 -> 0A.
      expect(field.value!.supportedInfoTypes, {2, 4, 6, 8, 10});
      expect(field.value!.supports(Mode09InfoType.vin), isTrue);
      expect(field.value!.supports(Mode09InfoType.ecuName), isTrue);
      expect(field.rawBytes, supportAllPdu);
    });

    test('maps the first and the last bit to info types 01 and 20 hex', () {
      // 0x80 in byte one is info type 01; 0x01 in byte four is info type 32.
      expect(
        Mode09Codec.decodeSupport(_pdu([0x49, 0x00, 0x80, 0, 0, 0x01]))
            .value!
            .supportedInfoTypes,
        {1, 32},
      );
    });

    test('rejects a bitmap that is short or long', () {
      const short = [0x49, 0x00, 0x55, 0x40, 0x00];
      const long = [0x49, 0x00, 0x55, 0x40, 0x00, 0x00, 0x00];
      _expectMalformed(
        Mode09Codec.decodeSupport(_pdu(short)),
        Mode09MalformedReason.wrongLength,
        short,
      );
      _expectMalformed(
        Mode09Codec.decodeSupport(_pdu(long)),
        Mode09MalformedReason.wrongLength,
        long,
      );
    });
  });

  group('envelope', () {
    test('a negative response carries its NRC and is not a value', () {
      // 7F 09 12: subFunctionNotSupported.
      final field = Mode09Codec.decodeVin(_pdu([0x7F, 0x09, 0x12]));
      expect(field.status, IdentityFieldStatus.negative);
      expect(field.negativeResponseCode, 0x12);
      expect(field.value, isNull);
      expect(field.rawBytes, [0x7F, 0x09, 0x12]);
    });

    test('a negative response for another service is malformed', () {
      _expectMalformed(
        Mode09Codec.decodeVin(_pdu([0x7F, 0x01, 0x12])),
        Mode09MalformedReason.malformedNegativeResponse,
        [0x7F, 0x01, 0x12],
      );
    });

    test('a negative response that is short or long is malformed', () {
      _expectMalformed(
        Mode09Codec.decodeVin(_pdu([0x7F, 0x09])),
        Mode09MalformedReason.malformedNegativeResponse,
        [0x7F, 0x09],
      );
      _expectMalformed(
        Mode09Codec.decodeVin(_pdu([0x7F, 0x09, 0x12, 0x00])),
        Mode09MalformedReason.malformedNegativeResponse,
        [0x7F, 0x09, 0x12, 0x00],
      );
    });

    test('a reply that echoes another service is malformed', () {
      // 41 02 ...: a service 01 positive response.
      final bytes = [0x41, ...vin1Pdu.skip(1)];
      _expectMalformed(
        Mode09Codec.decodeVin(_pdu(bytes)),
        Mode09MalformedReason.wrongServiceEcho,
        bytes,
      );
    });

    test('a reply that echoes another info type is malformed', () {
      // A well-formed calibration id reply handed to the VIN decoder, and a
      // well-formed VIN reply handed to every other decoder.
      _expectMalformed(
        Mode09Codec.decodeVin(_pdu(calibrationSynthPdu)),
        Mode09MalformedReason.wrongInfoTypeEcho,
        calibrationSynthPdu,
      );
      for (final decode in <IdentityField<Object> Function(ApplicationPdu)>[
        Mode09Codec.decodeSupport,
        Mode09Codec.decodeCalibrationIds,
        Mode09Codec.decodeCvns,
        Mode09Codec.decodeEcuName,
      ]) {
        _expectMalformed(
          decode(_pdu(vin1Pdu)),
          Mode09MalformedReason.wrongInfoTypeEcho,
          vin1Pdu,
        );
      }
    });

    test('one or two bytes are too short for any field', () {
      _expectMalformed(
        Mode09Codec.decodeVin(_pdu([0x49])),
        Mode09MalformedReason.tooShort,
        [0x49],
      );
      _expectMalformed(
        Mode09Codec.decodeVin(_pdu([0x49, 0x02])),
        Mode09MalformedReason.tooShort,
        [0x49, 0x02],
      );
      _expectMalformed(
        Mode09Codec.decodeCalibrationIds(_pdu([0x49, 0x04])),
        Mode09MalformedReason.tooShort,
        [0x49, 0x04],
      );
    });
  });

  group('VIN', () {
    test('decodes 17 ISO 3779 characters', () {
      final field = Mode09Codec.decodeVin(_pdu(vin1Pdu));
      expect(field.status, IdentityFieldStatus.ok);
      expect(field.value, 'TELLTALE0TEST0001');
      expect(field.rawBytes, vin1Pdu);
    });

    test('GitLab #122: a BMS name answering the VIN request is not a VIN', () {
      final field = Mode09Codec.decodeVin(_pdu(bmsNotAVinPdu));
      _expectMalformed(
        field,
        Mode09MalformedReason.invalidCharacters,
        bmsNotAVinPdu,
      );
      // The raw bytes are kept so the reply can be shown for what it is.
      expect(String.fromCharCodes(field.rawBytes.skip(3)), 'NEEV-- BMS       ');
    });

    test('rejects I, O and Q, lower case and fill bytes inside the VIN', () {
      // Each replaces the last character (0x31) of the synthetic VIN.
      for (final bad in [0x49, 0x4F, 0x51, 0x61, 0x00, 0x20, 0xFF]) {
        final bytes = [...vin1Pdu.take(19), bad];
        _expectMalformed(
          Mode09Codec.decodeVin(_pdu(bytes)),
          Mode09MalformedReason.invalidCharacters,
          bytes,
        );
      }
    });

    test('leading 0x00 fill is not a CAN VIN: malformed, raw bytes kept', () {
      // Review finding I3: on CAN the VIN is 1 x 17 bytes. The three-byte
      // fill of the legacy layout, and any other count, is not accepted.
      for (final fill in [1, 2, 3, 4]) {
        final bytes = [
          0x49, 0x02, 0x01, //
          for (var i = 0; i < fill; i++) 0x00,
          ...vin1Pdu.skip(3),
        ];
        _expectMalformed(
          Mode09Codec.decodeVin(_pdu(bytes)),
          Mode09MalformedReason.itemCountMismatch,
          bytes,
        );
      }
    });

    test('rejects 17 VIN bytes followed by trailing bytes', () {
      final trailing = [...vin1Pdu, 0x00, 0x00, 0x00];
      _expectMalformed(
        Mode09Codec.decodeVin(_pdu(trailing)),
        Mode09MalformedReason.itemCountMismatch,
        trailing,
      );
    });

    test('rejects a short VIN and a trailing byte', () {
      final short = vin1Pdu.take(19).toList();
      final long = [...vin1Pdu, 0x41];
      _expectMalformed(
        Mode09Codec.decodeVin(_pdu(short)),
        Mode09MalformedReason.itemCountMismatch,
        short,
      );
      _expectMalformed(
        Mode09Codec.decodeVin(_pdu(long)),
        Mode09MalformedReason.itemCountMismatch,
        long,
      );
    });

    test('rejects an item count other than one', () {
      final two = [0x49, 0x02, 0x02, ...vin1Pdu.skip(3)];
      _expectMalformed(
        Mode09Codec.decodeVin(_pdu(two)),
        Mode09MalformedReason.itemCountOutOfRange,
        two,
      );
      final zeroWithData = [0x49, 0x02, 0x00, ...vin1Pdu.skip(3)];
      _expectMalformed(
        Mode09Codec.decodeVin(_pdu(zeroWithData)),
        Mode09MalformedReason.itemCountOutOfRange,
        zeroWithData,
      );
    });

    test('zero items and no data is absent, not a value', () {
      final field = Mode09Codec.decodeVin(_pdu([0x49, 0x02, 0x00]));
      expect(field.status, IdentityFieldStatus.absent);
      expect(field.value, isNull);
      expect(field.rawBytes, [0x49, 0x02, 0x00]);
    });
  });

  group('calibration ids', () {
    test('keeps the raw 16 bytes and a display value', () {
      final field = Mode09Codec.decodeCalibrationIds(_pdu(calibrationSynthPdu));
      expect(field.status, IdentityFieldStatus.ok);
      final id = field.value!.single;
      expect(id.display, 'SYNTHCAL00000001');
      expect(id.rawBytes, calibrationSynthPdu.sublist(3));
      expect(id.isPrintable, isTrue);
    });

    test(
      'removes trailing 0x00 fill from the display, not from the raw bytes',
      () {
        final id = Mode09Codec.decodeCalibrationIds(_pdu(calibrationPaddedPdu))
            .value!
            .single;
        expect(id.display, 'SYNTH-AB-9XZ7');
        expect(id.rawBytes, calibrationPaddedPdu.sublist(3));
        expect(id.rawBytes, hasLength(16));
      },
    );

    test('trailing spaces are content, not fill', () {
      // "AB1" then thirteen spaces. Only 0x00 is fill; the spaces stay, so
      // this value can never equal a profile id (which may not end in a
      // space).
      final bytes = [
        0x49, 0x04, 0x01, 0x41, 0x42, 0x31, //
        for (var i = 0; i < 13; i++) 0x20,
      ];
      expect(
        Mode09Codec.decodeCalibrationIds(_pdu(bytes)).value!.single.display,
        'AB1             ',
      );
      // "AB1 " then twelve 0x00: the fill goes, the space stays.
      final mixed = [
        0x49, 0x04, 0x01, 0x41, 0x42, 0x31, 0x20, //
        for (var i = 0; i < 12; i++) 0x00,
      ];
      expect(
        Mode09Codec.decodeCalibrationIds(_pdu(mixed)).value!.single.display,
        'AB1 ',
      );
    });

    test('non-printable content is raw only', () {
      // 0x01 in the middle; 0x00 in the middle; all fill.
      final control = [...calibrationSynthPdu]..[5] = 0x01;
      final interiorNul = [...calibrationSynthPdu]..[5] = 0x00;
      final allFill = [0x49, 0x04, 0x01, for (var i = 0; i < 16; i++) 0x00];
      for (final bytes in [control, interiorNul, allFill]) {
        final field = Mode09Codec.decodeCalibrationIds(_pdu(bytes));
        expect(field.status, IdentityFieldStatus.ok);
        expect(field.value!.single.display, isNull);
        expect(field.value!.single.isPrintable, isFalse);
        expect(field.value!.single.rawBytes, bytes.sublist(3));
      }
    });

    test('decodes two ids in order', () {
      final bytes = [
        0x49, 0x04, 0x02, //
        ...calibrationSynthPdu.skip(3),
        ...calibrationPaddedPdu.skip(3),
      ];
      final ids = Mode09Codec.decodeCalibrationIds(_pdu(bytes)).value!;
      expect(
        [for (final id in ids) id.display],
        ['SYNTHCAL00000001', 'SYNTH-AB-9XZ7'],
      );
    });

    test('rejects an item count that disagrees with the length', () {
      final claimsTwo = [0x49, 0x04, 0x02, ...calibrationSynthPdu.skip(3)];
      final trailing = [...calibrationSynthPdu, 0x00];
      final short = calibrationSynthPdu.take(18).toList();
      for (final bytes in [claimsTwo, trailing, short]) {
        _expectMalformed(
          Mode09Codec.decodeCalibrationIds(_pdu(bytes)),
          Mode09MalformedReason.itemCountMismatch,
          bytes,
        );
      }
    });

    test('rejects zero items with data and more items than the bound', () {
      final zeroWithData = [0x49, 0x04, 0x00, ...calibrationSynthPdu.skip(3)];
      _expectMalformed(
        Mode09Codec.decodeCalibrationIds(_pdu(zeroWithData)),
        Mode09MalformedReason.itemCountOutOfRange,
        zeroWithData,
      );
      // 33 items of 16 bytes, correctly sized: one over the bound of 32.
      final tooMany = [
        0x49, 0x04, 33, //
        for (var i = 0; i < 33 * 16; i++) 0x41,
      ];
      _expectMalformed(
        Mode09Codec.decodeCalibrationIds(_pdu(tooMany)),
        Mode09MalformedReason.itemCountOutOfRange,
        tooMany,
      );
      // 32 items is still accepted.
      final atBound = [
        0x49, 0x04, 32, //
        for (var i = 0; i < 32 * 16; i++) 0x41,
      ];
      expect(
        Mode09Codec.decodeCalibrationIds(_pdu(atBound)).value,
        hasLength(32),
      );
    });

    test('zero items and no data is absent', () {
      expect(
        Mode09Codec.decodeCalibrationIds(_pdu([0x49, 0x04, 0x00])).status,
        IdentityFieldStatus.absent,
      );
    });
  });

  group('CVN', () {
    test('is 8 uppercase hex characters per 4 raw bytes', () {
      final field = Mode09Codec.decodeCvns(_pdu(cvnPdu));
      expect(field.status, IdentityFieldStatus.ok);
      expect(field.value, ['1A2B3C4D']);
    });

    test('keeps leading zeros and decodes two in order', () {
      final field = Mode09Codec.decodeCvns(
        _pdu([
          0x49,
          0x06,
          0x02,
          0xDE,
          0xAD,
          0xBE,
          0xEF,
          0x00,
          0x00,
          0x00,
          0x0A,
        ]),
      );
      expect(field.value, ['DEADBEEF', '0000000A']);
    });

    test('rejects a count mismatch, a short item and a trailing byte', () {
      for (final bytes in [
        [0x49, 0x06, 0x02, 0x1A, 0x2B, 0x3C, 0x4D],
        [0x49, 0x06, 0x01, 0x1A, 0x2B, 0x3C],
        [0x49, 0x06, 0x01, 0x1A, 0x2B, 0x3C, 0x4D, 0x00],
      ]) {
        _expectMalformed(
          Mode09Codec.decodeCvns(_pdu(bytes)),
          Mode09MalformedReason.itemCountMismatch,
          bytes,
        );
      }
    });
  });

  group('ECU name', () {
    /// `49 0A 01` + [name], which must be 20 bytes.
    List<int> named(List<int> name) => [0x49, 0x0A, 0x01, ...name];

    test('standard layout: acronym, 0x00 fill, hyphen, text, 0x00 fill', () {
      final field = Mode09Codec.decodeEcuName(_pdu(ecuNamePdu));
      expect(field.status, IdentityFieldStatus.ok);
      expect(field.value!.acronym, 'ECM');
      expect(field.value!.text, 'SynthEngine');
      expect(field.value!.display, 'ECM-SynthEngine');
      expect(field.value!.isPrintable, isTrue);
      expect(field.value!.rawBytes, ecuNamePdu.sublist(3));
      final standardExample = named([
        ...'ECM'.codeUnits,
        0x00,
        ...'-Engine Control'.codeUnits,
        0x00,
      ]);
      expect(
        Mode09Codec.decodeEcuName(_pdu(standardExample)).value!.display,
        'ECM-Engine Control',
      );
    });

    test('a four-character acronym and a full 15-character text', () {
      // "TCM1" "-" "ABCDEFGHIJKLMNO": no fill anywhere.
      final field = Mode09Codec.decodeEcuName(
        _pdu(
          named([
            0x54, 0x43, 0x4D, 0x31, 0x2D, //
            0x41, 0x42, 0x43, 0x44, 0x45, 0x46, 0x47, 0x48,
            0x49, 0x4A, 0x4B, 0x4C, 0x4D, 0x4E, 0x4F,
          ]),
        ),
      );
      expect(field.value!.acronym, 'TCM1');
      expect(field.value!.text, 'ABCDEFGHIJKLMNO');
    });

    test('an acronym with no text is still the standard layout', () {
      // "ECM" 00 "-" then fifteen 0x00.
      final field = Mode09Codec.decodeEcuName(
        _pdu(
          named([
            0x45, 0x43, 0x4D, 0x00, 0x2D, //
            for (var i = 0; i < 15; i++) 0x00,
          ]),
        ),
      );
      expect(field.value!.acronym, 'ECM');
      expect(field.value!.text, '');
      expect(field.value!.display, 'ECM-');
    });

    test('anything else of the right length is malformed, raw bytes kept', () {
      final name = ecuNamePdu.sublist(3);
      final cases = <String, List<int>>{
        // Byte 5 must be the hyphen.
        'fifth byte is a space': [...name]..[4] = 0x20,
        'fifth byte is 0x00': [...name]..[4] = 0x00,
        // "EC" 00 "M": text after fill inside the acronym.
        'acronym resumes after fill': [...name]
          ..[2] = 0x00
          ..[3] = 0x4D,
        'empty acronym': [...name]
          ..[0] = 0x00
          ..[1] = 0x00
          ..[2] = 0x00,
        'control byte in the acronym': [...name]..[1] = 0x07,
        'control byte in the text': [...name]..[8] = 0x07,
        // 0x00 in the middle of the text, with text after it.
        'text resumes after fill': [...name]..[8] = 0x00,
        'high byte in the text': [...name]..[19] = 0xFF,
        'all 0x00': [for (var i = 0; i < 20; i++) 0x00],
        // Twenty printable characters with no structure at all.
        'free text': [for (var i = 0; i < 20; i++) 0x41],
      };
      for (final entry in cases.entries) {
        final bytes = named(entry.value);
        expect(bytes, hasLength(23), reason: entry.key);
        final field = Mode09Codec.decodeEcuName(_pdu(bytes));
        expect(field.status, IdentityFieldStatus.malformed, reason: entry.key);
        expect(
          field.malformedReason,
          Mode09MalformedReason.nonStandardLayout,
          reason: entry.key,
        );
        expect(field.value, isNull, reason: entry.key);
        expect(field.rawBytes, bytes, reason: entry.key);
      }
    });

    test(
      'a padding-only acronym before -Engine is malformed, raw bytes kept',
      () {
        for (final acronym in [
          [0x20, 0x20, 0x20, 0x20],
          [0x20, 0x20, 0x00, 0x00],
          [0x00, 0x00, 0x00, 0x00],
        ]) {
          final bytes = named([
            ...acronym,
            ...'-Engine'.codeUnits,
            ...List.filled(9, 0),
          ]);
          _expectMalformed(
            Mode09Codec.decodeEcuName(_pdu(bytes)),
            Mode09MalformedReason.nonStandardLayout,
            bytes,
          );
        }
      },
    );

    test('rejects 19 or 21 name bytes and a count of two', () {
      final short = ecuNamePdu.take(22).toList();
      final long = [...ecuNamePdu, 0x00];
      for (final bytes in [short, long]) {
        _expectMalformed(
          Mode09Codec.decodeEcuName(_pdu(bytes)),
          Mode09MalformedReason.itemCountMismatch,
          bytes,
        );
      }
      final two = [0x49, 0x0A, 0x02, ...ecuNamePdu.skip(3)];
      _expectMalformed(
        Mode09Codec.decodeEcuName(_pdu(two)),
        Mode09MalformedReason.itemCountOutOfRange,
        two,
      );
    });
  });

  test('isCompleteVin accepts only 17 ISO 3779 characters', () {
    expect(Mode09Codec.isCompleteVin('TELLTALE0TEST0001'), isTrue);
    expect(Mode09Codec.isCompleteVin('TELLTALE0TEST000'), isFalse);
    expect(Mode09Codec.isCompleteVin('TELLTALE0TEST00011'), isFalse);
    expect(Mode09Codec.isCompleteVin('TELLTALE0TEST000O'), isFalse);
    expect(Mode09Codec.isCompleteVin('NEEV-- BMS       '), isFalse);
  });
}
