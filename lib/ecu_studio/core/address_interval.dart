library;

/// A half-open byte range `[start, end)` in an ECU address space or a file.
///
/// ROM coverage, protected regions, table footprints and checksum regions are
/// all expressed with this one type so that "does this edit touch a protected
/// byte" is the same comparison everywhere.
final class AddressInterval implements Comparable<AddressInterval> {
  /// Largest address ECU Studio represents (32-bit address space).
  static const int maxAddress = 0xFFFFFFFF;

  final int start;
  final int length;

  AddressInterval({required this.start, required this.length}) {
    _checkStart(start);
    if (length <= 0) {
      throw ArgumentError.value(length, 'length', 'Must be positive.');
    }
    if (length > 0x100000000 - start) {
      throw ArgumentError.value(
        length,
        'length',
        'Interval runs past the 32-bit address space.',
      );
    }
  }

  factory AddressInterval.fromBounds(int start, int endExclusive) {
    _checkStart(start);
    if (endExclusive <= start || endExclusive > 0x100000000) {
      throw ArgumentError.value(endExclusive, 'endExclusive');
    }
    return AddressInterval(start: start, length: endExclusive - start);
  }

  static void _checkStart(int start) {
    if (start < 0 || start > maxAddress) {
      throw ArgumentError.value(start, 'start', 'Out of 32-bit range.');
    }
  }

  /// First address past the interval.
  int get end => start + length;

  bool contains(int address) => address >= start && address < end;

  bool containsInterval(AddressInterval other) =>
      other.start >= start && other.end <= end;

  bool overlaps(AddressInterval other) =>
      start < other.end && other.start < end;

  /// The shared part of two intervals, or null when they do not overlap.
  AddressInterval? intersection(AddressInterval other) {
    final lo = start > other.start ? start : other.start;
    final hi = end < other.end ? end : other.end;
    if (hi <= lo) return null;
    return AddressInterval.fromBounds(lo, hi);
  }

  /// Sorts [intervals] and merges any that overlap or touch.
  static List<AddressInterval> normalise(Iterable<AddressInterval> intervals) {
    final sorted = intervals.toList()..sort();
    final merged = <AddressInterval>[];
    for (final interval in sorted) {
      if (merged.isNotEmpty && interval.start <= merged.last.end) {
        final last = merged.removeLast();
        final end = interval.end > last.end ? interval.end : last.end;
        merged.add(AddressInterval.fromBounds(last.start, end));
      } else {
        merged.add(interval);
      }
    }
    return List.unmodifiable(merged);
  }

  /// The parts of [whole] that none of [covered] reaches.
  static List<AddressInterval> gaps(
    AddressInterval whole,
    Iterable<AddressInterval> covered,
  ) {
    final result = <AddressInterval>[];
    var cursor = whole.start;
    for (final interval in normalise(covered)) {
      final clipped = interval.intersection(whole);
      if (clipped == null) continue;
      if (clipped.start > cursor) {
        result.add(AddressInterval.fromBounds(cursor, clipped.start));
      }
      if (clipped.end > cursor) cursor = clipped.end;
    }
    if (cursor < whole.end) {
      result.add(AddressInterval.fromBounds(cursor, whole.end));
    }
    return List.unmodifiable(result);
  }

  /// Total bytes in [intervals] after merging overlaps.
  static int totalLength(Iterable<AddressInterval> intervals) =>
      normalise(intervals).fold(0, (sum, interval) => sum + interval.length);

  Map<String, Object> toJson() => {'start': start, 'length': length};

  static AddressInterval fromJson(Object? json) {
    if (json is! Map) {
      throw const FormatException('Address interval must be an object.');
    }
    final start = json['start'];
    final length = json['length'];
    if (start is! int || length is! int) {
      throw const FormatException(
        'Address interval needs integer start and length.',
      );
    }
    try {
      return AddressInterval(start: start, length: length);
    } on ArgumentError catch (error) {
      throw FormatException('Invalid address interval: ${error.message}');
    }
  }

  @override
  int compareTo(AddressInterval other) {
    final byStart = start.compareTo(other.start);
    return byStart != 0 ? byStart : length.compareTo(other.length);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AddressInterval &&
          start == other.start &&
          length == other.length;

  @override
  int get hashCode => Object.hash(start, length);

  @override
  String toString() =>
      '[0x${start.toRadixString(16).toUpperCase()}, '
      '0x${end.toRadixString(16).toUpperCase()})';
}
