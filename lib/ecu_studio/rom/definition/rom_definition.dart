library;

// The ROM definition model and its deterministic inheritance.
//
// Two community formats are read and normalised into one model:
//
//  * RomRaider style (`<roms><rom base="ID">`, tables with `storageaddress`,
//    `sizex`/`sizey`, `storagetype`, `endian` and an inline `<scaling
//    expression= to_byte=>`).
//  * EcuFlash style (`<rom><include>ID</include>`, named `<scaling name=
//    toexpr= frexpr= storagetype= endian=>` and tables with `address`,
//    `elements`, `scaling="name"`).
//
// What was established from the upstream readers (facts and reading rules;
// the merge code itself is written for this model):
//
//  * RomRaider@9ee89f86 `src/main/java/com/romraider/xml/`
//    `DOMRomUnmarshaller.java:142-311` (romid fields, `base` inheritance),
//    `TableScaleUnmarshaller.java:78-290` (table attributes, a same-named
//    child table overriding the base attribute by attribute, axis sizes
//    forced to the table's, `omit`), `:411-460` (scaling attributes),
//    `RomAttributeParser.java:48-71,238-250` and
//    `util/HexUtil.java:161-163` (addresses are hexadecimal with an optional
//    `0x`; file size is decimal with a `kb`/`mb`/`b` suffix),
//    `DOMHelper.java:48-59` (sizes are decimal; the literal `NaN` means
//    absent).
//  * tuneforge@2c384000 `crates/tuneforge-defs/src/resolve.rs:108-206,
//    325-385` (root-first layering, cycle detection, axes merged by name or
//    kind), `crates/tuneforge-core/src/address.rs:42-55` (hex addresses),
//    `crates/tuneforge-defs/src/typed.rs:77-105` (storage type and endian
//    spellings).
//  * FastECU@7361fafc `file_defs_ecuflash.cpp:303-521` (EcuFlash element and
//    attribute names; `toexpr` is raw-to-value and `frexpr` value-to-raw),
//    `:761-775` (a table without axis sizes holds one cell),
//    `file_actions.cpp:2386-2400` (EcuFlash addresses are hexadecimal).
//
// Where those readers fall back to a default (an unknown endian becoming
// little, a missing inverse being approximated, an unknown attribute being
// skipped) this module reports the table as not viewable instead.

import 'dart:typed_data';

import '../../core/address_interval.dart';
import 'definition_xml.dart';
import 'scaling_expression.dart';

/// Longest include/base chain accepted, counted in ancestors.
const int maxInheritanceDepth = 8;

/// Most elements along one axis.
const int maxAxisElements = 4096;

/// Most data cells in one table.
const int maxTableCells = 262144;

/// Most footprint overlaps reported by one call.
const int maxReportedOverlaps = 1000;

/// Longest definition id (`xmlid`), in UTF-16 code units.
const int maxDefinitionIdLength = 128;

enum DefinitionFormat { romRaider, ecuFlash }

/// Rom.java:210,443-449 indexes names in lower case before testing this prefix.
bool isRomRaiderChecksumName(String name) =>
    name.toLowerCase().startsWith('checksum fix');

enum TableKind {
  table1D,
  table2D,
  table3D,
  xAxis,
  yAxis,
  staticXAxis,
  staticYAxis,

  /// Recognised so that it can be reported, not decoded.
  switchTable,

  /// Recognised so that it can be reported, not decoded.
  bitwiseSwitch;

  bool get isXAxis => this == xAxis || this == staticXAxis;

  bool get isYAxis => this == yAxis || this == staticYAxis;

  bool get isAxis => isXAxis || isYAxis;

  /// Labels written in the definition; nothing is read from the image.
  bool get isStaticAxis => this == staticXAxis || this == staticYAxis;
}

enum StorageType {
  uint8(1, signed: false),
  int8(1, signed: true),
  uint16(2, signed: false),
  int16(2, signed: true),
  uint32(4, signed: false),
  int32(4, signed: true),
  float32(4, signed: true);

  const StorageType(this.byteSize, {required this.signed});

  final int byteSize;
  final bool signed;

  bool get isFloat => this == float32;

  /// Smallest raw integer the type holds. Meaningless for [float32].
  int get minRaw => signed ? -(1 << (8 * byteSize - 1)) : 0;

  /// Largest raw integer the type holds. Meaningless for [float32].
  int get maxRaw =>
      signed ? (1 << (8 * byteSize - 1)) - 1 : (1 << (8 * byteSize)) - 1;
}

enum TableEndian { big, little }

/// The attributes whose origin is tracked through inheritance.
enum TableAttribute {
  kind,
  category,
  storageAddress,
  storageType,
  endian,
  sizeX,
  sizeY,
  scaling,
  description,
}

enum TableIssueCode {
  /// An attribute needed to read the table is absent after inheritance.
  missingAttribute,

  /// The definition uses a layout feature this reader does not model
  /// (`swapxy`, `flipx`, `mask`, a table-level `base`, ...). Decoding as if
  /// it were absent would show the wrong cells.
  unsupportedAttribute,
  unsupportedStorageType,
  unsupportedKind,
  unknownChildElement,
  unknownKind,
  missingScaling,
  ambiguousScaling,
  invalidForwardExpression,
  sizeConflict,
  tooManyCells,
  footprintOutsideAddressSpace,
  axisUnmatched,
  unexpectedAxis,
  staticAxisSizeMismatch,

  /// One of the table's axes is itself not viewable.
  axisNotViewable,

  /// The table's data bytes overlap an axis (its own, detail `own`, or
  /// another table's, detail `other`), or an axis overlaps the data of the
  /// table it belongs to. Writing a cell would silently change the other.
  dataOverlapsAxis,

  /// The definition declares an address offset this reader does not
  /// translate, so its addresses are not file offsets.
  untranslatedAddressSpace,
}

final class TableIssue {
  final TableIssueCode code;
  final TableAttribute? attribute;

  /// The attribute name, element name or value involved.
  final String? detail;

  const TableIssue(this.code, {this.attribute, this.detail});

  @override
  bool operator ==(Object other) =>
      other is TableIssue &&
      code == other.code &&
      attribute == other.attribute &&
      detail == other.detail;

  @override
  int get hashCode => Object.hash(code, attribute, detail);

  @override
  String toString() =>
      'TableIssue(${code.name}'
      '${attribute == null ? '' : ', ${attribute!.name}'}'
      '${detail == null ? '' : ', $detail'})';
}

/// Whether a table can be shown. Anything but [resolved] is view-disabled.
enum TableResolution {
  resolved,

  /// Still lacks an address, storage type, byte order or size. Never given
  /// a guessed default.
  unresolved,

  /// Complete, but uses something this reader does not model.
  unsupported,

  /// Contradictory or broken.
  invalid,
}

enum TableWritability {
  writable,

  /// The definition supplies no engineering-to-raw expression.
  readOnlyNoInverse,

  /// The supplied inverse is not in the closed grammar.
  readOnlyInverseInvalid,

  /// The supplied inverse disagrees with the forward expression by more
  /// than half a raw step somewhere in the sampled raw range.
  inverseInconsistent,

  /// Not viewable, or a static axis: there is nothing to edit.
  notEditable,
}

/// One scaling as it applies to one table.
final class ScalingDefinition {
  final String? name;
  final String? units;

  /// Raw-to-engineering expression text as written, when supplied.
  final String? forwardSource;

  /// Engineering-to-raw expression text as written, when supplied.
  final String? inverseSource;
  final String? format;

  /// Declared engineering-value bounds, when supplied.
  final double? min;
  final double? max;
  final double? fineIncrement;
  final double? coarseIncrement;

  /// The parsed expressions. Null when there is no forward expression or it
  /// is outside the grammar. Its inverse is null when none was supplied or
  /// the supplied one is outside the grammar ([inverseFailure]).
  final Scaling? compiled;
  final ExpressionParseFailure? forwardFailure;
  final ExpressionParseFailure? inverseFailure;

  /// Id of the definition that supplied this scaling.
  final String sourceDefinitionId;

  const ScalingDefinition._({
    required this.name,
    required this.units,
    required this.forwardSource,
    required this.inverseSource,
    required this.format,
    required this.min,
    required this.max,
    required this.fineIncrement,
    required this.coarseIncrement,
    required this.compiled,
    required this.forwardFailure,
    required this.inverseFailure,
    required this.sourceDefinitionId,
  });
}

/// One table (or axis) after inheritance.
final class TableDefinition {
  final String name;

  /// Last ROM in the inheritance chain that actually names this table.
  final String lastDefinitionId;
  final String? category;
  final TableKind? kind;

  /// Definition address of the first cell. Subtract [ramOffsetFor] for a file offset.
  final int? storageAddress;
  final StorageType? storageType;

  /// Byte order used to read the cells.
  ///
  /// For [StorageType.float32] this is big-endian whatever the definition
  /// declares, unless the definition's `memmodel` names an endian: all three
  /// upstream readers behave that way (RomRaider@9ee89f86
  /// `xml/RomAttributeParser.java:271-286`, tuneforge@2c384000
  /// `crates/tuneforge-rom/src/decode.rs:61-70`, FastECU@7361fafc
  /// `file_actions.cpp:2086-2094`), and community definitions rely on it.
  final TableEndian? endian;
  final int? sizeX;
  final int? sizeY;
  final ScalingDefinition? scaling;
  final TableDefinition? xAxis;
  final TableDefinition? yAxis;
  final String? description;

  /// Labels of a static axis, in order.
  final List<String> staticLabels;

  /// Id of the definition that supplied each attribute's final value.
  final Map<TableAttribute, String> sources;

  /// Attributes whose value comes from a rule of the format itself instead
  /// of from any definition (a 1D table holding one cell; float byte order).
  final Set<TableAttribute> formatDefaults;
  final List<TableIssue> issues;
  final TableWritability writability;

  final RomIdentity _imageIdentity;

  /// Size declared by the definition, in bytes.
  int? get expectedImageLength => _imageIdentity.fileSize;

  /// RomRaider subtracts declared size minus actual size from table and axis
  /// addresses. The internal ID is read at its original file address.
  /// See RomRaider@9ee89f86 DOMRomUnmarshaller.java:75-77,267-282,
  /// RomID.java:236-253 and DataCell.java:156-185.
  int ramOffsetFor(int imageLength) => _imageIdentity.ramOffsetFor(imageLength);

  ImageMatchVerdict matchesImage(Uint8List image) {
    // At a nonzero offset a beforeram table can move relative to another
    // table's axis. The overlap checks require a common address space.
    if (_imageIdentity.hasBeforeRamTables && ramOffsetFor(image.length) != 0) {
      return ImageMatchVerdict.sizeMismatch;
    }
    return _matchesImage(
      _imageIdentity,
      image,
      checkSize: !_imageIdentity.romRaiderAddressing,
    );
  }

  TableDefinition._({
    required this.name,
    required this.lastDefinitionId,
    required this.category,
    required this.kind,
    required this.storageAddress,
    required this.storageType,
    required this.endian,
    required this.sizeX,
    required this.sizeY,
    required this.scaling,
    required this.xAxis,
    required this.yAxis,
    required this.description,
    required List<String> staticLabels,
    required Map<TableAttribute, String> sources,
    required Set<TableAttribute> formatDefaults,
    required List<TableIssue> issues,
    required this.writability,
    required this._imageIdentity,
  }) : staticLabels = List.unmodifiable(staticLabels),
       sources = Map.unmodifiable(sources),
       formatDefaults = Set.unmodifiable(formatDefaults),
       issues = List.unmodifiable(issues);

  /// The same table with [extra] issues added, which makes it view-disabled
  /// and not editable.
  TableDefinition _withIssues(
    List<TableIssue> extra, {
    TableDefinition? xAxis,
    TableDefinition? yAxis,
  }) => TableDefinition._(
    name: name,
    lastDefinitionId: lastDefinitionId,
    category: category,
    kind: kind,
    storageAddress: storageAddress,
    storageType: storageType,
    endian: endian,
    sizeX: sizeX,
    sizeY: sizeY,
    scaling: scaling,
    xAxis: xAxis ?? this.xAxis,
    yAxis: yAxis ?? this.yAxis,
    description: description,
    staticLabels: staticLabels,
    sources: sources,
    formatDefaults: formatDefaults,
    issues: [...issues, ...extra],
    writability: TableWritability.notEditable,
    imageIdentity: _imageIdentity,
  );

  /// Whether an image of [imageLength] bytes is one this table's addresses
  /// apply to without translation.
  bool addressesApplyTo(int imageLength) =>
      !issues.any(
        (issue) => issue.code == TableIssueCode.untranslatedAddressSpace,
      ) &&
      (_imageIdentity.romRaiderAddressing
          ? ramOffsetFor(imageLength) == 0
          : expectedImageLength == null || expectedImageLength == imageLength);

  TableResolution get resolution {
    if (issues.any(
      (issue) => issue.code == TableIssueCode.untranslatedAddressSpace,
    )) {
      return TableResolution.unresolved;
    }
    var result = TableResolution.resolved;
    for (final issue in issues) {
      final TableResolution level;
      switch (issue.code) {
        case TableIssueCode.missingAttribute ||
            TableIssueCode.axisNotViewable ||
            TableIssueCode.untranslatedAddressSpace:
          level = TableResolution.unresolved;
        case TableIssueCode.unsupportedAttribute ||
            TableIssueCode.unsupportedStorageType ||
            TableIssueCode.unsupportedKind ||
            TableIssueCode.unknownChildElement:
          level = TableResolution.unsupported;
        case TableIssueCode.unknownKind ||
            TableIssueCode.missingScaling ||
            TableIssueCode.ambiguousScaling ||
            TableIssueCode.invalidForwardExpression ||
            TableIssueCode.sizeConflict ||
            TableIssueCode.tooManyCells ||
            TableIssueCode.footprintOutsideAddressSpace ||
            TableIssueCode.axisUnmatched ||
            TableIssueCode.unexpectedAxis ||
            TableIssueCode.staticAxisSizeMismatch ||
            TableIssueCode.dataOverlapsAxis:
          level = TableResolution.invalid;
      }
      if (level.index > result.index) result = level;
    }
    return result;
  }

  bool get isViewable => resolution == TableResolution.resolved;

  bool get isStatic => kind?.isStaticAxis ?? false;

  /// The attributes still missing after inheritance.
  Set<TableAttribute> get missingAttributes => {
    for (final issue in issues)
      if (issue.code == TableIssueCode.missingAttribute &&
          issue.attribute != null)
        issue.attribute!,
  };

  int? get cellCount {
    final x = sizeX;
    final y = sizeY;
    return x == null || y == null ? null : x * y;
  }

  /// The bytes holding this table's own cells, when they are known and lie
  /// inside the 32-bit address space. A static axis has none.
  AddressInterval? get dataFootprint {
    final address = storageAddress;
    final type = storageType;
    final cells = cellCount;
    if (isStatic || address == null || type == null || cells == null) {
      return null;
    }
    final length = cells * type.byteSize;
    if (length <= 0 || address + length > AddressInterval.maxAddress + 1) {
      return null;
    }
    return AddressInterval(start: address, length: length);
  }

  /// Data footprint followed by each axis footprint.
  List<AddressInterval> get footprint => [
    ?dataFootprint,
    ?xAxis?.dataFootprint,
    ?yAxis?.dataFootprint,
  ];
}

/// The identifying fields of a `<romid>`, as written.
final class RomIdentity {
  final int? internalIdAddress;
  final String? internalIdString;
  final int? fileSize;
  final bool romRaiderAddressing;
  final bool fixedZeroRamOffset;
  final bool hasBeforeRamTables;

  /// RomID.java:50,236-253 and DOMRomUnmarshaller.java:75-77,267-282.
  /// With no declared size Java's fileSize starts at zero. An explicit
  /// noramoffset (or zero offset) turns off the automatic subtraction.
  int ramOffsetFor(int imageLength) =>
      romRaiderAddressing && !fixedZeroRamOffset
      ? (fileSize ?? 0) - imageLength
      : 0;

  AddressInterval? get internalIdInterval {
    final address = internalIdAddress;
    final bytes = _internalIdBytes(internalIdString);
    return address == null ||
            bytes == null ||
            address + bytes.length > AddressInterval.maxAddress + 1
        ? null
        : AddressInterval(start: address, length: bytes.length);
  }

  final String? memoryModel;
  final String? flashMethod;
  final String? market;
  final String? make;
  final String? model;
  final String? subModel;
  final String? year;
  final String? transmission;
  final String? ecuId;

  const RomIdentity({
    this.internalIdAddress,
    this.internalIdString,
    this.fileSize,
    this.romRaiderAddressing = false,
    this.fixedZeroRamOffset = false,
    this.hasBeforeRamTables = false,
    this.memoryModel,
    this.flashMethod,
    this.market,
    this.make,
    this.model,
    this.subModel,
    this.year,
    this.transmission,
    this.ecuId,
  });
}

/// One `<rom>` of the set before inheritance.
final class RomDefinition {
  final String id;
  final DefinitionFormat format;

  /// Ids this definition includes or is based on, in document order.
  final List<String> baseIds;

  /// Logical name of the file the definition came from.
  final String logicalName;

  /// Identity fields written in this definition itself.
  final RomIdentity identity;

  /// Top-level `<table>` elements written in this definition itself.
  final int ownTableCount;

  RomDefinition._({
    required this.id,
    required this.format,
    required List<String> baseIds,
    required this.logicalName,
    required this.identity,
    required this.ownTableCount,
  }) : baseIds = List.unmodifiable(baseIds);
}

enum FootprintRole { data, xAxis, yAxis }

final class TableFootprint {
  final String tableName;
  final FootprintRole role;
  final AddressInterval interval;

  const TableFootprint(this.tableName, this.role, this.interval);
}

final class FootprintOverlap {
  final TableFootprint first;
  final TableFootprint second;
  final AddressInterval intersection;

  const FootprintOverlap(this.first, this.second, this.intersection);
}

final class FootprintOverlapReport {
  final List<FootprintOverlap> overlaps;

  /// True when more overlaps exist than [maxReportedOverlaps].
  final bool truncated;

  FootprintOverlapReport._(List<FootprintOverlap> overlaps, this.truncated)
    : overlaps = List.unmodifiable(overlaps);
}

/// Outcome of comparing a definition's identity against an image.
enum ImageMatchVerdict {
  /// The internal id string is present in the image at the stated address,
  /// and the file size agrees when the definition states one.
  match,
  sizeMismatch,
  idMismatch,

  /// The definition gives no internal id address and string to compare.
  /// This is not a match: a file name, a calibration id typed by the user
  /// or an equal file size is not evidence of what the image is.
  notCheckable,
}

/// A self-contained definition: every include and base already applied.
final class ResolvedRomDefinition {
  final String id;
  final DefinitionFormat format;

  /// Every definition applied, base first, ending with [id].
  final List<String> inheritanceChain;

  /// Identity after inheritance. The internal id address and string are the
  /// definition's own and are never inherited: a definition must state its
  /// own identity to be checkable against an image.
  final RomIdentity identity;

  /// Byte order named by a RomRaider `memmodel endian=`, which that format
  /// applies to every table (RomRaider@9ee89f86
  /// `xml/TableScaleUnmarshaller.java:163-170`).
  final TableEndian? memoryModelEndian;

  /// Named scalings available to this definition (EcuFlash `<scaling name>`
  /// and RomRaider `<scalingbase>`), by name.
  final Map<String, ScalingDefinition> scalings;

  /// Tables in order of first appearance, base definitions first.
  final List<TableDefinition> tables;

  /// Names of tables an inheriting definition removed with `omit="true"`.
  final List<String> omittedTables;

  /// Top-level `<table>` elements without a name, which cannot be merged or
  /// shown and were left out.
  final int unnamedTableCount;

  /// SHA-256 over the sorted (logical name, SHA-256 of content) pairs of the
  /// whole set this definition was resolved from. See [definitionSetDigest].
  final String definitionSetSha256;

  ResolvedRomDefinition._({
    required this.id,
    required this.format,
    required List<String> inheritanceChain,
    required this.identity,
    required this.memoryModelEndian,
    required Map<String, ScalingDefinition> scalings,
    required List<TableDefinition> tables,
    required List<String> omittedTables,
    required this.unnamedTableCount,
    required this.definitionSetSha256,
  }) : inheritanceChain = List.unmodifiable(inheritanceChain),
       scalings = Map.unmodifiable(scalings),
       tables = List.unmodifiable(tables),
       omittedTables = List.unmodifiable(omittedTables);

  late final Map<String, TableDefinition> _tablesByName = {
    for (final table in tables) table.name: table,
  };

  TableDefinition? table(String name) => _tablesByName[name];

  /// Tables that are not viewable, with the reasons in their `issues`.
  List<TableDefinition> get notViewableTables => [
    for (final table in tables)
      if (!table.isViewable) table,
  ];

  /// Every known footprint: each table's data and each of its axes.
  List<TableFootprint> get footprints {
    final result = <TableFootprint>[];
    void add(String name, FootprintRole role, AddressInterval? interval) {
      if (interval != null) result.add(TableFootprint(name, role, interval));
    }

    for (final table in tables) {
      final role = table.kind?.isXAxis == true
          ? FootprintRole.xAxis
          : table.kind?.isYAxis == true
          ? FootprintRole.yAxis
          : FootprintRole.data;
      add(table.name, role, table.dataFootprint);
      add(table.name, FootprintRole.xAxis, table.xAxis?.dataFootprint);
      add(table.name, FootprintRole.yAxis, table.yAxis?.dataFootprint);
    }
    return result;
  }

  /// Footprints that do not lie entirely inside an image of [imageLength]
  /// bytes. Empty means every known footprint fits.
  List<TableFootprint> footprintsOutside(int imageLength) {
    final offset = identity.ramOffsetFor(imageLength);
    return [
      for (final footprint in footprints)
        if (footprint.interval.start - offset < 0 ||
            footprint.interval.end - offset > imageLength)
          footprint,
    ];
  }

  /// Footprints that share bytes: between different tables, and between
  /// the data and axes of one table.
  ///
  /// A diagnostic. Two tables legitimately share an axis, and some
  /// definitions describe the same bytes twice under two names. The one
  /// overlap that is not tolerated, a table's data against an axis, already
  /// makes that table not viewable ([TableIssueCode.dataOverlapsAxis]).
  FootprintOverlapReport overlappingFootprints() {
    // Ties are broken by name and role so that the report order does not
    // depend on the sort algorithm.
    final sorted = footprints
      ..sort((a, b) {
        final byInterval = a.interval.compareTo(b.interval);
        if (byInterval != 0) return byInterval;
        final byName = a.tableName.compareTo(b.tableName);
        return byName != 0 ? byName : a.role.index - b.role.index;
      });
    final overlaps = <FootprintOverlap>[];
    for (var i = 0; i < sorted.length; i++) {
      final a = sorted[i];
      for (var j = i + 1; j < sorted.length; j++) {
        final b = sorted[j];
        if (b.interval.start >= a.interval.end) break;
        if (overlaps.length >= maxReportedOverlaps) {
          return FootprintOverlapReport._(overlaps, true);
        }
        overlaps.add(
          FootprintOverlap(a, b, a.interval.intersection(b.interval)!),
        );
      }
    }
    return FootprintOverlapReport._(overlaps, false);
  }

  /// Compares the definition's stated identity with [image].
  ///
  /// RomRaider treats an id string of `force` as matching any file
  /// (RomRaider@9ee89f86 `maps/RomID.java:62-63`); here that is
  /// [ImageMatchVerdict.notCheckable], because it identifies nothing.
  ImageMatchVerdict matchesImage(Uint8List image) =>
      _matchesImage(identity, image);
}

ImageMatchVerdict _matchesImage(
  RomIdentity identity,
  Uint8List image, {
  bool checkSize = true,
}) {
  final size = identity.fileSize;
  if (checkSize && size != null && size != image.length) {
    return ImageMatchVerdict.sizeMismatch;
  }
  final address = identity.internalIdAddress;
  final expected = _internalIdBytes(identity.internalIdString);
  if (address == null || expected == null) {
    return ImageMatchVerdict.notCheckable;
  }
  if (address + expected.length > image.length) {
    return ImageMatchVerdict.idMismatch;
  }
  for (var i = 0; i < expected.length; i++) {
    if (image[address + i] != expected[i]) {
      return ImageMatchVerdict.idMismatch;
    }
  }
  return ImageMatchVerdict.match;
}

/// The bytes an internal id string stands for, or null when it cannot be
/// compared. A `0x` prefix means hexadecimal bytes, anything else is ASCII
/// text (RomRaider@9ee89f86 `maps/RomID.java:66-88`). The comparison is
/// exact; RomRaider's case-insensitive text match is not reproduced.
Uint8List? _internalIdBytes(String? text) {
  if (text == null || text.isEmpty) return null;
  if (text.toLowerCase() == 'force') return null;
  if (text.length > 2 && text.substring(0, 2).toLowerCase() == '0x') {
    final hex = text.substring(2);
    if (hex.length.isOdd || !RegExp(r'^[0-9A-Fa-f]+$').hasMatch(hex)) {
      return null;
    }
    final bytes = Uint8List(hex.length ~/ 2);
    for (var i = 0; i < bytes.length; i++) {
      bytes[i] = int.parse(hex.substring(2 * i, 2 * i + 2), radix: 16);
    }
    return bytes;
  }
  final bytes = Uint8List(text.length);
  for (var i = 0; i < text.length; i++) {
    final unit = text.codeUnitAt(i);
    if (unit < 0x20 || unit > 0x7E) return null;
    bytes[i] = unit;
  }
  return bytes;
}

String _trimAscii(String text) {
  bool blank(int unit) =>
      unit == 0x20 || unit == 0x09 || unit == 0x0A || unit == 0x0D;
  var start = 0;
  var end = text.length;
  while (start < end && blank(text.codeUnitAt(start))) {
    start++;
  }
  while (end > start && blank(text.codeUnitAt(end - 1))) {
    end--;
  }
  return text.substring(start, end);
}

final RegExp _hexPattern = RegExp(r'^(?:0[xX])?([0-9A-Fa-f]{1,8})$');
final RegExp _decimalPattern = RegExp(r'^[0-9]{1,10}$');
final RegExp _fileSizePattern = RegExp(
  r'^([0-9]{1,10})(kb|mb|b)?$',
  caseSensitive: false,
);
final RegExp _doublePattern = RegExp(
  r'^[+-]?(?:[0-9]+\.?[0-9]*|\.[0-9]+)(?:[eE][+-]?[0-9]+)?$',
);

/// Parses an address. Both formats write addresses in hexadecimal with an
/// optional `0x` prefix, so `1000` means 0x1000 (RomRaider@9ee89f86
/// `util/HexUtil.java:161-163`; tuneforge@2c384000
/// `crates/tuneforge-core/src/address.rs:42-55`; FastECU@7361fafc
/// `file_actions.cpp:2386`). Signs, blanks inside the number and values past
/// 32 bits are refused instead of being wrapped.
int parseDefinitionHex(String text) {
  final match = _hexPattern.firstMatch(_trimAscii(text));
  if (match == null) {
    throw DefinitionException(DefinitionFailure.invalidNumber, subject: text);
  }
  return int.parse(match.group(1)!, radix: 16);
}

/// Parses a size or element count. Both formats write these in decimal
/// (RomRaider@9ee89f86 `xml/DOMHelper.java:57-59`; tuneforge@2c384000
/// `crates/tuneforge-defs/src/resolve.rs:391-400`).
int parseDefinitionDecimal(String text) {
  final trimmed = _trimAscii(text);
  if (!_decimalPattern.hasMatch(trimmed)) {
    throw DefinitionException(DefinitionFailure.invalidNumber, subject: text);
  }
  final value = int.parse(trimmed);
  if (value > AddressInterval.maxAddress) {
    throw DefinitionException(DefinitionFailure.invalidNumber, subject: text);
  }
  return value;
}

/// Parses a `<filesize>`: decimal with an optional `kb`, `mb` or `b` suffix
/// (RomRaider@9ee89f86 `xml/RomAttributeParser.java:238-250`).
int parseDefinitionFileSize(String text) {
  final match = _fileSizePattern.firstMatch(_trimAscii(text));
  if (match == null) {
    throw DefinitionException(DefinitionFailure.invalidNumber, subject: text);
  }
  final number = int.parse(match.group(1)!);
  final multiplier = switch (match.group(2)?.toLowerCase()) {
    'kb' => 1024,
    'mb' => 1024 * 1024,
    _ => 1,
  };
  final value = number * multiplier;
  if (number > AddressInterval.maxAddress ||
      value > AddressInterval.maxAddress + 1) {
    throw DefinitionException(DefinitionFailure.invalidNumber, subject: text);
  }
  return value;
}

double? _parseOptionalDouble(String? text) {
  if (text == null) return null;
  final trimmed = _trimAscii(text);
  // RomRaider reads the literal NaN as "attribute absent"
  // (RomRaider@9ee89f86 `xml/DOMHelper.java:48-51`).
  if (trimmed == 'NaN' || trimmed.isEmpty) return null;
  if (!_doublePattern.hasMatch(trimmed)) {
    throw DefinitionException(DefinitionFailure.invalidNumber, subject: text);
  }
  var canonical = trimmed.replaceFirst(RegExp(r'\.(?=$|[eE])'), '.0');
  canonical = canonical.replaceFirstMapped(
    RegExp(r'^([+-]?)\.'),
    (match) => '${match.group(1)}0.',
  );
  final value = double.tryParse(canonical);
  if (value == null || !value.isFinite) {
    throw DefinitionException(DefinitionFailure.invalidNumber, subject: text);
  }
  return value;
}

int _parseElementCount(String text, String attribute) {
  final value = parseDefinitionDecimal(text);
  if (value < 1 || value > maxAxisElements) {
    throw DefinitionException(
      DefinitionFailure.invalidNumber,
      subject: '$attribute=$text',
    );
  }
  return value;
}

TableEndian _parseEndian(String text) => switch (text) {
  'big' => TableEndian.big,
  'little' => TableEndian.little,
  _ => throw DefinitionException(
    DefinitionFailure.unknownEndian,
    subject: text,
  ),
};

const Map<String, TableKind> _kindNames = {
  '1D': TableKind.table1D,
  '2D': TableKind.table2D,
  '3D': TableKind.table3D,
  'X Axis': TableKind.xAxis,
  'Y Axis': TableKind.yAxis,
  'Static X Axis': TableKind.staticXAxis,
  'Static Y Axis': TableKind.staticYAxis,
  'Switch': TableKind.switchTable,
  'BitwiseSwitch': TableKind.bitwiseSwitch,
};

const Map<String, StorageType> _storageNames = {
  'uint8': StorageType.uint8,
  'int8': StorageType.int8,
  'uint16': StorageType.uint16,
  'int16': StorageType.int16,
  'uint32': StorageType.uint32,
  'int32': StorageType.int32,
  'float': StorageType.float32,
};

/// The raw values at which a definition's two expressions are compared.
///
/// Integer types: every value of an 8-bit type, otherwise 257 evenly spaced
/// values including both ends of the type's range. float32 has no raw step,
/// so a fixed spread of magnitudes and fractions is used, each narrowed to
/// the float32 that would actually be stored.
List<num> inverseSamplesFor(StorageType type) {
  if (type.isFloat) {
    final narrowed = Float32List.fromList(const [
      -100000.0,
      -1000.0,
      -100.0,
      -14.7,
      -10.0,
      -1.0,
      -0.5,
      -0.001,
      0.0,
      0.001,
      0.1,
      0.5,
      1.0,
      3.3,
      10.0,
      14.7,
      100.0,
      255.0,
      1000.0,
      65535.0,
      100000.0,
      1000000.0,
    ]);
    return List<num>.of(narrowed);
  }
  final min = type.minRaw;
  final span = type.maxRaw - min;
  if (span <= 256) return [for (var i = 0; i <= span; i++) min + i];
  return [for (var i = 0; i <= 256; i++) min + (span * i) ~/ 256];
}

/// Largest round-trip error accepted at [raw] by the sampled comparison:
/// half a raw step. For float32 the step is the spacing of 32-bit floats at
/// that magnitude (2^-23 relative), taken as at least the spacing at 1.0.
///
/// For float32 storage this bound alone is not what decides writability: a
/// constant error far below it near large samples still changes the stored
/// number near zero. Float tables are therefore held to the exact test in
/// [_floatInverseIsExact].
double inverseToleranceFor(StorageType type, num raw) {
  if (!type.isFloat) return 0.5;
  final magnitude = raw.abs() < 1 ? 1.0 : raw.abs().toDouble();
  return magnitude / 16777216;
}

/// Whether, at every float32 sample, the inverse of the forward value
/// narrows back to exactly the float32 it started from.
///
/// This is the float counterpart of "within half a raw step": the stored
/// number must come back as the same stored number. An inverse that is off
/// by any constant fails at the zero sample, however small the constant.
bool _floatInverseIsExact(Scaling scaling) {
  final narrow = Float32List(1);
  for (final raw in inverseSamplesFor(StorageType.float32)) {
    final engineering = scaling.toEngineering(raw).value;
    if (engineering == null) return false;
    final back = scaling.toRaw(engineering).value;
    if (back == null) return false;
    narrow[0] = back;
    if (narrow[0] != raw || (back != 0 && narrow[0] == 0)) return false;
  }
  return true;
}

final class _ScalingLayer {
  String? name;
  String? units;
  String? format;
  String? expression;
  String? toByte;
  double? min;
  double? max;
  double? fine;
  double? coarse;
  StorageType? storageType;
  String? unsupportedStorage;
  TableEndian? endian;
  String? missingBase;
  final Set<String> unsupported = {};

  _ScalingLayer copy() {
    final other = _ScalingLayer()
      ..name = name
      ..units = units
      ..format = format
      ..expression = expression
      ..toByte = toByte
      ..min = min
      ..max = max
      ..fine = fine
      ..coarse = coarse
      ..storageType = storageType
      ..unsupportedStorage = unsupportedStorage
      ..endian = endian
      ..missingBase = missingBase;
    other.unsupported.addAll(unsupported);
    return other;
  }

  /// Applies a later layer on top of this one.
  ///
  /// The two expressions travel as a pair: a layer that writes either one
  /// replaces both. Keeping an inherited inverse next to a newly written
  /// forward expression would leave a writable table whose inverse belongs
  /// to a different formula.
  void apply(_ScalingLayer later) {
    name = later.name ?? name;
    units = later.units ?? units;
    format = later.format ?? format;
    if (later.expression != null || later.toByte != null) {
      expression = later.expression;
      toByte = later.toByte;
    }
    min = later.min ?? min;
    max = later.max ?? max;
    fine = later.fine ?? fine;
    coarse = later.coarse ?? coarse;
    missingBase = later.missingBase ?? missingBase;
    unsupported.addAll(later.unsupported);
  }
}

final class _TableLayer {
  String? name;
  bool beforeRam = false;
  TableKind? kind;
  String? unknownKind;
  String? category;
  int? address;
  StorageType? storageType;
  String? unsupportedStorage;
  TableEndian? endian;
  int? sizeX;
  int? sizeY;
  int? elements;
  String? description;
  String? scalingName;
  _ScalingLayer? scaling;
  bool ambiguousScaling = false;
  List<String>? staticLabels;
  bool omit = false;
  final List<_TableLayer> axes = [];
  final Set<String> unsupported = {};
  final Set<String> unknownChildren = {};
}

final class _Sourced<T> {
  final T value;
  final String source;

  const _Sourced(this.value, this.source);
}

final class _MergedTable {
  String? name;
  late String lastDefinitionId;
  bool beforeRam = false;
  bool get hasBeforeRam => beforeRam || axes.any((axis) => axis.hasBeforeRam);
  bool get hasInvalidBeforeRam =>
      unsupported.contains('beforeram') ||
      axes.any((axis) => axis.hasInvalidBeforeRam);
  // The 2D axis gets its parent's count when its own XML node is processed.
  _Sourced<int>? parentSizeWhenParsed;
  _Sourced<TableKind>? kind;
  String? unknownKind;
  _Sourced<String>? category;
  _Sourced<int>? address;
  _Sourced<StorageType>? storageType;
  String? unsupportedStorage;
  _Sourced<TableEndian>? endian;
  _Sourced<int>? sizeX;
  _Sourced<int>? sizeY;
  _Sourced<int>? elements;
  _Sourced<String>? description;
  _Sourced<String>? scalingName;
  _ScalingLayer? scaling;
  String? scalingSource;
  bool ambiguousScaling = false;
  bool axisUnmatched = false;
  bool conflictingAxisAddresses = false;
  List<String>? staticLabels;
  final List<_MergedTable> axes = [];
  final Set<String> unsupported = {};
  final Set<String> unknownChildren = {};

  void apply(_TableLayer layer, String source, DefinitionFormat format) {
    lastDefinitionId = source;
    beforeRam = beforeRam || layer.beforeRam;
    name = layer.name ?? name;
    if (layer.kind != null) {
      kind = _Sourced(layer.kind!, source);
      unknownKind = null;
    } else if (layer.unknownKind != null) {
      kind = null;
      unknownKind = layer.unknownKind;
    }
    if (layer.category != null) category = _Sourced(layer.category!, source);
    if (layer.address != null) address = _Sourced(layer.address!, source);
    if (layer.storageType != null) {
      storageType = _Sourced(layer.storageType!, source);
      unsupportedStorage = null;
    } else if (layer.unsupportedStorage != null) {
      storageType = null;
      unsupportedStorage = layer.unsupportedStorage;
    }
    if (layer.endian != null) endian = _Sourced(layer.endian!, source);
    final romRaider2D =
        format == DefinitionFormat.romRaider &&
        kind?.value == TableKind.table2D;
    if (romRaider2D && (layer.sizeX != null || layer.sizeY != null)) {
      // Each node assigns a single count. Keep a contradiction written
      // within this node visible to the finaliser.
      sizeX = null;
      sizeY = null;
    }
    if (layer.sizeX != null) sizeX = _Sourced(layer.sizeX!, source);
    if (layer.sizeY != null) sizeY = _Sourced(layer.sizeY!, source);
    if (layer.elements != null) elements = _Sourced(layer.elements!, source);
    if (layer.description != null) {
      description = _Sourced(layer.description!, source);
    }
    if (layer.scalingName != null) {
      scalingName = _Sourced(layer.scalingName!, source);
    }
    final layerScaling = layer.scaling;
    if (layerScaling != null) {
      final merged = scaling;
      if (merged == null) {
        scaling = layerScaling.copy();
      } else {
        merged.apply(layerScaling);
      }
      scalingSource = source;
    }
    if (layer.ambiguousScaling) ambiguousScaling = true;
    if (layer.staticLabels != null) staticLabels = layer.staticLabels;
    unsupported.addAll(layer.unsupported);
    unknownChildren.addAll(layer.unknownChildren);
    final inheritedAxis = romRaider2D && layer.axes.length == 1
        ? axes.singleOrNull
        : null;
    int? firstAxisAddress;
    for (final axisLayer in layer.axes) {
      final target =
          inheritedAxis != null &&
              _numericAxis(inheritedAxis.kind?.value) &&
              _numericAxis(axisLayer.kind)
          ? inheritedAxis
          : _matchAxis(axisLayer);
      if (target == null) {
        axisUnmatched = true;
      } else {
        target.apply(axisLayer, source, format);
        if (romRaider2D) {
          target.parentSizeWhenParsed = sizeY ?? sizeX;
          // Only a later table node may replace the inherited axis address.
          firstAxisAddress ??= axisLayer.address;
          if (axisLayer.address != null && axisLayer.address != firstAxisAddress) {
            conflictingAxisAddresses = true;
          }
        }
      }
    }
  }

  static bool _numericAxis(TableKind? kind) =>
      kind == TableKind.xAxis || kind == TableKind.yAxis;

  /// Finds the axis a child layer refers to, creating it when the layer
  /// introduces a new one.
  ///
  /// An axis written with a type is matched by its role (X or Y), as
  /// RomRaider does (RomRaider@9ee89f86
  /// `xml/TableScaleUnmarshaller.java:228-270`). One written without a type
  /// is matched by name against the inherited axes (tuneforge@2c384000
  /// `crates/tuneforge-defs/src/resolve.rs:369-385`). FastECU's fallback of
  /// taking untyped axes by position (FastECU@7361fafc
  /// `file_defs_ecuflash.cpp:692-707`) is not reproduced: an axis that cannot
  /// be identified marks the table instead of landing on a guessed axis.
  _MergedTable? _matchAxis(_TableLayer layer) {
    final kind = layer.kind;
    if (kind != null) {
      if (!kind.isAxis) {
        unknownChildren.add('table');
        return null;
      }
      for (final axis in axes) {
        final existing = axis.kind?.value;
        if (existing != null && existing.isXAxis == kind.isXAxis) return axis;
      }
      final created = _MergedTable();
      axes.add(created);
      return created;
    }
    final name = layer.name;
    if (name == null || layer.unknownKind != null) return null;
    final named = [
      for (final axis in axes)
        if (axis.name == name) axis,
    ];
    return named.length == 1 ? named.single : null;
  }
}

final class _RawRom {
  final String id;
  final DefinitionFormat format;
  final String logicalName;
  final List<String> baseIds;
  final RomIdentity identity;
  final TableEndian? memoryModelEndian;
  final List<_TableLayer> tables;
  final int unnamedTables;
  final bool declaresOffset;

  /// Named scalings visible from this definition: its own EcuFlash
  /// `<scaling name>` elements, or its document's RomRaider `<scalingbase>`s.
  final Map<String, _ScalingLayer> namedScalings;

  _RawRom({
    required this.id,
    required this.format,
    required this.logicalName,
    required this.baseIds,
    required this.identity,
    required this.memoryModelEndian,
    required this.tables,
    required this.unnamedTables,
    required this.declaresOffset,
    required this.namedScalings,
  });
}

String? _elementText(DefinitionElement parent, String name) {
  final child = parent.firstChildNamed(name);
  if (child == null) return null;
  final text = _trimAscii(child.text);
  return text.isEmpty ? null : text;
}

const Set<String> _ecuFlashTableMarkers = {'address', 'elements', 'scaling'};
const Set<String> _romRaiderTableMarkers = {
  'storageaddress',
  'storagetype',
  'endian',
  'sizex',
  'sizey',
};

bool _anyTableHas(DefinitionElement element, Set<String> attributes) {
  for (final table in element.childrenNamed('table')) {
    if (table.attributes.keys.any(attributes.contains)) return true;
    if (_anyTableHas(table, attributes)) return true;
  }
  return false;
}

/// Decides the format of one `<rom>` from the markers only that format
/// writes. A definition showing both sets is refused: reading it either way
/// would silently drop half of its attributes.
DefinitionFormat _detectFormat(
  DefinitionElement rom,
  String rootName,
  String file,
) {
  final ecuFlash =
      rom.firstChildNamed('include') != null ||
      rom.firstChildNamed('scaling') != null ||
      _anyTableHas(rom, _ecuFlashTableMarkers);
  final romRaider =
      rom.attributes.containsKey('base') ||
      _anyTableHas(rom, _romRaiderTableMarkers);
  if (ecuFlash && romRaider) {
    throw DefinitionException(DefinitionFailure.mixedFormat, file: file);
  }
  if (ecuFlash) return DefinitionFormat.ecuFlash;
  if (romRaider) return DefinitionFormat.romRaider;
  return rootName == 'roms'
      ? DefinitionFormat.romRaider
      : DefinitionFormat.ecuFlash;
}

const Set<String> _romRaiderScalingAttributes = {
  'name',
  'base',
  'category',
  'units',
  'expression',
  'to_byte',
  'format',
  'fineincrement',
  'coarseincrement',
  'increment',
  'min',
  'max',
};

_ScalingLayer _parseRomRaiderScaling(
  DefinitionElement element,
  Map<String, _ScalingLayer> bases,
) {
  final attributes = element.attributes;
  final written = _ScalingLayer()
    ..name = attributes['name']
    ..units = attributes['units']
    ..format = attributes['format']
    ..expression = attributes['expression']
    ..toByte = attributes['to_byte']
    ..min = _parseOptionalDouble(attributes['min'])
    ..max = _parseOptionalDouble(attributes['max'])
    ..fine = _parseOptionalDouble(attributes['fineincrement'])
    ..coarse = _parseOptionalDouble(
      attributes['coarseincrement'] ?? attributes['increment'],
    );
  for (final name in attributes.keys) {
    if (!_romRaiderScalingAttributes.contains(name)) {
      written.unsupported.add('scaling.$name');
    }
  }
  final baseName = attributes['base'];
  // RomRaider spells "no base" as the literal none
  // (RomRaider@9ee89f86 `xml/TableScaleUnmarshaller.java:414-415`).
  if (baseName == null || baseName.toLowerCase() == 'none') return written;
  final base = bases[baseName.toLowerCase()];
  if (base == null) {
    written.missingBase = baseName;
    return written;
  }
  return base.copy()..apply(written);
}

const Set<String> _ecuFlashScalingAttributes = {
  'name',
  'units',
  'toexpr',
  'frexpr',
  'format',
  'min',
  'max',
  'inc',
  'storagetype',
  'endian',
};

_ScalingLayer _parseEcuFlashScaling(DefinitionElement element) {
  final attributes = element.attributes;
  final layer = _ScalingLayer()
    ..name = attributes['name']
    ..units = attributes['units']
    ..format = attributes['format']
    ..expression = attributes['toexpr']
    ..toByte = attributes['frexpr']
    ..min = _parseOptionalDouble(attributes['min'])
    ..max = _parseOptionalDouble(attributes['max'])
    ..coarse = _parseOptionalDouble(attributes['inc']);
  final storage = attributes['storagetype'];
  if (storage != null) {
    layer.storageType = _storageNames[storage];
    if (layer.storageType == null) layer.unsupportedStorage = storage;
  }
  final endian = attributes['endian'];
  if (endian != null) layer.endian = _parseEndian(endian);
  for (final name in attributes.keys) {
    if (!_ecuFlashScalingAttributes.contains(name)) {
      layer.unsupported.add('scaling.$name');
    }
  }
  if (element.children.isNotEmpty) layer.unsupported.add('scaling.children');
  return layer;
}

void _parseKind(_TableLayer layer, String text) {
  final kind = _kindNames[text];
  if (kind == null) {
    layer.unknownKind = text;
  } else {
    layer.kind = kind;
  }
}

/// Attributes that change which bytes a cell lives in, or whether the table
/// may be touched, written with the value that means "off".
const Set<String> _neutralWhenFalse = {'swapxy', 'flipx', 'flipy', 'locked'};

_TableLayer _parseRomRaiderTable(
  DefinitionElement element,
  Map<String, _ScalingLayer> bases, {
  required bool isAxis,
}) {
  final layer = _TableLayer();
  for (final MapEntry(key: name, :value) in element.attributes.entries) {
    switch (name) {
      case 'name':
        layer.name = value;
      case 'type':
        _parseKind(layer, value);
      case 'category':
        layer.category = value;
      case 'description':
        layer.description = value;
      case 'storageaddress':
        layer.address = parseDefinitionHex(value);
      case 'storagetype':
        layer.storageType = _storageNames[value];
        if (layer.storageType == null) layer.unsupportedStorage = value;
      case 'endian':
        layer.endian = _parseEndian(value);
      case 'sizex':
        layer.sizeX = _parseElementCount(value, name);
      case 'sizey':
        layer.sizeY = _parseElementCount(value, name);
      case 'beforeram':
        if (value.toLowerCase() == 'true') {
          layer.beforeRam = true;
        } else if (value.toLowerCase() != 'false') {
          layer.unsupported.add(name);
        }
      case 'userlevel' || 'logparam':
        // Display metadata; no effect on which bytes are read.
        break;
      case 'omit':
        if (value.toLowerCase() == 'true') {
          layer.omit = true;
        } else if (value.toLowerCase() != 'false') {
          layer.unsupported.add(name);
        }
      default:
        if (!(_neutralWhenFalse.contains(name) &&
            value.toLowerCase() == 'false')) {
          layer.unsupported.add(name);
        }
    }
  }
  final scalings = <DefinitionElement>[];
  for (final child in element.children) {
    switch (child.name) {
      case 'table':
        if (isAxis) {
          layer.unknownChildren.add('table');
        } else {
          layer.axes.add(_parseRomRaiderTable(child, bases, isAxis: true));
        }
      case 'scaling':
        scalings.add(child);
      case 'description':
        layer.description = _trimAscii(child.text);
      case 'data':
        (layer.staticLabels ??= []).add(_trimAscii(child.text));
      case 'state' || 'bit':
        // Only meaningful for switch tables, which are reported as
        // unsupported by their kind.
        break;
      default:
        layer.unknownChildren.add(child.name);
    }
  }
  // RomRaider keeps one scale per category and shows the one named Default
  // (RomRaider@9ee89f86 `maps/Table.java:219-240`). Several scalings with no
  // default among them leave no principled choice.
  if (scalings.isNotEmpty) {
    final defaults = [
      for (final scaling in scalings)
        if ((scaling.attributes['category'] ?? 'Default').toLowerCase() ==
            'default')
          scaling,
    ];
    if (defaults.isNotEmpty) {
      layer.scaling = _parseRomRaiderScaling(defaults.last, bases);
    } else if (scalings.length == 1) {
      layer.scaling = _parseRomRaiderScaling(scalings.single, bases);
    } else {
      layer.ambiguousScaling = true;
    }
  }
  return layer;
}

_TableLayer _parseEcuFlashTable(
  DefinitionElement element, {
  required bool isAxis,
}) {
  final layer = _TableLayer();
  for (final MapEntry(key: name, :value) in element.attributes.entries) {
    switch (name) {
      case 'name':
        layer.name = value;
      case 'type':
        _parseKind(layer, value);
      case 'category':
        layer.category = value;
      case 'description':
        layer.description = value;
      case 'address':
        layer.address = parseDefinitionHex(value);
      case 'elements':
        layer.elements = _parseElementCount(value, name);
      case 'scaling':
        layer.scalingName = value;
      case 'level':
        // Display metadata; no effect on which bytes are read.
        break;
      case 'startpos' || 'interval':
        // FastECU reads these as a cell stride with a default of 1
        // (FastECU@7361fafc `file_actions.cpp:2396-2400`).
        if (_trimAscii(value) != '1') layer.unsupported.add(name);
      default:
        if (!(_neutralWhenFalse.contains(name) &&
            value.toLowerCase() == 'false')) {
          layer.unsupported.add(name);
        }
    }
  }
  for (final child in element.children) {
    switch (child.name) {
      case 'table':
        if (isAxis) {
          layer.unknownChildren.add('table');
        } else {
          layer.axes.add(_parseEcuFlashTable(child, isAxis: true));
        }
      case 'description':
        layer.description = _trimAscii(child.text);
      case 'data':
        (layer.staticLabels ??= []).add(_trimAscii(child.text));
      default:
        layer.unknownChildren.add(child.name);
    }
  }
  return layer;
}

final _zeroAddressOffset = RegExp(r'^(?:0[xX])?0+$');

// Reader-specific address-space declarations have no portable translation.
bool _declaresAddressMapping(DefinitionElement rom, DefinitionElement romId) {
  const offsets = {
    'offset',
    'ramoffset',
    'ram_offset',
    'baseaddress',
    'base_address',
    'addressbase',
    'memorybase',
    'rambase',
  };
  bool marker(String key) => offsets.contains(key.toLowerCase());
  bool nonzero(String value) => !_zeroAddressOffset.hasMatch(value.trim());
  for (final node in [
    rom,
    romId,
    ...romId.childrenNamed('memmodel'),
    ...rom.childrenNamed('memmodel'),
  ]) {
    for (final attr in node.attributes.entries) {
      if ((marker(attr.key) ||
              (node.name == 'memmodel' && attr.key.toLowerCase() == 'base')) &&
          nonzero(attr.value)) {
        return true;
      }
    }
    for (final child in node.children) {
      if ((marker(child.name) ||
              (node.name == 'memmodel' && child.name == 'base')) &&
          nonzero(child.text)) {
        return true;
      }
    }
  }
  return false;
}

_RawRom _parseRom(
  DefinitionElement rom,
  String rootName,
  String file,
  Map<String, _ScalingLayer> scalingBases,
) {
  final format = _detectFormat(rom, rootName, file);
  final romId = rom.firstChildNamed('romid');
  final id = romId == null ? null : _elementText(romId, 'xmlid');
  if (id == null || id.length > maxDefinitionIdLength) {
    throw DefinitionException(DefinitionFailure.missingXmlId, file: file);
  }

  T guarded<T>(T Function() parse) {
    try {
      return parse();
    } on DefinitionException catch (error) {
      throw DefinitionException(
        error.reason,
        file: file,
        subject: error.subject == null ? id : '$id: ${error.subject}',
      );
    }
  }

  final baseIds = <String>{};
  void addBase(String? reference) {
    final base = reference == null ? '' : _trimAscii(reference);
    if (isPathLikeReference(base)) {
      throw DefinitionException(
        DefinitionFailure.pathLikeReference,
        file: file,
        subject: base,
      );
    }
    if (base.isEmpty) {
      throw DefinitionException(
        DefinitionFailure.missingBase,
        file: file,
        subject: id,
      );
    }
    if (!baseIds.add(base)) {
      throw DefinitionException(
        DefinitionFailure.duplicateBaseReference,
        file: file,
        subject: base,
      );
    }
  }

  TableEndian? memoryModelEndian;
  final tables = <_TableLayer>[];
  final named = format == DefinitionFormat.romRaider
      ? scalingBases
      : <String, _ScalingLayer>{};
  if (format == DefinitionFormat.romRaider) {
    final base = rom.attributes['base'];
    // RomRaider spells "no base" as the literal none
    // (RomRaider@9ee89f86 `xml/DOMRomUnmarshaller.java:150-153`).
    if (base != null && base.toLowerCase() != 'none') addBase(base);
    final memModelEndian = romId!
        .firstChildNamed('memmodel')
        ?.attributes['endian'];
    if (memModelEndian != null) {
      memoryModelEndian = guarded(() => _parseEndian(memModelEndian));
    }
    for (final table in rom.childrenNamed('table')) {
      tables.add(
        guarded(() => _parseRomRaiderTable(table, scalingBases, isAxis: false)),
      );
    }
  } else {
    for (final include in rom.childrenNamed('include')) {
      addBase(include.text);
    }
    for (final scaling in rom.childrenNamed('scaling')) {
      final layer = guarded(() => _parseEcuFlashScaling(scaling));
      final name = layer.name;
      if (name == null || named.containsKey(name)) {
        throw DefinitionException(
          DefinitionFailure.duplicateScalingName,
          file: file,
          subject: '$id: ${name ?? ''}',
        );
      }
      named[name] = layer;
    }
    for (final table in rom.childrenNamed('table')) {
      tables.add(guarded(() => _parseEcuFlashTable(table, isAxis: false)));
    }
  }

  final addressText = _elementText(romId!, 'internalidaddress');
  // RomRaider visits these children in order and ignores tag-name case.
  final rr = format == DefinitionFormat.romRaider;
  final sizeText = rr
      ? romId.children
            .where((n) => n.name.toLowerCase() == 'filesize')
            .lastOrNull
            ?.text
      : _elementText(romId, 'filesize');
  final identity = RomIdentity(
    romRaiderAddressing: rr,
    fixedZeroRamOffset:
        rr &&
        romId.children.any(
          (n) =>
              n.name.toLowerCase() == 'noramoffset' ||
              (n.name.toLowerCase() == 'offset' &&
                  _zeroAddressOffset.hasMatch(n.text.trim())),
        ),
    // RomRaider writes -1 next to an id string of "force"; that pair
    // identifies nothing, so the address is simply left absent.
    internalIdAddress: addressText == null || addressText == '-1'
        ? null
        : guarded(() => parseDefinitionHex(addressText)),
    internalIdString: _elementText(romId, 'internalidstring'),
    fileSize: sizeText == null
        ? null
        : guarded(() => parseDefinitionFileSize(sizeText)),
    memoryModel: _elementText(romId, 'memmodel'),
    flashMethod: _elementText(romId, 'flashmethod'),
    market: _elementText(romId, 'market'),
    make: _elementText(romId, 'make'),
    model: _elementText(romId, 'model'),
    subModel: _elementText(romId, 'submodel'),
    year: _elementText(romId, 'year'),
    transmission: _elementText(romId, 'transmission'),
    ecuId: _elementText(romId, 'ecuid'),
  );

  final namedTables = [
    for (final table in tables)
      if (table.name != null) table,
  ];
  return _RawRom(
    id: id,
    format: format,
    logicalName: file,
    baseIds: baseIds.toList(),
    identity: identity,
    memoryModelEndian: memoryModelEndian,
    tables: namedTables,
    unnamedTables: tables.length - namedTables.length,
    declaresOffset: _declaresAddressMapping(rom, romId),
    namedScalings: named,
  );
}

/// A set of definition files chosen by the user, loaded and indexed by id.
///
/// Includes and bases are resolved only inside this set, by id. Nothing is
/// ever read from disk or the network on behalf of a definition.
final class DefinitionSet {
  /// See [definitionSetDigest].
  final String definitionSetSha256;

  final Map<String, _RawRom> _roms;

  DefinitionSet._(this.definitionSetSha256, this._roms);

  /// Loads [files] (logical name to content).
  ///
  /// The result does not depend on the map's iteration order: files are
  /// processed sorted by name, and definitions are found by id.
  factory DefinitionSet.parse(Map<String, Uint8List> files) {
    checkDefinitionSetCaps(files);
    final roms = <String, _RawRom>{};
    for (final name in files.keys.toList()..sort()) {
      final document = parseDefinitionXml(name, files[name]!);
      final root = document.root;
      final file = document.logicalName;
      final List<DefinitionElement> romElements;
      final scalingBases = <String, _ScalingLayer>{};
      if (root.name == 'roms') {
        romElements = root.childrenNamed('rom').toList();
        for (final element in root.childrenNamed('scalingbase')) {
          final _ScalingLayer layer;
          try {
            layer = _parseRomRaiderScaling(element, const {});
          } on DefinitionException catch (error) {
            throw DefinitionException(
              error.reason,
              file: file,
              subject: error.subject,
            );
          }
          // RomRaider looks scaling bases up by lower-cased name
          // (RomRaider@9ee89f86 `xml/TableScaleUnmarshaller.java:417-419`).
          final key = layer.name?.toLowerCase();
          if (key == null || scalingBases.containsKey(key)) {
            throw DefinitionException(
              DefinitionFailure.duplicateScalingName,
              file: file,
              subject: layer.name ?? '',
            );
          }
          scalingBases[key] = layer;
        }
      } else if (root.name == 'rom') {
        romElements = [root];
      } else {
        throw DefinitionException(
          DefinitionFailure.unexpectedRoot,
          file: file,
          subject: root.name,
        );
      }
      for (final element in romElements) {
        final rom = _parseRom(element, root.name, file, scalingBases);
        if (roms.containsKey(rom.id)) {
          throw DefinitionException(
            DefinitionFailure.duplicateXmlId,
            file: file,
            subject: rom.id,
          );
        }
        roms[rom.id] = rom;
      }
    }
    return DefinitionSet._(definitionSetDigest(files), roms);
  }

  /// Ids of every definition in the set, sorted.
  List<String> get romIds => _roms.keys.toList()..sort();

  RomDefinition? rom(String id) {
    final raw = _roms[id];
    if (raw == null) return null;
    return RomDefinition._(
      id: raw.id,
      format: raw.format,
      baseIds: raw.baseIds,
      logicalName: raw.logicalName,
      identity: raw.identity,
      ownTableCount: raw.tables.length + raw.unnamedTables,
    );
  }

  /// Every definition [id] depends on, base first, ending with [id] itself.
  List<_RawRom> _linearise(String id) {
    final root = _roms[id];
    if (root == null) {
      throw DefinitionException(
        DefinitionFailure.unknownDefinition,
        subject: id,
      );
    }
    final order = <_RawRom>[];
    final done = <String>{};
    final onPath = <String>{};
    void visit(_RawRom rom, int depth) {
      if (depth > maxInheritanceDepth) {
        throw DefinitionException(
          DefinitionFailure.inheritanceTooDeep,
          file: rom.logicalName,
          subject: rom.id,
        );
      }
      onPath.add(rom.id);
      for (final baseId in rom.baseIds) {
        if (onPath.contains(baseId)) {
          throw DefinitionException(
            DefinitionFailure.inheritanceCycle,
            file: rom.logicalName,
            subject: baseId,
          );
        }
        if (done.contains(baseId)) continue;
        final base = _roms[baseId];
        if (base == null) {
          throw DefinitionException(
            DefinitionFailure.missingBase,
            file: rom.logicalName,
            subject: baseId,
          );
        }
        visit(base, depth + 1);
      }
      onPath.remove(rom.id);
      done.add(rom.id);
      order.add(rom);
    }

    visit(root, 0);
    return order;
  }

  /// Resolves [id] into a self-contained definition.
  ///
  /// Throws [DefinitionException] for an unknown id, a missing base, a
  /// cycle, or a chain deeper than [maxInheritanceDepth].
  ResolvedRomDefinition resolve(String id) {
    final chain = _linearise(id);
    final target = chain.last;
    // The two formats put sizes, storage types and scalings in different
    // places; layering one over the other would merge attributes that do
    // not mean the same thing.
    for (final rom in chain) {
      if (rom.format != target.format) {
        throw DefinitionException(
          DefinitionFailure.mixedFormat,
          file: rom.logicalName,
          subject: rom.id,
        );
      }
    }
    final finaliser = _Finaliser(target.format);

    final merged = <String, _MergedTable>{};
    // Insertion-ordered set: a base with tens of thousands of tables must
    // not make this loop quadratic.
    final omitted = <String>{};
    var declaresOffset = false;
    var unnamed = 0;
    TableEndian? memoryModelEndian;
    var identity = const RomIdentity();
    for (final rom in chain) {
      unnamed += rom.unnamedTables;
      declaresOffset = declaresOffset || rom.declaresOffset;
      memoryModelEndian = rom.memoryModelEndian ?? memoryModelEndian;
      final own = rom.identity;
      identity = RomIdentity(
        fileSize: own.fileSize ?? identity.fileSize,
        fixedZeroRamOffset:
            own.fixedZeroRamOffset || identity.fixedZeroRamOffset,
        memoryModel: own.memoryModel ?? identity.memoryModel,
        flashMethod: own.flashMethod ?? identity.flashMethod,
        market: own.market ?? identity.market,
        make: own.make ?? identity.make,
        model: own.model ?? identity.model,
        subModel: own.subModel ?? identity.subModel,
        year: own.year ?? identity.year,
        transmission: own.transmission ?? identity.transmission,
        ecuId: own.ecuId ?? identity.ecuId,
      );
      // A later definition's scaling replaces an inherited one of the same
      // name as a whole.
      for (final MapEntry(key: name, value: layer)
          in rom.namedScalings.entries) {
        finaliser.namedScalings[name] = _Sourced(layer, rom.id);
      }
      for (final layer in rom.tables) {
        final name = layer.name!;
        // RomRaider drops an inherited table the child marks omit="true"
        // (RomRaider@9ee89f86 `xml/DOMRomUnmarshaller.java:176-181`). Leaving
        // it would keep a base address live in an image without the table.
        if (layer.omit) {
          merged.remove(name);
          omitted.add(name);
          continue;
        }
        omitted.remove(name);
        (merged[name] ??= _MergedTable()).apply(layer, rom.id, rom.format);
      }
    }
    final own = target.identity;
    identity = RomIdentity(
      internalIdAddress: own.internalIdAddress,
      internalIdString: own.internalIdString,
      fileSize: identity.fileSize,
      romRaiderAddressing: target.format == DefinitionFormat.romRaider,
      fixedZeroRamOffset: identity.fixedZeroRamOffset,
      hasBeforeRamTables: merged.values.any((table) => table.hasBeforeRam),
      memoryModel: identity.memoryModel,
      flashMethod: identity.flashMethod,
      market: identity.market,
      make: identity.make,
      model: identity.model,
      subModel: identity.subModel,
      year: identity.year,
      transmission: identity.transmission,
      ecuId: identity.ecuId,
    );
    finaliser.memoryModelEndian = memoryModelEndian;
    finaliser.imageIdentity = identity;
    finaliser.untranslatedAddressSpace =
        declaresOffset ||
        (identity.romRaiderAddressing &&
            ((identity.fileSize ?? 0) > 0x7FFFFFFF ||
                (identity.fileSize != null &&
                    !identity.fixedZeroRamOffset &&
                    merged.values.any((table) => table.hasInvalidBeforeRam))));

    return ResolvedRomDefinition._(
      id: target.id,
      format: target.format,
      inheritanceChain: [for (final rom in chain) rom.id],
      identity: identity,
      memoryModelEndian: memoryModelEndian,
      scalings: {
        for (final MapEntry(key: name, value: sourced)
            in finaliser.namedScalings.entries)
          name: finaliser.scalingDefinition(sourced.value, sourced.source),
      },
      tables: _markAxisOverlaps([
        for (final table in merged.values) finaliser.finalise(table, null),
      ]),
      omittedTables: omitted.toList(),
      unnamedTableCount: unnamed,
      definitionSetSha256: definitionSetSha256,
    );
  }
}

/// Disables every table whose data bytes overlap an axis.
///
/// An edit is confined to the data footprint of its table. That protects
/// nothing when the definition puts an axis inside that footprint: the
/// patch stays "in bounds" and still rewrites the axis, of this table or of
/// another one. Such a table is not shown, and its own overlapped axes are
/// not editable either.
List<TableDefinition> _markAxisOverlaps(List<TableDefinition> tables) {
  final data = <({TableDefinition table, AddressInterval range})>[];
  final axes = <({TableDefinition table, AddressInterval range})>[];
  for (final table in tables) {
    final range = table.dataFootprint;
    if (range != null) {
      final group = table.kind?.isAxis == true ? axes : data;
      group.add((table: table, range: range));
    }
    for (final axis in [table.xAxis, table.yAxis].nonNulls) {
      final range = axis.dataFootprint;
      if (range != null) axes.add((table: axis, range: range));
    }
  }
  if (axes.isEmpty || data.isEmpty) return tables;
  // Addresses have exactly four bytes. Four stable counting-sort passes
  // bound indexing cost linearly even for a consolidated definition.
  _sortByStart(data);
  _sortByStart(axes);
  final conflicts = <TableDefinition>{};
  void mark(List<_LocatedTable> queries, List<_LocatedTable> others) {
    var i = 0;
    for (final query in queries) {
      while (i < others.length && others[i].range.end <= query.range.start) {
        i++;
      }
      if (i == others.length) break;
      if (others[i].range.start < query.range.end) conflicts.add(query.table);
    }
  }

  mark(data, axes);
  mark(axes, data);
  const issue = TableIssue(TableIssueCode.dataOverlapsAxis);
  TableDefinition? axisWithIssue(TableDefinition? axis) =>
      axis != null && conflicts.contains(axis)
      ? axis._withIssues(const [issue])
      : null;
  return [
    for (final table in tables)
      if (conflicts.contains(table) ||
          conflicts.contains(table.xAxis) ||
          conflicts.contains(table.yAxis))
        table._withIssues(
          const [issue],
          xAxis: axisWithIssue(table.xAxis),
          yAxis: axisWithIssue(table.yAxis),
        )
      else
        table,
  ];
}

typedef _LocatedTable = ({TableDefinition table, AddressInterval range});

void _sortByStart(List<_LocatedTable> input) {
  var from = input;
  var to = List<_LocatedTable>.of(input);
  for (var shift = 0; shift < 32; shift += 8) {
    final offsets = Uint32List(256);
    int digit(_LocatedTable item) => (item.range.start >>> shift) & 255;
    for (final item in from) {
      offsets[digit(item)]++;
    }
    var total = 0;
    for (var i = 0; i < 256; i++) {
      final count = offsets[i];
      offsets[i] = total;
      total += count;
    }
    for (final item in from) {
      to[offsets[digit(item)]++] = item;
    }
    final swap = to;
    to = from;
    from = swap;
  }
}

/// Turns merged layers into the public, validated model.
final class _Finaliser {
  final DefinitionFormat format;
  final Map<String, _Sourced<_ScalingLayer>> namedScalings = {};
  TableEndian? memoryModelEndian;
  late RomIdentity imageIdentity;
  bool untranslatedAddressSpace = false;

  final Map<String, ScalingExpression?> _expressions = {};
  final Map<String, ExpressionParseFailure> _failures = {};
  final Map<(String, String, StorageType), bool> _agreement = {};

  _Finaliser(this.format);

  ScalingExpression? _compile(String source) {
    if (_expressions.containsKey(source)) return _expressions[source];
    ScalingExpression? parsed;
    try {
      parsed = ScalingExpression.parse(source);
    } on ScalingExpressionException catch (error) {
      _failures[source] = error.reason;
    }
    return _expressions[source] = parsed;
  }

  ScalingDefinition scalingDefinition(_ScalingLayer layer, String source) {
    final forwardSource = layer.expression;
    final inverseSource = layer.toByte;
    final forward = forwardSource == null ? null : _compile(forwardSource);
    final inverse = inverseSource == null ? null : _compile(inverseSource);
    return ScalingDefinition._(
      name: layer.name,
      units: layer.units,
      forwardSource: forwardSource,
      inverseSource: inverseSource,
      format: layer.format,
      min: layer.min,
      max: layer.max,
      fineIncrement: layer.fine,
      coarseIncrement: layer.coarse,
      compiled: forward == null
          ? null
          : Scaling(forward: forward, inverse: inverse),
      forwardFailure: forwardSource == null ? null : _failures[forwardSource],
      inverseFailure: inverseSource == null ? null : _failures[inverseSource],
      sourceDefinitionId: source,
    );
  }

  TableWritability _writability(ScalingDefinition? scaling, StorageType type) {
    final compiled = scaling?.compiled;
    if (scaling == null || compiled == null) {
      return TableWritability.readOnlyNoInverse;
    }
    if (scaling.inverseSource == null) {
      return TableWritability.readOnlyNoInverse;
    }
    if (compiled.inverse == null) {
      return TableWritability.readOnlyInverseInvalid;
    }
    final key = (scaling.forwardSource!, scaling.inverseSource!, type);
    final agrees = _agreement[key] ??= type.isFloat
        ? _floatInverseIsExact(compiled)
        : compiled.inverseAgrees(
            inverseSamplesFor(type),
            (raw) => inverseToleranceFor(type, raw),
          );
    return agrees
        ? TableWritability.writable
        : TableWritability.inverseInconsistent;
  }

  /// Builds one table or axis. [parentSize] is the size a RomRaider table
  /// imposes on this axis.
  TableDefinition finalise(
    _MergedTable merged,
    _Sourced<int>? parentSize, {
    bool axisOf2D = false,
  }) {
    final issues = <TableIssue>[];
    final sources = <TableAttribute, String>{};
    final formatDefaults = <TableAttribute>{};
    void missing(TableAttribute attribute) => issues.add(
      TableIssue(TableIssueCode.missingAttribute, attribute: attribute),
    );
    void record<T>(TableAttribute attribute, _Sourced<T>? value) {
      if (value != null) sources[attribute] = value.source;
    }

    final kind = merged.kind?.value;
    record(TableAttribute.kind, merged.kind);
    if (merged.unknownKind != null) {
      issues.add(
        TableIssue(TableIssueCode.unknownKind, detail: merged.unknownKind),
      );
    } else if (kind == null) {
      missing(TableAttribute.kind);
    } else if (kind == TableKind.switchTable ||
        kind == TableKind.bitwiseSwitch) {
      issues.add(const TableIssue(TableIssueCode.unsupportedKind));
    }
    record(TableAttribute.category, merged.category);
    record(TableAttribute.description, merged.description);
    record(TableAttribute.storageAddress, merged.address);

    // Storage type, byte order and scaling.
    var storageType = merged.storageType;
    var unsupportedStorage = merged.unsupportedStorage;
    var declaredEndian = merged.endian;
    _ScalingLayer? scalingLayer = merged.scaling;
    var scalingSource = merged.scalingSource;
    var scalingMissing = false;
    if (format == DefinitionFormat.ecuFlash) {
      final reference = merged.scalingName;
      if (reference != null) {
        final found = namedScalings[reference.value];
        if (found == null) {
          scalingMissing = true;
          issues.add(
            TableIssue(TableIssueCode.missingScaling, detail: reference.value),
          );
        } else {
          scalingLayer = found.value;
          scalingSource = found.source;
          final type = found.value.storageType;
          storageType = type == null ? null : _Sourced(type, found.source);
          unsupportedStorage = found.value.unsupportedStorage;
          final endian = found.value.endian;
          declaredEndian = endian == null
              ? null
              : _Sourced(endian, found.source);
        }
      }
    } else if (scalingLayer?.missingBase != null) {
      scalingMissing = true;
      issues.add(
        TableIssue(
          TableIssueCode.missingScaling,
          detail: scalingLayer!.missingBase,
        ),
      );
    }
    if (merged.ambiguousScaling) {
      issues.add(const TableIssue(TableIssueCode.ambiguousScaling));
    }
    for (final name in {
      ...merged.unsupported,
      ...?scalingLayer?.unsupported,
    }.toList()..sort()) {
      issues.add(TableIssue(TableIssueCode.unsupportedAttribute, detail: name));
    }
    for (final name in merged.unknownChildren.toList()..sort()) {
      issues.add(TableIssue(TableIssueCode.unknownChildElement, detail: name));
    }
    if (unsupportedStorage != null) {
      issues.add(
        TableIssue(
          TableIssueCode.unsupportedStorageType,
          detail: unsupportedStorage,
        ),
      );
    }

    final isStatic = kind?.isStaticAxis ?? false;
    final checksumSwitch =
        format == DefinitionFormat.romRaider &&
        kind == TableKind.switchTable &&
        isRomRaiderChecksumName(merged.name ?? '');
    // TableSwitch.java:37-40 defines byte storage. Keep Switch cells
    // unavailable for editing, including those used as checksum metadata.
    final type =
        storageType?.value ??
        (checksumSwitch && unsupportedStorage == null
            ? StorageType.uint8
            : null);
    TableEndian? endian;
    if (untranslatedAddressSpace) {
      issues.add(const TableIssue(TableIssueCode.untranslatedAddressSpace));
    }
    if (!isStatic) {
      if (merged.address == null) missing(TableAttribute.storageAddress);
      record(TableAttribute.storageType, storageType);
      if (storageType == null && type != null) {
        formatDefaults.add(TableAttribute.storageType);
      }
      if (type == null) {
        if (unsupportedStorage == null && !scalingMissing) {
          missing(TableAttribute.storageType);
        }
      } else if (memoryModelEndian != null) {
        endian = memoryModelEndian;
      } else if (type.isFloat) {
        endian = TableEndian.big;
        formatDefaults.add(TableAttribute.endian);
      } else {
        endian = declaredEndian?.value;
        record(TableAttribute.endian, declaredEndian);
        // RomRaider inherits byte order, initially big (Table.java:56,
        // TableScaleUnmarshaller.java:162-165). We require a declaration.
        if (endian == null && type.byteSize > 1) missing(TableAttribute.endian);
      }
    }

    // Axes and sizes.
    _MergedTable? mergedX;
    _MergedTable? mergedY;
    for (final axis in merged.axes) {
      final axisKind = axis.kind?.value;
      if (axisKind == null) continue;
      if (axisKind.isXAxis) {
        mergedX ??= axis;
      } else {
        mergedY ??= axis;
      }
    }
    if (merged.axisUnmatched) {
      issues.add(const TableIssue(TableIssueCode.axisUnmatched));
    }
    final hasAxes = mergedX != null || mergedY != null;
    if (hasAxes &&
        (kind == null ||
            kind.isAxis ||
            kind == TableKind.table1D ||
            (kind == TableKind.table2D &&
                format == DefinitionFormat.romRaider &&
                (merged.conflictingAxisAddresses ||
                    (mergedX != null && mergedY != null))))) {
      issues.add(const TableIssue(TableIssueCode.unexpectedAxis));
    }

    _Sourced<int>? sizeX;
    _Sourced<int>? sizeY;
    TableDefinition? xAxis;
    TableDefinition? yAxis;
    var defaultedSize = false;
    const one = _Sourced(1, '');
    if (kind != null && kind.isAxis) {
      _Sourced<int>? own;
      if (format == DefinitionFormat.romRaider) {
        final imposed = axisOf2D ? merged.parentSizeWhenParsed : null;
        own = imposed ?? merged.sizeX ?? merged.sizeY;
        if (imposed == null &&
            own != null &&
            parentSize != null &&
            own.value != parentSize.value) {
          issues.add(const TableIssue(TableIssueCode.sizeConflict));
        }
        own ??= parentSize;
      } else {
        own = merged.elements;
      }
      final labels = merged.staticLabels;
      if (isStatic && labels != null) {
        if (own == null && format == DefinitionFormat.ecuFlash) {
          // FastECU counts the labels when an EcuFlash static axis states
          // no size (FastECU@7361fafc `file_defs_ecuflash.cpp:721-723`).
          if (labels.isNotEmpty && labels.length <= maxAxisElements) {
            own = _Sourced(labels.length, '');
            defaultedSize = true;
          }
        } else if (own != null && own.value != labels.length) {
          issues.add(const TableIssue(TableIssueCode.staticAxisSizeMismatch));
        }
      } else if (isStatic && own != null) {
        issues.add(const TableIssue(TableIssueCode.staticAxisSizeMismatch));
      }
      if (kind.isXAxis) {
        sizeX = own;
        sizeY = one;
      } else {
        sizeX = one;
        sizeY = own;
      }
      if (own == null) {
        missing(kind.isXAxis ? TableAttribute.sizeX : TableAttribute.sizeY);
      }
    } else if (format == DefinitionFormat.romRaider) {
      switch (kind) {
        case TableKind.table3D:
          sizeX = merged.sizeX;
          sizeY = merged.sizeY;
          if (sizeX == null) missing(TableAttribute.sizeX);
          if (sizeY == null) missing(TableAttribute.sizeY);
        case TableKind.table2D:
          // Conflicting counts on the same node remain ambiguous here.
          if (merged.sizeX != null &&
              merged.sizeY != null &&
              merged.sizeX!.value != merged.sizeY!.value) {
            issues.add(const TableIssue(TableIssueCode.sizeConflict));
          }
          final count = merged.sizeY ?? merged.sizeX;
          if (count == null) {
            missing(TableAttribute.sizeX);
          } else if (mergedY != null && mergedX == null) {
            sizeX = one;
            sizeY = count;
          } else {
            sizeX = count;
            sizeY = one;
          }
        case TableKind.switchTable when checksumSwitch:
          sizeX = one;
          sizeY = merged.sizeY;
          if (sizeY == null) missing(TableAttribute.sizeY);
          if (merged.sizeX != null && merged.sizeX!.value != sizeY?.value) {
            issues.add(const TableIssue(TableIssueCode.sizeConflict));
          }
        case TableKind.table1D:
          // A 1D table without a size holds one cell (RomRaider@9ee89f86
          // `maps/Table.java:60`).
          if (merged.sizeY != null) {
            sizeX = one;
            sizeY = merged.sizeY;
          } else {
            sizeX = merged.sizeX ?? one;
            sizeY = one;
            defaultedSize = merged.sizeX == null;
          }
        case _:
          break;
      }
      if (mergedX != null) {
        xAxis = finalise(mergedX, sizeX, axisOf2D: kind == TableKind.table2D);
      }
      if (mergedY != null) {
        yAxis = finalise(mergedY, sizeY, axisOf2D: kind == TableKind.table2D);
      }
    } else {
      if (mergedX != null) xAxis = finalise(mergedX, null);
      if (mergedY != null) yAxis = finalise(mergedY, null);
      _Sourced<int>? axisSize(TableDefinition? axis, TableAttribute which) {
        if (axis == null) return null;
        final size = which == TableAttribute.sizeX ? axis.sizeX : axis.sizeY;
        if (size == null) return null;
        return _Sourced(size, axis.sources[which] ?? '');
      }

      final fromX = axisSize(xAxis, TableAttribute.sizeX);
      final fromY = axisSize(yAxis, TableAttribute.sizeY);
      switch (kind) {
        case TableKind.table3D:
          sizeX = fromX;
          sizeY = fromY;
          if (sizeX == null) missing(TableAttribute.sizeX);
          if (sizeY == null) missing(TableAttribute.sizeY);
        case TableKind.table2D:
          if (!hasAxes) {
            missing(TableAttribute.sizeX);
          } else {
            sizeX = xAxis == null ? one : fromX;
            sizeY = yAxis == null ? one : fromY;
            if (sizeX == null) missing(TableAttribute.sizeX);
            if (sizeY == null) missing(TableAttribute.sizeY);
          }
        case TableKind.table1D:
          // An EcuFlash table without axes holds one cell (FastECU@7361fafc
          // `file_defs_ecuflash.cpp:761-775`).
          sizeX = one;
          sizeY = one;
          defaultedSize = true;
        case _:
          break;
      }
      final declared = merged.elements?.value;
      if (declared != null &&
          sizeX != null &&
          sizeY != null &&
          declared != sizeX.value * sizeY.value) {
        issues.add(const TableIssue(TableIssueCode.sizeConflict));
      }
    }
    if (sizeX != null && sizeX.source.isNotEmpty) {
      sources[TableAttribute.sizeX] = sizeX.source;
    }
    if (sizeY != null && sizeY.source.isNotEmpty) {
      sources[TableAttribute.sizeY] = sizeY.source;
    }
    if (defaultedSize) {
      formatDefaults.addAll([TableAttribute.sizeX, TableAttribute.sizeY]);
    }
    for (final axis in [xAxis, yAxis]) {
      if (axis != null && !axis.isViewable) {
        issues.add(
          TableIssue(TableIssueCode.axisNotViewable, detail: axis.name),
        );
      }
    }

    final cells = sizeX == null || sizeY == null
        ? null
        : sizeX.value * sizeY.value;
    if (cells != null && cells > maxTableCells) {
      issues.add(const TableIssue(TableIssueCode.tooManyCells));
    }
    final address = merged.address?.value;
    if (!isStatic &&
        cells != null &&
        address != null &&
        type != null &&
        address + cells * type.byteSize > AddressInterval.maxAddress + 1) {
      issues.add(const TableIssue(TableIssueCode.footprintOutsideAddressSpace));
    }

    ScalingDefinition? scaling;
    if (scalingLayer != null && !isStatic) {
      scaling = scalingDefinition(scalingLayer, scalingSource ?? '');
      if (scalingSource != null) {
        sources[TableAttribute.scaling] = scalingSource;
      }
      if (scaling.forwardFailure != null) {
        issues.add(
          TableIssue(
            TableIssueCode.invalidForwardExpression,
            detail: scaling.forwardFailure!.name,
          ),
        );
      }
    }

    final writability = issues.isNotEmpty || isStatic || type == null
        ? TableWritability.notEditable
        : _writability(scaling, type);

    return TableDefinition._(
      name: merged.name ?? '',
      lastDefinitionId: merged.lastDefinitionId,
      category: merged.category?.value,
      kind: kind,
      storageAddress: isStatic ? null : address,
      storageType: isStatic ? null : type,
      endian: endian,
      sizeX: sizeX?.value,
      sizeY: sizeY?.value,
      scaling: scaling,
      xAxis: xAxis,
      yAxis: yAxis,
      description: merged.description?.value,
      staticLabels: isStatic ? merged.staticLabels ?? const [] : const [],
      sources: sources,
      formatDefaults: formatDefaults,
      issues: issues,
      writability: writability,
      imageIdentity: imageIdentity,
    );
  }
}
