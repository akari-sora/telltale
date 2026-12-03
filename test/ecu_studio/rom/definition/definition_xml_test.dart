library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/rom/definition/definition_xml.dart';

Uint8List _utf8(String text) => Uint8List.fromList(utf8.encode(text));

Uint8List _utf16(String text, {required bool bigEndian, bool bom = true}) {
  final bytes = BytesBuilder();
  if (bom) bytes.add(bigEndian ? [0xFE, 0xFF] : [0xFF, 0xFE]);
  for (final unit in text.codeUnits) {
    bytes.add(bigEndian ? [unit >> 8, unit & 0xFF] : [unit & 0xFF, unit >> 8]);
  }
  return bytes.takeBytes();
}

Matcher _refused(DefinitionFailure reason) => throwsA(
  isA<DefinitionException>().having((e) => e.reason, 'reason', reason),
);

DefinitionDocument _parse(String text) =>
    parseDefinitionXml('a.xml', _utf8(text));

void main() {
  group('accepted documents', () {
    test('builds a plain tree with attributes, children and text', () {
      final document = _parse(
        '<?xml version="1.0" encoding="UTF-8"?>\n'
        '<!-- synthetic -->\n'
        '<roms><rom base="B"><romid><xmlid> A1 </xmlid></romid>'
        '<table name="T &amp; U"><description>one<![CDATA[ <two> ]]>'
        '</description></table></rom></roms>',
      );
      expect(document.logicalName, 'a.xml');
      final rom = document.root.children.single;
      expect(document.root.name, 'roms');
      expect(rom.attributes, {'base': 'B'});
      expect(
        rom.firstChildNamed('romid')!.firstChildNamed('xmlid')!.text,
        ' A1 ',
      );
      final table = rom.childrenNamed('table').single;
      // Predefined entities are decoded; nothing else is expanded.
      expect(table.attributes['name'], 'T & U');
      expect(table.firstChildNamed('description')!.text, 'one <two> ');
      expect(rom.firstChildNamed('missing'), isNull);
    });

    test('contentSha256 is the digest of the bytes as supplied', () {
      // printf '<roms/>' | shasum -a 256
      expect(
        _parse('<roms/>').contentSha256,
        '762a4e71543b78d6762740e0b34e5418af27cb6d7aeb9a77513219385ed55e9f',
      );
    });

    test('UTF-8 with a byte order mark', () {
      final bytes = Uint8List.fromList([
        0xEF,
        0xBB,
        0xBF,
        ...utf8.encode('<rom/>'),
      ]);
      expect(parseDefinitionXml('a.xml', bytes).root.name, 'rom');
    });

    test('UTF-16 in both byte orders, with and without a mark', () {
      const text = '<?xml version="1.0" encoding="UTF-16"?><rom n="\u00E9"/>';
      for (final bigEndian in [true, false]) {
        for (final bom in [true, false]) {
          final document = parseDefinitionXml(
            'a.xml',
            _utf16(text, bigEndian: bigEndian, bom: bom),
          );
          expect(document.root.attributes['n'], '\u00E9');
        }
      }
    });

    test('an ASCII-only file may declare an ASCII-compatible encoding', () {
      final document = _parse(
        '<?xml version="1.0" encoding="ISO-8859-1"?><rom/>',
      );
      expect(document.root.name, 'rom');
    });
  });

  group('DTD and entity refusal', () {
    test(
      'inert external identifiers and ATTLIST defaults never reach the parser',
      () {
        for (final prolog in [
          '<!DOCTYPE logger>',
          '<!DOCTYPE logger SYSTEM "absent.dtd"[]>',
          '<!DOCTYPE logger PUBLIC "synthetic" "https://example.invalid/missing" [<!-- inert -->'
              '<!ELEMENT logger EMPTY><!ATTLIST logger injected CDATA "default">]>',
        ]) {
          final doc = _parse('$prolog<logger/>');
          expect(doc.root.name, 'logger');
          expect(doc.root.attributes, isEmpty);
        }
        expect(
          _parse('<r a="&quot;&apos;&#65;&#x42;">&amp;&lt;&gt;</r>').root.text,
          '&<>',
        );
        for (final content in ['<r>&custom;</r>', '<r a="&custom;"/>']) {
          expect(
            () => _parse(content),
            _refused(DefinitionFailure.entityReferenceForbidden),
          );
        }
      },
    );

    test(
      'unrecognized declarations and parameter entities refuse the prolog',
      () {
        for (final subset in [
          '%x;',
          '<!ELEMENT r (%x;)>',
          '<!NOTATION r SYSTEM "a">',
          '<!ATTLISTED r EMPTY>',
        ]) {
          expect(
            () => _parse('<!DOCTYPE r [$subset]><r/>'),
            _refused(DefinitionFailure.doctypeForbidden),
          );
        }
        expect(
          () => _parse('<!DOCTYPE r [<!ENTITY % x "a">]><r/>'),
          _refused(DefinitionFailure.entityDeclarationForbidden),
        );
        expect(
          () => _parse('<!DOCTYPE r SYSTEM "${'a' * 65536}"><r/>'),
          _refused(DefinitionFailure.doctypeForbidden),
        );
      },
    );
    test('a document type declaration is refused in any letter case', () {
      for (final doctype in [
        '<!DOCTYPE roms [<!ELEMENTARY roms ANY>]>',
        '<!doctype roms>',
        '<!DocType roms PUBLIC "-//X//Y" "http://example.invalid/x.dtd">',
      ]) {
        expect(
          () => _parse('$doctype<roms/>'),
          _refused(DefinitionFailure.doctypeForbidden),
          reason: doctype,
        );
      }
    });

    test('an entity expansion bomb is refused before any parsing', () {
      const bomb =
          '<!DOCTYPE roms [<!ENTITY a "aaaaaaaaaa">'
          '<!ENTITY b "&a;&a;&a;&a;&a;&a;&a;&a;&a;&a;">'
          '<!ENTITY c "&b;&b;&b;&b;&b;&b;&b;&b;&b;&b;">]>'
          '<roms>&c;</roms>';
      expect(
        () => _parse(bomb),
        _refused(DefinitionFailure.entityDeclarationForbidden),
      );
    });

    test('an external entity reference is refused', () {
      const external =
          '<!DOCTYPE roms [<!ENTITY x SYSTEM "file:///nonexistent">]>'
          '<roms>&x;</roms>';
      expect(
        () => _parse(external),
        _refused(DefinitionFailure.entityDeclarationForbidden),
      );
    });

    test('an entity declaration is refused on its own', () {
      // No DOCTYPE keyword anywhere, so only the entity guard can fire.
      expect(
        () => _parse('<roms><!-- <!ENTITY a "b"> --></roms>'),
        _refused(DefinitionFailure.entityDeclarationForbidden),
      );
      expect(
        () => _parse('<roms><!entity a "b"></roms>'),
        _refused(DefinitionFailure.entityDeclarationForbidden),
      );
    });

    test('the scan runs on decoded text, so UTF-16 cannot hide a DTD', () {
      for (final bigEndian in [true, false]) {
        expect(
          () => parseDefinitionXml(
            'a.xml',
            _utf16('<!DOCTYPE roms [%unknown;]><roms/>', bigEndian: bigEndian),
          ),
          _refused(DefinitionFailure.doctypeForbidden),
        );
      }
    });

    test('entity text requires a complete reference to an XML character', () {
      for (final entity in [
        '&',
        '&;',
        '&#xD800;',
        '&#65534;',
        '&#x110000;',
        '&#+65;',
        '&#X41;',
      ]) {
        expect(
          () => _parse('<r>$entity</r>'),
          _refused(DefinitionFailure.entityReferenceForbidden),
          reason: entity,
        );
      }
      expect(
        _parse('<r>&#x1F642;&#x9;&#xD;&#xA;</r>').root.text,
        '\u{1F642}\t\r\n',
      );
    });

    test('an undeclared entity reference is not expanded', () {
      expect(
        () => _parse('<roms a="&unknown;"/>'),
        _refused(DefinitionFailure.entityReferenceForbidden),
      );
    });
  });

  group('encoding refusal', () {
    test('bytes that are not UTF-8', () {
      // 0xC3 must be followed by a continuation byte; 0x28 is not one.
      final bytes = Uint8List.fromList([
        ...utf8.encode('<rom n="'),
        0xC3,
        0x28,
        ...utf8.encode('"/>'),
      ]);
      expect(
        () => parseDefinitionXml('a.xml', bytes),
        _refused(DefinitionFailure.malformedEncoding),
      );
      // A lone Latin-1 e-acute byte.
      final latin1 = Uint8List.fromList([
        ...utf8.encode('<rom n="'),
        0xE9,
        ...utf8.encode('"/>'),
      ]);
      expect(
        () => parseDefinitionXml('a.xml', latin1),
        _refused(DefinitionFailure.malformedEncoding),
      );
    });

    test('UTF-16 with an odd byte count or a lone surrogate', () {
      final odd = Uint8List.fromList([
        ..._utf16('<rom/>', bigEndian: false),
        0x00,
      ]);
      expect(
        () => parseDefinitionXml('a.xml', odd),
        _refused(DefinitionFailure.malformedEncoding),
      );
      final lone = _utf16('<rom n="\uD800"/>', bigEndian: true);
      expect(
        () => parseDefinitionXml('a.xml', lone),
        _refused(DefinitionFailure.malformedEncoding),
      );
    });

    test('a NUL character', () {
      expect(
        () => _parse('<rom n="a\u0000b"/>'),
        _refused(DefinitionFailure.malformedEncoding),
      );
    });

    test('a declared encoding that is neither UTF-8 nor UTF-16', () {
      expect(
        () => _parse('<?xml version="1.0" encoding="Shift_JIS"?><rom/>'),
        _refused(DefinitionFailure.unsupportedEncoding),
      );
      // Valid UTF-8 bytes above 0x7F under a single-byte declaration would
      // mean different text to a reader that honours the declaration.
      expect(
        () => _parse(
          '<?xml version="1.0" encoding="ISO-8859-1"?><rom n="\u00E9"/>',
        ),
        _refused(DefinitionFailure.unsupportedEncoding),
      );
      // UTF-16 bytes that claim to be UTF-8.
      expect(
        () => parseDefinitionXml(
          'a.xml',
          _utf16(
            '<?xml version="1.0" encoding="UTF-8"?><rom/>',
            bigEndian: false,
          ),
        ),
        _refused(DefinitionFailure.unsupportedEncoding),
      );
    });
  });

  group('caps', () {
    test('file size', () {
      // Padded with trailing blanks, which are legal after the root element.
      final atCap = Uint8List(16777216)
        ..fillRange(0, 16777216, 0x20)
        ..setAll(0, utf8.encode('<rom/>'));
      expect(parseDefinitionXml('a.xml', atCap).root.name, 'rom');
      final over = Uint8List(16777216 + 1)
        ..fillRange(0, 16777216 + 1, 0x20)
        ..setAll(0, utf8.encode('<rom/>'));
      expect(
        () => parseDefinitionXml('a.xml', over),
        _refused(DefinitionFailure.fileTooLarge),
      );
    });

    test('empty file and file name', () {
      expect(
        () => parseDefinitionXml('a.xml', Uint8List(0)),
        _refused(DefinitionFailure.fileEmpty),
      );
      expect(
        () => parseDefinitionXml('', _utf8('<rom/>')),
        _refused(DefinitionFailure.invalidFileName),
      );
      expect(
        () => parseDefinitionXml('n' * (255 + 1), _utf8('<rom/>')),
        _refused(DefinitionFailure.invalidFileName),
      );
      expect(parseDefinitionXml('n' * 255, _utf8('<rom/>')).root.name, 'rom');
    });

    test('nesting depth', () {
      String nested(int depth) => '${'<a>' * depth}${'</a>' * depth}';
      var element = _parse(nested(8)).root;
      var depth = 1;
      while (element.children.isNotEmpty) {
        element = element.children.single;
        depth++;
      }
      expect(depth, 8);
      expect(() => _parse(nested(8 + 1)), _refused(DefinitionFailure.tooDeep));
    });

    test('element count', () {
      // One root plus (cap - 1) children is exactly the cap.
      final atCap = '<r>${'<a/>' * (400000 - 1)}</r>';
      expect(_parse(atCap).root.children.length, 399999);
      final over = '<r>${'<a/>' * 400000}</r>';
      expect(() => _parse(over), _refused(DefinitionFailure.tooManyElements));
    });

    test('attribute value and name length', () {
      final atCap = 'v' * 4096;
      expect(_parse('<r a="$atCap"/>').root.attributes['a']!.length, 4096);
      expect(
        () => _parse('<r a="${atCap}v"/>'),
        _refused(DefinitionFailure.attributeTooLong),
      );
      expect(
        () => _parse('<r ${atCap}v="1"/>'),
        _refused(DefinitionFailure.attributeTooLong),
      );
      expect(
        () => _parse('<${atCap}v/>'),
        _refused(DefinitionFailure.attributeTooLong),
      );
    });

    test('attribute count', () {
      String withAttributes(int count) =>
          '<r ${[for (var i = 0; i < count; i++) 'a$i="1"'].join(' ')}/>';
      expect(_parse(withAttributes(32)).root.attributes.length, 32);
      expect(
        () => _parse(withAttributes(32 + 1)),
        _refused(DefinitionFailure.tooManyAttributes),
      );
    });

    test('duplicate attribute', () {
      expect(
        () => _parse('<r a="1" a="2"/>'),
        _refused(DefinitionFailure.duplicateAttribute),
      );
    });

    test('text length', () {
      final atCap = 't' * 16384;
      expect(_parse('<r>$atCap</r>').root.text.length, 16384);
      expect(
        () => _parse('<r>${atCap}t</r>'),
        _refused(DefinitionFailure.textTooLong),
      );
      // Split across text and CDATA nodes it still counts as one element's
      // text.
      expect(
        () => _parse('<r>$atCap<![CDATA[t]]></r>'),
        _refused(DefinitionFailure.textTooLong),
      );
    });

    test('table count', () {
      final atCap = '<rom>${'<table/>' * 200000}</rom>';
      expect(_parse(atCap).root.children.length, 200000);
      final over = '<rom>${'<table/>' * (200000 + 1)}</rom>';
      expect(() => _parse(over), _refused(DefinitionFailure.tooManyTables));
    });
  });

  group('malformed XML', () {
    test('is a typed failure', () {
      for (final text in [
        '<roms><rom>',
        '<a></b>',
        '<a/><b/>',
        'just text',
        '<a b="c/>',
        '<a><b></a></b>',
        '</a>',
      ]) {
        expect(
          () => _parse(text),
          _refused(DefinitionFailure.malformedXml),
          reason: text,
        );
      }
    });
  });

  group('references', () {
    test('ids pass, anything path- or URL-shaped does not', () {
      for (final id in [
        '32BASE',
        'A2ZJ500J',
        'base_16bit',
        'TELLTALE BASE 1',
      ]) {
        expect(isPathLikeReference(id), isFalse, reason: id);
      }
      for (final reference in [
        '../base',
        'defs/base',
        '/etc/base',
        r'C:\defs\base',
        r'..\base',
        'http://example.invalid/base',
        'file:base',
        '~base',
        'base.xml',
        'BASE.XML',
        'a..b',
      ]) {
        expect(isPathLikeReference(reference), isTrue, reason: reference);
      }
    });
  });

  group('definition set', () {
    test('digest of the sorted (name, content digest) pairs', () {
      // a=$(printf '<roms/>' | shasum -a 256 | cut -d' ' -f1)
      // b=$(printf '<rom/>' | shasum -a 256 | cut -d' ' -f1)
      // printf '5:a.xml\n%s\n5:b.xml\n%s\n' "$a" "$b" | shasum -a 256
      const expected =
          'ecf99a35887345ef7a3e1be5cc651cb0aca4979d87a4a722b9656b6842dcb7ff';
      final forward = {'a.xml': _utf8('<roms/>'), 'b.xml': _utf8('<rom/>')};
      final reversed = {'b.xml': _utf8('<rom/>'), 'a.xml': _utf8('<roms/>')};
      expect(definitionSetDigest(forward), expected);
      expect(definitionSetDigest(reversed), expected);
    });

    test('the name length prefix counts UTF-8 bytes', () {
      // The second name is "d", e-acute, "f.xml": 8 bytes in UTF-8.
      // printf '5:a.xml\n%s\n8:d\xc3\xa9f.xml\n%s\n' "$a" "$b" | shasum -a 256
      expect(
        definitionSetDigest({
          'd\u00E9f.xml': _utf8('<rom/>'),
          'a.xml': _utf8('<roms/>'),
        }),
        'ddf4a402781fca3452986f99bd5bcc5f65fbe5021daa91fd9c40ab11f743c188',
      );
    });

    test('content and names both change the digest', () {
      final base = definitionSetDigest({'a.xml': _utf8('<roms/>')});
      expect(definitionSetDigest({'a.xml': _utf8('<roms />')}), isNot(base));
      expect(definitionSetDigest({'b.xml': _utf8('<roms/>')}), isNot(base));
    });

    test('files are loaded in name order whatever the map order', () {
      final documents = parseDefinitionSet({
        'c.xml': _utf8('<rom/>'),
        'a.xml': _utf8('<roms/>'),
        'b.xml': _utf8('<rom/>'),
      });
      expect(
        [for (final d in documents) d.logicalName],
        ['a.xml', 'b.xml', 'c.xml'],
      );
    });

    test('set-level caps', () {
      expect(
        () => parseDefinitionSet({}),
        _refused(DefinitionFailure.emptySet),
      );
      final many = {for (var i = 0; i <= 2048; i++) 'f$i.xml': _utf8('<rom/>')};
      expect(many.length, 2049);
      expect(
        () => parseDefinitionSet(many),
        _refused(DefinitionFailure.tooManyFiles),
      );
      many.remove('f0.xml');
      expect(parseDefinitionSet(many).length, 2048);
      // Seventeen 16 MiB files exceed the 256 MiB set cap.
      // The same buffer is shared; only the total matters here.
      final big = Uint8List(16777216);
      expect(
        () => parseDefinitionSet({for (var i = 0; i < 17; i++) 'f$i.xml': big}),
        _refused(DefinitionFailure.setTooLarge),
      );
    });

    test('a failure names the file it came from', () {
      expect(
        () => parseDefinitionSet({
          'good.xml': _utf8('<rom/>'),
          'bad.xml': _utf8('<!DOCTYPE rom [%unknown;]><rom/>'),
        }),
        throwsA(
          isA<DefinitionException>()
              .having(
                (e) => e.reason,
                'reason',
                DefinitionFailure.doctypeForbidden,
              )
              .having((e) => e.file, 'file', 'bad.xml'),
        ),
      );
    });
  });
}
