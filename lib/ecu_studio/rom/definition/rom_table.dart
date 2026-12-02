/// Decoding calibration tables out of an image and encoding edits back into
/// byte patches. Offline only: nothing here talks to an ECU.
///
/// Reading rules established from the upstream readers:
///
///  * Cell order. The cell at column `x`, row `y` is cell number
///    `y * sizeX + x`: rows are stored one after another, each row running
///    along the X axis. RomRaider@9ee89f86
///    `src/main/java/com/romraider/maps/Table3D.java:186-212` (outer loop
///    over the Y size, inner over the X size, one cell per step) and
///    FastECU@7361fafc `calibration_maps.cpp:467-485` (`yPos = i / xSize`)
///    agree. That holds only without `swapxy`/`flipx`/`flipy`, and a table
///    carrying those is not viewable in the first place.
///  * Integer cells are sign-extended or not according to the storage type
///    (RomRaider@9ee89f86 `xml/RomAttributeParser.java:133-178`).
///  * A value typed by the user goes through the definition's inverse
///    expression and is rounded with Java's `Math.round`, i.e. half-way
///    cases go toward positive infinity (RomRaider@9ee89f86
///    `maps/DataCell.java:428-450`). tuneforge@2c384000
///    `crates/tuneforge-rom/src/decode.rs:88-117` rounds half away from zero
///    instead; RomRaider is followed because its definitions are the ones
///    being read.
///
/// Both of those readers clamp an out-of-range value into the storage type
/// (`DataCell.java:488-497`, `decode.rs:91-116`). Here it is a typed
/// rejection: a clamped cell is a value nobody asked for.
library;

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

List<CellValue> _readCells(TableDefinition table, ByteData image) {
  final address = table.storageAddress!;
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
    final num raw = switch (type) {
      StorageType.uint8 => image.getUint8(offset),
      StorageType.int8 => image.getInt8(offset),
      StorageType.uint16 => image.getUint16(offset, endian),
      StorageType.int16 => image.getInt16(offset, endian),
      StorageType.uint32 => image.getUint32(offset, endian),
      StorageType.int32 => image.getInt32(offset, endian),
      StorageType.float32 => image.getFloat32(offset, endian),
    };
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
/// Addresses are offsets into [image]. No RAM offset or address translation
/// is applied, so [image] must be the file the definition describes.
/// Throws [TableDecodeException]; never returns a partly read table.
DecodedTable decodeTable(TableDefinition table, ByteData image) {
  if (!table.isViewable) {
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
/// clamped or wrapped.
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
    return EncodedCell._(data.getFloat32(0, endian), data.buffer.asUint8List());
  }
  // Java Math.round: floor(x + 0.5).
  final rounded = (exact + 0.5).floorToDouble();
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
  return EncodedCell._(raw, data.buffer.asUint8List());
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
  factory TableEdit.build(TableDefinition table, List<CellChange> changes) {
    if (!table.isViewable || table.isStatic) {
      throw TableEncodeException(TableEncodeFailure.notViewable, table.name);
    }
    final footprint = table.dataFootprint!;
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
      final address = table.storageAddress! + index * byteSize;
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
