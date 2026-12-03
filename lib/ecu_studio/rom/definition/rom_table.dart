library;

// Decoding calibration tables out of an image and encoding edits back into
// byte patches. Offline only: nothing here talks to an ECU.
//
// Reading rules established from the upstream readers:
//
//  * Cell order. The cell at column `x`, row `y` is cell number
//    `y * sizeX + x`: rows are stored one after another, each row running
//    along the X axis. RomRaider@9ee89f86
//    `src/main/java/com/romraider/maps/Table3D.java:186-212` (outer loop
//    over the Y size, inner over the X size, one cell per step) and
//    FastECU@7361fafc `calibration_maps.cpp:467-485` (`yPos = i / xSize`)
//    agree. That holds only without `swapxy`/`flipx`/`flipy`, and a table
//    carrying those is not viewable in the first place.
//  * Integer cells are sign-extended or not according to the storage type
//    (RomRaider@9ee89f86 `xml/RomAttributeParser.java:133-178`).
//  * A value typed by the user goes through the definition's inverse
//    expression and is rounded with Java's `Math.round`, i.e. half-way
//    cases go toward positive infinity (RomRaider@9ee89f86
//    `maps/DataCell.java:428-450`). tuneforge@2c384000
//    `crates/tuneforge-rom/src/decode.rs:88-117` rounds half away from zero
//    instead; RomRaider is followed because its definitions are the ones
//    being read.
//
// Both of those readers clamp an out-of-range value into the storage type
// (`DataCell.java:488-497`, `decode.rs:91-116`). Here it is a typed
// rejection: a clamped cell is a value nobody asked for.

import 'dart:math' as math;
import 'dart:typed_data';

import '../../core/address_interval.dart';
import 'rom_definition.dart';
import 'scaling_expression.dart';

/// Most diagnostics returned for one table.
const int maxTableDiagnostics = 1024;

enum TableDecodeFailure {
  /// The table has unresolved, unsupported or invalid attributes.
  notViewable,

  /// A cell lies outside the image.
  outOfBounds,
}

final class TableDecodeException implements Exception {
  final TableDecodeFailure reason;
  final String tableName;

  /// Address of the first byte that could not be read.
  final int? address;

  const TableDecodeException(this.reason, this.tableName, {this.address});

  @override
  String toString() =>
      'TableDecodeException(${reason.name}, $tableName'
      '${address == null ? '' : ', 0x${address!.toRadixString(16)}'})';
}

/// One decoded cell.
final class CellValue {
  /// The stored number: an `int` for integer storage, a `double` for
  /// float32. A float32 cell holds whatever bit pattern the image has, so
  /// this can be NaN or infinite; [value] never is.
  final num raw;

  /// The engineering value, or null with the reason in [failure].
  final double? value;
  final ScalingEvalFailure? failure;

  const CellValue._(this.raw, this.value, this.failure);

  @override
  String toString() => 'CellValue($raw -> ${value ?? failure?.name})';
}

final class DecodedAxis {
  final TableDefinition definition;

  /// Cells read from the image. Empty for a static axis.
  final List<CellValue> values;

  /// Labels of a static axis. Empty otherwise.
  final List<String> labels;

  DecodedAxis._(this.definition, List<CellValue> values, List<String> labels)
    : values = List.unmodifiable(values),
      labels = List.unmodifiable(labels);

  int get length => definition.isStatic ? labels.length : values.length;
}

final class DecodedTable {
  final TableDefinition definition;
  final int sizeX;
  final int sizeY;

  /// Cells in storage order: index `y * sizeX + x`.
  final List<CellValue> cells;
  final DecodedAxis? xAxis;
  final DecodedAxis? yAxis;

  DecodedTable._(
    this.definition,
    this.sizeX,
    this.sizeY,
    List<CellValue> cells,
    this.xAxis,
    this.yAxis,
  ) : cells = List.unmodifiable(cells);

  /// The cell at column [x] (along the X axis) and row [y].
  CellValue cellAt(int x, int y) {
    RangeError.checkValidIndex(x, null, 'x', sizeX);
    RangeError.checkValidIndex(y, null, 'y', sizeY);
    return cells[y * sizeX + x];
  }
}

Endian _platformEndian(TableEndian? endian) =>
    endian == TableEndian.little ? Endian.little : Endian.big;

num _readRaw(ByteData image, int offset, StorageType type, Endian endian) =>
    switch (type) {
      StorageType.uint8 => image.getUint8(offset),
      StorageType.int8 => image.getInt8(offset),
      StorageType.uint16 => image.getUint16(offset, endian),
      StorageType.int16 => image.getInt16(offset, endian),
      StorageType.uint32 => image.getUint32(offset, endian),
      StorageType.int32 => image.getInt32(offset, endian),
      StorageType.float32 => image.getFloat32(offset, endian),
    };

List<CellValue> _readCells(TableDefinition table, ByteData image) {
  final address =
      table.storageAddress! - table.ramOffsetFor(image.lengthInBytes);
  final type = table.storageType!;
  final count = table.cellCount!;
  final endian = _platformEndian(table.endian);
  final scaling = table.scaling?.compiled;
  final cells = <CellValue>[];
  for (var i = 0; i < count; i++) {
    final offset = address + i * type.byteSize;
    // Checked for every cell, with the failing address reported: a table
    // that runs off the end of the image is a wrong definition for this
    // image, and FastECU's answer of reading it as 0 (FastECU@7361fafc
    // `file_actions.cpp:2083-2084`) would show a calibration value that is
    // not there.
    if (offset < 0 || offset + type.byteSize > image.lengthInBytes) {
      throw TableDecodeException(
        TableDecodeFailure.outOfBounds,
        table.name,
        address: offset,
      );
    }
    final raw = _readRaw(image, offset, type, endian);
    if (scaling == null) {
      cells.add(CellValue._(raw, null, ScalingEvalFailure.noScaling));
    } else {
      final result = scaling.toEngineering(raw);
      cells.add(CellValue._(raw, result.value, result.failure));
    }
  }
  return cells;
}

DecodedAxis? _decodeAxis(TableDefinition? axis, ByteData image) {
  if (axis == null) return null;
  if (axis.isStatic) return DecodedAxis._(axis, const [], axis.staticLabels);
  return DecodedAxis._(axis, _readCells(axis, image), const []);
}

/// Reads [table] and its axes out of [image].
///
/// The internal ID must match the supplied byte view. RomRaider file-size
/// offsets apply equally to the table and its axes.
/// Throws [TableDecodeException]; never returns a partly read table.
DecodedTable decodeTable(TableDefinition table, ByteData image) {
  if (!table.isViewable ||
      table.matchesImage(Uint8List.sublistView(image)) !=
          ImageMatchVerdict.match) {
    throw TableDecodeException(TableDecodeFailure.notViewable, table.name);
  }
  if (table.isStatic) {
    return DecodedTable._(
      table,
      table.sizeX!,
      table.sizeY!,
      const [],
      null,
      null,
    );
  }
  return DecodedTable._(
    table,
    table.sizeX!,
    table.sizeY!,
    _readCells(table, image),
    _decodeAxis(table.xAxis, image),
    _decodeAxis(table.yAxis, image),
  );
}

enum TableEncodeFailure {
  notViewable,

  /// No inverse, an invalid inverse, or one that disagrees with the forward
  /// expression. See [TableEncodeException.writability].
  readOnly,
  nonFiniteInput,

  /// Outside the `min`/`max` the definition declares for the scaling.
  outsideDeclaredRange,

  /// The inverse expression could not be evaluated at this value.
  inverseFailed,

  /// The raw value does not fit the storage type.
  outsideStorageRange,

  /// A cell index outside the table.
  cellOutOfRange,

  /// Two changes address the same cell.
  duplicateCell,
  imageMismatch,
}

final class TableEncodeException implements Exception {
  final TableEncodeFailure reason;
  final String tableName;
  final TableWritability? writability;
  final ScalingEvalFailure? evalFailure;

  const TableEncodeException(
    this.reason,
    this.tableName, {
    this.writability,
    this.evalFailure,
  });

  @override
  String toString() => 'TableEncodeException(${reason.name}, $tableName)';
}

final class EncodedCell {
  /// The raw number stored: an `int`, or for float32 the value after
  /// narrowing to 32 bits.
  final num raw;
  final Uint8List bytes;

  const EncodedCell._(this.raw, this.bytes);
}

/// Largest finite float32, (2 - 2^-23) * 2^127.
const double _maxFloat32 = 3.4028234663852886e38;

/// Converts an engineering value into the bytes of one cell of [table].
///
/// The value goes through the definition's own inverse expression. A value
/// outside the declared range or the storage type is refused; nothing is
/// clamped or wrapped. Stored bytes are decoded and checked against the
/// requested value. Fixed decimal formats allow half a last-place unit.
/// With no display format, the storage type supplies the rounding interval.
EncodedCell encodeCell(TableDefinition table, double engineeringValue) {
  if (!table.isViewable || table.isStatic) {
    throw TableEncodeException(TableEncodeFailure.notViewable, table.name);
  }
  if (table.writability != TableWritability.writable) {
    throw TableEncodeException(
      TableEncodeFailure.readOnly,
      table.name,
      writability: table.writability,
    );
  }
  if (!engineeringValue.isFinite) {
    throw TableEncodeException(TableEncodeFailure.nonFiniteInput, table.name);
  }
  final scaling = table.scaling!;
  final declaredMin = scaling.min;
  final declaredMax = scaling.max;
  if (declaredMin != null && declaredMax != null) {
    // Some definitions write the bounds of a descending scale reversed.
    final low = declaredMin < declaredMax ? declaredMin : declaredMax;
    final high = declaredMin < declaredMax ? declaredMax : declaredMin;
    if (engineeringValue < low || engineeringValue > high) {
      throw TableEncodeException(
        TableEncodeFailure.outsideDeclaredRange,
        table.name,
      );
    }
  } else if ((declaredMin != null && engineeringValue < declaredMin) ||
      (declaredMax != null && engineeringValue > declaredMax)) {
    throw TableEncodeException(
      TableEncodeFailure.outsideDeclaredRange,
      table.name,
    );
  }
  final result = scaling.compiled!.toRaw(engineeringValue);
  final exact = result.value;
  if (exact == null) {
    throw TableEncodeException(
      TableEncodeFailure.inverseFailed,
      table.name,
      evalFailure: result.failure,
    );
  }
  final type = table.storageType!;
  final endian = _platformEndian(table.endian);
  final data = ByteData(type.byteSize);
  if (type.isFloat) {
    if (exact.abs() > _maxFloat32) {
      throw TableEncodeException(
        TableEncodeFailure.outsideStorageRange,
        table.name,
      );
    }
    data.setFloat32(0, exact, endian);
    final stored = data.getFloat32(0, endian);
    if (stored == 0 && exact != 0) {
      throw TableEncodeException(
        TableEncodeFailure.outsideStorageRange,
        table.name,
      );
    }
    return _checkStored(table, engineeringValue, exact, data, endian);
  }
  // Validate the continuous inverse before RomRaider rounds the raw value.
  final roundTrip = scaling.compiled!.toEngineering(exact).value;
  if (roundTrip == null ||
      !_withinDoublePrecision(roundTrip, engineeringValue)) {
    throw TableEncodeException(TableEncodeFailure.inverseFailed, table.name);
  }
  // Compare the fraction without adding to x: adding 0.5 rounds the
  // double immediately below +0.5 up to 1.0 before floor can see it.
  final lower = exact.floorToDouble();
  final rounded = exact - lower < 0.5 ? lower : lower + 1;
  if (rounded < type.minRaw || rounded > type.maxRaw) {
    throw TableEncodeException(
      TableEncodeFailure.outsideStorageRange,
      table.name,
    );
  }
  final raw = rounded.toInt();
  switch (type) {
    case StorageType.uint8:
      data.setUint8(0, raw);
    case StorageType.int8:
      data.setInt8(0, raw);
    case StorageType.uint16:
      data.setUint16(0, raw, endian);
    case StorageType.int16:
      data.setInt16(0, raw, endian);
    case StorageType.uint32:
      data.setUint32(0, raw, endian);
    case StorageType.int32:
      data.setInt32(0, raw, endian);
    case StorageType.float32:
      throw StateError('float32 is handled above');
  }
  return _checkStored(table, engineeringValue, exact, data, endian);
}

// Allow eight double epsilons for arithmetic in the forward and inverse
// expressions. Scaling by the operands keeps the allowance small near zero.
bool _withinDoublePrecision(double a, double b) =>
    a == b ||
    (a - b).abs() <= math.max(a.abs(), b.abs()) * 1.7763568394002505e-15;

// Fixed decimal places in RomRaider DecimalFormat and EcuFlash printf formats.
final _decimalFormat = RegExp(r'^[#0]+(?:\.([#0]+))?$');
final _printfFormat = RegExp(r'^%\.(\d{1,3})f$');

double? _displayTolerance(String format) {
  final decimal = _decimalFormat.firstMatch(format);
  final printf = _printfFormat.firstMatch(format);
  final digits = decimal != null
      ? decimal.group(1)?.length ?? 0
      : printf == null
      ? null
      : int.parse(printf.group(1)!);
  return digits == null ? null : 0.5 * math.pow(10.0, -digits);
}

/// Decode the bytes actually returned to the caller. Without a declared
/// decimal format, the raw storage type supplies the quantization interval.
EncodedCell _checkStored(
  TableDefinition table,
  double requested,
  double exact,
  ByteData bytes,
  Endian endian,
) {
  final type = table.storageType!;
  final scaling = table.scaling!;
  final stored = _readRaw(bytes, 0, type, endian);
  final decoded = scaling.compiled!.toEngineering(stored).value;
  final failure = TableEncodeException(
    TableEncodeFailure.inverseFailed,
    table.name,
  );
  if (decoded == null) throw failure;
  if (decoded != requested) {
    final format = scaling.format;
    if (format != null) {
      final tolerance = _displayTolerance(format.trim());
      if (tolerance == null || (decoded - requested).abs() > tolerance) {
        throw failure;
      }
    } else {
      final atInverse = scaling.compiled!.toEngineering(exact).value;
      if (atInverse == null || !_withinDoublePrecision(atInverse, requested)) {
        throw failure;
      }
      if (exact != stored) {
        final boundary = _roundingBoundary(stored, exact, bytes, endian, type);
        final edge = scaling.compiled!.toEngineering(boundary).value;
        if (edge == null ||
            requested < math.min(decoded, edge) ||
            requested > math.max(decoded, edge)) {
          throw failure;
        }
      }
    }
  }
  return EncodedCell._(stored, bytes.buffer.asUint8List());
}

// Compare the engineering endpoints directly. Subtracting a distant
// request from two almost equal neighbors can make their errors identical.
double _roundingBoundary(
  num stored,
  double exact,
  ByteData bytes,
  Endian endian,
  StorageType type,
) {
  final direction = exact > stored ? 1 : -1;
  if (!type.isFloat) return stored + direction * 0.5;
  final bits = bytes.getUint32(0, endian);
  final next = stored == 0
      ? (direction > 0 ? 1 : 0x80000001)
      : bits + (stored > 0 ? direction : -direction);
  final adjacent = ByteData(4)..setUint32(0, next);
  return (stored + adjacent.getFloat32(0)) / 2;
}

/// One requested change: the cell at column [x], row [y] becomes [value]
/// (an engineering value).
final class CellChange {
  final int x;
  final int y;
  final double value;

  const CellChange({required this.x, required this.y, required this.value});
}

/// The exact byte patches for a set of cell changes to one table.
///
/// Patches only ever touch the data footprint of the table passed in. An
/// axis is changed only by building an edit for the axis table itself
/// (`table.xAxis`), never as a side effect of editing the table it belongs
/// to.
final class TableEdit {
  final TableDefinition table;

  /// One patch per changed cell, sorted by address.
  final List<({int address, Uint8List bytes})> patches;

  TableEdit._(this.table, List<({int address, Uint8List bytes})> patches)
    : patches = List.unmodifiable(patches);

  /// Encodes [changes]. Throws [TableEncodeException] if any single change
  /// is refused; a partial edit is never returned.
  factory TableEdit.build(
    TableDefinition table,
    List<CellChange> changes, {
    required Uint8List image,
  }) {
    if (!table.isViewable || table.isStatic) {
      throw TableEncodeException(TableEncodeFailure.notViewable, table.name);
    }
    final shift = table.ramOffsetFor(image.length);
    if (table.matchesImage(image) != ImageMatchVerdict.match ||
        table.footprint.any(
          (region) =>
              region.start - shift < 0 || region.end - shift > image.length,
        )) {
      throw TableEncodeException(TableEncodeFailure.imageMismatch, table.name);
    }
    final original = table.dataFootprint!;
    final footprint = AddressInterval(
      start: original.start - shift,
      length: original.length,
    );
    final sizeX = table.sizeX!;
    final sizeY = table.sizeY!;
    final byteSize = table.storageType!.byteSize;
    final seen = <int>{};
    final patches = <({int address, Uint8List bytes})>[];
    for (final change in changes) {
      if (change.x < 0 ||
          change.x >= sizeX ||
          change.y < 0 ||
          change.y >= sizeY) {
        throw TableEncodeException(
          TableEncodeFailure.cellOutOfRange,
          table.name,
        );
      }
      final index = change.y * sizeX + change.x;
      if (!seen.add(index)) {
        throw TableEncodeException(
          TableEncodeFailure.duplicateCell,
          table.name,
        );
      }
      final encoded = encodeCell(table, change.value);
      final address = footprint.start + index * byteSize;
      // Independent of the index check above: whatever the arithmetic did,
      // a patch outside the table's own bytes never leaves this function.
      if (!footprint.containsInterval(
        AddressInterval(start: address, length: encoded.bytes.length),
      )) {
        throw TableEncodeException(
          TableEncodeFailure.cellOutOfRange,
          table.name,
        );
      }
      patches.add((address: address, bytes: encoded.bytes));
    }
    patches.sort((a, b) => a.address.compareTo(b.address));
    return TableEdit._(table, patches);
  }
}

enum TableDiagnosticCode {
  /// Axis values are neither strictly rising nor strictly falling.
  axisNotMonotonic,
  axisAllEqual,
  valueBelowDeclaredMin,
  valueAboveDeclaredMax,

  /// A cell has no engineering value.
  valueUnavailable,

  /// More diagnostics exist than [maxTableDiagnostics].
  truncated,
}

final class TableDiagnostic {
  final TableDiagnosticCode code;
  final FootprintRole role;

  /// Cell index in storage order, when one cell is concerned.
  final int? index;

  const TableDiagnostic(this.code, this.role, [this.index]);

  @override
  bool operator ==(Object other) =>
      other is TableDiagnostic &&
      code == other.code &&
      role == other.role &&
      index == other.index;

  @override
  int get hashCode => Object.hash(code, role, index);

  @override
  String toString() =>
      'TableDiagnostic(${code.name}, ${role.name}'
      '${index == null ? '' : ', $index'})';
}

/// Plausibility hints about a decoded table.
///
/// These flag shapes that usually mean the definition does not fit the
/// image (an axis that goes up and down, an axis of identical values, a
/// value outside the range the definition itself declares). They say
/// nothing about whether a calibration is safe for an engine: a table with
/// no diagnostics can still destroy one.
List<TableDiagnostic> tableDiagnostics(DecodedTable decoded) {
  final result = <TableDiagnostic>[];
  void range(
    FootprintRole role,
    List<CellValue> cells,
    ScalingDefinition? scaling,
  ) {
    final declaredMin = scaling?.min;
    final declaredMax = scaling?.max;
    final low = declaredMin != null && declaredMax != null
        ? (declaredMin < declaredMax ? declaredMin : declaredMax)
        : declaredMin;
    final high = declaredMin != null && declaredMax != null
        ? (declaredMin < declaredMax ? declaredMax : declaredMin)
        : declaredMax;
    for (var i = 0; i < cells.length; i++) {
      final value = cells[i].value;
      if (value == null) {
        if (cells[i].failure != ScalingEvalFailure.noScaling) {
          result.add(
            TableDiagnostic(TableDiagnosticCode.valueUnavailable, role, i),
          );
        }
      } else if (low != null && value < low) {
        result.add(
          TableDiagnostic(TableDiagnosticCode.valueBelowDeclaredMin, role, i),
        );
      } else if (high != null && value > high) {
        result.add(
          TableDiagnostic(TableDiagnosticCode.valueAboveDeclaredMax, role, i),
        );
      }
    }
  }

  void axis(FootprintRole role, DecodedAxis? axis) {
    if (axis == null || axis.definition.isStatic) return;
    final cells = axis.values;
    range(role, cells, axis.definition.scaling);
    if (cells.length < 2) return;
    // Compared on raw values when there is no scaling, so an unscaled axis
    // is still checked.
    final values = [for (final cell in cells) cell.value ?? cell.raw];
    if (cells.any(
      (cell) =>
          cell.value == null && cell.failure != ScalingEvalFailure.noScaling,
    )) {
      return;
    }
    if (values.every((value) => value == values.first)) {
      result.add(TableDiagnostic(TableDiagnosticCode.axisAllEqual, role));
      return;
    }
    final rising = values[1] > values[0];
    for (var i = 1; i < values.length; i++) {
      final step = values[i] - values[i - 1];
      if (step == 0 || (step > 0) != rising) {
        result.add(
          TableDiagnostic(TableDiagnosticCode.axisNotMonotonic, role, i),
        );
        return;
      }
    }
  }

  axis(FootprintRole.xAxis, decoded.xAxis);
  axis(FootprintRole.yAxis, decoded.yAxis);
  range(FootprintRole.data, decoded.cells, decoded.definition.scaling);
  if (result.length > maxTableDiagnostics) {
    return [
      ...result.take(maxTableDiagnostics),
      const TableDiagnostic(TableDiagnosticCode.truncated, FootprintRole.data),
    ];
  }
  return result;
}
