library;

import 'dart:typed_data';

import '../../core/address_interval.dart';
import '../../core/content_hash.dart';

/// Why a byte sequence was refused as a ROM image.
enum RomImageRejection {
  /// No bytes at all. An empty file is never a ROM.
  empty,

  /// Longer than [RomImage.maxLength].
  oversize,

  /// An element outside `0..255`. Truncating it would invent a byte.
  nonByteValue,
}

/// A byte sequence that cannot be held as a [RomImage].
final class RomImageRejected implements Exception {
  final RomImageRejection reason;

  /// Length of the refused input.
  final int length;

  const RomImageRejected(this.reason, this.length);

  @override
  String toString() => 'RomImageRejected($reason, length: $length)';
}

/// A read that does not lie entirely inside the image.
///
/// Thrown instead of clamping or returning zero: a value read from the wrong
/// place looks exactly like a real calibration value.
final class RomRangeError implements Exception {
  final int offset;
  final int width;
  final int imageLength;

  const RomRangeError({
    required this.offset,
    required this.width,
    required this.imageLength,
  });

  @override
  String toString() =>
      'RomRangeError(offset: $offset, width: $width, '
      'imageLength: $imageLength)';
}

/// The immutable bytes of one ROM file.
///
/// The image owns a private copy, so nothing the caller does to its own
/// buffer afterwards can change what a manifest hash or a checksum verdict
/// was computed over. Multi-byte readers take the byte order explicitly:
/// a default would silently read the wrong value on the other CPU family.
final class RomImage {
  /// Largest image accepted. Bounds every buffer derived from an import.
  static const int maxLength = 8 * 1024 * 1024;

  final Uint8List _bytes;

  RomImage._(this._bytes);

  /// Copies [source] into a new image.
  ///
  /// Throws [RomImageRejected] for empty or oversize input and for any
  /// element that is not a byte.
  factory RomImage.fromBytes(List<int> source) {
    final length = source.length;
    if (length == 0) {
      throw RomImageRejected(RomImageRejection.empty, length);
    }
    if (length > maxLength) {
      throw RomImageRejected(RomImageRejection.oversize, length);
    }
    if (source is! Uint8List) {
      for (final value in source) {
        if (value < 0 || value > 0xFF) {
          throw RomImageRejected(RomImageRejection.nonByteValue, length);
        }
      }
    }
    return RomImage._(Uint8List.fromList(source));
  }

  late final ByteData _view = ByteData.sublistView(_bytes);

  /// Read-only view of the bytes. Writing through it throws.
  late final Uint8List bytes = _bytes.asUnmodifiableView();

  /// SHA-256 of the whole image, lowercase hex.
  late final String sha256 = sha256Hex(_bytes);

  int get length => _bytes.length;

  /// The whole image as one interval.
  AddressInterval get extent => AddressInterval(start: 0, length: length);

  /// A fresh mutable copy, for building an edited image.
  Uint8List toBytes() => Uint8List.fromList(_bytes);

  void _check(int offset, int width) {
    if (offset < 0 || width <= 0 || offset > length - width) {
      throw RomRangeError(offset: offset, width: width, imageLength: length);
    }
  }

  int readU8(int offset) {
    _check(offset, 1);
    return _view.getUint8(offset);
  }

  int readI8(int offset) {
    _check(offset, 1);
    return _view.getInt8(offset);
  }

  int readU16(int offset, Endian endian) {
    _check(offset, 2);
    return _view.getUint16(offset, endian);
  }

  int readI16(int offset, Endian endian) {
    _check(offset, 2);
    return _view.getInt16(offset, endian);
  }

  int readU32(int offset, Endian endian) {
    _check(offset, 4);
    return _view.getUint32(offset, endian);
  }

  int readI32(int offset, Endian endian) {
    _check(offset, 4);
    return _view.getInt32(offset, endian);
  }

  double readF32(int offset, Endian endian) {
    _check(offset, 4);
    return _view.getFloat32(offset, endian);
  }

  /// A copy of the bytes in [interval].
  Uint8List slice(AddressInterval interval) {
    _check(interval.start, interval.length);
    return Uint8List.fromList(
      Uint8List.sublistView(_bytes, interval.start, interval.end),
    );
  }
}

/// A run of identical bytes seen in an image.
final class UniformRun {
  final AddressInterval interval;
  final int byteValue;

  const UniformRun(this.interval, this.byteValue);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UniformRun &&
          interval == other.interval &&
          byteValue == other.byteValue;

  @override
  int get hashCode => Object.hash(interval, byteValue);

  @override
  String toString() =>
      'UniformRun($interval, 0x${byteValue.toRadixString(16)})';
}

/// Smallest run [observeUniformRuns] reports. Bounds the result list to
/// `RomImage.maxLength / minUniformRunLength` entries.
const int minUniformRunLength = 16;

/// Lists runs of at least [minLength] identical bytes.
///
/// This is an observation about bytes and nothing more. Erased flash, real
/// padding and a tool's invented filler all look the same, so the result must
/// never be turned into a coverage kind by itself: only the party that knows
/// how the file was produced may state that a region is a synthetic fill.
///
/// Throws [ArgumentError] when [minLength] is below [minUniformRunLength].
List<UniformRun> observeUniformRuns(RomImage image, {required int minLength}) {
  if (minLength < minUniformRunLength) {
    throw ArgumentError.value(
      minLength,
      'minLength',
      'Must be at least $minUniformRunLength.',
    );
  }
  final bytes = image.bytes;
  final runs = <UniformRun>[];
  var runStart = 0;
  for (var i = 1; i <= bytes.length; i++) {
    if (i < bytes.length && bytes[i] == bytes[runStart]) continue;
    if (i - runStart >= minLength) {
      runs.add(
        UniformRun(AddressInterval.fromBounds(runStart, i), bytes[runStart]),
      );
    }
    runStart = i;
  }
  return List.unmodifiable(runs);
}
