library;

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_backup_manifest.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_checksum.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_image.dart';
import 'package:torque_obd/ecu_studio/rom/workspace/rom_workspace.dart';

import 'support/workspace_fixtures.dart';

// The fixture image, its checksum arithmetic and its region and coverage
// maps are laid out at the top of support/workspace_fixtures.dart. Every
// expected byte, address and value below is typed by hand from that layout.

List<String> _reasons(RomWorkspace workspace, String table) => [
  for (final reason in workspace.table(table)!.access.reasons) reason.name,
];

TableAccessTier _tier(RomWorkspace workspace, String table) =>
    workspace.table(table)!.access.tier;

CellEditApplied _applied(CellEditResult result) {
  expect(result, isA<CellEditApplied>());
  return result as CellEditApplied;
}

CellEditRejection _rejection(CellEditResult result) {
  expect(result, isA<CellEditRejected>());
  return (result as CellEditRejected).reason;
}

RomExported _exported(RomWorkspace workspace) {
  final result = workspace.export(capturedAt: capturedAt, tool: fixtureTool());
  expect(result, isA<RomExported>());
  return result as RomExported;
}

RomExportRefused _refused(RomWorkspace workspace, {String at = capturedAt}) {
  final result = workspace.export(capturedAt: at, tool: fixtureTool());
  expect(result, isA<RomExportRefused>());
  return result as RomExportRefused;
}

List<String> _blockers(RomExported exported) => [
  for (final blocker in exported.flashEligibility.blockers) blocker.name,
];

num? _raw(RomWorkspace workspace, String table, int row, int column) =>
    workspace.viewTable(table).table?.cellAt(column, row).raw;

// Python hashlib.sha256 over the hand-built 4096 bytes above, then over
// that vector with exactly 0x305=0x64 and 0xE09=0x62.
const _baselineSha =
    'b8e4931255e74deddedd1a1ef27bb5511cc0244dc0dbc7acb4068b6dbb8ddc8a';
const _editedSha =
    'd1609c3418e9c13d813a8b6d466f620b13a0b0892454e6ea7b78d9ac2ff526ef';

/// The definition with a different `<romid>` and the same tables.
RomWorkspace _withRomId(String romId) => openBaseline(
  definition: romRaiderDefinition(romId: romId),
  withLayout: false,
);

/// The baseline with the mixed-coverage manifest: a fill at 0x800, unread
/// bytes at 0x900 and unknown provenance at 0xA00.
RomWorkspace _openMixed({RomImage? image, ChecksumTableLayout? layout}) {
  final original = image ?? baselineImage();
  return openBaseline(
    image: original,
    manifest: manifestFor(
      original,
      coverage: mixedCoverage(),
      profile: profileRef(fixtureProfile()),
    ),
    layout: layout,
  );
}

/// The fixture image with entry 1 of the checksum table replaced.
RomImage _imageWithEntry1(List<int> entry) =>
    RomImage.fromBytes(bytesWith({0xE0C: entry}));

void main() {
  group('compatibility verdict', () {
    test('the baseline is positive on all three pairings', () {
      final verdict = openBaseline().compatibility;
      expect(verdict.definition, DefinitionCompatibility.match);
      expect(verdict.profile, ProfileCompatibility.referenceMatches);
      expect(verdict.manifest, ManifestCompatibility.validated);
      expect(verdict.manifestMismatchOffset, isNull);
    });

    test('definition: absent, wrong size, wrong id, nothing to check', () {
      expect(
        openBaseline(withDefinition: false).compatibility.definition,
        DefinitionCompatibility.noDefinition,
      );
      // 8kb = 8192 bytes; the image is 4096.
      expect(
        _withRomId(
          '<internalidaddress>200</internalidaddress>'
          '<internalidstring>TTSYNTH1</internalidstring>'
          '<filesize>8kb</filesize>',
        ).compatibility.definition,
        DefinitionCompatibility.sizeMismatch,
      );
      // The image holds TTSYNTH1 at 0x200, not TTSYNTH2.
      expect(
        _withRomId(
          '<internalidaddress>200</internalidaddress>'
          '<internalidstring>TTSYNTH2</internalidstring>',
        ).compatibility.definition,
        DefinitionCompatibility.idMismatch,
      );
      // An equal file size alone identifies nothing.
      expect(
        _withRomId('<filesize>4kb</filesize>').compatibility.definition,
        DefinitionCompatibility.notCheckable,
      );
    });

    test('profile: absent, geometry of another size', () {
      expect(
        openBaseline(withProfile: false).compatibility.profile,
        ProfileCompatibility.noProfile,
      );
      expect(
        openBaseline(profile: fixtureProfile(totalSize: 0x2000))
            .compatibility
            .profile,
        ProfileCompatibility.lengthMismatch,
      );
    });

    test('manifest: absent, other length, other hash, broken fill claim', () {
      expect(
        openBaseline(withManifest: false).compatibility.manifest,
        ManifestCompatibility.noManifest,
      );
      final longer = RomImage.fromBytes(Uint8List(imageLength + 4));
      final manifestOfLonger = RomBackupManifest.forDesktopImport(
        image: longer,
        tool: fixtureTool(),
        capturedAt: capturedAt,
      );
      expect(
        openBaseline(manifest: manifestOfLonger).compatibility.manifest,
        ManifestCompatibility.lengthMismatch,
      );
      // Same length, one byte different: the manifest of a sibling file.
      final sibling = RomImage.fromBytes(
        bytesWith({
          0x700: const [0x01],
        }),
      );
      expect(
        openBaseline(manifest: manifestFor(sibling)).compatibility.manifest,
        ManifestCompatibility.shaMismatch,
      );
      // The manifest hashes this very file but calls 0x800..0x8FF a 0xFF
      // fill, and byte 0x810 is 0x00.
      final holed = RomImage.fromBytes(
        bytesWith({
          0x810: const [0x00],
        }),
      );
      final verdict = openBaseline(
        image: holed,
        manifest: manifestFor(holed, coverage: mixedCoverage()),
      ).compatibility;
      expect(verdict.manifest, ManifestCompatibility.fillByteMismatch);
      expect(verdict.manifestMismatchOffset, 0x810);
    });
  });

  group('table access tiers', () {
    test('baseline: the tables nothing speaks against are editable', () {
      final workspace = openBaseline();
      expect(
        [
          for (final table in workspace.tables)
            if (table.access.isEditable) table.name,
        ],
        [
          'Fuel Map',
          'Rev Limit',
          'Boost Target',
          'Boost Trim',
          'Div Table',
          'Cks Overlap',
          // Fill, unread or unknown only under a manifest that says so.
          'Fill Tbl',
          'Unread Tbl',
          'Unknown Tbl',
        ],
      );
      expect(workspace.table('Fuel Map')!.access.reasons, isEmpty);
    });

    test('each view-only reason on its own', () {
      final workspace = openBaseline(withLayout: false);
      const expected = {
        'No Inverse': 'scalingHasNoInverse',
        'Bad Inverse': 'scalingInverseInvalid',
        'Wrong Inverse': 'scalingInverseInconsistent',
        'Protected Tbl': 'overlapsProtectedRegion',
        'Unreadable Tbl': 'overlapsUnreadableRegion',
        'Checksum Region Tbl': 'overlapsChecksumRegion',
        'Id Overlap': 'overlapsInternalId',
      };
      expected.forEach((table, reason) {
        expect(
          _tier(workspace, table),
          TableAccessTier.viewOnly,
          reason: table,
        );
        expect(_reasons(workspace, table), [reason], reason: table);
      });
    });

    test('coverage: fill and unread bytes are view-only, unknown is not', () {
      final workspace = _openMixed();
      expect(_tier(workspace, 'Fill Tbl'), TableAccessTier.viewOnly);
      expect(_reasons(workspace, 'Fill Tbl'), ['coverageSyntheticFill']);
      expect(_tier(workspace, 'Unread Tbl'), TableAccessTier.viewOnly);
      expect(_reasons(workspace, 'Unread Tbl'), ['coverageNotRead']);
      // Unknown provenance blocks programming review, not offline editing.
      expect(_tier(workspace, 'Unknown Tbl'), TableAccessTier.editable);
      expect(_reasons(workspace, 'Unknown Tbl'), isEmpty);
      expect(_tier(workspace, 'Fuel Map'), TableAccessTier.editable);
    });

    test('each unavailable reason on its own', () {
      final workspace = openBaseline();
      const expected = {
        'Unresolved': 'definitionUnresolved',
        'Unsupported': 'definitionUnsupported',
        'Invalid': 'definitionInvalid',
        'Outside': 'footprintOutsideImage',
      };
      expected.forEach((table, reason) {
        expect(
          _tier(workspace, table),
          TableAccessTier.unavailable,
          reason: table,
        );
        expect(_reasons(workspace, table), [reason], reason: table);
      });
    });

    test('an axis counts: outside the image, or in a protected region', () {
      final workspace = openBaseline();
      // Data at 0x560 is fine; the Y axis at 0xFFF needs two bytes.
      expect(_tier(workspace, 'Axis Outside'), TableAccessTier.unavailable);
      expect(_reasons(workspace, 'Axis Outside'), ['footprintOutsideImage']);
      // Data at 0x540 is in the calibration region; the Y axis at 0x90 is
      // in the protected one.
      expect(_tier(workspace, 'Axis In Protected'), TableAccessTier.viewOnly);
      expect(_reasons(workspace, 'Axis In Protected'), [
        'overlapsProtectedRegion',
      ]);
    });

    test('an unconfirmed layout cannot relocate a checksum table', () {
      final ws = openBaseline(
        layout: ChecksumTableLayout(
          convention: const TuneforgeChecksumConvention(),
          tableAddress: 0x600,
          entryCount: 1,
        ),
      );
      expect(_tier(ws, 'Cks Overlap'), TableAccessTier.editable);
      expect(_tier(ws, 'Checksum Region Tbl'), TableAccessTier.viewOnly);
      expect(
        ws.checksumStatus().state,
        WorkspaceChecksumState.layoutUnconfirmed,
      );
      expect(_refused(ws).reason, RomExportRefusal.checksumLayoutUnconfirmed);
    });

    test('a hexadecimal internal id covers one byte per digit pair', () {
      // 0x54545359 is the four bytes 54 54 53 59 at 0x200..0x203.
      final workspace = openBaseline(
        definition: romRaiderDefinition(
          romId:
              '<internalidaddress>200</internalidaddress>'
              '<internalidstring>0x54545359</internalidstring>',
          tables:
              '<table type="1D" name="On Last Id Byte" storagetype="uint8" '
              'storageaddress="203">'
              '<scaling expression="x" to_byte="x"/></table>'
              '<table type="1D" name="After Id" storagetype="uint8" '
              'storageaddress="204">'
              '<scaling expression="x" to_byte="x"/></table>',
        ),
      );
      expect(workspace.compatibility.definition, DefinitionCompatibility.match);
      expect(_reasons(workspace, 'On Last Id Byte'), ['overlapsInternalId']);
      expect(_tier(workspace, 'After Id'), TableAccessTier.editable);
    });

    test('a static axis as a top-level table has nothing to edit', () {
      final workspace = openBaseline(
        definition: romRaiderDefinition(
          tables:
              '<table type="Static Y Axis" name="Labels" sizey="2">'
              '<data>Low</data><data>High</data></table>',
        ),
      );
      expect(_tier(workspace, 'Labels'), TableAccessTier.viewOnly);
      expect(_reasons(workspace, 'Labels'), ['nothingToEdit']);
    });

    /// Opens [workspace] and expects no table editable, and [reason] to be
    /// the single reason on a table that is editable in the baseline.
    void expectNothingEditable(RomWorkspace workspace, String reason) {
      expect(
        workspace.tables.where((table) => table.access.isEditable),
        isEmpty,
      );
      expect(_reasons(workspace, 'Fuel Map'), [reason]);
      expect(_reasons(workspace, 'Rev Limit'), [reason]);
      // Unavailable stays unavailable and keeps only its own reason.
      expect(_reasons(workspace, 'Unresolved'), ['definitionUnresolved']);
    }

    test('unknown profile: nothing is editable', () {
      expectNothingEditable(openBaseline(withProfile: false), 'noProfile');
    });

    test('profile for another image size: nothing is editable', () {
      expectNothingEditable(
        openBaseline(profile: fixtureProfile(totalSize: 0x2000)),
        'profileGeometryMismatch',
      );
    });

    test('no manifest counts as unknown provenance: still editable', () {
      final workspace = openBaseline(withManifest: false);
      expect(
        [
          for (final table in workspace.tables)
            if (table.access.isEditable) table.name,
        ],
        [
          'Fuel Map',
          'Rev Limit',
          'Boost Target',
          'Boost Trim',
          'Div Table',
          'Cks Overlap',
          'Fill Tbl',
          'Unread Tbl',
          'Unknown Tbl',
        ],
      );
      // Everything else keeps its own reason and gains none.
      expect(_reasons(workspace, 'Protected Tbl'), ['overlapsProtectedRegion']);
      expect(_reasons(workspace, 'No Inverse'), ['scalingHasNoInverse']);
    });

    test('a desktop import of unknown provenance is editable', () {
      final image = baselineImage();
      final workspace = openBaseline(
        image: image,
        manifest: RomBackupManifest.forDesktopImport(
          image: image,
          tool: fixtureTool(),
          capturedAt: capturedAt,
        ),
      );
      expect(workspace.compatibility.manifest, ManifestCompatibility.validated);
      expect(_tier(workspace, 'Fuel Map'), TableAccessTier.editable);
      expect(_reasons(workspace, 'Protected Tbl'), ['overlapsProtectedRegion']);
    });

    test('manifest of another file: nothing is editable', () {
      final sibling = RomImage.fromBytes(
        bytesWith({
          0x700: const [0x01],
        }),
      );
      expectNothingEditable(
        openBaseline(manifest: manifestFor(sibling)),
        'manifestDoesNotMatchImage',
      );
    });

    test('definition not positively matched: nothing is editable', () {
      expectNothingEditable(
        _withRomId(
          '<internalidaddress>200</internalidaddress>'
          '<internalidstring>TTSYNTH1</internalidstring>'
          '<filesize>8kb</filesize>',
        ),
        'definitionSizeMismatch',
      );
      expectNothingEditable(
        _withRomId(
          '<internalidaddress>200</internalidaddress>'
          '<internalidstring>TTSYNTH2</internalidstring>',
        ),
        'definitionIdMismatch',
      );
      expectNothingEditable(
        _withRomId('<filesize>4kb</filesize>'),
        'definitionNotCheckable',
      );
    });

    test('every reason is listed when several apply', () {
      final workspace = openBaseline(withProfile: false, withManifest: false);
      expect(_reasons(workspace, 'No Inverse'), [
        'scalingHasNoInverse',
        'noProfile',
      ]);
      final sibling = RomImage.fromBytes(
        bytesWith({
          0x700: const [0x01],
        }),
      );
      expect(
        _reasons(
          openBaseline(withProfile: false, manifest: manifestFor(sibling)),
          'No Inverse',
        ),
        ['scalingHasNoInverse', 'noProfile', 'manifestDoesNotMatchImage'],
      );
    });

    test('without a definition there are no tables', () {
      final workspace = openBaseline(withDefinition: false);
      expect(workspace.tables, isEmpty);
      expect(workspace.tablesByCategory(), isEmpty);
    });
  });

  group('viewing', () {
    test('tables are grouped by category in definition order', () {
      final groups = openBaseline().tablesByCategory();
      expect(
        [for (final group in groups) group.category],
        ['Fuel', 'Limits', 'Boost', null],
      );
      expect(
        [for (final table in groups[2].tables) table.name],
        ['Boost Target', 'Boost Trim'],
      );
      expect(groups[3].tables.first.name, 'Div Table');
      expect(groups[3].tables.first.access.tier, TableAccessTier.editable);
      expect(groups[3].tables.last.name, 'Checksum Fix');
      expect(groups[3].tables.last.access.tier, TableAccessTier.viewOnly);
    });

    test('decoded values, working copy against original', () {
      final workspace = openBaseline();
      final before = workspace.viewTable('Fuel Map');
      expect(before.status, TableViewStatus.ok);
      // Raw 0x10..0x60 scaled by 0.5.
      expect(
        [for (final cell in before.table!.cells) cell.value],
        [8.0, 16.0, 24.0, 32.0, 40.0, 48.0],
      );
      // X axis 1,2,3 scaled by 2; Y axis 20,40 scaled by 50.
      expect(
        [for (final cell in before.table!.xAxis!.values) cell.value],
        [2.0, 4.0, 6.0],
      );
      expect(
        [for (final cell in before.table!.yAxis!.values) cell.value],
        [1000.0, 2000.0],
      );
      _applied(
        workspace.editCell(table: 'Fuel Map', row: 1, column: 2, value: 50),
      );
      expect(workspace.viewTable('Fuel Map').table!.cellAt(2, 1).value, 50.0);
      expect(
        workspace.viewOriginalTable('Fuel Map').table!.cellAt(2, 1).value,
        48.0,
      );
    });

    test('a view-only table is still shown', () {
      final view = openBaseline().viewTable('Protected Tbl');
      expect(view.status, TableViewStatus.ok);
      expect(view.access!.tier, TableAccessTier.viewOnly);
      expect(view.table!.cells.single.raw, 0);
    });

    test('an unavailable or unknown table has no values', () {
      final workspace = openBaseline();
      final unavailable = workspace.viewTable('Outside');
      expect(unavailable.status, TableViewStatus.unavailable);
      expect(unavailable.table, isNull);
      expect(unavailable.access!.tier, TableAccessTier.unavailable);
      final unknown = workspace.viewOriginalTable('No Such Table');
      expect(unknown.status, TableViewStatus.unknownTable);
      expect(unknown.table, isNull);
      expect(unknown.access, isNull);
    });
  });

  group('editCell', () {
    test('writes exactly the one cell, by row then column', () {
      // Exported without a checksum layout so the table byte is the only
      // thing that can differ.
      final workspace = openBaseline(withLayout: false);
      // Row 1, column 2 of a 3-wide table is cell 1 * 3 + 2 = 5, at
      // 0x300 + 5 = 0x305. It holds 0x60 = 96 -> 48.0. 50 / 0.5 = 100 = 0x64.
      final edit = _applied(
        workspace.editCell(table: 'Fuel Map', row: 1, column: 2, value: 50),
      );
      expect(edit.table, 'Fuel Map');
      expect(edit.row, 1);
      expect(edit.column, 2);
      expect(edit.requestedValue, 50.0);
      expect(edit.rawBefore, 96);
      expect(edit.valueBefore, 48.0);
      expect(edit.rawStored, 100);
      expect(edit.valueStored, 50.0);
      expect(edit.bytes, iv(0x305, 1));
      expect(
        _exported(workspace).image.bytes,
        bytesWith({
          0x305: const [0x64],
        }),
      );
    });

    test('a multi-byte cell is written in the table byte order', () {
      final workspace = openBaseline(withLayout: false);
      // 6500 rpm / 25 = 260 = 0x0104, big-endian at 0x400.
      final edit = _applied(
        workspace.editCell(table: 'Rev Limit', row: 0, column: 0, value: 6500),
      );
      expect(edit.rawBefore, 280);
      expect(edit.valueBefore, 7000.0);
      expect(edit.rawStored, 260);
      expect(edit.bytes, iv(0x400, 2));
      expect(
        _exported(workspace).image.bytes,
        bytesWith({
          0x400: const [0x01, 0x04],
        }),
      );
    });

    test('reports what the storage type rounded the value to', () {
      final workspace = openBaseline(withLayout: false);
      // 1.234 bar / 0.01 = 123.4, stored as 123 = 0x007B, which reads back
      // as 1.23. Column 1 of Boost Target is at 0x502.
      final edit = _applied(
        workspace.editCell(
          table: 'Boost Target',
          row: 0,
          column: 1,
          value: 1.234,
        ),
      );
      expect(edit.requestedValue, 1.234);
      expect(edit.rawBefore, 200);
      expect(edit.rawStored, 123);
      expect(edit.valueStored, closeTo(1.23, 1e-9));
      expect(edit.valueStored, isNot(closeTo(1.234, 1e-4)));
      expect(
        _exported(workspace).image.bytes,
        bytesWith({
          0x502: const [0x00, 0x7B],
        }),
      );
    });

    test('an EcuFlash-format definition edits the same way', () {
      final workspace = openBaseline(
        definition: ecuFlashDefinition(),
        withLayout: false,
      );
      expect(workspace.compatibility.definition, DefinitionCompatibility.match);
      expect(_tier(workspace, 'Rev Limit'), TableAccessTier.editable);
      // 280 * 25 = 7000 before; 8000 / 25 = 320 = 0x0140 after.
      final edit = _applied(
        workspace.editCell(table: 'Rev Limit', row: 0, column: 0, value: 8000),
      );
      expect(edit.valueBefore, 7000.0);
      expect(edit.rawStored, 320);
      expect(edit.valueStored, 8000.0);
      expect(
        _exported(workspace).image.bytes,
        bytesWith({
          0x400: const [0x01, 0x40],
        }),
      );
    });

    group('rejections leave the working copy untouched', () {
      late RomWorkspace workspace;

      setUp(() => workspace = openBaseline());

      void expectRejected(CellEditResult result, CellEditRejection reason) {
        expect(_rejection(result), reason);
        expect(workspace.diff().isEmpty, isTrue);
        expect(workspace.canUndo, isFalse);
      }

      test('unknown table', () {
        expectRejected(
          workspace.editCell(table: 'No Such', row: 0, column: 0, value: 1),
          CellEditRejection.unknownTable,
        );
      });

      test('a nested axis is not addressable as a table', () {
        expectRejected(
          workspace.editCell(table: 'Load', row: 0, column: 0, value: 4),
          CellEditRejection.unknownTable,
        );
      });

      test('view-only table, whose encoding would otherwise succeed', () {
        // Identity scaling, uint8, value 7: nothing but the access tier
        // stands between this call and byte 0x80 of the protected region.
        final result = workspace.editCell(
          table: 'Protected Tbl',
          row: 0,
          column: 0,
          value: 7,
        );
        expectRejected(result, CellEditRejection.tableNotEditable);
        expect((result as CellEditRejected).access!.reasons, [
          TableAccessReason.overlapsProtectedRegion,
        ]);
      });

      test('view-only for every other region and coverage reason', () {
        for (final table in const [
          'Unreadable Tbl',
          'Checksum Region Tbl',
          'Id Overlap',
          'No Inverse',
        ]) {
          expectRejected(
            workspace.editCell(table: table, row: 0, column: 0, value: 7),
            CellEditRejection.tableNotEditable,
          );
        }
      });

      test('fill and unread coverage reject; unknown provenance applies', () {
        workspace = _openMixed();
        for (final table in const ['Fill Tbl', 'Unread Tbl']) {
          expectRejected(
            workspace.editCell(table: table, row: 0, column: 0, value: 7),
            CellEditRejection.tableNotEditable,
          );
        }
        // Unknown Tbl is the byte at 0xA00.
        final edit = _applied(
          workspace.editCell(table: 'Unknown Tbl', row: 0, column: 0, value: 7),
        );
        expect(edit.bytes, iv(0xA00, 1));
        expect(edit.rawStored, 7);
      });

      test('unavailable table', () {
        expectRejected(
          workspace.editCell(table: 'Outside', row: 0, column: 0, value: 1),
          CellEditRejection.tableNotEditable,
        );
      });

      test('cell outside the table', () {
        // Fuel Map has rows 0..1 and columns 0..2.
        for (final (row, column) in const [(2, 0), (0, 3), (-1, 0), (0, -1)]) {
          expectRejected(
            workspace.editCell(
              table: 'Fuel Map',
              row: row,
              column: column,
              value: 10,
            ),
            CellEditRejection.cellOutOfRange,
          );
        }
      });

      test('non-finite value', () {
        for (final value in const [
          double.nan,
          double.infinity,
          double.negativeInfinity,
        ]) {
          expectRejected(
            workspace.editCell(
              table: 'Fuel Map',
              row: 0,
              column: 0,
              value: value,
            ),
            CellEditRejection.nonFinite,
          );
        }
      });

      test('outside the range the definition declares', () {
        // Rev Limit declares 0..10000. 10025 would fit the uint16 (raw 401).
        expectRejected(
          workspace.editCell(
            table: 'Rev Limit',
            row: 0,
            column: 0,
            value: 10025,
          ),
          CellEditRejection.outOfDeclaredRange,
        );
        expectRejected(
          workspace.editCell(table: 'Rev Limit', row: 0, column: 0, value: -25),
          CellEditRejection.outOfDeclaredRange,
        );
      });

      test('outside the storage type', () {
        // 200 / 0.5 = 400 does not fit a uint8; nothing is clamped to 255.
        expectRejected(
          workspace.editCell(table: 'Fuel Map', row: 0, column: 0, value: 200),
          CellEditRejection.outOfStorageRange,
        );
        expectRejected(
          workspace.editCell(table: 'Fuel Map', row: 0, column: 0, value: -1),
          CellEditRejection.outOfStorageRange,
        );
      });

      test('inverse expression has no value', () {
        // x*(x-300)/(x-300) divides by zero at 300.
        expectRejected(
          workspace.editCell(table: 'Div Table', row: 0, column: 0, value: 300),
          CellEditRejection.inverseFailed,
        );
      });

      test('no change', () {
        // Cell (0,0) of Fuel Map already holds 0x10 = 16 -> 8.0.
        expectRejected(
          workspace.editCell(table: 'Fuel Map', row: 0, column: 0, value: 8),
          CellEditRejection.noChange,
        );
        // 8.2 / 0.5 = 16.4 also rounds to 16: same bytes, still no change.
        expectRejected(
          workspace.editCell(table: 'Fuel Map', row: 0, column: 0, value: 8.2),
          CellEditRejection.noChange,
        );
      });
    });

    test('a rejected edit does not clear what could be redone', () {
      final workspace = openBaseline();
      _applied(
        workspace.editCell(table: 'Fuel Map', row: 0, column: 0, value: 9),
      );
      workspace.undo();
      _rejection(
        workspace.editCell(table: 'Fuel Map', row: 9, column: 9, value: 9),
      );
      expect(workspace.canRedo, isTrue);
    });
  });

  group('containment check (bytesChangedOutside)', () {
    // The workspace applies every write to a candidate copy and keeps it only
    // when this function returns nothing. The patch builder of the definition
    // module never produces a patch outside its table, and both it and
    // TableDefinition have private constructors, so the refusal cannot be
    // provoked through the workspace without adding a raw-bytes seam to
    // production code. The detector is therefore tested directly.
    final before = Uint8List.fromList(List.generate(32, (i) => i));
    Uint8List changed(List<int> offsets) {
      final after = Uint8List.fromList(before);
      for (final offset in offsets) {
        after[offset] ^= 0xFF;
      }
      return after;
    }

    final allowed = iv(8, 4); // bytes 8, 9, 10, 11

    test('identical buffers', () {
      expect(bytesChangedOutside(before, changed(const []), allowed), isEmpty);
    });

    test('changes inside the allowed interval only', () {
      expect(
        bytesChangedOutside(before, changed(const [8, 11]), allowed),
        isEmpty,
      );
    });

    test('one byte before and one byte after the interval', () {
      expect(bytesChangedOutside(before, changed(const [7]), allowed), [
        iv(7, 1),
      ]);
      expect(bytesChangedOutside(before, changed(const [12]), allowed), [
        iv(12, 1),
      ]);
    });

    test('a run that crosses the interval is reported on both sides', () {
      expect(
        bytesChangedOutside(
          before,
          changed(const [6, 7, 8, 9, 10, 11, 12]),
          allowed,
        ),
        [iv(6, 2), iv(12, 1)],
      );
    });

    test('first and last byte of the buffer', () {
      expect(bytesChangedOutside(before, changed(const [0, 31]), allowed), [
        iv(0, 1),
        iv(31, 1),
      ]);
    });

    test('a length change is a change everywhere', () {
      expect(bytesChangedOutside(before, Uint8List(40), allowed), [iv(0, 40)]);
      expect(bytesChangedOutside(before, Uint8List(8), allowed), [iv(0, 32)]);
    });

    test('the result is bounded', () {
      // Every even byte of 400 differs: 200 separate runs, 64 reported.
      final a = Uint8List(400);
      final b = Uint8List(400);
      for (var i = 0; i < 400; i += 2) {
        b[i] = 1;
      }
      final stray = bytesChangedOutside(a, b, iv(399, 1));
      expect(stray.length, 64);
      expect(stray.first, iv(0, 1));
      expect(stray.last, iv(126, 1));
    });
  });

  group('undo and redo', () {
    test('step back and forward through two edits', () {
      final workspace = openBaseline();
      expect(workspace.undo().outcome, HistoryStepOutcome.nothingToStep);
      expect(workspace.redo().outcome, HistoryStepOutcome.nothingToStep);

      _applied(
        workspace.editCell(table: 'Fuel Map', row: 1, column: 2, value: 50),
      );
      _applied(
        workspace.editCell(table: 'Rev Limit', row: 0, column: 0, value: 6500),
      );
      expect(workspace.undoDepth, 2);

      final first = workspace.undo();
      expect(first.outcome, HistoryStepOutcome.applied);
      expect(first.table, 'Rev Limit');
      expect(first.row, 0);
      expect(first.column, 0);
      expect(first.bytes, iv(0x400, 2));
      expect(first.rawBefore, 260);
      expect(first.valueBefore, 6500.0);
      expect(first.rawNow, 280);
      expect(first.valueNow, 7000.0);
      expect(_raw(workspace, 'Rev Limit', 0, 0), 280);
      expect(_raw(workspace, 'Fuel Map', 1, 2), 100);
      expect(workspace.undoDepth, 1);
      expect(workspace.redoDepth, 1);

      final second = workspace.undo();
      expect(second.table, 'Fuel Map');
      expect(second.row, 1);
      expect(second.column, 2);
      expect(second.rawBefore, 100);
      expect(second.rawNow, 96);
      expect(workspace.diff().isEmpty, isTrue);
      expect(workspace.canUndo, isFalse);
      expect(workspace.undo().outcome, HistoryStepOutcome.nothingToStep);

      final again = workspace.redo();
      expect(again.outcome, HistoryStepOutcome.applied);
      expect(again.table, 'Fuel Map');
      expect(again.rawBefore, 96);
      expect(again.rawNow, 100);
      expect(again.valueNow, 50.0);
      expect(workspace.redo().table, 'Rev Limit');
      expect(_raw(workspace, 'Rev Limit', 0, 0), 260);
      expect(workspace.canRedo, isFalse);
      expect(workspace.redo().outcome, HistoryStepOutcome.nothingToStep);
    });

    test('a new edit discards what could have been redone', () {
      final workspace = openBaseline();
      _applied(
        workspace.editCell(table: 'Fuel Map', row: 1, column: 2, value: 50),
      );
      workspace.undo();
      expect(workspace.canRedo, isTrue);
      _applied(
        workspace.editCell(table: 'Rev Limit', row: 0, column: 0, value: 6500),
      );
      expect(workspace.canRedo, isFalse);
      expect(workspace.redo().outcome, HistoryStepOutcome.nothingToStep);
      // The undone Fuel Map edit did not come back.
      expect(_raw(workspace, 'Fuel Map', 1, 2), 96);
      expect(_raw(workspace, 'Rev Limit', 0, 0), 260);
    });

    test('the history is capped and the oldest edit stays applied', () {
      expect(maxUndoDepth, 256);
      final workspace = openBaseline();
      // 257 edits of cell (0,0), which starts at raw 16. Edit 0 stores 10.0
      // (raw 20); after that the value alternates 11.0 (raw 22), 10.0, ...
      for (var i = 0; i < 257; i++) {
        _applied(
          workspace.editCell(
            table: 'Fuel Map',
            row: 0,
            column: 0,
            value: i.isEven ? 10 : 11,
          ),
        );
      }
      expect(workspace.undoDepth, 256);
      for (var i = 0; i < 256; i++) {
        expect(workspace.undo().outcome, HistoryStepOutcome.applied);
      }
      expect(workspace.undo().outcome, HistoryStepOutcome.nothingToStep);
      // Edit 0 fell out of the history: the cell is back to raw 20, not to
      // the original 16, and the diff still shows it.
      expect(_raw(workspace, 'Fuel Map', 0, 0), 20);
      expect(workspace.diff().differingByteCount, 1);
      expect(workspace.redoDepth, 256);
    });

    test('a second workspace on the same image starts with no history', () {
      final image = baselineImage();
      final first = openBaseline(image: image);
      _applied(first.editCell(table: 'Fuel Map', row: 0, column: 0, value: 9));
      final second = openBaseline(image: image);
      expect(second.canUndo, isFalse);
      expect(second.diff().isEmpty, isTrue);
      expect(_raw(second, 'Fuel Map', 0, 0), 16);
    });
  });

  group('diff', () {
    test('an untouched workspace has no differences', () {
      final diff = openBaseline().diff();
      expect(diff.isEmpty, isTrue);
      expect(diff.differingByteCount, 0);
      expect(diff.intervals, isEmpty);
      expect(diff.unattributed, isEmpty);
      expect(diff.cellChanges, isEmpty);
      expect(diff.changedTables, isEmpty);
    });

    test('each differing run names its table, with per-cell values', () {
      final workspace = openBaseline();
      _applied(
        workspace.editCell(table: 'Fuel Map', row: 1, column: 2, value: 50),
      );
      _applied(
        workspace.editCell(table: 'Rev Limit', row: 0, column: 0, value: 6500),
      );
      final diff = workspace.diff();
      // 0x305: 60 -> 64. Rev Limit 01 18 -> 01 04: only 0x401 differs.
      expect(diff.differingByteCount, 2);
      expect(diff.intervalsTruncated, isFalse);
      expect(
        [for (final run in diff.intervals) run.interval],
        [iv(0x305, 1), iv(0x401, 1)],
      );
      expect(
        [for (final run in diff.intervals) run.tables],
        [
          ['Fuel Map'],
          ['Rev Limit'],
        ],
      );
      expect(diff.unattributed, isEmpty);
      expect(diff.unattributedByteCount, 0);
      expect(diff.changedTables, ['Fuel Map', 'Rev Limit']);
      expect(diff.cellChangesTruncated, isFalse);
      expect(diff.cellChanges, hasLength(2));
      final fuel = diff.cellChanges[0];
      expect(
        [fuel.table, fuel.row, fuel.column, fuel.rawBefore, fuel.rawAfter],
        ['Fuel Map', 1, 2, 96, 100],
      );
      expect([fuel.valueBefore, fuel.valueAfter], [48.0, 50.0]);
      final limit = diff.cellChanges[1];
      expect(
        [limit.table, limit.row, limit.column, limit.rawBefore, limit.rawAfter],
        ['Rev Limit', 0, 0, 280, 260],
      );
      expect([limit.valueBefore, limit.valueAfter], [7000.0, 6500.0]);
    });

    test(
      'a run across two adjacent tables names both and the read-only alias',
      () {
        // An external image can contain edits the workspace itself forbids.
        final workspace = openBaseline();
        final diff = workspace.diffAgainst(
          RomImage.fromBytes(
            bytesWith({
              0x503: [0x7B, 0x05],
            }),
          ),
        );
        expect(diff.intervals, hasLength(1));
        expect(diff.intervals.single.interval, iv(0x503, 2));
        expect(diff.intervals.single.tables, [
          'Boost Target',
          'Boost Trim',
          'Trim Alias',
        ]);
        // 0x504 belongs to the view-only alias and cannot be written through Boost Trim.
        expect(diff.unattributed, [iv(0x504, 1)]);
        expect(diff.changedTables, [
          'Boost Target',
          'Boost Trim',
          'Trim Alias',
        ]);
        final alias = diff.cellChanges.last;
        // Trim Alias scales by 2: raw 0 -> 5 reads 0.0 -> 10.0.
        expect(
          [alias.table, alias.rawBefore, alias.rawAfter],
          ['Trim Alias', 0, 5],
        );
        expect([alias.valueBefore, alias.valueAfter], [0.0, 10.0]);
      },
    );

    test('unattributed stays empty across every kind of operation', () {
      final workspace = openBaseline();
      void check() {
        final diff = workspace.diff();
        expect(diff.unattributed, isEmpty);
        expect(diff.unattributedByteCount, 0);
      }

      for (final (table, row, column, value) in const [
        ('Fuel Map', 0, 0, 1.5),
        ('Fuel Map', 1, 2, 127.5),
        ('Rev Limit', 0, 0, 10000.0),
        ('Boost Target', 0, 0, 655.35),
        ('Unknown Tbl', 0, 0, 255.0),
        ('Div Table', 0, 0, 255.0),
        ('Cks Overlap', 0, 0, 1.0),
      ]) {
        _applied(
          workspace.editCell(
            table: table,
            row: row,
            column: column,
            value: value,
          ),
        );
        check();
      }
      workspace.undo();
      check();
      workspace.undo();
      check();
      workspace.redo();
      check();
    });
  });

  group('checksums', () {
    test('without a layout the status is unknown, not guessed', () {
      final status = openBaseline(withLayout: false).checksumStatus();
      expect(status.state, WorkspaceChecksumState.unknownLayout);
      expect(status.report, isNull);
    });

    test('a layout that does not fit the image', () {
      // One 12-byte entry at 0xFFC would end at 0x1008.
      final status = openBaseline(
        layout: ChecksumTableLayout(
          convention: const TuneforgeChecksumConvention(),
          tableAddress: 0xFFC,
          entryCount: 1,
        ),
      ).checksumStatus();
      expect(status.state, WorkspaceChecksumState.tableOutOfBounds);
      expect(status.report, isNull);
    });

    test('follows the working copy', () {
      final workspace = openBaseline();
      var report = workspace.checksumStatus().report!;
      expect(report.verdict, ChecksumTableVerdict.allActiveEntriesOk);
      expect(
        [for (final entry in report.entries) entry.expectedValue],
        [0x5666D668, 0x5929A492],
      );
      _applied(
        workspace.editCell(table: 'Fuel Map', row: 1, column: 2, value: 50),
      );
      // Word 0x304 goes 50600000 -> 50640000: the sum rises by 0x00040000,
      // so entry 0 needs 5666D668 - 00040000 = 5662D668. Entry 1 does not
      // cover 0x305.
      report = workspace.checksumStatus().report!;
      expect(report.verdict, ChecksumTableVerdict.hasMismatch);
      expect(
        [for (final entry in report.entries) entry.status],
        [ChecksumEntryStatus.mismatch, ChecksumEntryStatus.ok],
      );
      expect(report.entries[0].expectedValue, 0x5662D668);
      expect(report.entries[0].storedValue, 0x5666D668);
    });
  });

  group('export', () {
    test('no edits and no checksum change: byte-identical', () {
      final image = baselineImage();
      final workspace = openBaseline(image: image);
      final exported = _exported(workspace);
      expect(identical(exported.image, image), isTrue);
      expect(exported.image.sha256, _baselineSha);
      expect(exported.image.bytes, baselineBytes());
      expect(exported.report.changedByteCount, 0);
      expect(exported.report.changedIntervals, isEmpty);
      expect(exported.report.tableChanges, isEmpty);
      expect(exported.report.checksumEntriesChanged, isEmpty);
      expect(exported.report.originalSha256, _baselineSha);
      expect(exported.report.exportSha256, _baselineSha);
      expect(exported.checksumsNotUpdated, isFalse);
    });

    test('the manifest records an unverified edited export', () {
      final image = baselineImage();
      final exported = _exported(openBaseline(image: image));
      final manifest = exported.manifest;
      expect(manifest.origin, RomImageOrigin.editedExport);
      expect(manifest.origin.stableId, 'edited_export');
      expect(manifest.parentImageSha256, image.sha256);
      expect(manifest.verification, RomVerification.unverified);
      expect(manifest.imageSha256, exported.image.sha256);
      expect(manifest.imageLength, 0x1000);
      expect(manifest.capturedAt, capturedAt);
      expect(manifest.tool.name, 'telltale-test');
      expect(manifest.coverage, baselineCoverage());
      expect(manifest.isCompleteDeviceReadback, isFalse);
    });

    test('without a manifest the coverage is unknown provenance', () {
      final exported = _exported(
        openBaseline(withManifest: false, withLayout: false),
      );
      expect(exported.manifest.coverage, [
        RomCoverageSegment(
          interval: iv(0, 0x1000),
          kind: RomCoverageKind.unknownProvenance,
        ),
      ]);
    });

    test('coverage is not carried over from a manifest of another file', () {
      final sibling = RomImage.fromBytes(
        bytesWith({
          0x700: const [0x01],
        }),
      );
      final exported = _exported(
        openBaseline(manifest: manifestFor(sibling), withLayout: false),
      );
      expect(
        exported.manifest.coverage.single.kind.stableId,
        'unknown_provenance',
      );
      expect(exported.manifest.coverage.single.interval, iv(0, 0x1000));
    });

    test('the profile reference follows the coverage', () {
      final image = baselineImage();
      final profile = fixtureProfile();
      final reference = RomProfileRef(
        profileId: profile.profileId,
        revision: profile.revision,
        canonicalHash: profile.canonicalHash,
      );
      final carried = _exported(
        openBaseline(
          image: image,
          manifest: manifestFor(image, profile: reference),
        ),
      );
      expect(carried.manifest.profile!.profileId, 'workspace_test_ecu');
      expect(carried.manifest.profile!.revision, 1);
      // A manifest of another file attributes nothing to this one, and the
      // profile handed to the workspace is not written in its place.
      final sibling = RomImage.fromBytes(
        bytesWith({
          0x700: const [0x01],
        }),
      );
      final dropped = _exported(
        openBaseline(
          image: image,
          manifest: manifestFor(sibling, profile: reference),
          withLayout: false,
        ),
      );
      expect(dropped.manifest.profile, isNull);
      expect(
        _exported(openBaseline(manifest: manifestFor(image), withLayout: false))
            .manifest
            .profile,
        isNull,
      );
    });

    test('an edit changes the table byte and the one checksum value', () {
      final image = baselineImage();
      final workspace = openBaseline(image: image);
      _applied(
        workspace.editCell(table: 'Fuel Map', row: 1, column: 2, value: 50),
      );
      final exported = _exported(workspace);
      // Table byte 0x305: 60 -> 64. Entry 0's value at 0xE08 goes from
      // 56 66 D6 68 to 56 62 D6 68 (5666D668 - 00040000, see the checksum
      // group), so only byte 0xE09 differs. Entry 1 sums [0x400, 0x800) and
      // is untouched.
      final expected = bytesWith({
        0x305: const [0x64],
        0xE08: const [0x56, 0x62, 0xD6, 0x68],
      });
      expect(exported.image.bytes, expected);
      expect(exported.image.sha256, _editedSha);
      expect(exported.report.exportSha256, _editedSha);
      expect(exported.report.originalSha256, _baselineSha);
      expect(exported.report.changedIntervals, [iv(0x305, 1), iv(0xE09, 1)]);
      expect(exported.report.changedByteCount, 2);
      expect(exported.report.changedIntervalsTruncated, isFalse);
      expect(
        exported.manifest.coverage
            .where(
              (segment) => segment.kind == RomCoverageKind.unknownProvenance,
            )
            .map((segment) => segment.interval),
        [iv(0, 0x1000)],
      );

      final change = exported.report.checksumEntriesChanged.single;
      expect(change.index, 0);
      expect(change.valueAddress, 0xE08);
      expect(change.oldValue, 0x5666D668);
      expect(change.newValue, 0x5662D668);

      final cell = exported.report.tableChanges.single;
      expect([cell.table, cell.row, cell.column], ['Fuel Map', 1, 2]);
      expect([cell.rawBefore, cell.rawAfter], [96, 100]);

      expect(exported.checksumsNotUpdated, isFalse);
      expect(exported.manifest.parentImageSha256, image.sha256);
      expect(exported.manifest.imageSha256, _editedSha);
      expect(
        verifyChecksumTable(exported.image, baselineLayout()).verdict,
        ChecksumTableVerdict.allActiveEntriesOk,
      );
    });

    test('exporting does not end or alter the session', () {
      final workspace = openBaseline();
      _applied(
        workspace.editCell(table: 'Fuel Map', row: 1, column: 2, value: 50),
      );
      final first = _exported(workspace);
      // The recomputed checksum is in the export, not in the working copy.
      expect(workspace.diff().differingByteCount, 1);
      expect(
        workspace.checksumStatus().report!.verdict,
        ChecksumTableVerdict.hasMismatch,
      );
      expect(workspace.undo().outcome, HistoryStepOutcome.applied);
      final second = _exported(workspace);
      expect(second.image.sha256, workspace.original.sha256);
      expect(first.image.sha256, isNot(workspace.original.sha256));
    });

    test('without a layout the export is flagged checksumsNotUpdated', () {
      final workspace = openBaseline(withLayout: false);
      _applied(
        workspace.editCell(table: 'Fuel Map', row: 1, column: 2, value: 50),
      );
      final exported = _exported(workspace);
      expect(exported.checksumsNotUpdated, isTrue);
      expect(exported.report.checksumEntriesChanged, isEmpty);
      expect(exported.report.changedIntervals, [iv(0x305, 1)]);
      // The checksum table still holds the values of the unedited image.
      expect(
        exported.image.bytes,
        bytesWith({
          0x305: const [0x64],
        }),
      );
      expect(_blockers(exported), [
        'syntheticProfile',
        'provenanceNotDeviceReadback',
        'noChecksumLayout',
      ]);
    });

    test('refused when a checksum entry cannot be computed', () {
      // Entry 1 ends outside this 0x1000-byte image under all three conventions.
      final image = _imageWithEntry1(const [
        0x00,
        0x00,
        0x04,
        0x00,
        0x00,
        0x00,
        0x10,
        0x04,
        0x59,
        0x29,
        0xA4,
        0x92, //
      ]);
      final workspace = openBaseline(image: image);
      // Refused even with nothing edited...
      var refused = _refused(workspace);
      expect(refused.reason, RomExportRefusal.checksumEntryNotComputable);
      expect(refused.checksumEntry!.index, 1);
      expect(
        refused.checksumEntry!.rangeDefect,
        ChecksumRangeDefect.outOfBounds,
      );
      // ...and with an edit: no file leaves with a stale entry 0.
      _applied(
        workspace.editCell(table: 'Fuel Map', row: 1, column: 2, value: 50),
      );
      refused = _refused(workspace);
      expect(refused.reason, RomExportRefusal.checksumEntryNotComputable);
    });

    test('refused when the checksum layout does not fit the image', () {
      final refused = _refused(
        openBaseline(
          layout: ChecksumTableLayout(
            convention: const TuneforgeChecksumConvention(),
            tableAddress: 0xFFC,
            entryCount: 1,
          ),
        ),
      );
      expect(refused.reason, RomExportRefusal.checksumTableOutOfBounds);
      expect(refused.checksumEntry, isNull);
    });

    test('refused when capturedAt is not a zoned instant', () {
      final refused = _refused(openBaseline(), at: '2026-01-02 03:04:05');
      expect(refused.reason, RomExportRefusal.manifestRejected);
      expect(refused.manifestRejection, RomManifestRejection.invalidTimestamp);
    });

    test('refused when a recomputed value would land in a declared fill', () {
      final image = baselineImage();
      final workspace = openBaseline(
        image: image,
        manifest: manifestFor(
          image,
          profile: profileRef(fixtureProfile()),
          coverage: [
            RomCoverageSegment(
              interval: iv(0, 0xE09),
              kind: RomCoverageKind.unknownProvenance,
            ),
            RomCoverageSegment(
              interval: iv(0xE09, 1),
              kind: RomCoverageKind.syntheticFill,
              fillByte: 0x66,
            ),
            RomCoverageSegment(
              interval: iv(0xE0A, 0x1F6),
              kind: RomCoverageKind.unknownProvenance,
            ),
          ],
        ),
      );
      expect(
        workspace.checksumStatus().state,
        WorkspaceChecksumState.destinationConflict,
      );
      _applied(
        workspace.editCell(table: 'Fuel Map', row: 1, column: 2, value: 50),
      );
      expect(_refused(workspace).reason, RomExportRefusal.coverageContradicted);
      expect(workspace.original.bytes[0xE09], 0x66);
    });

    test('a stale checksum in the original prevents export', () {
      final image = RomImage.fromBytes(
        bytesWith({
          0xE0B: const [0x69],
        }),
      );
      final workspace = openBaseline(image: image);
      final refused = _refused(workspace);
      expect(refused.reason, RomExportRefusal.checksumEntryNotComputable);
      expect(refused.checksumEntry!.index, 0);
      expect(refused.checksumEntry!.expectedValue, 0x5666D668);
      expect(workspace.original.bytes[0xE0B], 0x69);
      expect(workspace.diff().isEmpty, isTrue);
    });
  });

  group('flash review eligibility', () {
    test('the synthetic baseline remains ineligible through editing', () {
      final workspace = openBaseline();
      for (final edited in [false, true]) {
        if (edited) {
          _applied(
            workspace.editCell(table: 'Fuel Map', row: 1, column: 2, value: 50),
          );
        }
        final exported = _exported(workspace);
        expect(
          exported.flashEligibility.verdict,
          FlashReviewVerdict.notEligible,
        );
        expect(_blockers(exported), [
          'syntheticProfile',
          'provenanceNotDeviceReadback',
        ]);
      }
    });

    test('unchecked exports retain the compatibility reasons', () {
      final other = RomImage.fromBytes(
        bytesWith({
          0x700: [1],
        }),
      );
      final cases = [
        (openBaseline(withProfile: false, withLayout: false), 'noProfile'),
        (
          openBaseline(
            profile: fixtureProfile(totalSize: 0x2000),
            withLayout: false,
          ),
          'profileGeometryMismatch',
        ),
        (
          openBaseline(withDefinition: false, withLayout: false),
          'noDefinition',
        ),
        (_withRomId('<filesize>8kb</filesize>'), 'definitionSizeMismatch'),
        (
          _withRomId(
            '<internalidaddress>200</internalidaddress><internalidstring>TTSYNTH2</internalidstring>',
          ),
          'definitionIdMismatch',
        ),
        (_withRomId('<filesize>4kb</filesize>'), 'definitionNotCheckable'),
        (openBaseline(withManifest: false, withLayout: false), 'noManifest'),
        (
          openBaseline(manifest: manifestFor(other), withLayout: false),
          'manifestNotValidated',
        ),
      ];
      for (final (workspace, blocker) in cases) {
        final result = _exported(workspace);
        expect(result.flashEligibility.verdict, FlashReviewVerdict.notEligible);
        expect(_blockers(result), containsAll([blocker, 'noChecksumLayout']));
      }
    });

    test(
      'a FastECU slot that checks no image bytes cannot qualify for review',
      () {
        final image = RomImage.fromBytes(
          bytesWith({
            0xE08: [0x5A, 0xA5, 0xA5, 0x5A],
          }),
        );
        final ws = openBaseline(
          image: image,
          layout: ChecksumTableLayout(
            tableAddress: 0xE00,
            entryCount: 2,
            convention: const FastEcuChecksumConvention(offset: 0),
          ),
        );
        expect(ws.checksumStatus().report, isNull);
        expect(_refused(ws).reason, RomExportRefusal.checksumLayoutUnconfirmed);
      },
    );

    test('a disabled checksum slot blocks', () {
      // Entry 1 is the disabled sentinel {0, 0, 5AA5A55A}. The table still
      // verifies (allActiveEntriesOk), but [0x400, 0x800) is now covered by
      // no checksum.
      final image = _imageWithEntry1(const [
        0x00,
        0x00,
        0x00,
        0x00,
        0x00,
        0x00,
        0x00,
        0x00,
        0x5A,
        0xA5,
        0xA5,
        0x5A, //
      ]);
      final workspace = openBaseline(image: image);
      expect(
        workspace.checksumStatus().report!.verdict,
        ChecksumTableVerdict.allActiveEntriesOk,
      );
      expect(_blockers(_exported(workspace)), [
        'syntheticProfile',
        'provenanceNotDeviceReadback',
        'checksumEntriesNotAllOk',
      ]);
    });

    test('reopening fixture metadata cannot establish acquisition', () {
      final image = baselineImage();
      final record = RomBackupManifest.parse(
        manifestFor(image, profile: profileRef(fixtureProfile())).encode(),
      );
      final exported = _exported(openBaseline(image: image, manifest: record));
      expect(_blockers(exported), [
        'syntheticProfile',
        'provenanceNotDeviceReadback',
      ]);
      expect(exported.manifest.byteCountOfKind(RomCoverageKind.readFromEcu), 0);
    });

    test('coverage that is not all read from the ECU blocks', () {
      // One fill, one unread and one unknown segment; nothing edited.
      final exported = _exported(_openMixed());
      expect(_blockers(exported), [
        'syntheticProfile',
        'provenanceNotDeviceReadback',
      ]);
      expect(exported.manifest.byteCountOfKind(RomCoverageKind.readFromEcu), 0);
      expect(exported.manifest.intervalsOfKind(RomCoverageKind.syntheticFill), [
        iv(0x800, 0x100),
      ]);
      expect(exported.manifest.intervalsOfKind(RomCoverageKind.notRead), [
        iv(0x900, 0x100),
      ]);
      expect(
        exported.manifest.byteCountOfKind(RomCoverageKind.unknownProvenance),
        0xE00,
      );
    });

    test('an edited desktop import exports but is not eligible', () {
      final image = baselineImage();
      final workspace = openBaseline(
        image: image,
        manifest: RomBackupManifest.forDesktopImport(
          image: image,
          profile: profileRef(fixtureProfile()),
          tool: fixtureTool(),
          capturedAt: capturedAt,
        ),
      );
      _applied(
        workspace.editCell(table: 'Fuel Map', row: 1, column: 2, value: 50),
      );
      final exported = _exported(workspace);
      // Same bytes as the baseline edit: 0x305 and the checksum value.
      expect(
        exported.image.bytes,
        bytesWith({
          0x305: const [0x64],
          0xE08: const [0x56, 0x62, 0xD6, 0x68],
        }),
      );
      expect(
        exported.manifest.coverage.single.kind.stableId,
        'unknown_provenance',
      );
      expect(exported.flashEligibility.verdict, FlashReviewVerdict.notEligible);
      expect(_blockers(exported), [
        'syntheticProfile',
        'provenanceNotDeviceReadback',
      ]);
    });

    test('a view-only alias blocks the patch before export', () {
      final workspace = openBaseline();
      expect(
        _rejection(
          workspace.editCell(table: 'Boost Trim', row: 0, column: 0, value: 5),
        ),
        CellEditRejection.overlapsNonEditableTable,
      );
      final exported = _exported(workspace);
      expect(exported.report.changedIntervals, isEmpty);
      expect(exported.image.sha256, _baselineSha);
    });

    group('reason table of the pure evaluator', () {
      List<String> blockers({
        ProfileCompatibility profile = ProfileCompatibility.referenceMatches,
        DefinitionCompatibility definition = DefinitionCompatibility.match,
        ManifestCompatibility manifest = ManifestCompatibility.validated,
        bool layout = true,
        bool entriesOk = true,
        int unattributed = 0,
        bool tablesEditable = true,
        bool offlineEditDenied = false,
        bool syntheticProfile = false,
        bool editAncestryUnverified = false,
      }) => [
        for (final blocker in flashReviewBlockers(
          profile: profile,
          definition: definition,
          manifest: manifest,
          offlineEditDenied: offlineEditDenied,
          syntheticProfile: syntheticProfile,
          editAncestryUnverified: editAncestryUnverified,
          checksumLayoutSupplied: layout,
          allChecksumEntriesOk: entriesOk,
          unattributedByteCount: unattributed,
          everyChangedTableEditable: tablesEditable,
        ))
          blocker.name,
      ];

      test(
        'without a wire backend even otherwise qualified inputs stay blocked',
        () {
          expect(blockers(), ['provenanceNotDeviceReadback']);
        },
      );

      test('each additional condition reports its own reason', () {
        expect(blockers(profile: ProfileCompatibility.noProfile), [
          'noProfile',
          'provenanceNotDeviceReadback',
        ]);
        expect(blockers(profile: ProfileCompatibility.lengthMismatch), [
          'profileGeometryMismatch',
          'provenanceNotDeviceReadback',
        ]);
        expect(blockers(profile: ProfileCompatibility.referenceMismatch), [
          'profileReferenceMismatch',
          'provenanceNotDeviceReadback',
        ]);
        expect(blockers(profile: ProfileCompatibility.lengthMatchesGeometry), [
          'profileReferenceMissing',
          'provenanceNotDeviceReadback',
        ]);
        expect(blockers(offlineEditDenied: true), [
          'offlineEditDenied',
          'provenanceNotDeviceReadback',
        ]);
        expect(blockers(syntheticProfile: true), [
          'syntheticProfile',
          'provenanceNotDeviceReadback',
        ]);
        expect(blockers(editAncestryUnverified: true), [
          'provenanceNotDeviceReadback',
          'editAncestryUnverified',
        ]);
        expect(blockers(definition: DefinitionCompatibility.noDefinition), [
          'noDefinition',
          'provenanceNotDeviceReadback',
        ]);
        expect(blockers(definition: DefinitionCompatibility.sizeMismatch), [
          'definitionSizeMismatch',
          'provenanceNotDeviceReadback',
        ]);
        expect(blockers(definition: DefinitionCompatibility.idMismatch), [
          'definitionIdMismatch',
          'provenanceNotDeviceReadback',
        ]);
        expect(blockers(definition: DefinitionCompatibility.notCheckable), [
          'definitionNotCheckable',
          'provenanceNotDeviceReadback',
        ]);
        expect(blockers(manifest: ManifestCompatibility.noManifest), [
          'noManifest',
        ]);
        for (final manifest in const [
          ManifestCompatibility.lengthMismatch,
          ManifestCompatibility.shaMismatch,
          ManifestCompatibility.fillByteMismatch,
        ]) {
          expect(blockers(manifest: manifest), ['manifestNotValidated']);
        }
        expect(blockers(), ['provenanceNotDeviceReadback']);
        // Without a manifest that describes the image there is no coverage
        // to judge; the manifest blocker already says so.
        expect(blockers(manifest: ManifestCompatibility.noManifest), [
          'noManifest',
        ]);
        expect(blockers(manifest: ManifestCompatibility.shaMismatch), [
          'manifestNotValidated',
        ]);
        expect(blockers(layout: false), [
          'provenanceNotDeviceReadback',
          'noChecksumLayout',
        ]);
        // Without a layout there are no entries to be "not ok".
        expect(blockers(layout: false, entriesOk: false), [
          'provenanceNotDeviceReadback',
          'noChecksumLayout',
        ]);
        expect(blockers(entriesOk: false), [
          'provenanceNotDeviceReadback',
          'checksumEntriesNotAllOk',
        ]);
        expect(blockers(unattributed: 1), [
          'provenanceNotDeviceReadback',
          'unattributedBytes',
        ]);
        expect(blockers(tablesEditable: false), [
          'provenanceNotDeviceReadback',
          'changedTableNotEditable',
        ]);
      });

      test('everything wrong at once lists every blocker in order', () {
        expect(
          blockers(
            profile: ProfileCompatibility.noProfile,
            definition: DefinitionCompatibility.idMismatch,
            manifest: ManifestCompatibility.shaMismatch,
            entriesOk: false,
            unattributed: 3,
            tablesEditable: false,
          ),
          [
            'noProfile',
            'definitionIdMismatch',
            'manifestNotValidated',
            'checksumEntriesNotAllOk',
            'unattributedBytes',
            'changedTableNotEditable',
          ],
        );
      });
    });
  });

  group('the original image', () {
    test('bytes and hash survive every operation', () {
      final image = baselineImage();
      final sha = image.sha256;
      expect(sha, _baselineSha);
      final workspace = openBaseline(image: image);
      void check() {
        expect(identical(workspace.original, image), isTrue);
        expect(workspace.original.sha256, sha);
        expect(workspace.original.bytes, baselineBytes());
      }

      _applied(
        workspace.editCell(table: 'Fuel Map', row: 1, column: 2, value: 50),
      );
      check();
      _applied(
        workspace.editCell(table: 'Rev Limit', row: 0, column: 0, value: 6500),
      );
      check();
      _rejection(
        workspace.editCell(table: 'Protected Tbl', row: 0, column: 0, value: 1),
      );
      check();
      workspace.diff();
      workspace.checksumStatus();
      workspace.viewTable('Fuel Map');
      workspace.viewOriginalTable('Fuel Map');
      check();
      final exported = _exported(workspace);
      expect(identical(exported.image, image), isFalse);
      check();
      workspace.undo();
      workspace.undo();
      workspace.redo();
      check();
    });

    test('the bytes it hands out cannot be written through', () {
      final workspace = openBaseline();
      expect(() => workspace.original.bytes[0x305] = 0, throwsUnsupportedError);
      expect(
        () => _exported(workspace).image.bytes[0x305] = 0,
        throwsUnsupportedError,
      );
    });
  });

  test('the public mutators are editCell, undo and redo, and nothing else', () {
    // RomWorkspace has exactly three members that change the working copy,
    // and this test calls each of them. None takes an address or bytes:
    //
    //   editCell({required String table, required int row,
    //             required int column, required double value})
    //   undo()
    //   redo()
    //
    // Everything else on the class is a read (original, manifest,
    // definition, profile, checksumLayout, compatibility, tables, table,
    // tablesByCategory, canUndo, canRedo, undoDepth, redoDepth, viewTable,
    // viewOriginalTable, diff, checksumStatus) or export, which builds a new
    // image and leaves the workspace as it was. If a member that writes by
    // address is ever added, this list and the class doc comment are where
    // it has to be justified.
    final workspace = openBaseline();
    final CellEditResult Function({
      required String table,
      required int row,
      required int column,
      required double value,
    })
    edit = workspace.editCell;
    final HistoryStepResult Function() undo = workspace.undo;
    final HistoryStepResult Function() redo = workspace.redo;
    _applied(edit(table: 'Fuel Map', row: 0, column: 0, value: 9));
    expect(undo().outcome, HistoryStepOutcome.applied);
    expect(redo().outcome, HistoryStepOutcome.applied);
    // 9 / 0.5 = 18 = 0x12 at 0x300, and nothing else.
    expect(workspace.diff().intervals.single.interval, iv(0x300, 1));
  });
}
