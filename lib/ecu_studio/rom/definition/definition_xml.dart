/// Safe loading of user-supplied ECU definition XML.
///
/// Telltale ships no definition files; whatever arrives here was picked by
/// the user from somewhere on the internet. The loader therefore refuses
/// document type declarations and entity declarations outright, bounds every
/// dimension of the document while it is still being read, and hands the
/// rest of the module a small plain tree instead of a general XML DOM.
///
/// No upstream code is adapted in this file.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:xml/xml.dart' show XmlException;
import 'package:xml/xml_events.dart';

import '../../core/content_hash.dart';

/// Largest single definition file accepted.
const int maxDefinitionFileBytes = 4 * 1024 * 1024;

/// Most files in one definition set.
const int maxDefinitionFiles = 64;

/// Largest total size of one definition set.
const int maxDefinitionSetBytes = 32 * 1024 * 1024;

/// Longest logical file name, in UTF-16 code units.
const int maxDefinitionNameLength = 255;

/// Most elements in one document.
const int maxXmlElements = 200000;

/// Deepest element nesting. The two formats need five levels
/// (`roms/rom/table/table/scaling`).
const int maxXmlDepth = 8;

/// Longest attribute value or element/attribute name, in UTF-16 code units.
const int maxXmlAttributeLength = 4096;

/// Most attributes on one element.
const int maxXmlAttributesPerElement = 32;

/// Longest text content kept for one element, in UTF-16 code units.
const int maxXmlTextLength = 16384;

/// Most `<table>` elements (tables and their axes) in one document.
const int maxDefinitionTables = 32768;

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
  doctypeForbidden,
  entityDeclarationForbidden,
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

/// Loads one definition file.
///
/// Order matters: the size cap is applied to the raw bytes, then the bytes
/// are strictly decoded, and only then is the text scanned for DOCTYPE and
/// ENTITY declarations (a byte scan would miss UTF-16). The element, depth,
/// attribute and table caps are enforced on the parser's lazy event stream,
/// so an oversized document stops the work instead of being built first.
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
  final text = _decodeText(logicalName, bytes);
  if (_doctypePattern.hasMatch(text)) {
    throw DefinitionException(
      DefinitionFailure.doctypeForbidden,
      file: logicalName,
    );
  }
  if (_entityPattern.hasMatch(text)) {
    throw DefinitionException(
      DefinitionFailure.entityDeclarationForbidden,
      file: logicalName,
    );
  }

  Never fail(DefinitionFailure reason, [String? subject]) =>
      throw DefinitionException(reason, file: logicalName, subject: subject);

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
        // Unreachable after the text scan above; kept so that a parser
        // change can never let a DTD through silently.
        fail(DefinitionFailure.doctypeForbidden);
      }
    }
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

/// Loads every file of a definition set, in an order that does not depend on
/// the map's iteration order.
List<DefinitionDocument> parseDefinitionSet(Map<String, Uint8List> files) {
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
  final names = files.keys.toList()..sort();
  return [for (final name in names) parseDefinitionXml(name, files[name]!)];
}
