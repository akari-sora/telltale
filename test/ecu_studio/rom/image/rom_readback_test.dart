import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/core/address_interval.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_backup_manifest.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_image.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_readback.dart';

const _when = '2026-01-02T03:04:05Z';

AddressInterval _iv(int start, int end) =>
    AddressInterval.fromBounds(start, end);

RomCoverageSegment _seg(int start, int end, RomCoverageKind kind) =>
    RomCoverageSegment(interval: _iv(start, end), kind: kind);

RomToolInfo _tool() => RomToolInfo(name: 'telltale-test', version: '0.0.0');

Matcher _chunkRejected(RomReadbackChunkRejection reason, [int? conflictAt]) =>
    throwsA(
      isA<RomReadbackChunkRejected>()
          .having((e) => e.reason, 'reason', reason)
          .having((e) => e.conflictAt, 'conflictAt', conflictAt),
    );

RomReadbackResult _finish(
  RomReadbackAccumulator accumulator, {
  RomImageOrigin origin = RomImageOrigin.ecuReadback,
}) => accumulator.finish(origin: origin, tool: _tool(), capturedAt: _when);

void _add(RomReadbackAccumulator accumulator, int offset, List<int> bytes) =>
    accumulator.addChunk(
      offset: offset,
      requestedLength: bytes.length,
      bytes: bytes,
    );

/// The image and manifest are only reachable through the concrete case, so
/// the tests name the case too.
RomImage _imageOf(RomReadbackResult result) => switch (result) {
  CompleteReadback(:final image) => image,
  PartialReadback(:final image) => image,
};

RomBackupManifest _manifestOf(RomReadbackResult result) => switch (result) {
  CompleteReadback(:final manifest) => manifest,
  PartialReadback(:final manifest) => manifest,
};

/// What a caller that needs a whole image can write. A partial result has no
/// branch that yields an image here, and the switch is exhaustive.
RomImage? _wholeImageOrNull(RomReadbackResult result) => switch (result) {
  CompleteReadback(:final image) => image,
  PartialReadback() => null,
};

void main() {
  const read = RomCoverageKind.readFromEcu;
  const notRead = RomCoverageKind.notRead;

  group('RomReadbackAccumulator construction', () {
    test('refuses impossible total lengths', () {
      expect(
        () => RomReadbackAccumulator(0),
        throwsA(
          isA<RomImageRejected>().having(
            (e) => e.reason,
            'reason',
            RomImageRejection.empty,
          ),
        ),
      );
      expect(
        () => RomReadbackAccumulator(-1),
        throwsA(isA<RomImageRejected>()),
      );
      expect(
        () => RomReadbackAccumulator(8388609),
        throwsA(
          isA<RomImageRejected>().having(
            (e) => e.reason,
            'reason',
            RomImageRejection.oversize,
          ),
        ),
      );
    });

    test('starts with everything missing', () {
      final accumulator = RomReadbackAccumulator(32);
      expect(accumulator.coveredIntervals, isEmpty);
      expect(accumulator.missingIntervals, [_iv(0, 32)]);
    });
  });

  group('chunks', () {
    test('report covered and missing intervals, merged', () {
      final accumulator = RomReadbackAccumulator(32);
      _add(accumulator, 16, [1, 2, 3, 4, 5, 6, 7, 8]);
      _add(accumulator, 0, [9, 9, 9, 9]);
      _add(accumulator, 4, [8, 8, 8, 8]);
      expect(accumulator.coveredIntervals, [_iv(0, 8), _iv(16, 24)]);
      expect(accumulator.missingIntervals, [_iv(8, 16), _iv(24, 32)]);
    });

    test('a repeated identical chunk is accepted', () {
      final accumulator = RomReadbackAccumulator(16);
      _add(accumulator, 4, [1, 2, 3, 4]);
      _add(accumulator, 4, [1, 2, 3, 4]);
      // Partly overlapping and agreeing on the shared bytes.
      _add(accumulator, 6, [3, 4, 5, 6]);
      expect(accumulator.coveredIntervals, [_iv(4, 10)]);
    });

    test('an overlapping chunk with different bytes is refused whole', () {
      final accumulator = RomReadbackAccumulator(16);
      _add(accumulator, 4, [1, 2, 3, 4]);
      // Offsets 6 and 7 were read as 3 and 4; this chunk says 3 and 0xEE at
      // 6 and 7 and would add 8..9.
      expect(
        () => _add(accumulator, 6, [3, 0xEE, 5, 6]),
        _chunkRejected(.conflictsWithEarlierRead, 7),
      );
      // Nothing of the refused chunk was kept: 8..9 are still missing and
      // offset 7 still holds the first read.
      expect(accumulator.coveredIntervals, [_iv(4, 8)]);
      final result = _finish(accumulator);
      expect(_imageOf(result).bytes.sublist(4, 10), [1, 2, 3, 4, 0xFF, 0xFF]);
    });

    test('a chunk outside the image is refused', () {
      final accumulator = RomReadbackAccumulator(16);
      expect(
        () => _add(accumulator, 14, [1, 2, 3]),
        _chunkRejected(.outOfRange),
      );
      expect(() => _add(accumulator, 16, [1]), _chunkRejected(.outOfRange));
      expect(() => _add(accumulator, -1, [1]), _chunkRejected(.outOfRange));
      expect(accumulator.coveredIntervals, isEmpty);
      // The last byte is addressable.
      _add(accumulator, 15, [1]);
      expect(accumulator.coveredIntervals, [_iv(15, 16)]);
    });

    test('a chunk shorter or longer than the read asked for is refused', () {
      final accumulator = RomReadbackAccumulator(16);
      expect(
        () => accumulator.addChunk(
          offset: 0,
          requestedLength: 4,
          bytes: [1, 2, 3],
        ),
        _chunkRejected(.wrongLength),
      );
      expect(
        () => accumulator.addChunk(
          offset: 0,
          requestedLength: 4,
          bytes: [1, 2, 3, 4, 5],
        ),
        _chunkRejected(.wrongLength),
      );
      expect(
        () => accumulator.addChunk(offset: 0, requestedLength: 0, bytes: []),
        _chunkRejected(.wrongLength),
      );
      expect(accumulator.coveredIntervals, isEmpty);
    });

    test('a value that is not a byte is refused', () {
      final accumulator = RomReadbackAccumulator(16);
      expect(
        () => _add(accumulator, 0, [1, 256]),
        _chunkRejected(.nonByteValue),
      );
      expect(accumulator.coveredIntervals, isEmpty);
    });
  });

  group('finish', () {
    test('with gaps yields a partial result that says so everywhere', () {
      final accumulator = RomReadbackAccumulator(32);
      _add(accumulator, 0, [1, 2, 3, 4, 5, 6, 7, 8]);
      _add(accumulator, 16, [9, 9, 9, 9, 9, 9, 9, 9]);
      final result = _finish(accumulator);

      expect(result, isA<PartialReadback>());
      expect(result, isNot(isA<CompleteReadback>()));
      expect(_wholeImageOrNull(result), isNull);
      final partial = result as PartialReadback;
      expect(partial.missing, [_iv(8, 16), _iv(24, 32)]);

      // Unread bytes hold the 0xFF placeholder.
      final expected = Uint8List(32)..fillRange(0, 32, 0xFF);
      expected.setRange(0, 8, [1, 2, 3, 4, 5, 6, 7, 8]);
      expected.fillRange(16, 24, 9);
      expect(partial.image.bytes, expected);

      final manifest = partial.manifest;
      expect(manifest.coverage, [
        _seg(0, 8, read),
        _seg(8, 16, notRead),
        _seg(16, 24, read),
        _seg(24, 32, notRead),
      ]);
      expect(manifest.origin, RomImageOrigin.ecuReadback);
      expect(manifest.verification, RomVerification.unverified);
      expect(manifest.isCompleteDeviceReadback, isFalse);
      expect(() => manifest.validateAgainst(partial.image), returnsNormally);
    });

    test('a partial result cannot be given a verification claim', () {
      final accumulator = RomReadbackAccumulator(8);
      _add(accumulator, 0, [1, 2, 3, 4, 5, 6, 7]);
      final manifest = _manifestOf(_finish(accumulator));
      for (final claim in [
        RomVerification.readTwiceIdentical,
        RomVerification.matchesBaseline,
      ]) {
        expect(
          () => manifest.withVerification(
            claim,
            baselineSha256: claim == RomVerification.matchesBaseline
                ? manifest.imageSha256
                : null,
          ),
          throwsA(
            isA<RomManifestRejected>().having(
              (e) => e.reason,
              'reason',
              RomManifestRejection.verificationWithUnreadBytes,
            ),
          ),
        );
      }
    });

    test('with nothing read is partial, all placeholder', () {
      final result = _finish(RomReadbackAccumulator(4));
      expect(result, isA<PartialReadback>());
      expect(_imageOf(result).bytes, [0xFF, 0xFF, 0xFF, 0xFF]);
      expect(_manifestOf(result).coverage, [_seg(0, 4, notRead)]);
      expect(_manifestOf(result).isCompleteDeviceReadback, isFalse);
    });

    test('with every byte read yields a complete, unverified result', () {
      final accumulator = RomReadbackAccumulator(8);
      _add(accumulator, 4, [5, 6, 7, 8]);
      _add(accumulator, 0, [1, 2, 3, 4]);
      final result = _finish(accumulator);

      expect(result, isA<CompleteReadback>());
      expect(_wholeImageOrNull(result)?.bytes, [1, 2, 3, 4, 5, 6, 7, 8]);
      expect(_manifestOf(result).coverage, [_seg(0, 8, read)]);
      expect(_manifestOf(result).isCompleteDeviceReadback, isTrue);
      // One pass is not a verification.
      expect(_manifestOf(result).verification, RomVerification.unverified);
    });

    test('one missing byte at the end keeps the result partial', () {
      final accumulator = RomReadbackAccumulator(8);
      _add(accumulator, 0, [1, 2, 3, 4, 5, 6, 7]);
      final result = _finish(accumulator);
      expect(result, isA<PartialReadback>());
      expect((result as PartialReadback).missing, [_iv(7, 8)]);
    });

    test('a mock read is labelled a fixture and is never a device backup', () {
      final accumulator = RomReadbackAccumulator(4);
      _add(accumulator, 0, [1, 2, 3, 4]);
      final result = _finish(
        accumulator,
        origin: RomImageOrigin.syntheticFixture,
      );
      expect(result, isA<CompleteReadback>());
      expect(_manifestOf(result).origin, RomImageOrigin.syntheticFixture);
      expect(_manifestOf(result).isCompleteDeviceReadback, isFalse);
    });

    test('refuses origins a readback cannot have', () {
      final accumulator = RomReadbackAccumulator(4);
      _add(accumulator, 0, [1, 2, 3, 4]);
      for (final origin in [
        RomImageOrigin.desktopToolImport,
        RomImageOrigin.editedExport,
      ]) {
        expect(
          () => _finish(accumulator, origin: origin),
          throwsA(
            isA<RomManifestRejected>().having(
              (e) => e.reason,
              'reason',
              RomManifestRejection.originNotAllowedForReadback,
            ),
          ),
        );
      }
    });

    test('later chunks do not change an image already handed out', () {
      final accumulator = RomReadbackAccumulator(4);
      _add(accumulator, 0, [1, 2]);
      final first = _finish(accumulator);
      _add(accumulator, 2, [3, 4]);
      expect(_imageOf(first).bytes, [1, 2, 0xFF, 0xFF]);
      expect(_finish(accumulator), isA<CompleteReadback>());
    });
  });
}
