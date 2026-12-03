library;

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/ssm/logger_definition.dart';
import 'package:torque_obd/ecu_studio/ssm/ssm_codec.dart';

import 'support/synthetic_logger_xml.dart';

SsmLoggerDefinition _load() => (ssmLoadLoggerDefinition(
  syntheticLoggerBytes(),
) as SsmDefinitionLoaded).definition;

SsmEcuInit _init([List<int> bytes = romRaiderInitVector]) =>
    (ssmDecodeEcuInitResponse(bytes) as SsmEcuInitOk).init;

SsmDefinitionFailure _failure(String xml) =>
    (ssmLoadLoggerDefinition(utf8.encode(xml)) as SsmDefinitionRejected).reason;

/// Wraps [body] as the content of the SSM protocol element.
String _doc(String body) =>
    '<logger><protocols><protocol id="SSM">$body</protocol></protocols>'
    '</logger>';

SsmResolvedParameter _one(String id, {int conversionIndex = 0}) => _load()
    .resolve(_init(), [SsmSelection(id, conversionIndex: conversionIndex)])
    .available
    .single;

SsmUnavailableReason? _why(
  String id, {
  int conversionIndex = 0,
  SsmEcuInit? init,
}) => _load().resolve(init ?? _init(), [
  SsmSelection(id, conversionIndex: conversionIndex),
]).unavailable[id];

void main() {
  group('loading', () {
    test('parses only the SSM protocol and records the file digest', () {
      final definition = _load();
      expect(definition.version, 'synthetic-1');
      expect(definition.entry('X1'), isNull);
      expect(definition.entry('D1'), isNull);
      expect(definition.entry('P1')!.kind, SsmEntryKind.standardParameter);
      expect(definition.entry('S1')!.kind, SsmEntryKind.switchBit);
      expect(definition.entry('E1')!.kind, SsmEntryKind.extendedParameter);
      expect(definition.entries.length, 31);
      // sha256 of the exact bytes, 64 lowercase hex characters; a one-byte
      // change gives a different digest.
      expect(definition.sourceSha256, matches(RegExp(r'^[0-9a-f]{64}$')));
      final changed = [...syntheticLoggerBytes(), 0x0A];
      final other =
          (ssmLoadLoggerDefinition(changed) as SsmDefinitionLoaded).definition;
      expect(other.sourceSha256, isNot(definition.sourceSha256));
    });

    test('the digest is the plain SHA-256 of the imported bytes', () {
      const xml =
          '<logger><protocols><protocol id="SSM"/></protocols></logger>';
      final loaded = (ssmLoadLoggerDefinition(
        utf8.encode(xml),
      ) as SsmDefinitionLoaded).definition;
      expect(loaded.entries, isEmpty);
      // Computed outside the code under test with
      // printf '%s' '<the xml above>' | shasum -a 256
      expect(
        loaded.sourceSha256,
        '7c573e492377864b6a83f060cf3adc8b58a47e400355597e730311f746bcba23',
      );
    });

    test('records entry attributes', () {
      final p2 = _load().entry('P2')!;
      expect(p2.name, 'Test Temp');
      expect(p2.target, '3');
      expect(p2.capabilityByteIndex, 8);
      expect(p2.capabilityBit, 6);
      expect(p2.conversions.map((c) => c.units), ['C', 'F']);
      expect(p2.conversions.first.decimals, 0);
      expect(_load().entry('P1')!.description, 'synthetic load');
      expect(_load().entry('P1')!.conversions.single.decimals, 2);
      final e1 = _load().entry('E1')!;
      expect(e1.listedEcuIds, {'5B125A4007', '0000000001', '0000000002'});
      expect(e1.capabilityByteIndex, isNull);
    });

    test('derived parameters are parsed and marked unsupported', () {
      final derived = _load().entry('P_DERIVED')!;
      expect(derived.kind, SsmEntryKind.derived);
      expect(derived.defect, SsmEntryDefect.unsupportedDerived);
      expect(derived.dependsOn, ['P1', 'P8']);
      expect(_why('P_DERIVED'), SsmUnavailableReason.unsupportedDerived);
    });

    test('entry defects are recorded without failing the file', () {
      final d = _load();
      expect(d.entry('P_LEN3')!.defect, SsmEntryDefect.unsupportedLength);
      expect(d.entry('P_MULTI')!.defect, SsmEntryDefect.unsupportedAddressForm);
      expect(d.entry('P_BADADDR')!.defect, SsmEntryDefect.invalidAddress);
      expect(d.entry('P_EDGE')!.defect, SsmEntryDefect.invalidAddress);
      expect(
        d.entry('P_BADGATE')!.defect,
        SsmEntryDefect.invalidCapabilityGate,
      );
      expect(d.entry('P1')!.defect, SsmEntryDefect.none);
      for (final id in [
        'P_LEN3',
        'P_MULTI',
        'P_BADADDR',
        'P_EDGE',
        'P_BADGATE',
      ]) {
        expect(_why(id), SsmUnavailableReason.definitionDefect, reason: id);
      }
    });

    test('conversion defects are per conversion', () {
      final bad = _load().entry('P_BADEXPR')!;
      expect(
        bad.conversions[0].defect,
        SsmConversionDefect.unsupportedExpression,
      );
      expect(bad.conversions[1].defect, SsmConversionDefect.none);
      expect(
        _load().entry('P_ENDIAN')!.conversions.single.defect,
        SsmConversionDefect.unsupportedEndian,
      );
      expect(
        _load().entry('P_FORMAT')!.conversions.single.defect,
        SsmConversionDefect.unsupportedFormat,
      );
      expect(
        _load().entry('P_STORAGE')!.conversions.single.defect,
        SsmConversionDefect.unsupportedStorageType,
      );
    });
  });

  group('entry bounds', () {
    SsmLoggerEntry entryOf(String body) => (ssmLoadLoggerDefinition(
      utf8.encode(_doc(body)),
    ) as SsmDefinitionLoaded).definition.entries.single;

    String parameter(String inner, {String attributes = 'name="n"'}) =>
        '<parameters><parameter id="A" $attributes desc="" ecubyteindex="8" '
        'ecubit="7">$inner</parameter></parameters>';

    const conversion = '<conversion units="u" expr="x" format="0"/>';

    test('a well-formed entry has no defect', () {
      expect(
        entryOf(
          parameter(
            '<address>0x000001</address><conversions>$conversion</conversions>',
          ),
        ).defect,
        SsmEntryDefect.none,
      );
    });

    test('address bit must lie inside the bytes read', () {
      // One byte has bits 0..7; two bytes have bits 0..15.
      expect(
        entryOf(parameter('<address bit="7">0x000001</address>')).defect,
        SsmEntryDefect.none,
      );
      expect(
        entryOf(parameter('<address bit="8">0x000001</address>')).defect,
        SsmEntryDefect.invalidBit,
      );
      expect(
        entryOf(parameter('<address length="2" bit="15">0x000001</address>'))
            .defect,
        SsmEntryDefect.none,
      );
      expect(
        entryOf(parameter('<address length="2" bit="16">0x000001</address>'))
            .defect,
        SsmEntryDefect.invalidBit,
      );
      expect(
        entryOf(parameter('<address bit="x">0x000001</address>')).defect,
        SsmEntryDefect.invalidBit,
      );
    });

    test('switch bit and address are validated', () {
      String sw(String attributes) =>
          '<switches><switch id="A" name="n" desc="" $attributes/></switches>';
      expect(
        entryOf(sw('byte="0x000001" bit="7"')).defect,
        SsmEntryDefect.none,
      );
      expect(
        entryOf(sw('byte="0x000001" bit="8"')).defect,
        SsmEntryDefect.invalidBit,
      );
      expect(entryOf(sw('byte="0x000001"')).defect, SsmEntryDefect.invalidBit);
      expect(entryOf(sw('bit="1"')).defect, SsmEntryDefect.invalidAddress);
      expect(
        entryOf(sw('byte="000001" bit="1"')).defect,
        SsmEntryDefect.invalidAddress,
      );
      expect(
        entryOf(sw('byte="0x000001" bit="1" units=""')).defect,
        SsmEntryDefect.invalidLabel,
      );
    });

    test('address text and length are validated', () {
      for (final address in ['', '7', '0x', '0xGG', '0x0000001', '-0x1']) {
        expect(
          entryOf(parameter('<address>$address</address>')).defect,
          SsmEntryDefect.invalidAddress,
          reason: address,
        );
      }
      expect(entryOf(parameter('')).defect, SsmEntryDefect.invalidAddress);
      for (final length in ['0', '3', '5', '8', 'two', '-1', '']) {
        expect(
          entryOf(parameter('<address length="$length">0x000001</address>'))
              .defect,
          SsmEntryDefect.unsupportedLength,
          reason: length,
        );
      }
      // Surrounding blanks in the element text are tolerated.
      expect(
        entryOf(parameter('<address> 0x000001\n</address>')).defect,
        SsmEntryDefect.none,
      );
    });

    test('a missing or oversize name is a defect', () {
      expect(
        entryOf(parameter('<address>0x000001</address>', attributes: ''))
            .defect,
        SsmEntryDefect.invalidLabel,
      );
      expect(
        entryOf(
          parameter(
            '<address>0x000001</address>',
            attributes: 'name="${'n' * 257}"',
          ),
        ).defect,
        SsmEntryDefect.invalidLabel,
      );
      expect(
        entryOf(
          parameter(
            '<address>0x000001</address>',
            attributes: 'name="${'n' * 256}"',
          ),
        ).defect,
        SsmEntryDefect.none,
      );
    });

    test('capability gate text is validated', () {
      String gated(String byteIndex, String bit) =>
          '<parameters><parameter id="A" name="n" desc="" '
          'ecubyteindex="$byteIndex" ecubit="$bit"><address>0x000001</address>'
          '</parameter></parameters>';
      expect(entryOf(gated('8', '7')).defect, SsmEntryDefect.none);
      for (final (byteIndex, bit) in [
        ('8', '8'),
        ('x', '1'),
        ('8', 'x'),
        ('-1', '1'),
        ('99999', '1'),
        ('', '1'),
      ]) {
        expect(
          entryOf(gated(byteIndex, bit)).defect,
          SsmEntryDefect.invalidCapabilityGate,
          reason: '$byteIndex/$bit',
        );
      }
    });

    test('conversion count is bounded', () {
      expect(
        entryOf(
          parameter(
            '<address>0x000001</address>'
            '<conversions>${conversion * 16}</conversions>',
          ),
        ).defect,
        SsmEntryDefect.none,
      );
      final over = entryOf(
        parameter(
          '<address>0x000001</address>'
          '<conversions>${conversion * 17}</conversions>',
        ),
      );
      expect(over.defect, SsmEntryDefect.tooManyConversions);
      expect(over.conversions.length, 16);
    });

    test('a conversion missing a required attribute is unusable', () {
      for (final attributes in [
        'expr="x" format="0"',
        'units="" expr="x" format="0"',
        'units="u" format="0"',
        'units="u" expr="x"',
      ]) {
        expect(
          entryOf(
            parameter(
              '<address>0x000001</address>'
              '<conversions><conversion $attributes/></conversions>',
            ),
          ).conversions.single.isSupported,
          isFalse,
          reason: attributes,
        );
      }
    });

    test('the ECU id list of one extended parameter is bounded', () {
      // 300 distinct ten-character ids per <ecu> keeps each attribute under
      // the loader's 4096-character cap (300 * 11 - 1 = 3299).
      String ecus(int count) {
        final out = StringBuffer();
        var next = 0;
        while (next < count) {
          final take = count - next < 300 ? count - next : 300;
          final ids = [
            for (var i = next; i < next + take; i++)
              i.toString().padLeft(10, '0'),
          ].join(',');
          out.write('<ecu id="$ids"><address>0x000001</address></ecu>');
          next += take;
        }
        return out.toString();
      }

      String ecuparam(int count) =>
          '<ecuparams><ecuparam id="A" name="n" desc="">${ecus(count)}'
          '</ecuparam></ecuparams>';
      final atLimit = entryOf(ecuparam(8192));
      expect(atLimit.defect, SsmEntryDefect.none);
      expect(atLimit.listedEcuIds.length, 8192);
      expect(entryOf(ecuparam(8193)).defect, SsmEntryDefect.tooManyEcuIds);
    });
  });

  group('hostile or broken XML', () {
    test('an inert DOCTYPE with a SYSTEM id is tolerated, not processed', () {
      // The form every measured real logger file starts with
      // (TD-D_SubaruDefs/RomRaider/logger/logger_*.xml, six of six).
      const body =
          '<parameters><parameter id="A" name="n" desc="" ecubyteindex="8" '
          'ecubit="7"><address>0x000001</address></parameter></parameters>';
      final loaded = ssmLoadLoggerDefinition(
        utf8.encode(
          '<?xml version="1.0" encoding="UTF-8"?>\n'
          '<!DOCTYPE logger SYSTEM "logger.dtd">\n${_doc(body)}',
        ),
      );
      expect(loaded, isA<SsmDefinitionLoaded>());
      expect((loaded as SsmDefinitionLoaded).definition.entries.single.id, 'A');
      expect(
        ssmLoadLoggerDefinition(
          utf8.encode('<!DOCTYPE logger SYSTEM "logger.dtd" []>${_doc(body)}'),
        ),
        isA<SsmDefinitionLoaded>(),
      );
    });

    test('any entity declaration is refused', () {
      expect(
        _failure(
          '<!DOCTYPE logger [<!ENTITY a "aaaa"><!ENTITY b "&a;&a;">]>'
          '${_doc('')}',
        ),
        SsmDefinitionFailure.entityDeclarationForbidden,
      );
      expect(
        _failure(
          '<!DOCTYPE logger SYSTEM "logger.dtd" '
          '[<!ENTITY x SYSTEM "file:///nowhere">]>${_doc('')}',
        ),
        SsmDefinitionFailure.entityDeclarationForbidden,
      );
      expect(
        _failure('${_doc('')}<!-- <!ENTITY x SYSTEM "file:///nowhere"> -->'),
        SsmDefinitionFailure.entityDeclarationForbidden,
      );
    });

    test('size cap', () {
      final big = List<int>.filled(16 * 1024 * 1024 + 1, 0x20);
      expect(
        (ssmLoadLoggerDefinition(big) as SsmDefinitionRejected).reason,
        SsmDefinitionFailure.tooLarge,
      );
    });

    test('not UTF-8', () {
      expect(
        (ssmLoadLoggerDefinition([
          0x3C,
          0xFF,
          0xFE,
          0x3E,
        ]) as SsmDefinitionRejected).reason,
        SsmDefinitionFailure.malformedEncoding,
      );
    });

    test('syntax errors', () {
      expect(_failure('<logger><protocols>'), SsmDefinitionFailure.xmlSyntax);
      expect(_failure('<logger></wrong>'), SsmDefinitionFailure.xmlSyntax);
      expect(_failure('not xml'), SsmDefinitionFailure.xmlSyntax);
      expect(_failure(''), SsmDefinitionFailure.emptyFile);
    });

    test('depth cap', () {
      // The shared loader allows 8 levels. logger > protocols > protocol
      // leaves 5 more: 8 is accepted, 9 is not.
      String nested(int extra) => _doc('${'<a>' * extra}${'</a>' * extra}');
      expect(
        ssmLoadLoggerDefinition(utf8.encode(nested(5))),
        isA<SsmDefinitionLoaded>(),
      );
      expect(_failure(nested(6)), SsmDefinitionFailure.tooDeep);
      // A self-closing element below the limit counts as a level too.
      expect(
        _failure(_doc('${'<a>' * 5}<b/>${'</a>' * 5}')),
        SsmDefinitionFailure.tooDeep,
      );
    });

    test('the format itself fits inside the depth cap', () {
      // logger > protocols > protocol > parameters > parameter > conversions
      // > conversion > replace is 8 levels, the deepest logger.dtd allows.
      final loaded = ssmLoadLoggerDefinition(
        utf8.encode(
          _doc(
            '<parameters><parameter id="A" name="n" desc="" ecubyteindex="8" '
            'ecubit="0"><address>0x000001</address><conversions>'
            '<conversion units="u" expr="x" format="0">'
            '<replace value="0" with="off"/></conversion></conversions>'
            '</parameter></parameters>',
          ),
        ),
      );
      expect(
        (loaded as SsmDefinitionLoaded).definition.entry('A')!.defect,
        SsmEntryDefect.none,
      );
    });

    test('attribute length cap and unsupported encoding', () {
      final longId = '0' * (4097);
      expect(
        _failure(
          _doc(
            '<ecuparams><ecuparam id="A" name="n" desc=""><ecu id="$longId">'
            '<address>0x000001</address></ecu></ecuparam></ecuparams>',
          ),
        ),
        SsmDefinitionFailure.attributeTooLong,
      );
      // Declared Latin-1 but carrying a non-ASCII character (U+00E9, encoded
      // here as UTF-8): the declared encoding cannot be honoured.
      expect(
        _failure(
          '<?xml version="1.0" encoding="ISO-8859-1"?>'
          '<logger note="caf\u00E9"/>',
        ),
        SsmDefinitionFailure.unsupportedEncoding,
      );
      expect(
        _failure(_doc('<switches><switch id="A" id="B"/></switches>')),
        SsmDefinitionFailure.duplicateAttribute,
      );
    });

    test('element cap', () {
      final many = _doc('<a/>' * 400000);
      expect(_failure(many), SsmDefinitionFailure.tooManyElements);
    });

    test('entry cap', () {
      final body = StringBuffer('<switches>');
      for (var i = 0; i <= 20000; i++) {
        body.write(
          '<switch id="S$i" name="n" desc="" byte="0x000001" bit="0"/>',
        );
      }
      body.write('</switches>');
      expect(
        _failure(_doc(body.toString())),
        SsmDefinitionFailure.tooManyEntries,
      );
    });

    test('root, protocol and id rules', () {
      expect(
        _failure('<roms><protocols><protocol id="SSM"/></protocols></roms>'),
        SsmDefinitionFailure.wrongRootElement,
      );
      // The EcuFlash-style log_defs layout (root `ecus`) is not a RomRaider
      // logger definition and is refused for its root, not for a missing
      // protocol.
      expect(
        _failure(
          '<ecus><logprotocols><logprotocol type="SSM"/></logprotocols></ecus>',
        ),
        SsmDefinitionFailure.wrongRootElement,
      );
      expect(
        _failure(
          '<logger><protocols><protocol id="OBD"/></protocols></logger>',
        ),
        SsmDefinitionFailure.noSsmProtocol,
      );
      // The protocol id is matched exactly.
      expect(
        _failure(
          '<logger><protocols><protocol id="ssm"/></protocols></logger>',
        ),
        SsmDefinitionFailure.noSsmProtocol,
      );
      expect(
        _failure(
          '<logger><protocols><protocol id="SSM"/><protocol id="SSM"/>'
          '</protocols></logger>',
        ),
        SsmDefinitionFailure.duplicateSsmProtocol,
      );
      const sw = '<switch id="A" name="n" desc="" byte="0x000001" bit="0"/>';
      expect(
        _failure(_doc('<switches>$sw$sw</switches>')),
        SsmDefinitionFailure.duplicateEntryId,
      );
      expect(
        _failure(
          _doc(
            '<switches><switch name="n" byte="0x000001" bit="0"/></switches>',
          ),
        ),
        SsmDefinitionFailure.invalidEntryId,
      );
    });
  });

  group('applicability', () {
    test('a standard parameter needs its capability bit set', () {
      // Init data index 8 is 0xF3: bit 7 set, bit 3 clear.
      expect(_why('P1'), isNull);
      expect(_why('P_OFF'), SsmUnavailableReason.capabilityBitClear);
    });

    test(
      'no gate, gate past the answer and gate inside the id are unknown',
      () {
        expect(_why('P_NOGATE'), SsmUnavailableReason.noCapabilityGate);
        expect(_why('P_FAR'), SsmUnavailableReason.capabilityUnknown);
        expect(_why('P_PREFIX'), SsmUnavailableReason.capabilityUnknown);
        expect(_why('S_NOGATE'), SsmUnavailableReason.noCapabilityGate);
      },
    );

    test('the same parameter flips with the bit', () {
      // Same answer with index 8 changed from 0xF3 to 0x73 (bit 7 cleared)
      // and to 0xFB (bit 3 set).
      final cleared = List<int>.of(romRaiderInitVector)..[9] = 0x73;
      final set = List<int>.of(romRaiderInitVector)..[9] = 0xFB;
      expect(
        _why('P1', init: _init(cleared)),
        SsmUnavailableReason.capabilityBitClear,
      );
      expect(_why('P_OFF', init: _init(set)), isNull);
    });

    test('a switch is gated by its own bit number in the named byte', () {
      // Index 9 is 0xFA: bit 3 set, bit 2 clear.
      expect(_why('S1'), isNull);
      expect(_why('S_OFF'), SsmUnavailableReason.capabilityBitClear);
    });

    test('an extended parameter needs the exact ECU id', () {
      expect(_why('E1'), isNull);
      expect(_one('E1').addresses, [0xFF6000, 0xFF6001, 0xFF6002, 0xFF6003]);
      // E2 lists the id in lower case and with a leading space only.
      expect(_why('E2'), SsmUnavailableReason.ecuIdNotListed);
      // Same answer with the last id byte changed 07 -> 08.
      final other = List<int>.of(romRaiderInitVector)..[8] = 0x08;
      expect(_init(other).ecuId, '5B125A4008');
      expect(
        _why('E1', init: _init(other)),
        SsmUnavailableReason.ecuIdNotListed,
      );
    });

    test('an ECU id listed twice is unusable', () {
      expect(_why('E3'), SsmUnavailableReason.ecuIdAmbiguousOrDefective);
    });

    test('extended parameter address follows the ECU id', () {
      // Answer whose id is 0000000002: E1 has one byte there, but its only
      // conversion is a 4-byte float.
      final init = _init([
        0xEA, 0xA2, 0x10, 0x11, 0x00, 0x00, 0x00, 0x00, 0x02, 0xFF, //
      ]);
      expect(init.ecuId, '0000000002');
      expect(_why('E1', init: init), SsmUnavailableReason.storageWidthMismatch);
    });

    test('selection errors', () {
      expect(_why('NOPE'), SsmUnavailableReason.unknownId);
      expect(_why('X1'), SsmUnavailableReason.unknownId);
      expect(_why('D1'), SsmUnavailableReason.unknownId);
      expect(
        _why('P2', conversionIndex: 2),
        SsmUnavailableReason.conversionIndexOutOfRange,
      );
      expect(
        _why('P2', conversionIndex: -1),
        SsmUnavailableReason.conversionIndexOutOfRange,
      );
      expect(_why('P_NOCONV'), SsmUnavailableReason.noConversion);
      expect(_why('P_WIDTH'), SsmUnavailableReason.storageWidthMismatch);
      final resolution = _load().resolve(_init(), const [
        SsmSelection('P1'),
        SsmSelection('P2'),
        SsmSelection('P1', conversionIndex: 0),
      ]);
      expect(resolution.available.map((p) => p.id), ['P2']);
      expect(resolution.unavailable, {
        'P1': SsmUnavailableReason.duplicateSelection,
      });
    });

    test('an unsupported conversion leaves the other one usable', () {
      expect(
        _why('P_BADEXPR', conversionIndex: 0),
        SsmUnavailableReason.conversionUnsupported,
      );
      final usable = _one('P_BADEXPR', conversionIndex: 1);
      expect(usable.units, 'b');
      expect(usable.decode([0x15]), 42.0);
      expect(_why('P_ENDIAN'), SsmUnavailableReason.conversionUnsupported);
      expect(_why('P_FORMAT'), SsmUnavailableReason.conversionUnsupported);
      expect(_why('P_STORAGE'), SsmUnavailableReason.conversionUnsupported);
      // One bad entry does not affect its neighbours.
      final resolution = _load().resolve(_init(), const [
        SsmSelection('P_FORMAT'),
        SsmSelection('P1'),
      ]);
      expect(resolution.available.single.id, 'P1');
      expect(resolution.ecuId, '5B125A4007');
    });
  });

  group('read request', () {
    /// One-byte parameters at [addresses], all gated on a bit that is set in
    /// the RomRaider init vector, resolved against that vector.
    List<SsmResolvedParameter> at(List<String> addresses) {
      final body = StringBuffer('<parameters>');
      for (var i = 0; i < addresses.length; i++) {
        body.write(
          '<parameter id="A$i" name="n" desc="" ecubyteindex="8" ecubit="7">'
          '<address>${addresses[i]}</address><conversions>'
          '<conversion units="u" expr="x" format="0"/></conversions>'
          '</parameter>',
        );
      }
      body.write('</parameters>');
      final definition = (ssmLoadLoggerDefinition(
        utf8.encode(_doc(body.toString())),
      ) as SsmDefinitionLoaded).definition;
      return definition.resolve(_init(), [
        for (var i = 0; i < addresses.length; i++) SsmSelection('A$i'),
      ]).available;
    }

    test('is A8 00 then three big-endian bytes per address', () {
      // tuneforge crates/tuneforge-protocol/src/ssm.rs test
      // read_addresses_round_trip_via_mock: address 0x123456 with pad 0x00
      // gives payload A8 00 12 34 56.
      expect(ssmBuildReadRequest(at(['0x123456'])).bytes, [
        0xA8, 0x00, 0x12, 0x34, 0x56, //
      ]);
      // RomRaider docs/ssm_info.txt line 111 reads 0x000008 and 0x00001C as
      // "A8 01 00 00 08 00 00 1C" on K-line; the only byte that differs here
      // is the read-once padding 00 in place of the continuous-read 01.
      expect(ssmBuildReadRequest(at(['0x000008', '0x00001C'])).bytes, [
        0xA8, 0x00, 0x00, 0x00, 0x08, 0x00, 0x00, 0x1C, //
      ]);
    });

    test('keeps a multi-byte parameter together and in order', () {
      expect(
        ssmBuildReadRequest(
          _load().resolve(_init(), const [
            SsmSelection('P8'),
            SsmSelection('P1'),
          ]).available,
        ).bytes,
        [
          0xA8, 0x00, 0x00, 0x00, 0x0E, 0x00, 0x00, 0x0F, 0x00, 0x00, 0x07, //
        ],
      );
    });

    test(
      'parameters from different ECU resolutions cannot share a request',
      () {
        final first = at(['0x000008']);
        final other = at(['0x00000E']);
        expect(
          () => ssmBuildReadRequest([...first, ...other]),
          throwsA(isA<SsmRequestException>()),
        );
      },
    );

    test('two parameters at one address put it on the wire twice', () {
      expect(ssmBuildReadRequest(at(['0x000010', '0x000010'])).bytes, [
        0xA8, 0x00, 0x00, 0x00, 0x10, 0x00, 0x00, 0x10, //
      ]);
    });

    test('rejects an empty list and more than one payload holds', () {
      SsmRequestRejection? reasonOf(List<SsmResolvedParameter> parameters) {
        try {
          ssmBuildReadRequest(parameters);
          return null;
        } on SsmRequestException catch (e) {
          return e.reason;
        }
      }

      expect(reasonOf(const []), SsmRequestRejection.noAddresses);
      final one = at(['0x000001']).single;
      // 2 + 3 * 1364 = 4094 bytes fits; one more address does not.
      expect(ssmBuildReadRequest(List.filled(1364, one)).length, 4094);
      expect(
        reasonOf(List.filled(1365, one)),
        SsmRequestRejection.tooManyAddresses,
      );
    });

    test('the authorized set is exactly the resolved addresses', () {
      final resolution = _load().resolve(_init(), const [
        SsmSelection('P8'),
        SsmSelection('P1'),
        SsmSelection('E1'),
        // Not available on this ECU: none of their addresses may appear.
        SsmSelection('P_OFF'),
        SsmSelection('P_NOGATE'),
        SsmSelection('E2'),
      ]);
      expect(resolution.authorizedAddresses, {
        0x00000E, 0x00000F, 0x000007, //
        0xFF6000, 0xFF6001, 0xFF6002, 0xFF6003,
      });
      expect(
        () => resolution.authorizedAddresses.add(0x000020),
        throwsUnsupportedError,
      );
      // Nothing available, nothing authorized.
      expect(
        _load().resolve(_init(), const [
          SsmSelection('P_OFF'),
        ]).authorizedAddresses,
        isEmpty,
      );
    });
  });

  group('expression refusal', () {
    SsmConversionDefect defectFor(String expr) {
      final loaded = ssmLoadLoggerDefinition(
        utf8.encode(
          _doc(
            '<parameters><parameter id="A" name="n" desc="" ecubyteindex="8" '
            'ecubit="7"><address>0x000001</address><conversions>'
            '<conversion units="u" expr="$expr" format="0"/></conversions>'
            '</parameter></parameters>',
          ),
        ),
      );
      return (loaded as SsmDefinitionLoaded).definition
          .entry('A')!
          .conversions
          .single
          .defect;
    }

    test('only closed arithmetic over x is accepted', () {
      for (final expr in ['x', 'x/4', '(x-128)*100/128', '-x+0.5', 'x*.02']) {
        expect(defectFor(expr), SsmConversionDefect.none, reason: expr);
      }
      for (final expr in [
        '',
        'y',
        'x^2',
        'x%2',
        'sqrt(x)',
        'BitWise(1,x,2)',
        'x;1',
        'x,1',
        '0x10',
        '(x',
        'x)',
        'x x',
        '${'(' * 33}x${')' * 33}',
        'x${'+1' * 200}',
      ]) {
        expect(
          defectFor(expr),
          SsmConversionDefect.unsupportedExpression,
          reason: expr,
        );
      }
    });

    test('division by zero is a failure, not zero or infinity', () {
      final loaded = ssmLoadLoggerDefinition(
        utf8.encode(
          _doc(
            '<parameters><parameter id="A" name="n" desc="" ecubyteindex="8" '
            'ecubit="7"><address>0x000001</address><conversions>'
            '<conversion units="u" expr="100/x" format="0"/></conversions>'
            '</parameter></parameters>',
          ),
        ),
      );
      final parameter = (loaded as SsmDefinitionLoaded).definition
          .resolve(_init(), const [SsmSelection('A')])
          .available
          .single;
      expect(parameter.decode([0x00]), SsmDecodeFailure.notFinite);
      expect(parameter.decode([0x04]), 25.0);
    });
  });

  group('scaling', () {
    test('unsigned byte', () {
      final p1 = _one('P1');
      expect(p1.addresses, [0x000007]);
      expect(p1.units, '%');
      expect(p1.decimals, 2);
      // 128 * 100 / 255 = 50.19607843...
      expect(p1.decode([0x80]) as double, closeTo(50.196078, 1e-6));
      // RomRaider docs/ssm_info.txt lines 632-637: coolant, subtract 40.
      expect(_one('P2').decode([0x5A]), 50.0);
      // Second conversion: 32 + 9 * (90 - 40) / 5 = 122.
      expect(_one('P2', conversionIndex: 1).decode([0x5A]), 122.0);
      expect(_one('P2', conversionIndex: 1).units, 'F');
    });

    test('two bytes are consecutive addresses, big-endian by default', () {
      final p8 = _one('P8');
      // RomRaider docs/ssm_info.txt lines 621-622 and the Engine Speed entry:
      // high byte at the first address, divide by 4.
      expect(p8.addresses, [0x00000E, 0x00000F]);
      // 0x0BB8 = 3000; 3000 / 4 = 750.
      expect(p8.decode([0x0B, 0xB8]), 750.0);
    });

    test('signedness comes from the storage type', () {
      // 0xFF38 as int16 is -200; -200 / 10 = -20. As unsigned it would be
      // 65336 / 10 = 6533.6.
      expect(_one('P_S16').decode([0xFF, 0x38]), -20.0);
      // 0x9C as int8 is -100.
      expect(_one('P_S8').decode([0x9C]), -100.0);
      // No storage type: unsigned at the width of the address count.
      // 0xFFFFFFFE = 4294967294.
      expect(_one('P_U32').decode([0xFF, 0xFF, 0xFF, 0xFE]), 4294967294.0);
    });

    test('little-endian when the conversion says so', () {
      // Bytes 34 12 little-endian are 0x1234 = 4660 (big-endian: 13330).
      expect(_one('P_LE').decode([0x34, 0x12]), 4660.0);
    });

    test('float', () {
      // IEEE 754 single 0x41200000 is 10.0; times 2 is 20.
      expect(_one('P_F32').decode([0x41, 0x20, 0x00, 0x00]), 20.0);
      // 0x7FC00000 is a quiet NaN, 0x7F800000 is +infinity.
      expect(
        _one('P_F32').decode([0x7F, 0xC0, 0x00, 0x00]),
        SsmDecodeFailure.notFinite,
      );
      expect(
        _one('P_F32').decode([0x7F, 0x80, 0x00, 0x00]),
        SsmDecodeFailure.notFinite,
      );
    });

    test('bit test on an address and on a switch', () {
      final bit = _one('P_BIT');
      expect(bit.decode([0x10]), 1.0);
      expect(bit.decode([0xEF]), 0.0);
      final s1 = _one('S1');
      expect(s1.addresses, [0x000062]);
      expect(s1.units, 'On/Off');
      expect(s1.decimals, 0);
      expect(s1.decode([0x08]), 1.0);
      expect(s1.decode([0xF7]), 0.0);
    });

    test('wrong byte count is a failure, not a partial value', () {
      expect(_one('P8').decode([0x0B]), SsmDecodeFailure.wrongByteCount);
      // One-byte parameter handed two bytes: must not be read as a word.
      expect(_one('P1').decode([0x80, 0x00]), SsmDecodeFailure.wrongByteCount);
      expect(_one('P1').decode([]), SsmDecodeFailure.wrongByteCount);
      expect(
        _one('P8').decode([0x0B, 0xB8, 0x00]),
        SsmDecodeFailure.wrongByteCount,
      );
    });

    test('resolved addresses cannot be edited', () {
      expect(() => _one('P8').addresses.add(1), throwsUnsupportedError);
    });
  });
}
