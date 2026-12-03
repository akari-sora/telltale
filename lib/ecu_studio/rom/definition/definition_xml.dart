library;

// Safe loading of user-supplied ECU definition XML.
//
// Telltale ships no definition files; whatever arrives here was picked by
// the user from somewhere on the internet. The loader therefore never
// processes a document type declaration, refuses entity declarations and
// undeclared entity references outright, bounds every dimension of the
// document while it is still being read, and hands the rest of the module a
// small plain tree instead of a general XML DOM.
//
// Real community files do start with a DOCTYPE: logger definitions carry
// `<!DOCTYPE logger SYSTEM "logger.dtd"[]>` and a few ROM definitions an
// inline list of `<!ELEMENT>`/`<!ATTLIST>` declarations. Such a prolog is
// tokenised here by a bounded scanner, checked to be inert, and cut out of
// the text before the XML parser sees any of it. Consequences, all
// deliberate:
//
//  * The SYSTEM/PUBLIC identifier is never resolved, fetched or read from
//    disk. It is skipped as a quoted string and discarded.
//  * Attribute defaults an `<!ATTLIST>` declares are not applied. A table
//    that relied on one keeps the attribute missing and is reported as
//    unresolved by the model.
//  * `<!ENTITY` (general or parameter), a `%name;` reference and any other
//    construct in the internal subset reject the file.
//  * In content, only `&lt; &gt; &amp; &quot; &apos;` and numeric character
//    references are decoded; any other entity reference rejects the file.
//
// The size caps below were raised in review round 1 to fit files measured
// in public definition collections; each names the measurement it came
// from. No upstream code is adapted in this file.

import 'dart:convert';
import 'dart:typed_data';

import 'package:xml/xml.dart' show XmlDefaultEntityMapping, XmlException;
import 'package:xml/xml_events.dart';

import '../../core/content_hash.dart';

/// Largest single definition file accepted. The largest file measured, a
/// consolidated RomRaider `ecu_defs.xml`, is 7,893,172 bytes.
const int maxDefinitionFileBytes = 16 * 1024 * 1024;

/// Most files in one definition set. The largest tree measured, an EcuFlash
/// collection, holds 820 files.
const int maxDefinitionFiles = 2048;

/// Largest total size of one definition set. The largest tree measured, a
/// RomRaider ECU collection of 141 files, is 112,935,359 bytes.
const int maxDefinitionSetBytes = 256 * 1024 * 1024;

/// Longest logical file name, in UTF-16 code units.
const int maxDefinitionNameLength = 255;

/// Most elements in one document. The largest count measured is 102,417.
const int maxXmlElements = 400000;

/// Deepest element nesting. ROM definitions need five levels
/// (`roms/rom/table/table/scaling`); the deepest file measured, a logger
/// definition, has seven.
const int maxXmlDepth = 8;

/// Longest attribute value or element/attribute name, in UTF-16 code units.
/// The longest attribute value measured is 694.
const int maxXmlAttributeLength = 4096;

/// Most attributes on one element.
const int maxXmlAttributesPerElement = 32;

/// Longest text content kept for one element, in UTF-16 code units.
const int maxXmlTextLength = 16384;

/// Most `<table>` elements (tables and their axes) in one document. The
/// largest count measured, in a consolidated `ecu_defs.xml`, is 90,464.
const int maxDefinitionTables = 200000;

/// Longest document type declaration tolerated, in UTF-16 code units. The
/// longest one measured, an inline list of element and attribute
/// declarations, is 3,564.
const int maxDoctypeLength = 65536;

/// Every way loading or resolving a definition set can be refused.
///
/// These are reason codes for the UI layer to translate; no user-facing
/// sentence is produced here.
enum DefinitionFailure {
  emptySet,
  tooManyFiles,
  setTooLarge,
  invalidFileName,
  fileTooLarge,
  fileEmpty,

  /// The bytes are not valid UTF-8 or UTF-16.
  malformedEncoding,

  /// The XML declaration names an encoding other than UTF-8/UTF-16.
  unsupportedEncoding,

  /// A document type declaration that is not provably inert: more than one,
  /// one outside the prolog, a parameter-entity reference, or an internal
  /// subset holding anything but element and attribute-list declarations.
  doctypeForbidden,
  entityDeclarationForbidden,

  /// An entity reference other than the five predefined ones and numeric
  /// character references.
  entityReferenceForbidden,
  malformedXml,
  tooManyElements,
  tooDeep,
  attributeTooLong,
  tooManyAttributes,
  duplicateAttribute,
  textTooLong,
  tooManyTables,
  unexpectedRoot,

  /// One `<rom>` carries the markers of both formats.
  mixedFormat,
  missingXmlId,
  duplicateXmlId,
  invalidNumber,
  unknownEndian,
  duplicateScalingName,
  duplicateBaseReference,

  /// An include/base that looks like a path or URL instead of an id.
  pathLikeReference,
  missingBase,
  inheritanceCycle,
  inheritanceTooDeep,
  unknownDefinition,
}

/// Thrown when a definition set is refused as a whole.
final class DefinitionException implements Exception {
  final DefinitionFailure reason;

  /// Logical name of the file involved, when one file is to blame.
  final String? file;

  /// The id, attribute name or value involved. Machine context, not prose.
  final String? subject;

  const DefinitionException(this.reason, {this.file, this.subject});

  @override
  String toString() =>
      'DefinitionException(${reason.name}'
      '${file == null ? '' : ', file: $file'}'
      '${subject == null ? '' : ', subject: $subject'})';
}

/// One element of a loaded definition document.
///
/// Comments and processing instructions are dropped; text and CDATA are
/// concatenated into [text].
final class DefinitionElement {
  final String name;
  final Map<String, String> attributes;
  final List<DefinitionElement> children;
  final String text;

  DefinitionElement._(
    this.name,
    Map<String, String> attributes,
    List<DefinitionElement> children,
    this.text,
  ) : attributes = Map.unmodifiable(attributes),
      children = List.unmodifiable(children);

  Iterable<DefinitionElement> childrenNamed(String name) =>
      children.where((child) => child.name == name);

  DefinitionElement? firstChildNamed(String name) {
    for (final child in children) {
      if (child.name == name) return child;
    }
    return null;
  }
}

/// A definition file that passed every loading check.
final class DefinitionDocument {
  final String logicalName;

  /// SHA-256 of the file's bytes exactly as supplied.
  final String contentSha256;
  final DefinitionElement root;

  const DefinitionDocument._(this.logicalName, this.contentSha256, this.root);
}

final class _OpenElement {
  final String name;
  final Map<String, String> attributes;
  final List<DefinitionElement> children = [];
  final StringBuffer text = StringBuffer();

  _OpenElement(this.name, this.attributes);
}

final RegExp _doctypePattern = RegExp('<!DOCTYPE', caseSensitive: false);
final RegExp _entityPattern = RegExp('<!ENTITY', caseSensitive: false);
final RegExp _declaredEncodingPattern = RegExp(
  '^\\s*<\\?xml[^>]*?encoding\\s*=\\s*["\']([A-Za-z0-9._-]+)["\']',
);

/// Single-byte encodings that decode identically to UTF-8 as long as the
/// file holds only ASCII bytes.
const Set<String> _asciiCompatibleEncodings = {
  'us-ascii',
  'ascii',
  'iso-8859-1',
  'latin1',
  'windows-1252',
};

String _decodeUtf16(Uint8List bytes, int start, {required bool bigEndian}) {
  if ((bytes.length - start).isOdd) {
    throw const FormatException('odd length');
  }
  final units = Uint16List((bytes.length - start) ~/ 2);
  for (var i = 0; i < units.length; i++) {
    final a = bytes[start + 2 * i];
    final b = bytes[start + 2 * i + 1];
    units[i] = bigEndian ? (a << 8) | b : (b << 8) | a;
  }
  // A lone surrogate is not text; reject it instead of passing it on.
  for (var i = 0; i < units.length; i++) {
    final unit = units[i];
    if (unit >= 0xD800 && unit <= 0xDBFF) {
      final next = i + 1 < units.length ? units[i + 1] : 0;
      if (next < 0xDC00 || next > 0xDFFF) {
        throw const FormatException('lone surrogate');
      }
      i++;
    } else if (unit >= 0xDC00 && unit <= 0xDFFF) {
      throw const FormatException('lone surrogate');
    }
  }
  return String.fromCharCodes(units);
}

String _decodeText(String logicalName, Uint8List bytes) {
  final String text;
  final bool utf16;
  try {
    if (bytes.length >= 2 && bytes[0] == 0xFE && bytes[1] == 0xFF) {
      text = _decodeUtf16(bytes, 2, bigEndian: true);
      utf16 = true;
    } else if (bytes.length >= 2 && bytes[0] == 0xFF && bytes[1] == 0xFE) {
      text = _decodeUtf16(bytes, 2, bigEndian: false);
      utf16 = true;
    } else if (bytes.length >= 2 && bytes[0] == 0x00 && bytes[1] == 0x3C) {
      text = _decodeUtf16(bytes, 0, bigEndian: true);
      utf16 = true;
    } else if (bytes.length >= 2 && bytes[0] == 0x3C && bytes[1] == 0x00) {
      text = _decodeUtf16(bytes, 0, bigEndian: false);
      utf16 = true;
    } else {
      final start =
          bytes.length >= 3 &&
              bytes[0] == 0xEF &&
              bytes[1] == 0xBB &&
              bytes[2] == 0xBF
          ? 3
          : 0;
      text = const Utf8Decoder(allowMalformed: false).convert(bytes, start);
      utf16 = false;
    }
  } on FormatException {
    throw DefinitionException(
      DefinitionFailure.malformedEncoding,
      file: logicalName,
    );
  }
  if (text.contains('\u0000')) {
    throw DefinitionException(
      DefinitionFailure.malformedEncoding,
      file: logicalName,
    );
  }
  final declared = _declaredEncodingPattern
      .firstMatch(text)
      ?.group(1)
      ?.toLowerCase();
  if (declared != null) {
    final bool accepted;
    if (utf16) {
      accepted =
          declared == 'utf-16' ||
          declared == 'utf-16le' ||
          declared == 'utf-16be';
    } else if (declared == 'utf-8' || declared == 'utf8') {
      accepted = true;
    } else {
      accepted =
          _asciiCompatibleEncodings.contains(declared) &&
          bytes.every((byte) => byte < 0x80);
    }
    if (!accepted) {
      throw DefinitionException(
        DefinitionFailure.unsupportedEncoding,
        file: logicalName,
        subject: declared,
      );
    }
  }
  return text;
}

final class _UnknownEntity implements Exception {
  const _UnknownEntity();
}

/// Decodes the five predefined entities and numeric character references,
/// and turns every other reference into a failure instead of leaving it in
/// the text. One shared instance, because the parser caches its grammar per
/// mapping.
final class _ClosedEntityMapping extends XmlDefaultEntityMapping {
  const _ClosedEntityMapping() : super.xml();

  @override
  String decode(String input) {
    var amp = input.indexOf('&');
    if (amp < 0) return input;
    final result = StringBuffer();
    var start = 0;
    while (amp >= 0) {
      final end = input.indexOf(';', amp + 1);
      if (end <= amp + 1) throw const _UnknownEntity();
      result.write(input.substring(start, amp));
      result.write(decodeEntity(input.substring(amp + 1, end)));
      start = end + 1;
      amp = input.indexOf('&', start);
    }
    result.write(input.substring(start));
    return result.toString();
  }

  @override
  String decodeEntity(String input) {
    if (!input.startsWith('#')) {
      return super.decodeEntity(input) ?? (throw const _UnknownEntity());
    }
    final hex = input.startsWith('#x');
    final digits = hex ? 2 : 1;
    if (input.length == digits) throw const _UnknownEntity();
    var value = 0;
    for (var i = digits; i < input.length; i++) {
      final c = input.codeUnitAt(i);
      final int digit;
      if (c >= 0x30 && c <= 0x39) {
        digit = c - 0x30;
      } else if (hex && c >= 0x41 && c <= 0x46) {
        digit = c - 0x41 + 10;
      } else if (hex && c >= 0x61 && c <= 0x66) {
        digit = c - 0x61 + 10;
      } else {
        throw const _UnknownEntity();
      }
      value = value * (hex ? 16 : 10) + digit;
      if (value > 0x10ffff) throw const _UnknownEntity();
    }
    // XML 1.0 Char excludes surrogate code points, U+FFFE/U+FFFF and
    // controls other than tab, LF and CR, including in character references.
    if ((value < 0x20 && value != 9 && value != 10 && value != 13) ||
        (value >= 0xd800 && value <= 0xdfff) ||
        value == 0xfffe ||
        value == 0xffff) {
      throw const _UnknownEntity();
    }
    return String.fromCharCode(value);
  }
}

const _ClosedEntityMapping _closedEntities = _ClosedEntityMapping();

bool _isBlank(int unit) =>
    unit == 0x20 || unit == 0x09 || unit == 0x0A || unit == 0x0D;

bool _isNameStart(int unit) =>
    (unit >= 0x41 && unit <= 0x5A) ||
    (unit >= 0x61 && unit <= 0x7A) ||
    unit == 0x5F ||
    unit == 0x3A;

bool _isNameChar(int unit) =>
    _isNameStart(unit) ||
    (unit >= 0x30 && unit <= 0x39) ||
    unit == 0x2D ||
    unit == 0x2E;

/// Finds a document type declaration in the prolog of [text], checks that
/// it is inert, and returns [text] without it.
///
/// This is a tokeniser, not a DTD processor: nothing it reads is acted on.
/// The external identifier is skipped as a quoted string; element and
/// attribute-list declarations are skipped up to their closing `>`.
String _removeInertDoctype(
  String text,
  Never Function(DefinitionFailure reason, [String? subject]) fail,
) {
  var i = 0;
  var scanEnd = text.length;
  int skipBlanks(int from) {
    var k = from;
    while (k < scanEnd && _isBlank(text.codeUnitAt(k))) {
      k++;
    }
    return k;
  }

  int skipPast(int from, String terminator) {
    final end = text.indexOf(terminator, from);
    if (end < 0) fail(DefinitionFailure.malformedXml);
    return end + terminator.length;
  }

  int? start;
  // Only declarations, comments and processing instructions may precede the
  // root element, so this loop ends at the first `<` that opens an element.
  while (true) {
    i = skipBlanks(i);
    if (text.startsWith('<?', i)) {
      i = skipPast(i + 2, '?>');
    } else if (text.startsWith('<!--', i)) {
      i = skipPast(i + 4, '-->');
    } else if (text.startsWith('<!DOCTYPE', i)) {
      start = i;
      break;
    } else {
      return text;
    }
  }

  final limit = start + maxDoctypeLength < text.length
      ? start + maxDoctypeLength
      : text.length;
  scanEnd = limit;
  int need(int k) {
    // Reaching the limit means the declaration is longer than the cap or
    // was never closed; neither is accepted.
    if (k >= limit) fail(DefinitionFailure.doctypeForbidden, 'length');
    return k;
  }

  int literal(int from) {
    final quote = text.codeUnitAt(need(from));
    if (quote != 0x22 && quote != 0x27) {
      fail(DefinitionFailure.doctypeForbidden, 'identifier');
    }
    var k = from + 1;
    while (text.codeUnitAt(need(k)) != quote) {
      k++;
    }
    return k + 1;
  }

  int blanksRequired(int from) {
    final k = skipBlanks(from);
    if (k == from) fail(DefinitionFailure.doctypeForbidden, 'syntax');
    return k;
  }

  i = blanksRequired(start + '<!DOCTYPE'.length);
  if (!_isNameStart(text.codeUnitAt(need(i)))) {
    fail(DefinitionFailure.doctypeForbidden, 'name');
  }
  while (_isNameChar(text.codeUnitAt(need(i)))) {
    i++;
  }
  i = skipBlanks(i);
  if (text.startsWith('SYSTEM', i)) {
    i = literal(blanksRequired(i + 6));
  } else if (text.startsWith('PUBLIC', i)) {
    i = literal(blanksRequired(i + 6));
    i = literal(blanksRequired(i));
  }
  i = skipBlanks(i);
  if (text.codeUnitAt(need(i)) == 0x5B) {
    i++;
    while (true) {
      i = skipBlanks(i);
      final unit = text.codeUnitAt(need(i));
      if (unit == 0x5D) {
        i++;
        break;
      }
      if (text.startsWith('<!--', i)) {
        i += 4;
        while (!text.startsWith('-->', need(i))) {
          if (text.startsWith('--', i)) {
            fail(DefinitionFailure.doctypeForbidden, 'comment');
          }
          i++;
        }
        i += 3;
      } else if (text.startsWith('<!ENTITY', i)) {
        fail(DefinitionFailure.entityDeclarationForbidden);
      } else if (text.startsWith('<!ELEMENT', i) ||
          text.startsWith('<!ATTLIST', i)) {
        i = blanksRequired(i + 9);
        if (!_isNameStart(text.codeUnitAt(need(i)))) {
          fail(DefinitionFailure.doctypeForbidden, 'name');
        }
        while (_isNameChar(text.codeUnitAt(need(i)))) {
          i++;
        }
        int? quote;
        while (true) {
          final c = text.codeUnitAt(need(i));
          // A percent sign is a parameter-entity reference in a
          // declaration. None is accepted, quoted or not.
          if (c == 0x25) {
            fail(DefinitionFailure.doctypeForbidden, 'parameter-entity');
          }
          if (quote != null) {
            if (c == quote) quote = null;
          } else if (c == 0x22 || c == 0x27) {
            quote = c;
          } else if (c == 0x3C) {
            fail(DefinitionFailure.doctypeForbidden, 'syntax');
          } else if (c == 0x3E) {
            break;
          }
          i++;
        }
        i++;
      } else if (unit == 0x25) {
        fail(DefinitionFailure.doctypeForbidden, 'parameter-entity');
      } else {
        fail(DefinitionFailure.doctypeForbidden, 'declaration');
      }
    }
    i = skipBlanks(i);
  }
  if (text.codeUnitAt(need(i)) != 0x3E) {
    fail(DefinitionFailure.doctypeForbidden, 'syntax');
  }
  return text.substring(0, start) + text.substring(i + 1);
}

/// Loads one definition file.
///
/// Order matters: the size cap is applied to the raw bytes, then the bytes
/// are strictly decoded, then an inert document type declaration is cut out
/// of the prolog, and only then is the remaining text scanned for DOCTYPE
/// and ENTITY declarations (a byte scan would miss UTF-16) and handed to the
/// parser. The parser therefore never sees a document type declaration; if
/// it ever reports one, the file is refused. The element, depth, attribute
/// and table caps are enforced on the parser's lazy event stream, so an
/// oversized document stops the work instead of being built first.
DefinitionDocument parseDefinitionXml(String logicalName, Uint8List bytes) {
  if (logicalName.isEmpty || logicalName.length > maxDefinitionNameLength) {
    throw const DefinitionException(DefinitionFailure.invalidFileName);
  }
  if (bytes.length > maxDefinitionFileBytes) {
    throw DefinitionException(
      DefinitionFailure.fileTooLarge,
      file: logicalName,
    );
  }
  if (bytes.isEmpty) {
    throw DefinitionException(DefinitionFailure.fileEmpty, file: logicalName);
  }

  Never fail(DefinitionFailure reason, [String? subject]) =>
      throw DefinitionException(reason, file: logicalName, subject: subject);

  final text = _removeInertDoctype(_decodeText(logicalName, bytes), fail);
  if (_doctypePattern.hasMatch(text)) {
    fail(DefinitionFailure.doctypeForbidden);
  }
  if (_entityPattern.hasMatch(text)) {
    fail(DefinitionFailure.entityDeclarationForbidden);
  }

  final stack = <_OpenElement>[];
  DefinitionElement? root;
  var elementCount = 0;
  var tableCount = 0;

  void close() {
    final open = stack.removeLast();
    final element = DefinitionElement._(
      open.name,
      open.attributes,
      open.children,
      open.text.toString(),
    );
    if (stack.isEmpty) {
      root = element;
    } else {
      stack.last.children.add(element);
    }
  }

  void addText(String value) {
    if (stack.isEmpty) return;
    final buffer = stack.last.text;
    if (buffer.length + value.length > maxXmlTextLength) {
      fail(DefinitionFailure.textTooLong, stack.last.name);
    }
    buffer.write(value);
  }

  try {
    for (final event in parseEvents(
      text,
      entityMapping: _closedEntities,
      validateNesting: true,
      validateDocument: true,
    )) {
      if (event is XmlStartElementEvent) {
        elementCount++;
        if (elementCount > maxXmlElements) {
          fail(DefinitionFailure.tooManyElements);
        }
        if (stack.length >= maxXmlDepth) fail(DefinitionFailure.tooDeep);
        if (event.name.length > maxXmlAttributeLength) {
          fail(DefinitionFailure.attributeTooLong);
        }
        if (event.name == 'table') {
          tableCount++;
          if (tableCount > maxDefinitionTables) {
            fail(DefinitionFailure.tooManyTables);
          }
        }
        if (event.attributes.length > maxXmlAttributesPerElement) {
          fail(DefinitionFailure.tooManyAttributes, event.name);
        }
        final attributes = <String, String>{};
        for (final attribute in event.attributes) {
          if (attribute.name.length > maxXmlAttributeLength ||
              attribute.value.length > maxXmlAttributeLength) {
            fail(DefinitionFailure.attributeTooLong, event.name);
          }
          if (attributes.containsKey(attribute.name)) {
            fail(DefinitionFailure.duplicateAttribute, attribute.name);
          }
          attributes[attribute.name] = attribute.value;
        }
        stack.add(_OpenElement(event.name, attributes));
        if (event.isSelfClosing) close();
      } else if (event is XmlEndElementEvent) {
        close();
      } else if (event is XmlTextEvent) {
        addText(event.value);
      } else if (event is XmlCDATAEvent) {
        addText(event.value);
      } else if (event is XmlDoctypeEvent) {
        // Unreachable: the prolog's declaration was cut out and any other
        // was refused above. Kept so that a parser change can never let a
        // DTD through silently.
        fail(DefinitionFailure.doctypeForbidden);
      }
    }
  } on _UnknownEntity {
    fail(DefinitionFailure.entityReferenceForbidden);
  } on XmlException {
    fail(DefinitionFailure.malformedXml);
  }
  final loaded = root;
  if (loaded == null || stack.isNotEmpty) {
    fail(DefinitionFailure.malformedXml);
  }
  return DefinitionDocument._(logicalName, sha256Hex(bytes), loaded);
}

/// Whether [reference] looks like a file path or URL instead of a
/// definition id.
///
/// Includes and bases are resolved only by id inside the set the user
/// picked. Refusing path-shaped references outright means a definition can
/// never steer the app toward the file system or the network, not even by a
/// future refactor that "helpfully" resolves them.
bool isPathLikeReference(String reference) {
  final lower = reference.toLowerCase();
  return reference.contains('/') ||
      reference.contains('\\') ||
      reference.contains('..') ||
      reference.contains(':') ||
      reference.startsWith('~') ||
      lower.endsWith('.xml');
}

/// SHA-256 identity of a whole definition set.
///
/// The digest covers every (logical name, SHA-256 of content) pair, sorted
/// by the UTF-8 bytes of the name. Each pair is written as
/// `<byte length of name>:<name>\n<content sha256 hex>\n`; the length prefix
/// keeps two different sets from producing the same byte stream.
String definitionSetDigest(Map<String, Uint8List> files) {
  final entries = [
    for (final entry in files.entries)
      (name: utf8.encode(entry.key), digest: sha256Hex(entry.value)),
  ];
  entries.sort((a, b) {
    final shorter = a.name.length < b.name.length
        ? a.name.length
        : b.name.length;
    for (var i = 0; i < shorter; i++) {
      final diff = a.name[i] - b.name[i];
      if (diff != 0) return diff;
    }
    return a.name.length - b.name.length;
  });
  final builder = BytesBuilder(copy: false);
  for (final entry in entries) {
    builder.add(ascii.encode('${entry.name.length}:'));
    builder.add(entry.name);
    builder.add(ascii.encode('\n${entry.digest}\n'));
  }
  return sha256Hex(builder.takeBytes());
}

/// Applies the set-level caps: at least one file, at most
/// [maxDefinitionFiles], at most [maxDefinitionSetBytes] in total.
void checkDefinitionSetCaps(Map<String, Uint8List> files) {
  if (files.isEmpty) {
    throw const DefinitionException(DefinitionFailure.emptySet);
  }
  if (files.length > maxDefinitionFiles) {
    throw const DefinitionException(DefinitionFailure.tooManyFiles);
  }
  var total = 0;
  for (final bytes in files.values) {
    total += bytes.length;
    if (total > maxDefinitionSetBytes) {
      throw const DefinitionException(DefinitionFailure.setTooLarge);
    }
  }
}

/// Loads every file of a definition set, in an order that does not depend on
/// the map's iteration order. Any one refused file refuses the call.
///
/// This holds every parsed tree at once; for a large set prefer loading one
/// file at a time with [parseDefinitionXml].
List<DefinitionDocument> parseDefinitionSet(Map<String, Uint8List> files) {
  checkDefinitionSetCaps(files);
  final names = files.keys.toList()..sort();
  return [for (final name in names) parseDefinitionXml(name, files[name]!)];
}
