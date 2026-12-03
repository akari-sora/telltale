/// CSV export of SSM samples in the shape RomRaider's file logger writes.
///
/// Conventions taken from RomRaider (GPL-2.0-or-later)
/// RomRaider/RomRaider@9ee89f863c653105c673c694216128b8a426c352:
/// - `src/main/java/com/romraider/logger/ecu/ui/handler/file/FileLoggerImpl.java`
///   lines 96-101: the first header is `Time`, with ` (msec)` appended when
///   times are relative; lines 126-127: each row starts with whole
///   milliseconds since the first written row.
/// - `src/main/java/com/romraider/logger/ecu/ui/handler/file/FileUpdateHandlerImpl.java`
///   lines 193-195: each further header is `<name> (<units>)`; line 204: one
///   delimiter before every value.
/// No code was copied.
///
/// Deliberate differences, because the source behaviour is either
/// locale-dependent or loses information:
/// - The delimiter is always a comma. RomRaider switches to a semicolon for a
///   list of locales (FileUpdateHandlerImpl.java lines 47-63).
/// - The line terminator is always a line feed. RomRaider uses the platform
///   separator (FileLoggerImpl.java line 41).
/// - Fields are quoted per RFC 4180 when they contain a comma, quote or line
///   break. RomRaider never quotes, so such a name would shift its columns.
/// - RomRaider only writes a row once every column has a value
///   (FileUpdateHandlerImpl.java line 94). Here a failed reading is an empty
///   field, so the gap stays visible and nothing is carried over.
/// - A value that rounds to zero is written without a minus sign.
/// - A header that begins with `=`, `+`, `-` or `@` gets a leading `'`, so a
///   name from an imported definition cannot act as a spreadsheet formula.
library;

import 'dart:typed_data';

import 'logger_definition.dart';
import 'ssm_logger.dart';

/// Header of the time column when times are relative to the first row.
const String ssmCsvTimeHeader = 'Time (msec)';

/// Prefix of the optional first line naming the ECU id. RomRaider has no such
/// line; it exists only when the caller asks for it.
const String ssmCsvEcuIdPrefix = '# ECU ID: ';

const String ssmCsvRigSource = '# Source: simulated adapter (rig build, network simulator)';

final RegExp _ecuIdPattern = RegExp(r'^[0-9A-F]{10}$');

/// One value column.
class SsmCsvColumn {
  SsmCsvColumn({
    required this.id,
    required this.name,
    required this.units,
    required this.decimals,
  }) {
    if (decimals < 0 || decimals > 6) {
      throw ArgumentError.value(decimals, 'decimals');
    }
  }

  SsmCsvColumn.forParameter(SsmResolvedParameter parameter)
    : this(
        id: parameter.id,
        name: parameter.name,
        units: parameter.units,
        decimals: parameter.decimals,
      );

  final String id;
  final String name;
  final String units;

  /// Digits after the decimal point, 0 to 6 as the definition format allows.
  final int decimals;
}

/// Renders [samples] as CSV text.
///
/// The output never contains a VIN or a device identifier, because neither is
/// an input. The ECU id appears only when [ecuId] is given.
String ssmSamplesToCsv({
  required List<SsmCsvColumn> columns,
  required List<SsmSample> samples,
  String? ecuId,
  bool simulatedRigNetwork = false,
}) {
  final out = StringBuffer();
  if (simulatedRigNetwork) out.writeln(ssmCsvRigSource);
  if (ecuId != null) {
    if (!_ecuIdPattern.hasMatch(ecuId)) {
      throw ArgumentError.value(ecuId, 'ecuId');
    }
    out
      ..write(ssmCsvEcuIdPrefix)
      ..write(ecuId)
      ..write('\n');
  }
  out.write(ssmCsvTimeHeader);
  for (final column in columns) {
    out
      ..write(',')
      ..write(_field(_inert('${column.name} (${column.units})')));
  }
  out.write('\n');
  int? first;
  var previous = 0;
  for (final sample in samples) {
    first ??= sample.timestampMicros;
    final elapsed = sample.timestampMicros - first;
    if (elapsed < previous) {
      throw ArgumentError.value(
        sample.timestampMicros,
        'samples',
        'timestamps must not decrease',
      );
    }
    previous = elapsed;
    out.write(elapsed ~/ 1000);
    for (final column in columns) {
      out.write(',');
      // A number is written only for a reading whose status is ok and that
      // carries a scaled value. The status is checked on its own account, not
      // inferred from the value being present: a failed reading must come out
      // as an empty field even if it somehow held a number.
      final value = sample.values[column.id];
      final scaled = value?.scaled;
      if (value != null &&
          value.status == SsmValueStatus.ok &&
          scaled != null) {
        out.write(ssmFormatFixed(scaled, column.decimals));
      }
    }
    out.write('\n');
  }
  return out.toString();
}

/// Stops a spreadsheet from treating an imported name as a formula. Names
/// come from an untrusted definition file.
String _inert(String text) {
  if (text.isEmpty) return text;
  const triggers = ['=', '+', '-', '@', '\t', '\r'];
  return triggers.contains(text[0]) ? "'$text" : text;
}

String _field(String text) {
  final needsQuotes =
      text.contains(',') ||
      text.contains('"') ||
      text.contains('\n') ||
      text.contains('\r');
  if (!needsQuotes) return text;
  return '"${text.replaceAll('"', '""')}"';
}

/// Formats [value] with exactly [decimals] fraction digits, rounding the
/// exact binary value half-to-even, with `.` as the decimal separator on
/// every platform.
///
/// Half-even is believed to be what RomRaider's number formatter does by
/// default; that could not be confirmed from the source tree, so the rule is
/// fixed here and tested. A result that rounds to zero is written without a
/// minus sign.
String ssmFormatFixed(double value, int decimals) {
  if (!value.isFinite) throw ArgumentError.value(value, 'value');
  if (decimals < 0 || decimals > 6) {
    throw ArgumentError.value(decimals, 'decimals');
  }
  // An IEEE 754 double is exactly mantissa * 2^exponent, so the scaled value
  // can be rounded with integer arithmetic and no second rounding error.
  // Read as two 32-bit halves: 64-bit integer access is not available on
  // every Dart platform.
  final data = ByteData(8)..setFloat64(0, value);
  final high = data.getUint32(0);
  final low = data.getUint32(4);
  final negative = (high >> 31) != 0;
  final biased = (high >> 20) & 0x7FF;
  var mantissa = (BigInt.from(high & 0xFFFFF) << 32) | BigInt.from(low);
  if (biased != 0) mantissa |= BigInt.one << 52;
  final exponent = (biased == 0 ? 1 : biased) - 1075;
  final scaledMantissa = mantissa * BigInt.from(10).pow(decimals);
  BigInt rounded;
  if (exponent >= 0) {
    rounded = scaledMantissa << exponent;
  } else {
    final divisor = BigInt.one << -exponent;
    rounded = scaledMantissa ~/ divisor;
    final twiceRemainder = (scaledMantissa % divisor) * BigInt.two;
    final comparison = twiceRemainder.compareTo(divisor);
    if (comparison > 0 || (comparison == 0 && rounded.isOdd)) {
      rounded += BigInt.one;
    }
  }
  var digits = rounded.toString();
  if (decimals > 0) {
    digits = digits.padLeft(decimals + 1, '0');
    final split = digits.length - decimals;
    digits = '${digits.substring(0, split)}.${digits.substring(split)}';
  }
  return negative && rounded != BigInt.zero ? '-$digits' : digits;
}
