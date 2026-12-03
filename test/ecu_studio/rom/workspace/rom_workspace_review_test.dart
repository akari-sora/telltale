library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_profile_registry.dart';
import 'package:torque_obd/ecu_studio/identity/operation_eligibility.dart';
import 'package:torque_obd/ecu_studio/rom/definition/rom_definition.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_backup_manifest.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_checksum.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_image.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_readback.dart';
import 'package:torque_obd/ecu_studio/rom/workspace/rom_workspace.dart';

import 'support/workspace_fixtures.dart';

RomExportResult _export(RomWorkspace ws) =>
    ws.export(capturedAt: capturedAt, tool: fixtureTool());

List<String> _blockers(RomExported result) =>
    result.flashEligibility.blockers.map((b) => b.name).toList();

String _checksumTable(
  String address,
  int bytes, {
  String name = 'Checksum Fix',
}) =>
    '<table type="2D" name="$name" storagetype="uint8" storageaddress="$address" sizey="$bytes"/>';

ResolvedRomDefinition _definition({
  String address = 'E00',
  int bytes = 24,
  String romId = matchingRomId,
  String extra = '',
}) => romRaiderDefinition(
  romId: romId,
  tables: fixtureTables + _checksumTable(address, bytes) + extra,
);

ChecksumTableLayout _layout(int address, int count) => ChecksumTableLayout(
  tableAddress: address,
  entryCount: count,
  convention: const RomRaiderChecksumConvention(ramOffset: 0),
);

String _byte(String name, String address) =>
    '<table type="1D" name="$name" storagetype="uint8" storageaddress="$address">'
    '<scaling expression="x" to_byte="x"/></table>';

CompleteReadback _simulatedPass({RomProfileRef? profile}) {
  final bytes = baselineBytes();
  final pass = RomReadbackAccumulator.simulated(bytes.length)
    ..addChunk(offset: 0, requestedLength: bytes.length, bytes: bytes);
  return pass.finish(
    tool: fixtureTool(),
    capturedAt: capturedAt,
    profile: profile,
  ) as CompleteReadback;
}

void main() {
  test(
    'round 2 R2 a bound profile region alone cannot establish an offset',
    () {
      final ws = openBaseline(
        definition: romRaiderDefinition(tables: fixtureTables),
        layout: ChecksumTableLayout(
          tableAddress: 0xE00,
          entryCount: 2,
          convention: const FastEcuChecksumConvention(offset: 0),
        ),
      );
      expect(
        ws.checksumStatus().state,
        WorkspaceChecksumState.layoutUnconfirmed,
      );
      expect(
        (_export(ws) as RomExportRefused).reason,
        RomExportRefusal.checksumLayoutUnconfirmed,
      );
    },
  );

  test(
    'W1 a valid saved device claim cannot qualify an otherwise matched export',
    () {
      final profile = fixtureProfile(synthetic: false);
      final image = baselineImage();
      final record = manifestFor(image, profile: profileRef(profile)).toJson()
        ..['origin'] = 'ecu_readback'
        ..['verification'] = 'read_twice_identical'
        ..['coverage'] = [
          {
            'interval': {'start': 0, 'length': 4096},
            'kind': 'read_from_ecu',
          },
        ];
      final imported = RomBackupManifest.fromJson(record);
      final result = _export(
        openBaseline(image: image, manifest: imported, profile: profile),
      ) as RomExported;
      expect(imported.origin, RomImageOrigin.desktopToolImport);
      expect(result.flashEligibility.verdict, FlashReviewVerdict.notEligible);
      expect(_blockers(result), ['provenanceNotDeviceReadback']);
    },
  );

  test('W1 synthetic workspace fixture has unknown device provenance', () {
    final ws = openBaseline();
    expect(ws.manifest!.origin, RomImageOrigin.syntheticFixture);
    expect(ws.manifest!.byteCountOfKind(RomCoverageKind.readFromEcu), 0);
    expect(
      _blockers(_export(ws) as RomExported),
      contains('provenanceNotDeviceReadback'),
    );
  });

  test('W1 a complete simulated pass cannot qualify for review', () {
    final profile = fixtureProfile(synthetic: false);
    final pass = _simulatedPass(profile: profileRef(profile));
    final ws = openBaseline(
      image: pass.image,
      manifest: pass.manifest,
      profile: profile,
    );
    expect(pass.manifest.isCompleteDeviceReadback, isFalse);
    expect(pass.manifest.verifiedInProcess, isFalse);
    final result = _export(ws) as RomExported;
    expect(result.flashEligibility.verdict, FlashReviewVerdict.notEligible);
    expect(_blockers(result), ['provenanceNotDeviceReadback']);
  });

  test(
    'W1 the parent hash alone cannot establish an edited export ancestry',
    () {
      final parent = _export(openBaseline(withLayout: false)) as RomExported;
      final child = _export(
        openBaseline(image: parent.image, manifest: parent.manifest),
      ) as RomExported;
      expect(_blockers(child), contains('editAncestryUnverified'));
    },
  );

  test('W1 a simulated root stays ineligible across two accountable edits', () {
    final profile = fixtureProfile(synthetic: false);
    final first = _simulatedPass(profile: profileRef(profile));
    final manifest = first.manifest;
    final root = openBaseline(
      image: first.image,
      manifest: manifest,
      profile: profile,
    );
    expect(
      (_export(root) as RomExported).flashEligibility.verdict,
      FlashReviewVerdict.notEligible,
    );
    expect(
      root.editCell(table: 'Fuel Map', row: 1, column: 2, value: 50),
      isA<CellEditApplied>(),
    );
    final firstEdit = _export(root) as RomExported;
    expect(firstEdit.parentManifest, same(manifest));
    // Python hashlib.sha256 over the fixture before and after 305=64, E09=62.
    expect(
      firstEdit.report.originalSha256,
      'b8e4931255e74deddedd1a1ef27bb5511cc0244dc0dbc7acb4068b6dbb8ddc8a',
    );
    expect(
      firstEdit.report.exportSha256,
      'd1609c3418e9c13d813a8b6d466f620b13a0b0892454e6ea7b78d9ac2ff526ef',
    );
    expect(
      firstEdit.manifest.parentImageSha256,
      firstEdit.report.originalSha256,
    );
    expect(
      firstEdit.manifest.intervalsOfKind(RomCoverageKind.unknownProvenance),
      [iv(0, imageLength)],
    );
    expect(firstEdit.report.tableChanges.single.table, 'Fuel Map');
    expect(_blockers(firstEdit), ['provenanceNotDeviceReadback']);

    final ws = openBaseline(
      image: RomImage.fromBytes(firstEdit.image.bytes),
      withManifest: false,
      sourceExport: firstEdit,
      profile: profile,
    );
    expect(ws.diff().isEmpty, isTrue);
    expect(
      ws.editCell(table: 'Rev Limit', row: 0, column: 0, value: 6500),
      isA<CellEditApplied>(),
    );
    final secondEdit = _export(ws) as RomExported;
    expect(secondEdit.parentManifest, same(firstEdit.manifest));
    expect(secondEdit.report.originalSha256, firstEdit.report.exportSha256);
    // 01180000 -> 01040000: the second checksum increases by 00140000.
    expect(secondEdit.image.readU32(0xE08, Endian.big), 0x5662D668);
    expect(secondEdit.image.readU32(0xE14, Endian.big), 0x593DA492);
    expect(_blockers(secondEdit), ['provenanceNotDeviceReadback']);
    final grandchild = openBaseline(
      image: secondEdit.image,
      sourceExport: secondEdit,
      profile: profile,
    );
    expect(_blockers(_export(grandchild) as RomExported), [
      'provenanceNotDeviceReadback',
    ]);

    // A saved fixture is still ineligible after reopening.
    final history = openBaseline(
      image: first.image,
      manifest: RomBackupManifest.parse(manifest.encode()),
      profile: profile,
    );
    expect(_blockers(_export(history) as RomExported), [
      'provenanceNotDeviceReadback',
    ]);
  });

  test('W1 every parent blocker survives reopening after its immediate cause is gone', () {
    final profile = fixtureProfile(synthetic: false);
    final a = _simulatedPass(profile: profileRef(profile));
    final manifest = a.manifest;
    final parent = _export(
      openBaseline(
        image: a.image,
        manifest: manifest,
        profile: profile,
        withLayout: false,
        withDefinition: false,
        withRegistry: false,
      ),
    ) as RomExported;
    const reasons = [
      'offlineEditDenied',
      'noDefinition',
      'provenanceNotDeviceReadback',
      'noChecksumLayout',
    ];
    expect(_blockers(parent), reasons);
    final child = openBaseline(
      image: parent.image,
      profile: profile,
      sourceExport: parent,
    );
    expect(child.checksumStatus().state, WorkspaceChecksumState.reported);
    expect(child.compatibility.offlineEdit!.allowed, isTrue);
    expect(
      child.editCell(table: 'Rev Limit', row: 0, column: 0, value: 6500),
      isA<CellEditApplied>(),
    );
    final childEdit = _export(child) as RomExported;
    expect(_blockers(childEdit), reasons);
    expect(
      _blockers(
        _export(
          openBaseline(
            image: childEdit.image,
            sourceExport: childEdit,
            profile: profile,
          ),
        ) as RomExported,
      ),
      reasons,
    );
  });

  test('W1 equal-hash sibling, parsed manifest and altered child cannot borrow a receipt', () {
    final profile = fixtureProfile(synthetic: false);
    final a = _simulatedPass(profile: profileRef(profile));
    final manifest = a.manifest;
    final checked = _export(
      openBaseline(image: a.image, profile: profile, manifest: manifest),
    ) as RomExported;
    final sibling = _export(
      openBaseline(
        image: a.image,
        profile: profile,
        manifest: manifest,
        withLayout: false,
      ),
    ) as RomExported;
    expect(_blockers(checked), ['provenanceNotDeviceReadback']);
    expect(_blockers(sibling), [
      'provenanceNotDeviceReadback',
      'noChecksumLayout',
    ]);
    expect(sibling.manifest.encode(), checked.manifest.encode());
    for (final manifest in [
      sibling.manifest,
      RomBackupManifest.parse(checked.manifest.encode()),
    ]) {
      final ws = openBaseline(
        image: checked.image,
        profile: profile,
        sourceExport: checked,
        manifest: manifest,
      );
      expect(_blockers(_export(ws) as RomExported), [
        'provenanceNotDeviceReadback',
        'editAncestryUnverified',
      ]);
    }
    final altered = RomImage.fromBytes(
      bytesWith({
        0x777: [1],
      }),
    );
    final wrong = openBaseline(
      image: altered,
      profile: profile,
      sourceExport: checked,
      withLayout: false,
    );
    expect(wrong.compatibility.manifest, ManifestCompatibility.shaMismatch);
    expect(
      _blockers(_export(wrong) as RomExported),
      containsAll(['manifestNotValidated', 'editAncestryUnverified']),
    );
    final noParent = _export(
      openBaseline(withManifest: false, withLayout: false),
    ) as RomExported;
    expect(noParent.parentManifest, isNull);
    final missing = openBaseline(
      image: noParent.image,
      sourceExport: noParent,
      withLayout: false,
    );
    expect(
      _blockers(_export(missing) as RomExported),
      containsAll(['noManifest', 'noChecksumLayout', 'editAncestryUnverified']),
    );
  });

  test(
    'W1 an abbreviated parent edit record cannot establish the next link',
    () {
      // One cell has 16,385 writable aliases; the report can show only 16,384.
      final tables = [for (var i = 0; i < 16385; i++) _byte('Alias $i', '305')]
          .join();
      final ws = openBaseline(
        definition: romRaiderDefinition(tables: tables + fixtureChecksumTable),
      );
      expect(
        ws.editCell(table: 'Alias 0', row: 0, column: 0, value: 100),
        isA<CellEditApplied>(),
      );
      final parent = _export(ws) as RomExported;
      expect(parent.report.tableChangesTruncated, isTrue);
      expect(parent.report.changedByteCount, 2);
      final child = _export(
        openBaseline(image: parent.image, sourceExport: parent),
      ) as RomExported;
      expect(_blockers(child), contains('editAncestryUnverified'));
    },
  );

  test('W2 view-only alias refuses the edit and preserves history', () {
    final ws = openBaseline();
    expect(
      ws.editCell(table: 'Fuel Map', row: 0, column: 0, value: 9),
      isA<CellEditApplied>(),
    );
    ws.undo();
    expect(
      ws.editCell(table: 'Boost Trim', row: 0, column: 0, value: 5),
      isA<CellEditRejected>(),
    );
    expect(ws.redoDepth, 1);
    expect(ws.undoDepth, 0);
    expect(ws.diff().isEmpty, isTrue);
  });

  test('W2 unavailable data protects even an unchanged byte in a two-byte write', () {
    final ws = openBaseline(
      definition: romRaiderDefinition(
        tables:
            '$fixtureTables<table type="1D" name="Word" storagetype="uint16" endian="big" storageaddress="54F">'
            '<scaling expression="x" to_byte="x"/></table>',
      ),
    );
    expect(ws.table('Unsupported')!.access.tier, TableAccessTier.unavailable);
    // 00 00 -> 01 00. Byte 0x550 is owned by the disabled table.
    expect(
      ws.editCell(table: 'Word', row: 0, column: 0, value: 256),
      isA<CellEditRejected>(),
    );
    expect(ws.diff().isEmpty, isTrue);
  });

  test('W2 diff attributes disabled data and both axes, including partially out-of-bounds owners', () {
    final ws = openBaseline(
      definition: romRaiderDefinition(
        tables: fixtureTables + _byte('Writer', '310') + _byte('At End', 'FFF'),
      ),
    );
    // E2 already disables data/axis collisions. A saved image can still
    // contain those changes, so exercise the very same diff as export uses.
    expect(ws.table('Writer')!.access.tier, TableAccessTier.unavailable);
    expect(
      ws.editCell(table: 'Writer', row: 0, column: 0, value: 9),
      isA<CellEditRejected>(),
    );
    final other = RomImage.fromBytes(
      bytesWith({
        0x90: [4],
        0x310: [9],
        0x318: [1],
        0x550: [2],
        0xFFF: [3],
      }),
    );
    final diff = ws.diffAgainst(other);
    expect(diff.intervals.map((i) => i.interval), [
      iv(0x90, 1),
      iv(0x310, 1),
      iv(0x318, 1),
      iv(0x550, 1),
      iv(0xFFF, 1),
    ]);
    expect(diff.intervals.map((i) => i.tables), [
      ['Axis In Protected'],
      ['Fuel Map', 'Writer'],
      ['Fuel Map'],
      ['Unsupported'],
      ['Axis Outside', 'At End'],
    ]);
    expect(diff.changedTables, [
      'Fuel Map',
      'Axis In Protected',
      'Unsupported',
      'Axis Outside',
      'Writer',
      'At End',
    ]);
    expect(diff.cellChanges, isEmpty);
    expect(diff.unattributedByteCount, 5);
    expect(ws.diff().isEmpty, isTrue);
    expect(
      () => ws.diffAgainst(RomImage.fromBytes([0])),
      throwsA(
        isA<RomRangeError>()
            .having((e) => e.width, 'extent', 4096)
            .having((e) => e.imageLength, 'shorter image', 1),
      ),
    );
  });

  test('W2 a disabled alias blocks only the overlapping cell', () {
    final ws = openBaseline(
      definition: romRaiderDefinition(
        tables:
            '$fixtureTables<table type="2D" name="Adjacent" storagetype="uint8" storageaddress="54F" sizex="2">'
            '<scaling expression="x" to_byte="x"/></table>',
      ),
    );
    expect(
      ws.editCell(table: 'Adjacent', row: 0, column: 0, value: 1),
      isA<CellEditApplied>(),
    );
    expect(
      (ws.editCell(
        table: 'Adjacent',
        row: 0,
        column: 1,
        value: 2,
      ) as CellEditRejected).reason,
      CellEditRejection.overlapsNonEditableTable,
    );
    expect(ws.diff().intervals.single.interval, iv(0x54F, 1));
    expect(ws.undo().outcome, HistoryStepOutcome.applied);
    expect(ws.redo().outcome, HistoryStepOutcome.applied);
  });

  test('W2 owners beyond the displayed interval cap are still reported', () {
    final original = RomImage.fromBytes(Uint8List(0x3000));
    final bytes = original.toBytes();
    // 4097 separate changed runs. The last lies in the disabled table's data.
    for (var i = 0; i <= 0x2000; i += 2) {
      bytes[i] = 1;
    }
    final ws = RomWorkspace.open(
      original: original,
      definition: romRaiderDefinition(
        romId: '<internalidaddress>2800</internalidaddress><internalidstring>0x00</internalidstring>',
        tables: '<table type="1D" name="Last" storagetype="uint8" storageaddress="2000" swapxy="true"/>',
      ),
    );
    final diff = ws.diffAgainst(RomImage.fromBytes(bytes));
    expect(diff.differingByteCount, 4097);
    expect(diff.intervals, hasLength(4096));
    expect(diff.intervalsTruncated, isTrue);
    expect(diff.changedTables, ['Last']);
  });

  test(
    'W2 shared writable data attributes both cells and allows the patch',
    () {
      final ws = openBaseline(
        definition: romRaiderDefinition(
          tables: _byte('First', '520') + _byte('Second', '520'),
        ),
      );
      expect(
        ws.editCell(table: 'First', row: 0, column: 0, value: 7),
        isA<CellEditApplied>(),
      );
      final diff = ws.diff();
      expect(diff.changedTables, ['First', 'Second']);
      expect(diff.intervals.single.tables, ['First', 'Second']);
      expect(diff.cellChanges.map((c) => c.rawAfter), [7, 7]);
      expect(diff.unattributed, isEmpty);
    },
  );

  test(
    'W3 caller cannot hide the second slot by passing a one-slot layout',
    () {
      final ws = openBaseline(
        definition: _definition(),
        layout: _layout(0xE00, 1),
      );
      expect(
        ws.editCell(table: 'Rev Limit', row: 0, column: 0, value: 6500),
        isA<CellEditApplied>(),
      );
      expect(_export(ws), isA<RomExportRefused>());
      expect(ws.checksumStatus().report, isNull);
    },
  );

  test('W3 a second valid-looking table cannot redirect checksum writes', () {
    final bytes = baselineBytes()
      ..setRange(0xB00, 0xB18, baselineBytes(), 0xE00);
    final ws = openBaseline(
      image: RomImage.fromBytes(bytes),
      definition: _definition(),
      layout: _layout(0xB00, 2),
    );
    expect(
      ws.editCell(table: 'Fuel Map', row: 1, column: 2, value: 50),
      isA<CellEditApplied>(),
    );
    expect(_export(ws), isA<RomExportRefused>());
  });

  for (final kind in ['protected', 'unreadable_over_obd']) {
    test(
      'W3 a single $kind byte within a checksum value refuses the destination',
      () {
        final bytes = baselineBytes()
          ..setRange(0xB80, 0xB98, baselineBytes(), 0xE00);
        // 0xB89 is the second byte of the first 4-byte value slot. The region
        // supplies no checksum declaration; the matched definition supplies it.
        final profile = fixtureProfile(
          regions: [
            {
              'interval': {'start': 0, 'length': 0xB89},
              'kind': 'calibration_and_code',
            },
            {
              'interval': {'start': 0xB89, 'length': 1},
              'kind': kind,
            },
            {
              'interval': {'start': 0xB8A, 'length': 0x476},
              'kind': 'calibration_and_code',
            },
          ],
        );
        final ws = openBaseline(
          image: RomImage.fromBytes(bytes),
          profile: profile,
          definition: _definition(address: 'B80'),
          layout: _layout(0xB80, 2),
        );
        expect(
          ws.checksumStatus().state,
          WorkspaceChecksumState.destinationConflict,
        );
        expect(
          ws.editCell(table: 'Fuel Map', row: 1, column: 2, value: 50),
          isA<CellEditApplied>(),
        );
        expect(
          (_export(ws) as RomExportRefused).reason,
          RomExportRefusal.checksumDestinationConflict,
        );
        expect(ws.original.readU8(0xB89), 0x66);
      },
    );
  }

  test('W3 identification bytes inside a value field refuse even an unedited export', () {
    // The first checksum value is 56 66 D6 68. Its second byte also identifies this definition.
    final def = _definition(
      romId: '<internalidaddress>E09</internalidaddress><internalidstring>0x66</internalidstring><filesize>4kb</filesize>',
    );
    final ws = openBaseline(definition: def, layout: _layout(0xE00, 2));
    expect(ws.compatibility.definition, DefinitionCompatibility.match);
    expect(
      (_export(ws) as RomExportRefused).reason,
      RomExportRefusal.checksumDestinationConflict,
    );
    expect(
      ws.editCell(table: 'Fuel Map', row: 1, column: 2, value: 50),
      isA<CellEditApplied>(),
    );
    expect(
      (_export(ws) as RomExportRefused).reason,
      RomExportRefusal.checksumDestinationConflict,
    );
  });

  test(
    'W3 a matched definition supplies both slots without a caller layout',
    () {
      final def = _definition();
      final ws = openBaseline(definition: def, withLayout: false);
      expect(ws.checksumLayout!.tableAddress, 0xE00);
      expect(ws.checksumLayout!.entryCount, 2);
      expect(
        ws.checksumLayout!.convention,
        const RomRaiderChecksumConvention(ramOffset: 0),
      );
      expect(ws.table('Checksum Fix')!.access.isEditable, isFalse);
      expect(
        ws.editCell(table: 'Rev Limit', row: 0, column: 0, value: 6500),
        isA<CellEditApplied>(),
      );
      final result = _export(ws) as RomExported;
      expect(result.checksumsNotUpdated, isFalse);
      expect(result.image.readU32(0xE08, Endian.big), 0x5666D668);
      expect(result.image.readU32(0xE14, Endian.big), 0x593DA492);
      expect(result.image.slice(iv(0x200, 8)), [
        0x54,
        0x54,
        0x53,
        0x59,
        0x4E,
        0x54,
        0x48,
        0x31,
      ]);
      expect(def.matchesImage(result.image.bytes), ImageMatchVerdict.match);
      expect(result.report.checksumEntriesChanged.single.index, 1);
    },
  );

  test(
    'W3 malformed or ambiguous declarations cannot confer a checksum layout',
    () {
      for (final def in [
        _definition(bytes: 23),
        _definition(bytes: 12), // The bound profile declares 24 bytes.
        _definition(extra: _checksumTable('B00', 24, name: 'Checksum Fix 2')),
      ]) {
        final ws = openBaseline(definition: def, layout: _layout(0xE00, 2));
        expect(
          (_export(ws) as RomExportRefused).reason,
          RomExportRefusal.checksumLayoutUnconfirmed,
        );
      }
      final disagreement = openBaseline(
        definition: _definition(),
        layout: ChecksumTableLayout(
          tableAddress: 0xE00,
          entryCount: 2,
          convention: const TuneforgeChecksumConvention(),
        ),
      );
      expect(
        (_export(disagreement) as RomExportRefused).reason,
        RomExportRefusal.checksumLayoutUnconfirmed,
      );
    },
  );

  test(
    'W3 profile-only location and count require a bound exact reservation',
    () {
      final image = baselineImage();
      final padded = fixtureProfile(
        regions: [
          {
            'interval': {'start': 0, 'length': 0xE00},
            'kind': 'calibration_and_code',
          },
          {
            'interval': {'start': 0xE00, 'length': 0x200},
            'kind': 'checksum_table',
          },
        ],
      );
      for (final ws in [
        openBaseline(profile: padded, definition: romRaiderDefinition()),
        openBaseline(
          manifest: manifestFor(image),
          definition: romRaiderDefinition(),
        ),
        openBaseline(layout: _layout(0xE00, 1)),
        openBaseline(layout: _layout(0xE0C, 2)),
      ]) {
        expect(
          ws.checksumStatus().state,
          WorkspaceChecksumState.layoutUnconfirmed,
        );
        expect(
          (_export(ws) as RomExportRefused).reason,
          RomExportRefusal.checksumLayoutUnconfirmed,
        );
      }
    },
  );

  test(
    'W3 a checksum destination cannot alias an unavailable table or an axis',
    () {
      for (final extra in [
        '<table type="1D" name="Disabled" storagetype="uint8" storageaddress="E15" swapxy="true"/>',
        '<table type="2D" name="Axis owner" storagetype="uint8" storageaddress="B00" sizey="2">'
            '<table type="Y Axis" name="Ratio" storagetype="uint8" storageaddress="E13"/></table>',
      ]) {
        // The declared value word overlaps another owner by one byte.
        final ws = openBaseline(
          definition: romRaiderDefinition(tables: extra + fixtureChecksumTable),
        );
        expect(
          (_export(ws) as RomExportRefused).reason,
          RomExportRefusal.checksumDestinationConflict,
        );
      }
    },
  );

  test('W3 a caller cannot select a convention whose recomputed value would become a skip', () {
    final def = romRaiderDefinition(
      tables:
          '<table type="1D" name="Word" storagetype="uint32" endian="big" storageaddress="350">'
          '<scaling expression="x" to_byte="x"/></table>',
    );
    final ws = openBaseline(
      definition: def,
      layout: ChecksumTableLayout(
        tableAddress: 0xE00,
        entryCount: 2,
        convention: const FastEcuChecksumConvention(offset: 0),
      ),
    );
    // The original sum is 043ECEF2. Its two's complement makes the edited
    // sum zero. The recomputed value is then FastECU's skip sentinel.
    expect(
      ws.editCell(table: 'Word', row: 0, column: 0, value: 0xFBC1310E),
      isA<CellEditApplied>(),
    );
    expect(ws.checksumStatus().state, WorkspaceChecksumState.layoutUnconfirmed);
    expect(
      (_export(ws) as RomExportRefused).reason,
      RomExportRefusal.checksumLayoutUnconfirmed,
    );
    expect(ws.original.readU32(0xE08, Endian.big), 0x5666D668);
  });

  test('W3 a stopped verification cannot hide an unevaluated later slot', () {
    // RomRaider stops when the first slot is {0,0,5AA5A55A}.
    final image = RomImage.fromBytes(
      bytesWith({
        0xE00: [0, 0, 0, 0, 0, 0, 0, 0, 0x5A, 0xA5, 0xA5, 0x5A],
      }),
    );
    final ws = openBaseline(
      image: image,
      definition: _definition(),
      withLayout: false,
    );
    final refused = _export(ws) as RomExportRefused;
    expect(refused.reason, RomExportRefusal.checksumEntryNotComputable);
    expect(refused.checksumEntry!.index, 1);
    expect(refused.checksumEntry!.status, ChecksumEntryStatus.notEvaluated);
  });

  test('W4 missing or foreign registry is denied by the offline evaluator', () {
    final profile = fixtureProfile();
    final foreign = EcuProfileRegistry.fromJsonStrings([
      jsonEncode(profile.toJson()),
    ]);
    for (final ws in [
      openBaseline(profile: profile, withRegistry: false, withLayout: false),
      openBaseline(profile: profile, registry: foreign, withLayout: false),
    ]) {
      expect(ws.compatibility.offlineEdit!.blockers, [
        EligibilityBlocker.profileNotCurrent,
      ]);
      expect(ws.table('Fuel Map')!.access.reasons, [
        TableAccessReason.offlineEditDenied,
      ]);
      expect(
        _blockers(_export(ws) as RomExported),
        contains('offlineEditDenied'),
      );
    }
    final valid = openBaseline(
      profile: foreign.profiles.single,
      registry: foreign,
    );
    expect(valid.compatibility.offlineEdit!.blockers, isEmpty);
    expect(valid.table('Fuel Map')!.access.isEditable, isTrue);
  });

  test('W4 equal-sized current profiles with the same revision can protect different bytes', () {
    final stricter = fixtureProfile(
      regions: [
        {
          'interval': {'start': 0, 'length': 0x400},
          'kind': 'calibration_and_code',
        },
        {
          'interval': {'start': 0x400, 'length': 2},
          'kind': 'protected',
        },
        {
          'interval': {'start': 0x402, 'length': 0xBFE},
          'kind': 'calibration_and_code',
        },
      ],
    );
    final original = baselineImage();
    final record = manifestFor(original, profile: profileRef(stricter));
    final right = openBaseline(
      image: original,
      profile: stricter,
      manifest: record,
      withLayout: false,
    );
    expect(right.table('Rev Limit')!.access.reasons, [
      TableAccessReason.overlapsProtectedRegion,
    ]);
    final wrong = openBaseline(
      image: original,
      manifest: record,
      withLayout: false,
    );
    expect(wrong.compatibility.profile, ProfileCompatibility.referenceMismatch);
    expect(wrong.table('Rev Limit')!.access.reasons, [
      TableAccessReason.profileReferenceMismatch,
    ]);
    expect(
      wrong.editCell(table: 'Rev Limit', row: 0, column: 0, value: 6500),
      isA<CellEditRejected>(),
    );
    expect((_export(wrong) as RomExported).report.changedByteCount, 0);
  });

  for (final field in ['id', 'revision', 'canonical hash']) {
    test(
      'W4 profile reference must match the $field independently of length',
      () {
        final profile = fixtureProfile();
        final ref = profileRef(
          profile,
          id: field == 'id' ? 'other_ecu' : null,
          revision: field == 'revision' ? 2 : null,
          hash: field == 'canonical hash' ? '0' * 64 : null,
        );
        final image = baselineImage();
        final ws = openBaseline(
          image: image,
          profile: profile,
          withLayout: false,
          manifest: RomBackupManifest.forDesktopImport(
            image: image,
            tool: fixtureTool(),
            capturedAt: capturedAt,
            profile: ref,
          ),
        );
        expect(
          ws.editCell(table: 'Rev Limit', row: 0, column: 0, value: 6500),
          isA<CellEditRejected>(),
        );
        expect(ws.diff().isEmpty, isTrue);
        expect(
          _blockers(_export(ws) as RomExported),
          contains('profileReferenceMismatch'),
        );
      },
    );
  }

  for (final revoked in [false, true]) {
    test(
      'W4 ${revoked ? "revoked profile" : "missing offline_edit grant"} disables editing',
      () {
        final ws = openBaseline(
          profile: fixtureProfile(revoked: revoked, grantsOfflineEdit: revoked),
          withLayout: false,
        );
        expect(
          ws.compatibility.offlineEdit!.blockers,
          revoked
              ? [
                  EligibilityBlocker.profileRevoked,
                  EligibilityBlocker.profileNotCurrent,
                ]
              : [EligibilityBlocker.operationNotGranted],
        );
        expect(ws.table('Rev Limit')!.access.tier, TableAccessTier.viewOnly);
        expect(
          ws.editCell(table: 'Rev Limit', row: 0, column: 0, value: 6500),
          isA<CellEditRejected>(),
        );
        expect(
          _blockers(_export(ws) as RomExported),
          contains('offlineEditDenied'),
        );
      },
    );
  }
}
