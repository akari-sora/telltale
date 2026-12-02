import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/core/address_interval.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_image.dart';

AddressInterval _iv(int start, int end) =>
    AddressInterval.fromBounds(start, end);

Matcher _rejected(RomImageRejection reason) =>
    throwsA(isA<RomImageRejected>().having((e) => e.reason, 'reason', reason));

final Matcher _rangeError = throwsA(isA<RomRangeError>());

void main() {
  group('RomImage import', () {
    test('sha256 matches the published "abc" vector', () {
      // FIPS 180-2 appendix B.1: SHA-256("abc").
      final image = RomImage.fromBytes([0x61, 0x62, 0x63]);
      expect(
        image.sha256,
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      );
      expect(image.length, 3);
      expect(image.extent, _iv(0, 3));
    });

    test('rejects empty input', () {
      expect(() => RomImage.fromBytes(const []), _rejected(.empty));
      expect(() => RomImage.fromBytes(Uint8List(0)), _rejected(.empty));
    });

    test('accepts exactly 8 MiB and rejects one byte more', () {
      // 8 MiB = 8 * 1024 * 1024 = 8388608 bytes.
      expect(RomImage.maxLength, 8388608);
      expect(RomImage.fromBytes(Uint8List(8388608)).length, 8388608);
      expect(
        () => RomImage.fromBytes(Uint8List(8388609)),
        throwsA(
          isA<RomImageRejected>()
              .having((e) => e.reason, 'reason', RomImageRejection.oversize)
              .having((e) => e.length, 'length', 8388609),
        ),
      );
    });

    test('rejects values that are not bytes instead of truncating', () {
      expect(() => RomImage.fromBytes([0, 256]), _rejected(.nonByteValue));
      expect(() => RomImage.fromBytes([-1]), _rejected(.nonByteValue));
      expect(RomImage.fromBytes([0, 255]).bytes, [0, 255]);
    });

    test('owns a private copy and exposes no way to write', () {
      final source = Uint8List.fromList([1, 2, 3, 4]);
      final image = RomImage.fromBytes(source);
      source[0] = 99;
      expect(image.readU8(0), 1);

      expect(() => image.bytes[0] = 7, throwsUnsupportedError);

      final copy = image.toBytes();
      copy[1] = 77;
      final part = image.slice(_iv(2, 4));
      part[0] = 55;
      expect(image.bytes, [1, 2, 3, 4]);
    });
  });

  group('RomImage readers', () {
    // Offsets 0..3: 80 01 FF FE
    //   u16 BE 0x8001 = 32769, LE 0x0180 = 384
    //   i16 BE 0x8001 - 0x10000 = -32767
    //   u32 BE 0x8001FFFE = 2147483648 + 131070 = 2147614718
    //   i32 BE 2147614718 - 4294967296 = -2147352578
    //   u32 LE 0xFEFF0180 = 4261412864 + 16711680 + 384 = 4278124928
    //   i32 LE 4278124928 - 4294967296 = -16842368
    // Offsets 4..7:  3F 80 00 00 = IEEE 754 single 1.0 (big-endian)
    // Offsets 8..11: C0 20 00 00 = IEEE 754 single -2.5 (big-endian)
    // Offsets 12..15: 00 00 80 3F = IEEE 754 single 1.0 (little-endian)
    final image = RomImage.fromBytes([
      0x80, 0x01, 0xFF, 0xFE, //
      0x3F, 0x80, 0x00, 0x00, //
      0xC0, 0x20, 0x00, 0x00, //
      0x00, 0x00, 0x80, 0x3F, //
    ]);

    test('8-bit', () {
      expect(image.readU8(0), 128);
      expect(image.readI8(0), -128);
      expect(image.readU8(2), 255);
      expect(image.readI8(2), -1);
    });

    test('16-bit in both byte orders', () {
      expect(image.readU16(0, Endian.big), 32769);
      expect(image.readU16(0, Endian.little), 384);
      expect(image.readI16(0, Endian.big), -32767);
      expect(image.readI16(0, Endian.little), 384);
    });

    test('32-bit in both byte orders', () {
      expect(image.readU32(0, Endian.big), 2147614718);
      expect(image.readI32(0, Endian.big), -2147352578);
      expect(image.readU32(0, Endian.little), 4278124928);
      expect(image.readI32(0, Endian.little), -16842368);
    });

    test('float32 in both byte orders', () {
      expect(image.readF32(4, Endian.big), 1.0);
      expect(image.readF32(8, Endian.big), -2.5);
      expect(image.readF32(12, Endian.little), 1.0);
    });

    test('the last valid offset of each width reads', () {
      expect(image.readU8(15), 0x3F);
      expect(image.readU16(14, Endian.big), 0x803F);
      expect(image.readU32(12, Endian.big), 0x0000803F);
    });

    test('a read that crosses the end throws, never clamps', () {
      expect(() => image.readU8(16), _rangeError);
      expect(() => image.readI8(16), _rangeError);
      expect(() => image.readU16(15, Endian.big), _rangeError);
      expect(() => image.readI16(15, Endian.little), _rangeError);
      expect(() => image.readU32(13, Endian.big), _rangeError);
      expect(() => image.readI32(13, Endian.little), _rangeError);
      expect(() => image.readF32(13, Endian.big), _rangeError);
      expect(
        () => image.readU32(14, Endian.big),
        throwsA(
          isA<RomRangeError>()
              .having((e) => e.offset, 'offset', 14)
              .having((e) => e.width, 'width', 4)
              .having((e) => e.imageLength, 'imageLength', 16),
        ),
      );
    });

    test('a negative offset throws', () {
      expect(() => image.readU8(-1), _rangeError);
      expect(() => image.readU32(-4, Endian.big), _rangeError);
    });

    test('slice returns the bytes of the interval and checks its end', () {
      expect(image.slice(_iv(4, 8)), [0x3F, 0x80, 0x00, 0x00]);
      expect(image.slice(_iv(15, 16)), [0x3F]);
      expect(() => image.slice(_iv(12, 17)), _rangeError);
      expect(() => image.slice(_iv(16, 17)), _rangeError);
    });
  });

  group('observeUniformRuns', () {
    // 0..31 zero, 32..47 the distinct values 1..16, 48..62 0xFF (15 bytes),
    // 63 0x00.
    final bytes = Uint8List(64);
    for (var i = 0; i < 16; i++) {
      bytes[32 + i] = i + 1;
    }
    for (var i = 48; i < 63; i++) {
      bytes[i] = 0xFF;
    }
    final image = RomImage.fromBytes(bytes);

    test('reports runs at least as long as asked, and only those', () {
      // The 15-byte 0xFF run is one short of 16 and must not appear.
      expect(observeUniformRuns(image, minLength: 16), [
        UniformRun(_iv(0, 32), 0x00),
      ]);
      expect(observeUniformRuns(image, minLength: 32), [
        UniformRun(_iv(0, 32), 0x00),
      ]);
      expect(observeUniformRuns(image, minLength: 33), isEmpty);
    });

    test('a run that reaches the end of the image is reported', () {
      final tail = Uint8List(40);
      for (var i = 0; i < 24; i++) {
        tail[i] = i + 1;
      }
      for (var i = 24; i < 40; i++) {
        tail[i] = 0xFF;
      }
      expect(observeUniformRuns(RomImage.fromBytes(tail), minLength: 16), [
        UniformRun(_iv(24, 40), 0xFF),
      ]);
    });

    test('refuses a threshold small enough to flood the result', () {
      expect(
        () => observeUniformRuns(image, minLength: 15),
        throwsArgumentError,
      );
    });
  });
}
