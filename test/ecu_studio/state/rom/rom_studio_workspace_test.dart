import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_backup_manifest.dart';
import 'package:torque_obd/ecu_studio/rom/workspace/rom_workspace.dart';
import 'package:torque_obd/state/artifact_operation_gate.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_seams.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_workspace.dart';

import 'support/rom_studio_harness.dart';

// Expected values are worked by hand from the workspace fixture (layout in
// test/ecu_studio/rom/workspace/support/workspace_fixtures.dart):
// Fuel Map is uint8 at 0x300, 3 columns x 2 rows, scaled x*0.5, stored
// back as floor(v/0.5 + 0.5). Row 1, column 2 is cell 1*3+2 = 5, at 0x305,
// raw 0x60 = 96 -> 48.0. Entering 47.3 stores floor(94.6 + 0.5) = 95 -> 47.5.

void main() {
  late RomHarness h;

  setUp(() => h = RomHarness());
  tearDown(() => h.dispose());

  test('nothing is open before a file is', () {
    expect(h.workspace.isOpen, isFalse);
    expect(h.workspace.hasChanges, isFalse);
    expect(h.workspaceController.viewTable('Fuel Map'), isNull);
  });

  test('an image without definition or profile lists nothing', () async {
    await h.openImage();
    final compatibility = h.workspace.compatibility!;
    expect(compatibility.definition, DefinitionCompatibility.noDefinition);
    expect(compatibility.profile, ProfileCompatibility.noProfile);
    expect(compatibility.manifest, ManifestCompatibility.noManifest);
    expect(h.workspace.tableCount, 0);
  });

  test('tier counts follow the engine and the profile statement', () async {
    await h.ready();
    final workspace = h.workspace;
    expect(workspace.compatibility!.definition, DefinitionCompatibility.match);
    expect(
      workspace.compatibility!.profile,
      ProfileCompatibility.lengthMatchesGeometry,
    );
    expect(workspace.tableCount, 23);
    expect(workspace.tierCounts, {
      TableAccessTier.editable: 9,
      TableAccessTier.viewOnly: 9,
      TableAccessTier.unavailable: 5,
    });
    expect(workspace.editBlocks, isEmpty);
    expect(h.workspaceController.table('No Inverse')!.access.reasons, [
      TableAccessReason.scalingHasNoInverse,
    ]);
  });

  test('without a profile every resolvable table is view only', () async {
    await h.openImage();
    await h.importDefinition();
    expect(h.workspace.tierCounts[TableAccessTier.editable], 0);
    expect(h.workspaceController.table('Fuel Map')!.access.reasons, [
      TableAccessReason.noProfile,
    ]);
  });

  test('an edit reports the rounded stored value and marks the cell', () async {
    await h.ready();
    final revision = h.workspace.revision;
    h.workspaceController.editCell(
      table: 'Fuel Map',
      row: 1,
      column: 2,
      value: 47.3,
    );
    final applied = h.workspace.feedback!.edit! as CellEditApplied;
    expect(applied.rawBefore, 96);
    expect(applied.valueBefore, 48.0);
    expect(applied.rawStored, 95);
    expect(applied.valueStored, 47.5);
    expect(applied.requestedValue, 47.3);
    expect(applied.bytes.start, 0x305);
    expect(h.workspace.revision, greaterThan(revision));
    expect(h.workspace.changedCellsOf('Fuel Map'), {(1, 2)});
    expect(h.workspace.diff!.differingByteCount, 1);
    expect(h.workspace.diff!.changedTables, ['Fuel Map']);
    expect(h.workspace.canUndo, isTrue);
    final view = h.workspaceController.viewTable('Fuel Map')!.table!;
    expect(view.cellAt(2, 1).value, 47.5);
    // The opened file keeps its byte.
    expect(h.workspaceController.originalBytes(0x305, 1), [0x60]);
  });

  test('undo and redo move one step each and say so', () async {
    await h.ready();
    h.workspaceController.editCell(
      table: 'Fuel Map',
      row: 1,
      column: 2,
      value: 47.3,
    );
    h.workspaceController.undo();
    expect(h.workspace.feedback!.history!.outcome, HistoryStepOutcome.applied);
    expect(h.workspace.hasChanges, isFalse);
    expect(h.workspace.canUndo, isFalse);
    expect(h.workspace.canRedo, isTrue);
    h.workspaceController.redo();
    expect(h.workspace.changedCellsOf('Fuel Map'), {(1, 2)});
    h.workspaceController.redo();
    expect(
      h.workspace.feedback!.history!.outcome,
      HistoryStepOutcome.nothingToStep,
    );
  });

  test('typed rejections leave the working copy alone', () async {
    await h.ready();
    h.workspaceController.editCell(
      table: 'Rev Limit',
      row: 0,
      column: 0,
      value: 20000,
    );
    expect(
      (h.workspace.feedback!.edit! as CellEditRejected).reason,
      CellEditRejection.outOfDeclaredRange,
    );
    h.workspaceController.editCell(
      table: 'No Inverse',
      row: 0,
      column: 0,
      value: 4,
    );
    expect(
      (h.workspace.feedback!.edit! as CellEditRejected).reason,
      CellEditRejection.tableNotEditable,
    );
    h.workspaceController.editCell(
      table: 'Fuel Map',
      row: 0,
      column: 0,
      value: double.nan,
    );
    expect(
      (h.workspace.feedback!.edit! as CellEditRejected).reason,
      CellEditRejection.nonFinite,
    );
    expect(h.workspace.hasChanges, isFalse);
  });

  group('the offline-edit rule of the chosen profile', () {
    test('a profile without the grant turns editing off', () async {
      final registry = registryOf([profileJson(offlineEdit: false)]);
      h.dispose();
      h = RomHarness(registry: registry);
      await h.ready();
      expect(h.workspace.editBlocks, [
        RomStudioEditBlock.profileDoesNotGrantOfflineEdit,
      ]);
      h.workspaceController.editCell(
        table: 'Fuel Map',
        row: 0,
        column: 0,
        value: 9,
      );
      expect(h.workspace.feedback!.blocks, [
        RomStudioEditBlock.profileDoesNotGrantOfflineEdit,
      ]);
      expect(h.workspace.hasChanges, isFalse);
    });

    test('a revoked profile is blocked as revoked and not current', () {
      final registry = registryOf([profileJson(revoked: true)]);
      expect(romStudioEditBlocks(registry.revokedProfiles.single, registry), [
        RomStudioEditBlock.profileRevoked,
        RomStudioEditBlock.profileNotCurrent,
      ]);
    });

    test('a profile judged without its registry is not current', () {
      final registry = registryOf([profileJson()]);
      expect(romStudioEditBlocks(registry.matchableProfiles.single, null), [
        RomStudioEditBlock.profileNotCurrent,
      ]);
      expect(
        romStudioEditBlocks(registry.matchableProfiles.single, registry),
        isEmpty,
      );
      expect(romStudioEditBlocks(null, registry), isEmpty);
    });
  });

  test('changing an input reopens the workspace without the edits', () async {
    await h.ready();
    h.workspaceController.editCell(
      table: 'Fuel Map',
      row: 1,
      column: 2,
      value: 47.3,
    );
    h.imageController.chooseProfile(null);
    expect(h.workspace.hasChanges, isFalse);
    expect(h.workspace.canUndo, isFalse);
  });

  group('export', () {
    Future<RomExported> editAndPrepare() async {
      await h.ready();
      h.workspaceController.editCell(
        table: 'Fuel Map',
        row: 1,
        column: 2,
        value: 47.3,
      );
      return h.workspaceController.prepareExport()! as RomExported;
    }

    test(
      'an imported file is never eligible, and the reasons say why',
      () async {
        final exported = await editAndPrepare();
        expect(exported.checksumsNotUpdated, isTrue);
        expect(
          exported.flashEligibility.verdict,
          FlashReviewVerdict.notEligible,
        );
        // The harness profile grants every operation at the synthetic tier,
        // there is no manifest, and the fixture definition declares no
        // checksum table. Declaration order of FlashReviewBlocker.
        expect(exported.flashEligibility.blockers, [
          FlashReviewBlocker.syntheticProfile,
          FlashReviewBlocker.noManifest,
          FlashReviewBlocker.noChecksumLayout,
        ]);
        expect(exported.report.changedByteCount, 1);
        expect(exported.report.tableChanges, hasLength(1));
      },
    );

    test('what is written is the shown export, as new files', () async {
      final exported = await editAndPrepare();
      await h.workspaceController.save(exported);
      final sink = h.sink as FakeExportSink;
      final save = sink.saves.single;
      expect(
        save.baseName,
        'stock-edited-${exported.report.exportSha256.substring(0, 8)}',
      );
      final expected = baselineBytes()..[0x305] = 95;
      expect(save.imageBytes, expected);
      expect(save.sourceId, '/storage/roms/stock.bin');
      final manifest = RomBackupManifest.parse(save.manifestJson);
      expect(manifest.origin, RomImageOrigin.editedExport);
      expect(manifest.parentImageSha256, baselineImage().sha256);
      expect(manifest.capturedAt, '2026-12-02T10:15:30Z');
      expect(h.workspace.lastSave, isA<RomStudioSaved>());
      expect(h.workspace.saving, isFalse);
    });

    test('a refused target is reported and nothing is claimed', () async {
      (h.sink as FakeExportSink).result = const RomStudioSaveFailed(
        RomStudioSaveFailure.targetIsSource,
      );
      final exported = await editAndPrepare();
      await h.workspaceController.save(exported);
      final result = h.workspace.lastSave! as RomStudioSaveFailed;
      expect(result.failure, RomStudioSaveFailure.targetIsSource);
    });
  });

  group('the active registry', () {
    // The fixture definition plus its `Checksum Fix` declaration (two 12-byte
    // entries at 0xE00). The engine binds a checksum layout only from such a
    // declaration, the chosen profile and the registry that profile came from.
    Future<void> openWithChecksumDeclaration() async {
      await h.openImage();
      await h.importDefinition(
        bytes: definitionBytes(tables: fixtureTables + fixtureChecksumTable),
      );
    }

    test('a checked export recomputes the declared checksum', () async {
      await openWithChecksumDeclaration();
      h.chooseProfile();
      expect(
        h.workspaceController.checksumStatus()!.state,
        WorkspaceChecksumState.reported,
      );
      h.workspaceController.editCell(
        table: 'Fuel Map',
        row: 1,
        column: 2,
        value: 47.3,
      );
      final exported = h.workspaceController.prepareExport()! as RomExported;
      expect(exported.checksumsNotUpdated, isFalse);
      // Worked by hand from the fixture header: entry 0 sums [0x200, 0x400)
      // to 043ECEF2. The edit turns the word at 0x304 from 50600000 into
      // 505F0000, so the sum becomes 043DCEF2 and the value
      // 5AA5A55A - 043DCEF2 = 5667D668. Entry 1 sums [0x400, 0x800), which
      // the edit does not touch, and keeps 5929A492.
      final bytes = exported.image.toBytes();
      expect(bytes.sublist(0xE08, 0xE0C), [0x56, 0x67, 0xD6, 0x68]);
      expect(bytes.sublist(0xE14, 0xE18), [0x59, 0x29, 0xA4, 0x92]);
      expect(bytes[0x305], 95);
      expect(exported.report.checksumEntriesChanged, hasLength(1));
      expect(exported.flashEligibility.blockers, [
        FlashReviewBlocker.syntheticProfile,
        FlashReviewBlocker.noManifest,
      ]);
    });

    test('a profile stated without its registry refuses export', () async {
      await openWithChecksumDeclaration();
      h.imageController.chooseProfile(h.registry.matchableProfiles.single);
      expect(
        h.workspaceController.checksumStatus()!.state,
        WorkspaceChecksumState.layoutUnconfirmed,
      );
      expect(
        h.workspaceController.table('Fuel Map')!.access.reasons,
        contains(TableAccessReason.offlineEditDenied),
      );
      final refused =
          h.workspaceController.prepareExport()! as RomExportRefused;
      expect(refused.reason, RomExportRefusal.checksumLayoutUnconfirmed);
    });
  });

  group('edit ancestry', () {
    // First generation: the fixture image with a manifest that validates and
    // names no profile, one edit, saved.
    Future<RomExported> saveFirstGeneration() async {
      await h.openImage();
      h.picker.willReturn(
        pickedFile(
          'stock.manifest.json',
          utf8.encode(manifestFor(baselineImage()).encode()),
        ),
      );
      await h.imageController.openManifest();
      await h.importDefinition();
      h.chooseProfile();
      h.workspaceController.editCell(
        table: 'Fuel Map',
        row: 1,
        column: 2,
        value: 47.3,
      );
      final first = h.workspaceController.prepareExport()! as RomExported;
      await h.workspaceController.save(first);
      return first;
    }

    // Row 0, column 0 of Fuel Map is raw 0x10 = 16 -> 8.0; 9 stores 18.
    RomExported editAgainAndPrepare() {
      h.workspaceController.editCell(
        table: 'Fuel Map',
        row: 0,
        column: 0,
        value: 9,
      );
      return h.workspaceController.prepareExport()! as RomExported;
    }

    // Worked from the engine's rules for every generation below: a validated
    // manifest that names no profile, the synthetic harness profile, a
    // validated manifest (never device proof), no checksum declaration.
    const common = [
      FlashReviewBlocker.profileReferenceMissing,
      FlashReviewBlocker.syntheticProfile,
      FlashReviewBlocker.provenanceNotDeviceReadback,
      FlashReviewBlocker.noChecksumLayout,
    ];

    test('the saved export is kept only beside a successful save', () async {
      final first = await saveFirstGeneration();
      expect(first.flashEligibility.blockers, common);
      expect(h.workspace.lastSave, isA<RomStudioSaved>());
      expect(h.workspace.savedExport, same(first));
      // Any later change of the working copy drops it.
      h.workspaceController.undo();
      expect(h.workspace.savedExport, isNull);
    });

    test('a failed save keeps nothing to continue from', () async {
      (h.sink as FakeExportSink).result = const RomStudioSaveFailed(
        RomStudioSaveFailure.storageFailure,
      );
      await saveFirstGeneration();
      expect(h.workspace.savedExport, isNull);
      h.workspaceController.continueFromSavedExport();
      expect(h.image.sourceExport, isNull);
      expect(h.image.fileName, 'stock.bin');
    });

    test('an export continued in this session keeps its ancestry', () async {
      final first = await saveFirstGeneration();
      final profile = h.image.profile;
      h.workspaceController.continueFromSavedExport();
      expect(h.image.image, same(first.image));
      expect(h.image.manifest, same(first.manifest));
      expect(h.image.sourceExport, same(first));
      expect(
        h.image.fileName,
        'stock-edited-${first.report.exportSha256.substring(0, 8)}.bin',
      );
      expect(h.image.profile, same(profile));
      expect(
        h.workspace.compatibility!.manifest,
        ManifestCompatibility.validated,
      );
      expect(h.workspace.hasChanges, isFalse);
      expect(h.workspace.savedExport, isNull);

      final second = editAgainAndPrepare();
      // No editAncestryUnverified: the issued record ties this export to the
      // first one, whose blockers it also carries.
      expect(second.flashEligibility.blockers, common);
      expect(second.parentManifest, same(first.manifest));
      expect(second.manifest.parentImageSha256, first.report.exportSha256);
      expect(second.image.toBytes().sublist(0x300, 0x306), [
        0x12,
        0x20,
        0x30,
        0x40,
        0x50,
        0x5F,
      ]);
    });

    test('opening the saved files again does not restore the record', () async {
      final first = await saveFirstGeneration();
      await h.openImage(bytes: first.image.toBytes());
      h.picker.willReturn(
        pickedFile('m.json', utf8.encode(first.manifest.encode())),
      );
      await h.imageController.openManifest();
      h.chooseProfile();
      expect(h.image.sourceExport, isNull);
      expect(
        h.workspace.compatibility!.manifest,
        ManifestCompatibility.validated,
      );
      final second = editAgainAndPrepare();
      expect(second.flashEligibility.blockers, [
        FlashReviewBlocker.profileReferenceMissing,
        FlashReviewBlocker.syntheticProfile,
        FlashReviewBlocker.provenanceNotDeviceReadback,
        FlashReviewBlocker.editAncestryUnverified,
        FlashReviewBlocker.noChecksumLayout,
      ]);
      expect(second.flashEligibility.verdict, FlashReviewVerdict.notEligible);
    });

    test(
      'a continued export of an original without manifest stays untraced',
      () async {
        // h.ready() opens the image with no manifest, so the first export has
        // no validated parent the engine could trace back to.
        await h.ready();
        h.workspaceController.editCell(
          table: 'Fuel Map',
          row: 1,
          column: 2,
          value: 47.3,
        );
        final first = h.workspaceController.prepareExport()! as RomExported;
        expect(first.parentManifest, isNull);
        await h.workspaceController.save(first);
        h.workspaceController.continueFromSavedExport();
        expect(h.image.sourceExport, same(first));
        // Blockers of the first export (synthetic profile, no manifest, no
        // checksum layout) are carried; this one adds the validated-manifest
        // reference and provenance blockers and the untraced edit.
        expect(editAgainAndPrepare().flashEligibility.blockers, [
          FlashReviewBlocker.profileReferenceMissing,
          FlashReviewBlocker.syntheticProfile,
          FlashReviewBlocker.noManifest,
          FlashReviewBlocker.provenanceNotDeviceReadback,
          FlashReviewBlocker.editAncestryUnverified,
          FlashReviewBlocker.noChecksumLayout,
        ]);
      },
    );

    test(
      'a manifest picked from a file replaces the continued record',
      () async {
        final first = await saveFirstGeneration();
        h.workspaceController.continueFromSavedExport();
        expect(h.image.sourceExport, same(first));
        // The same text, read back from a file.
        h.picker.willReturn(
          pickedFile('m.json', utf8.encode(first.manifest.encode())),
        );
        await h.imageController.openManifest();
        expect(h.image.sourceExport, isNull);
        expect(
          editAgainAndPrepare().flashEligibility.blockers,
          contains(FlashReviewBlocker.editAncestryUnverified),
        );
      },
    );

    test('removing the manifest of a continued export drops the record', () async {
      final first = await saveFirstGeneration();
      h.workspaceController.continueFromSavedExport();
      expect(h.image.sourceExport, same(first));
      h.imageController.removeManifest();
      expect(h.image.image, same(first.image));
      expect(h.image.manifest, isNull);
      expect(h.image.sourceExport, isNull);
      // Kept, the record would hand its manifest back to the workspace
      // (`manifest ??= sourceExport?.manifest`) after the operator removed it.
      expect(
        h.workspace.compatibility!.manifest,
        ManifestCompatibility.noManifest,
      );
    });
  });

  group('the documents export sink', () {
    late Directory root;
    late ArtifactOperationGate gate;
    late DocumentsRomStudioExportSink sink;

    setUp(() {
      root = Directory.systemTemp.createTempSync('rom_export_test');
      gate = ArtifactOperationGate();
      sink = DocumentsRomStudioExportSink(
        documentsDirectory: () async => root,
        gate: gate,
      );
    });
    tearDown(() => root.deleteSync(recursive: true));

    Future<RomStudioSaveResult> save(String? sourceId) => sink.save(
      baseName: 'stock-edited-0123abcd',
      imageBytes: Uint8List.fromList([1, 2, 3]),
      manifestJson: '{"m":1}',
      sourceId: sourceId,
    );

    test('writes the image and the manifest as two new files', () async {
      final first = await save('/elsewhere/stock.bin') as RomStudioSaved;
      expect(
        first.imageLocation,
        'ecu_studio/exports/stock-edited-0123abcd.bin',
      );
      expect(
        first.manifestLocation,
        'ecu_studio/exports/stock-edited-0123abcd.manifest.json',
      );
      expect(File('${root.path}/${first.imageLocation}').readAsBytesSync(), [
        1,
        2,
        3,
      ]);
      expect(
        File('${root.path}/${first.manifestLocation}').readAsStringSync(),
        '{"m":1}',
      );
      // A second export never replaces the first.
      final second = await save(null) as RomStudioSaved;
      expect(
        second.imageLocation,
        'ecu_studio/exports/stock-edited-0123abcd-1.bin',
      );
      expect(File('${root.path}/${first.imageLocation}').readAsBytesSync(), [
        1,
        2,
        3,
      ]);
    });

    test('never targets the file the image was opened from', () async {
      final source = File(
        '${root.path}/ecu_studio/exports/stock-edited-0123abcd.bin',
      )..createSync(recursive: true);
      source.writeAsBytesSync([9, 9]);
      final result = await save(source.path) as RomStudioSaveFailed;
      expect(result.failure, RomStudioSaveFailure.targetIsSource);
      expect(source.readAsBytesSync(), [9, 9]);
      expect(
        File(
          '${root.path}/ecu_studio/exports/stock-edited-0123abcd.manifest.json',
        ).existsSync(),
        isFalse,
      );
    });

    test(
      'holds the app-wide artifact gate and refuses while it is taken',
      () async {
        final other = gate.tryAcquire('someone-else', ArtifactOperation.export);
        final busy = await save(null) as RomStudioSaveFailed;
        expect(busy.failure, RomStudioSaveFailure.artifactBusy);
        gate.release(other.token!);
        expect(await save(null), isA<RomStudioSaved>());
        expect(gate.snapshot.ownerId, isNull);
      },
    );

    test('a storage failure leaves nothing behind', () async {
      // A plain file where the export folder would go.
      File('${root.path}/not-a-dir').writeAsStringSync('x');
      final blocked = DocumentsRomStudioExportSink(
        documentsDirectory: () async => Directory('${root.path}/not-a-dir'),
        gate: gate,
      );
      final result = await blocked.save(
        baseName: 'x',
        imageBytes: Uint8List(1),
        manifestJson: '{}',
        sourceId: null,
      );
      expect(
        (result as RomStudioSaveFailed).failure,
        RomStudioSaveFailure.storageFailure,
      );
      expect(
        utf8.decode(File('${root.path}/not-a-dir').readAsBytesSync()),
        'x',
      );
    });
  });
}
