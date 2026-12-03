/// User-imported RomRaider `logger.xml`, SSM protocol subset.
///
/// The file is untrusted. It is loaded through the same guarded XML loader
/// as ROM definitions (`rom/definition/definition_xml.dart`): it skips inert
/// prologs, rejects entity declarations, and caps size, elements, depth,
/// attributes and text. The logger then reads the document against an allowlist of attribute values. Conversion
/// expressions go through that module's closed evaluator
/// (`rom/definition/scaling_expression.dart`); an expression it refuses makes
/// that one conversion unsupported. Everything the logger may
/// later put on the wire comes out of [SsmLoggerDefinition.resolve]: the
/// entry and resolved-parameter classes have private constructors, so no
/// caller can build one around an address of its own choosing.
///
/// Format facts adapted from RomRaider (GPL-2.0-or-later)
/// RomRaider/RomRaider@9ee89f863c653105c673c694216128b8a426c352:
/// - `definitions/logger.dtd` (element/attribute names, the `format` and
///   `storagetype` allowlists on lines 22-23).
/// - `src/main/java/com/romraider/logger/ecu/definition/xml/LoggerDefinitionHandler.java`
///   lines 229-300 (attributes read per element), 344-345 and 386 (capability
///   gate), 367 and 381 (per-ECU-id address map, comma-separated ids),
///   462-469 (capability bit test).
/// - `src/main/java/com/romraider/logger/ecu/definition/EcuAddressImpl.java`
///   lines 76-95 (one start address plus `length` means consecutive
///   addresses).
/// - `src/main/java/com/romraider/logger/ecu/definition/EcuParameterConvertorImpl.java`
///   lines 72-113 (byte order, bit test, float, width and signedness).
/// - `src/main/java/com/romraider/logger/ecu/definition/EcuSwitchConvertorImpl.java`
///   lines 36-40 (switch units default and bit test).
/// No code was copied. Where RomRaider guesses, this parser refuses; each
/// such difference is documented at the place it is decided.
library;

import 'dart:typed_data';

import '../../diagnostics/diagnostic_link.dart' show ApplicationPdu;
import '../rom/definition/definition_xml.dart';
import '../rom/definition/scaling_expression.dart';
import 'ssm_codec.dart';

/// Most parameters, switches and extended parameters accepted in total.
const int ssmLoggerDefinitionMaxEntries = 20000;

/// Most ECU ids one extended parameter may list.
const int ssmLoggerDefinitionMaxEcuIdsPerEntry = 8192;

/// Most conversions one entry may carry.
const int ssmLoggerDefinitionMaxConversions = 16;

/// Longest id, name or units text accepted.
const int ssmLoggerDefinitionMaxLabelLength = 256;

/// Longest description text accepted.
const int ssmLoggerDefinitionMaxDescriptionLength = 4096;

/// Units a switch reports when the file names none. This is the literal the
/// source format uses (EcuSwitchConvertorImpl.java line 36), kept so column
/// headers match files written by RomRaider. It is a format constant, not
/// interface text.
const String ssmSwitchDefaultUnits = 'On/Off';

/// Why a whole file was refused.
enum SsmDefinitionFailure {
  tooLarge,
  emptyFile,
  malformedEncoding,
  unsupportedEncoding,
  doctypeForbidden,
  entityDeclarationForbidden,
  xmlSyntax,
  tooManyElements,
  tooDeep,
  attributeTooLong,
  tooManyAttributes,
  duplicateAttribute,
  textTooLong,

  /// The root element is not `logger`: the file is not a RomRaider logger
  /// definition (`logger.xml`), which is the only kind this importer reads.
  ///
  /// This is also the answer for an EcuFlash-style `log_defs.xml` (root
  /// `ecus`, as shipped in RomRaider's `definitions/` directory). That file
  /// is a different schema which RomRaider's own logger does not load: its
  /// handler recognises only the `logger`/`protocol` vocabulary
  /// (LoggerDefinitionHandler.java lines 67-68 and 184-188) and no RomRaider
  /// source refers to `log_defs`.
  wrongRootElement,
  noSsmProtocol,
  duplicateSsmProtocol,
  tooManyEntries,
  invalidEntryId,
  duplicateEntryId,
}

enum SsmEntryKind { standardParameter, extendedParameter, switchBit, derived }

/// Why one entry can never be read, independent of the connected ECU.
enum SsmEntryDefect {
  none,

  /// A `depends`/`ref` parameter. Its expression needs other parameters'
  /// values, which the single-variable evaluator cannot express.
  unsupportedDerived,

  /// More than one `<address>` element. RomRaider's handling depends on how
  /// their count compares with `length`; rather than reproduce that rule the
  /// entry is refused.
  unsupportedAddressForm,
  invalidAddress,

  /// RomRaider evaluates with the value 0 when the byte count is not 1, 2 or
  /// 4 (EcuParameterConvertorImpl.java lines 86-97). That would be a
  /// plausible wrong number, so such an entry is refused.
  unsupportedLength,
  invalidBit,
  invalidCapabilityGate,

  /// A name or units text that is missing or over the length bound.
  invalidLabel,
  tooManyConversions,
  tooManyEcuIds,
}

/// Why a conversion cannot be used.
enum SsmConversionDefect {
  none,
  missingAttribute,
  unsupportedExpression,
  unsupportedFormat,
  unsupportedStorageType,
  unsupportedEndian,
}

enum SsmStorageType {
  uint8(1, false),
  int8(1, true),
  uint16(2, false),
  int16(2, true),
  uint32(4, false),
  int32(4, true),
  float32(4, true);

  const SsmStorageType(this.byteCount, this.signed);

  final int byteCount;
  final bool signed;
}

const Map<String, SsmStorageType> _storageTypes = {
  'uint8': SsmStorageType.uint8,
  'int8': SsmStorageType.int8,
  'uint16': SsmStorageType.uint16,
  'int16': SsmStorageType.int16,
  'uint32': SsmStorageType.uint32,
  'int32': SsmStorageType.int32,
  'float': SsmStorageType.float32,
};

final RegExp _formatPattern = RegExp(r'^0(\.0{1,6})?$');
final RegExp _addressPattern = RegExp(r'^0x[0-9A-Fa-f]{1,6}$');
final RegExp _decimalPattern = RegExp(r'^[0-9]{1,4}$');

/// One `<conversion>` of an entry.
class SsmConversion {
  const SsmConversion._(
    this._expression, {
    required this.units,
    required this.expressionText,
    required this.formatText,
    required this.decimals,
    required this.storageType,
    required this.littleEndian,
    required this.defect,
  });

  final String units;
  final String expressionText;
  final String formatText;

  /// Digits after the decimal point named by `format`, or null when the
  /// format is outside the allowlist.
  final int? decimals;

  /// The declared `storagetype`, or null when the file gives none. With none,
  /// the value is unsigned and as wide as the address count, which is what
  /// RomRaider's "uint8" default amounts to (EcuParameterConvertorImpl.java
  /// lines 66 and 98-110: width comes from the byte count, the type only
  /// decides signedness).
  final SsmStorageType? storageType;
  final bool littleEndian;
  final SsmConversionDefect defect;
  final ScalingExpression? _expression;

  bool get isSupported => defect == SsmConversionDefect.none;
}

class _AddressBlock {
  const _AddressBlock(this.addresses, this.bit);

  final List<int> addresses;

  /// Bit to test instead of scaling, or null.
  final int? bit;
}

/// One parameter, switch or extended parameter as written in the file.
final class SsmLoggerEntry {
  SsmLoggerEntry._(
    this._block,
    this._blocksByEcuId, {
    required this.id,
    required this.name,
    required this.description,
    required this.kind,
    required this.target,
    required this.capabilityByteIndex,
    required this.capabilityBit,
    required List<SsmConversion> conversions,
    required List<String> dependsOn,
    required this.defect,
  }) : conversions = List.unmodifiable(conversions),
       dependsOn = List.unmodifiable(dependsOn);

  final String id;
  final String name;
  final String description;
  final SsmEntryKind kind;

  /// The `target` attribute exactly as written, or null. It is recorded but
  /// not interpreted: the permitted sources read it without showing what its
  /// values select.
  final String? target;

  /// Index into the ECU init data naming the capability byte, or null.
  final int? capabilityByteIndex;
  final int? capabilityBit;
  final List<SsmConversion> conversions;

  /// Ids a derived parameter refers to.
  final List<String> dependsOn;
  final SsmEntryDefect defect;
  final _AddressBlock? _block;

  /// A null value marks an ECU id listed more than once or with an address
  /// this parser refuses; such an id is known but unusable.
  final Map<String, _AddressBlock?> _blocksByEcuId;

  /// ECU ids an extended parameter lists, exactly as written.
  Set<String> get listedEcuIds => Set.unmodifiable(_blocksByEcuId.keys);
}

/// A request to log one entry with one of its conversions.
class SsmSelection {
  const SsmSelection(this.id, {this.conversionIndex = 0});

  final String id;
  final int conversionIndex;
}

/// Why a selected entry is not available on the connected ECU.
enum SsmUnavailableReason {
  unknownId,
  duplicateSelection,
  unsupportedDerived,
  definitionDefect,

  /// A standard parameter or switch that names no capability bit. RomRaider
  /// reads such an entry anyway (LoggerDefinitionHandler.java lines 344 and
  /// 386); here nothing vouches for it, so it stays unavailable.
  noCapabilityGate,

  /// The named capability byte lies outside the ECU's answer.
  capabilityUnknown,
  capabilityBitClear,
  ecuIdNotListed,
  ecuIdAmbiguousOrDefective,
  noConversion,
  conversionIndexOutOfRange,
  conversionUnsupported,
  storageWidthMismatch,
}

/// Why a raw value could not be turned into a number.
enum SsmDecodeFailure { wrongByteCount, notFinite }

/// An entry proven applicable to one ECU, with the addresses to read.
final class SsmResolvedParameter {
  final Object _resolution;

  SsmResolvedParameter._(
    this._resolution,
    this._bit,
    this._storageType,
    this._littleEndian,
    this._expression, {
    required this.id,
    required this.name,
    required this.units,
    required this.decimals,
    required List<int> addresses,
  }) : addresses = List.unmodifiable(addresses);

  final String id;
  final String name;
  final String units;

  /// Digits after the decimal point for text output.
  final int decimals;

  /// Consecutive 24-bit addresses, most significant byte first on the wire.
  final List<int> addresses;
  final int? _bit;
  final SsmStorageType? _storageType;
  final bool _littleEndian;
  final ScalingExpression? _expression;

  /// Scales [raw], one byte per address in address order.
  ///
  /// Returns a [double] or an [SsmDecodeFailure]. RomRaider reports 0.0 for a
  /// NaN or infinite result (EcuParameterConvertorImpl.java line 113); here
  /// that is a failure so a broken value is never shown as a real zero.
  Object decode(List<int> raw) {
    if (raw.length != addresses.length) return SsmDecodeFailure.wrongByteCount;
    final bytes = Uint8List.fromList(raw);
    final view = ByteData.sublistView(bytes);
    final bit = _bit;
    if (bit != null) {
      var unsigned = 0;
      for (final byte in bytes) {
        unsigned = (unsigned << 8) | byte;
      }
      return (unsigned & (1 << bit)) != 0 ? 1.0 : 0.0;
    }
    final endian = _littleEndian ? Endian.little : Endian.big;
    final signed = _storageType?.signed ?? false;
    final double x;
    if (_storageType == SsmStorageType.float32) {
      // A NaN or infinite reading is refused by the evaluator below.
      x = view.getFloat32(0, endian);
    } else {
      switch (bytes.length) {
        case 1:
          x = (signed ? view.getInt8(0) : view.getUint8(0)).toDouble();
        case 2:
          x = (signed ? view.getInt16(0, endian) : view.getUint16(0, endian))
              .toDouble();
        case 4:
          x = (signed ? view.getInt32(0, endian) : view.getUint32(0, endian))
              .toDouble();
        default:
          return SsmDecodeFailure.wrongByteCount;
      }
    }
    final expression = _expression;
    if (expression == null) return x;
    return expression.evaluate(x).value ?? SsmDecodeFailure.notFinite;
  }
}

/// Result of matching selections against one ECU init answer.
final class SsmResolution {
  SsmResolution._(
    this.ecuId,
    List<SsmResolvedParameter> available,
    Map<String, SsmUnavailableReason> unavailable,
  ) : available = List.unmodifiable(available),
      unavailable = Map.unmodifiable(unavailable),
      authorizedAddresses = Set.unmodifiable({
        for (final parameter in available) ...parameter.addresses,
      });

  final String ecuId;

  /// In selection order.
  final List<SsmResolvedParameter> available;
  final Map<String, SsmUnavailableReason> unavailable;

  /// Exactly the 24-bit addresses the [available] parameters cover for this
  /// ECU, and nothing else. Unmodifiable.
  ///
  /// This is the set a transport-level gate is meant to hold: the link's SSM
  /// address-read gate denies by default, the session layer installs this
  /// set into it for the duration of a run, and any read naming an address
  /// outside it is refused at the link whoever built the request. The set
  /// is derived only from definition entries that passed the applicability
  /// rules of [SsmLoggerDefinition.resolve].
  final Set<int> authorizedAddresses;
}

/// `A8 00 <addr1> ... <addrN>`, each address three bytes big-endian.
///
/// Private on purpose: a function that turns a caller's integers into a read
/// request would let an address that is in no definition reach the adapter.
/// [ssmBuildReadRequest] is the only way to obtain a read request.
///
/// Repeating an address is allowed: RomRaider only drops identical queries
/// (SSMLoggerProtocol.java lines 123-131, equality by full address string in
/// EcuQueryImpl.java lines 64-66), so two parameters that overlap in part
/// still put the same address on the wire twice, and the ECU answers one
/// byte per requested address either way.
ApplicationPdu _buildReadAddressRequest(List<int> addresses) {
  if (addresses.isEmpty) {
    throw const SsmRequestException(SsmRequestRejection.noAddresses);
  }
  if (addresses.length > ssmMaxAddressesPerReadRequest) {
    throw const SsmRequestException(SsmRequestRejection.tooManyAddresses);
  }
  final bytes = <int>[ssmReadAddressRequestSid, ssmReadOncePadding];
  for (final address in addresses) {
    if (address < 0 || address > ssmMaxAddress) {
      throw const SsmRequestException(SsmRequestRejection.addressOutOfRange);
    }
    bytes
      ..add((address >> 16) & 0xFF)
      ..add((address >> 8) & 0xFF)
      ..add(address & 0xFF);
  }
  return ApplicationPdu(bytes);
}

/// The read request for [parameters], their addresses in the order given.
///
/// [SsmResolvedParameter] has no public constructor, so every address in the
/// result comes from a parsed definition entry that
/// [SsmLoggerDefinition.resolve] found applicable to one ECU.
ApplicationPdu ssmBuildReadRequest(List<SsmResolvedParameter> parameters) {
  final addresses = <int>[];
  Object? resolution;
  for (final parameter in parameters) {
    resolution ??= parameter._resolution;
    if (!identical(resolution, parameter._resolution)) {
      throw const SsmRequestException(SsmRequestRejection.mixedResolutions);
    }
    if (addresses.length + parameter.addresses.length >
        ssmMaxAddressesPerReadRequest) {
      throw const SsmRequestException(SsmRequestRejection.tooManyAddresses);
    }
    addresses.addAll(parameter.addresses);
  }
  return _buildReadAddressRequest(addresses);
}

/// A parsed definition file.
final class SsmLoggerDefinition {
  SsmLoggerDefinition._({
    required this.sourceSha256,
    required this.version,
    required List<SsmLoggerEntry> entries,
  }) : entries = List.unmodifiable(entries),
       _byId = {for (final entry in entries) entry.id: entry};

  /// SHA-256 of the imported bytes, so a sample set can name the exact file
  /// its addresses and scalings came from.
  final String sourceSha256;

  /// The root `version` attribute, or null.
  final String? version;
  final List<SsmLoggerEntry> entries;
  final Map<String, SsmLoggerEntry> _byId;

  SsmLoggerEntry? entry(String id) => _byId[id];

  /// Decides, for each selection, whether this ECU is known to support it.
  ///
  /// An extended parameter needs the ECU id from [init] to equal, as an exact
  /// string, an id the file lists for it. A standard parameter or switch
  /// needs the capability bit it names to be set in [init]. Anything else is
  /// unavailable; there is no way to force an entry through.
  SsmResolution resolve(SsmEcuInit init, List<SsmSelection> selections) {
    final resolution = Object();
    final available = <SsmResolvedParameter>[];
    final unavailable = <String, SsmUnavailableReason>{};
    final seen = <String>{};
    for (final selection in selections) {
      if (!seen.add(selection.id)) {
        unavailable[selection.id] = SsmUnavailableReason.duplicateSelection;
        available.removeWhere((p) => p.id == selection.id);
        continue;
      }
      final outcome = _resolveOne(resolution, init, selection);
      if (outcome is SsmResolvedParameter) {
        available.add(outcome);
      } else {
        unavailable[selection.id] = outcome as SsmUnavailableReason;
      }
    }
    return SsmResolution._(init.ecuId, available, unavailable);
  }

  Object _resolveOne(
    Object resolution,
    SsmEcuInit init,
    SsmSelection selection,
  ) {
    final entry = _byId[selection.id];
    if (entry == null) return SsmUnavailableReason.unknownId;
    if (entry.kind == SsmEntryKind.derived) {
      return SsmUnavailableReason.unsupportedDerived;
    }
    if (entry.defect != SsmEntryDefect.none) {
      return SsmUnavailableReason.definitionDefect;
    }
    final _AddressBlock block;
    if (entry.kind == SsmEntryKind.extendedParameter) {
      if (!entry._blocksByEcuId.containsKey(init.ecuId)) {
        return SsmUnavailableReason.ecuIdNotListed;
      }
      final listed = entry._blocksByEcuId[init.ecuId];
      if (listed == null) return SsmUnavailableReason.ecuIdAmbiguousOrDefective;
      block = listed;
    } else {
      final byteIndex = entry.capabilityByteIndex;
      final bit = entry.capabilityBit;
      if (byteIndex == null || bit == null) {
        return SsmUnavailableReason.noCapabilityGate;
      }
      final set = init.capabilityBit(byteIndex, bit);
      if (set == null) return SsmUnavailableReason.capabilityUnknown;
      if (!set) return SsmUnavailableReason.capabilityBitClear;
      block = entry._block!;
    }
    if (entry.conversions.isEmpty) return SsmUnavailableReason.noConversion;
    final index = selection.conversionIndex;
    if (index < 0 || index >= entry.conversions.length) {
      return SsmUnavailableReason.conversionIndexOutOfRange;
    }
    final conversion = entry.conversions[index];
    final bit = block.bit;
    // A bit test ignores the expression (EcuParameterConvertorImpl.java lines
    // 79-80), so only the format has to be usable for it.
    final usable = bit != null
        ? conversion.decimals != null
        : conversion.isSupported;
    if (!usable) return SsmUnavailableReason.conversionUnsupported;
    final storageType = conversion.storageType;
    if (bit == null &&
        storageType != null &&
        storageType.byteCount != block.addresses.length) {
      return SsmUnavailableReason.storageWidthMismatch;
    }
    return SsmResolvedParameter._(
      resolution,
      bit,
      bit == null ? storageType : null,
      conversion.littleEndian,
      bit == null ? conversion._expression : null,
      id: entry.id,
      name: entry.name,
      units: conversion.units,
      decimals: conversion.decimals!,
      addresses: block.addresses,
    );
  }
}

sealed class SsmDefinitionLoadResult {
  const SsmDefinitionLoadResult();
}

class SsmDefinitionLoaded extends SsmDefinitionLoadResult {
  const SsmDefinitionLoaded(this.definition);

  final SsmLoggerDefinition definition;
}

class SsmDefinitionRejected extends SsmDefinitionLoadResult {
  const SsmDefinitionRejected(this.reason);

  final SsmDefinitionFailure reason;
}

/// Parses the bytes of a `logger.xml` file.
SsmDefinitionLoadResult ssmLoadLoggerDefinition(List<int> bytes) {
  final DefinitionDocument document;
  try {
    document = parseDefinitionXml(
      _logicalName,
      bytes is Uint8List ? bytes : Uint8List.fromList(bytes),
    );
  } on DefinitionException catch (e) {
    return SsmDefinitionRejected(_mapFailure(e.reason));
  }
  final root = document.root;
  if (root.name != 'logger') {
    return const SsmDefinitionRejected(SsmDefinitionFailure.wrongRootElement);
  }
  final protocols = [
    for (final holder in root.childrenNamed('protocols'))
      for (final protocol in holder.childrenNamed('protocol'))
        if (protocol.attributes['id'] == 'SSM') protocol,
  ];
  if (protocols.isEmpty) {
    return const SsmDefinitionRejected(SsmDefinitionFailure.noSsmProtocol);
  }
  if (protocols.length > 1) {
    return const SsmDefinitionRejected(
      SsmDefinitionFailure.duplicateSsmProtocol,
    );
  }
  final protocol = protocols.single;
  final sources = <(DefinitionElement, SsmEntryKind)>[
    for (final holder in protocol.childrenNamed('parameters'))
      for (final e in holder.childrenNamed('parameter'))
        (e, SsmEntryKind.standardParameter),
    for (final holder in protocol.childrenNamed('switches'))
      for (final e in holder.childrenNamed('switch'))
        (e, SsmEntryKind.switchBit),
    for (final holder in protocol.childrenNamed('ecuparams'))
      for (final e in holder.childrenNamed('ecuparam'))
        (e, SsmEntryKind.extendedParameter),
  ];
  if (sources.length > ssmLoggerDefinitionMaxEntries) {
    return const SsmDefinitionRejected(SsmDefinitionFailure.tooManyEntries);
  }
  final entries = <SsmLoggerEntry>[];
  final ids = <String>{};
  for (final (element, kind) in sources) {
    final id = element.attributes['id'];
    if (id == null ||
        id.isEmpty ||
        id.length > ssmLoggerDefinitionMaxLabelLength) {
      return const SsmDefinitionRejected(SsmDefinitionFailure.invalidEntryId);
    }
    if (!ids.add(id)) {
      return const SsmDefinitionRejected(SsmDefinitionFailure.duplicateEntryId);
    }
    entries.add(_parseEntry(element, kind, id));
  }
  return SsmDefinitionLoaded(
    SsmLoggerDefinition._(
      sourceSha256: document.contentSha256,
      version: root.attributes['version'],
      entries: entries,
    ),
  );
}

/// Name the shared loader files its diagnostics under. The real file name is
/// never passed in, so no host path can reach a result.
const String _logicalName = 'logger.xml';

/// Translates the shared loader's refusal. Reasons that only its ROM
/// definition resolver produces cannot occur for a single file and collapse
/// to [SsmDefinitionFailure.xmlSyntax] so the result stays a refusal.
SsmDefinitionFailure _mapFailure(DefinitionFailure reason) => switch (reason) {
  DefinitionFailure.fileTooLarge => SsmDefinitionFailure.tooLarge,
  DefinitionFailure.fileEmpty => SsmDefinitionFailure.emptyFile,
  DefinitionFailure.malformedEncoding => SsmDefinitionFailure.malformedEncoding,
  DefinitionFailure.unsupportedEncoding =>
    SsmDefinitionFailure.unsupportedEncoding,
  DefinitionFailure.doctypeForbidden => SsmDefinitionFailure.doctypeForbidden,
  DefinitionFailure.entityDeclarationForbidden =>
    SsmDefinitionFailure.entityDeclarationForbidden,
  DefinitionFailure.tooManyElements => SsmDefinitionFailure.tooManyElements,
  DefinitionFailure.tooDeep => SsmDefinitionFailure.tooDeep,
  DefinitionFailure.attributeTooLong => SsmDefinitionFailure.attributeTooLong,
  DefinitionFailure.tooManyAttributes => SsmDefinitionFailure.tooManyAttributes,
  DefinitionFailure.duplicateAttribute =>
    SsmDefinitionFailure.duplicateAttribute,
  DefinitionFailure.textTooLong => SsmDefinitionFailure.textTooLong,
  _ => SsmDefinitionFailure.xmlSyntax,
};

String _bounded(String? value, int max) {
  if (value == null) return '';
  return value.length > max ? '' : value;
}

SsmLoggerEntry _parseEntry(
  DefinitionElement element,
  SsmEntryKind declaredKind,
  String id,
) {
  var kind = declaredKind;
  var defect = SsmEntryDefect.none;
  void flag(SsmEntryDefect found) {
    if (defect == SsmEntryDefect.none) defect = found;
  }

  final name = _bounded(
    element.attributes['name'],
    ssmLoggerDefinitionMaxLabelLength,
  );
  if (name.isEmpty) flag(SsmEntryDefect.invalidLabel);
  final description = _bounded(
    element.attributes['desc'],
    ssmLoggerDefinitionMaxDescriptionLength,
  );

  int? gateByte;
  int? gateBit;
  _AddressBlock? block;
  final blocksByEcuId = <String, _AddressBlock?>{};
  final dependsOn = <String>[];
  final conversions = <SsmConversion>[];

  if (kind != SsmEntryKind.extendedParameter) {
    // A switch is gated by its own data bit number (LoggerDefinitionHandler
    // line 275 stores the `bit` attribute as the capability bit).
    final byteText = element.attributes['ecubyteindex'];
    final bitText =
        element.attributes[kind == SsmEntryKind.switchBit ? 'bit' : 'ecubit'];
    if (byteText != null && bitText != null) {
      final byteIndex = _decimalPattern.hasMatch(byteText)
          ? int.parse(byteText)
          : null;
      final bit = _decimalPattern.hasMatch(bitText) ? int.parse(bitText) : null;
      if (byteIndex == null || bit == null || bit > 7) {
        flag(SsmEntryDefect.invalidCapabilityGate);
      } else {
        gateByte = byteIndex;
        gateBit = bit;
      }
    }
  }

  if (kind == SsmEntryKind.switchBit) {
    final bitText = element.attributes['bit'];
    final bit = bitText != null && _decimalPattern.hasMatch(bitText)
        ? int.parse(bitText)
        : null;
    final address = _parseAddress(element.attributes['byte']);
    if (address == null) {
      flag(SsmEntryDefect.invalidAddress);
    } else if (bit == null || bit > 7) {
      flag(SsmEntryDefect.invalidBit);
    } else {
      block = _AddressBlock(List.unmodifiable([address]), bit);
    }
    final switchUnits = element.attributes['units'] ?? ssmSwitchDefaultUnits;
    if (switchUnits.isEmpty ||
        switchUnits.length > ssmLoggerDefinitionMaxLabelLength) {
      flag(SsmEntryDefect.invalidLabel);
    }
    conversions.add(
      SsmConversion._(
        null,
        units: switchUnits,
        expressionText: 'x',
        formatText: '0',
        decimals: 0,
        storageType: null,
        littleEndian: false,
        defect: SsmConversionDefect.none,
      ),
    );
  } else {
    if (kind == SsmEntryKind.standardParameter &&
        element.childrenNamed('depends').isNotEmpty) {
      kind = SsmEntryKind.derived;
      flag(SsmEntryDefect.unsupportedDerived);
      for (final depends in element.childrenNamed('depends')) {
        for (final ref in depends.childrenNamed('ref')) {
          final refId =
              ref.attributes['parameter'] ?? ref.attributes['ecuparam'];
          if (refId != null &&
              refId.length <= ssmLoggerDefinitionMaxLabelLength &&
              dependsOn.length < ssmLoggerDefinitionMaxConversions) {
            dependsOn.add(refId);
          }
        }
      }
    } else if (kind == SsmEntryKind.standardParameter) {
      final parsed = _parseAddressBlock(element);
      if (parsed is SsmEntryDefect) {
        flag(parsed);
      } else {
        block = parsed as _AddressBlock;
      }
    } else {
      var listed = 0;
      for (final ecu in element.childrenNamed('ecu')) {
        final idList = ecu.attributes['id'] ?? '';
        final parsed = _parseAddressBlock(ecu);
        for (final ecuId in idList.split(',')) {
          if (++listed > ssmLoggerDefinitionMaxEcuIdsPerEntry) {
            flag(SsmEntryDefect.tooManyEcuIds);
            break;
          }
          // RomRaider lets a later listing replace an earlier one. Two
          // listings for one id are a contradiction, so the id is kept as
          // known but unusable.
          if (blocksByEcuId.containsKey(ecuId) || parsed is! _AddressBlock) {
            blocksByEcuId[ecuId] = null;
          } else {
            blocksByEcuId[ecuId] = parsed;
          }
        }
        if (defect == SsmEntryDefect.tooManyEcuIds) break;
      }
    }
    for (final holder in element.childrenNamed('conversions')) {
      for (final conversion in holder.childrenNamed('conversion')) {
        if (conversions.length >= ssmLoggerDefinitionMaxConversions) {
          flag(SsmEntryDefect.tooManyConversions);
          break;
        }
        conversions.add(_parseConversion(conversion));
      }
    }
  }

  return SsmLoggerEntry._(
    block,
    blocksByEcuId,
    id: id,
    name: name,
    description: description,
    kind: kind,
    target: element.attributes['target'],
    capabilityByteIndex: gateByte,
    capabilityBit: gateBit,
    conversions: conversions,
    dependsOn: dependsOn,
    defect: defect,
  );
}

int? _parseAddress(String? text) {
  if (text == null) return null;
  final trimmed = text.trim();
  if (!_addressPattern.hasMatch(trimmed)) return null;
  return int.parse(trimmed.substring(2), radix: 16);
}

/// Returns an [_AddressBlock] or an [SsmEntryDefect].
Object _parseAddressBlock(DefinitionElement parent) {
  final elements = parent.childrenNamed('address').toList();
  if (elements.length != 1) {
    return elements.isEmpty
        ? SsmEntryDefect.invalidAddress
        : SsmEntryDefect.unsupportedAddressForm;
  }
  final element = elements.single;
  final start = _parseAddress(element.text);
  if (start == null) return SsmEntryDefect.invalidAddress;
  final lengthText = element.attributes['length'];
  var length = 1;
  if (lengthText != null) {
    if (!_decimalPattern.hasMatch(lengthText)) {
      return SsmEntryDefect.unsupportedLength;
    }
    length = int.parse(lengthText);
  }
  if (length != 1 && length != 2 && length != 4) {
    return SsmEntryDefect.unsupportedLength;
  }
  if (start + length - 1 > ssmMaxAddress) return SsmEntryDefect.invalidAddress;
  int? bit;
  final bitText = element.attributes['bit'];
  if (bitText != null) {
    if (!_decimalPattern.hasMatch(bitText)) return SsmEntryDefect.invalidBit;
    bit = int.parse(bitText);
    if (bit >= 8 * length) return SsmEntryDefect.invalidBit;
  }
  return _AddressBlock(
    List.unmodifiable([for (var i = 0; i < length; i++) start + i]),
    bit,
  );
}

SsmConversion _parseConversion(DefinitionElement element) {
  final units = element.attributes['units'];
  final expr = element.attributes['expr'];
  final format = element.attributes['format'];
  final storageText = element.attributes['storagetype'];
  final endianText = element.attributes['endian']?.toLowerCase();

  var defect = SsmConversionDefect.none;
  void flag(SsmConversionDefect found) {
    if (defect == SsmConversionDefect.none) defect = found;
  }

  if (units == null ||
      units.isEmpty ||
      units.length > ssmLoggerDefinitionMaxLabelLength ||
      expr == null ||
      format == null) {
    flag(SsmConversionDefect.missingAttribute);
  }
  final int? decimals = format != null && _formatPattern.hasMatch(format)
      ? (format.length == 1 ? 0 : format.length - 2)
      : null;
  if (decimals == null) flag(SsmConversionDefect.unsupportedFormat);
  final expression = expr == null ? null : _tryCompile(expr);
  if (expression == null) flag(SsmConversionDefect.unsupportedExpression);
  SsmStorageType? storageType;
  if (storageText != null) {
    storageType = _storageTypes[storageText];
    if (storageType == null) flag(SsmConversionDefect.unsupportedStorageType);
  }
  // RomRaider treats every value other than "little" as big-endian
  // (LoggerDefinitionHandler.java line 254). A misspelt byte order would then
  // silently swap the bytes of every sample, so only the two names pass.
  if (endianText != null && endianText != 'big' && endianText != 'little') {
    flag(SsmConversionDefect.unsupportedEndian);
  }
  return SsmConversion._(
    expression,
    units: _bounded(units, ssmLoggerDefinitionMaxLabelLength),
    expressionText: _bounded(expr, maxExpressionLength),
    formatText: _bounded(format, ssmLoggerDefinitionMaxLabelLength),
    decimals: decimals,
    storageType: storageType,
    littleEndian: endianText == 'little',
    defect: defect,
  );
}

ScalingExpression? _tryCompile(String source) {
  try {
    return ScalingExpression.parse(source);
  } on ScalingExpressionException {
    return null;
  }
}
