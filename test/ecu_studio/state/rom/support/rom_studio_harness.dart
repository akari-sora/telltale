/// Fakes and fixtures for the ROM workspace state and screen tests.
///
/// Everything is synthetic: the image, the definition XML and the manifest
/// come from the workspace fixtures (hand-written for those tests), and the
/// profiles below are built here. No byte comes from a real ROM.
library;

import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_profile.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_profile_registry.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_backup_manifest.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_access.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_compare.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_definition.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_exports.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_image.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_seams.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_workspace.dart';

import '../../../rom/workspace/support/workspace_fixtures.dart';

export '../../../rom/workspace/support/workspace_fixtures.dart';

/// One answer of the fake file dialog.
typedef PickAnswer = Object? Function();

/// How often each file the fake dialog made was discarded.
final Expando<List<int>> _discards = Expando('discards');

/// How often [file]'s platform copy was discarded; the controllers must do
/// it at least once on every path.
int discardCount(RomStudioPickedFile file) => _discards[file]?.single ?? 0;

RomStudioPickedFile _tracked({
  required String name,
  required int? length,
  required Future<Uint8List> Function(int maxBytes) read,
  String? sourceId,
}) {
  final count = [0];
  final file = RomStudioPickedFile(
    name: name,
    length: length,
    read: read,
    discard: () async => count[0]++,
    sourceId: sourceId,
  );
  _discards[file] = count;
  return file;
}

/// A file the fake dialog hands out. [declaredLength] is what the platform
/// claims before the read; null when it does not know.
RomStudioPickedFile pickedFile(
  String name,
  List<int> bytes, {
  int? declaredLength,
  bool knownLength = true,
  String? sourceId,
}) => _tracked(
  name: name,
  length: knownLength ? declaredLength ?? bytes.length : null,
  // Like the system picker: more than the reader's limit is refused, not
  // handed over.
  read: (maxBytes) async {
    if (bytes.length > maxBytes) throw EcuStudioReadLimitExceeded(maxBytes);
    return Uint8List.fromList(bytes);
  },
  sourceId: sourceId,
);

/// A file whose read fails. With [declaredLength] above a limit it proves
/// the controller refused the file without reading it.
RomStudioPickedFile unreadableFile(String name, {int? declaredLength}) =>
    _tracked(
      name: name,
      length: declaredLength,
      read: (_) async => throw StateError('read must not happen'),
    );

/// The system file dialog, answered from a queue.
class FakeRomPicker implements RomStudioFilePicker {
  final Queue<PickAnswer> answers = Queue();
  final List<RomStudioPickKind> asked = [];

  /// Every file the dialog returned to a controller.
  final List<RomStudioPickedFile> handedOut = [];

  void willReturn(RomStudioPickedFile? file) => answers.add(() => file);
  void willReturnMany(List<RomStudioPickedFile> files) =>
      answers.add(() => files);
  void willThrow() => answers.add(() => throw StateError('dialog failed'));

  /// Names of handed-out files whose platform copy was never discarded.
  List<String> get undiscarded => [
    for (final file in handedOut)
      if (discardCount(file) == 0) file.name,
  ];

  Object? _next(RomStudioPickKind kind) {
    asked.add(kind);
    if (answers.isEmpty) throw StateError('unexpected file dialog');
    final answer = answers.removeFirst()();
    if (answer is RomStudioPickedFile) handedOut.add(answer);
    if (answer is List<RomStudioPickedFile>) handedOut.addAll(answer);
    return answer;
  }

  @override
  Future<RomStudioPickedFile?> pickOne(RomStudioPickKind kind) async =>
      _next(kind) as RomStudioPickedFile?;

  @override
  Future<List<RomStudioPickedFile>> pickMany(RomStudioPickKind kind) async =>
      _next(kind)! as List<RomStudioPickedFile>;
}

/// An export folder held in memory, so widget tests need no file system.
class FakeExportStore implements EcuStudioExportStore {
  /// File name to content, oldest first.
  final Map<String, Uint8List> files = {};

  /// File name to the other file of its export, for files added in pairs.
  final Map<String, String> partners = {};

  /// When set, every action answers with it instead of touching [files].
  EcuStudioExportFileOutcome? refuseWith;
  bool failListing = false;

  /// What the listing reports as not offered.
  int withheld = 0;
  final List<String> deleted = [];

  void add(String name, List<int> bytes) =>
      files[name] = Uint8List.fromList(bytes);

  /// Adds an image and its manifest as one export, as the ROM folder lists
  /// them.
  void addPair(String stem, List<int> image, List<int> manifest) {
    add('$stem.bin', image);
    add('$stem.manifest.json', manifest);
    partners['$stem.bin'] = '$stem.manifest.json';
    partners['$stem.manifest.json'] = '$stem.bin';
  }

  @override
  Future<EcuStudioExportListing> list() async {
    if (failListing) throw const FileSystemException('listing failed');
    final names = files.keys.toList().reversed.toList();
    return EcuStudioExportListing(
      files: [
        for (final (index, name) in names.indexed)
          EcuStudioExportedFile(
            name: name,
            length: files[name]!.length,
            modified: DateTime.utc(
              2026,
              12,
              3,
              12,
            ).subtract(Duration(minutes: index)),
            partner: partners[name],
          ),
      ],
      total: names.length,
      withheld: withheld,
    );
  }

  @override
  Future<EcuStudioExportRead> read(String name) async {
    final refusal = refuseWith;
    if (refusal != null) return (bytes: null, refusal: refusal);
    final bytes = files[name];
    return bytes == null
        ? (bytes: null, refusal: EcuStudioExportFileOutcome.missing)
        : (bytes: bytes, refusal: null);
  }

  @override
  Future<EcuStudioExportFileOutcome> delete(String name) async {
    final refusal = refuseWith;
    if (refusal != null) return refusal;
    if (files.remove(name) == null) return EcuStudioExportFileOutcome.missing;
    deleted.add(name);
    final partner = partners.remove(name);
    if (partner == null) return EcuStudioExportFileOutcome.deleted;
    partners.remove(partner);
    files.remove(partner);
    deleted.add(partner);
    return EcuStudioExportFileOutcome.pairDeleted;
  }
}

/// The system "save as" dialog: records what it was handed and answers
/// [result] when set, else [answer] (true saved, false dismissed), or throws
/// when [fails]. [whileOpen] runs while the dialog is open; what the copy's
/// `allowed` answers after it is recorded in [allowedAfterwards].
class FakeFileSaver implements EcuStudioFileSaver {
  bool answer = true;
  bool fails = false;
  EcuStudioCopyResult? result;
  Future<void> Function()? whileOpen;
  final List<bool> allowedAfterwards = [];
  final List<({String fileName, Uint8List bytes, String mimeType})> saved = [];

  @override
  Future<EcuStudioCopyResult> saveCopy({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    bool Function() allowed = ecuStudioAlwaysAllowed,
  }) async {
    saved.add((fileName: fileName, bytes: bytes, mimeType: mimeType));
    await whileOpen?.call();
    allowedAfterwards.add(allowed());
    if (fails) throw StateError('dialog failed');
    return result ??
        (answer ? EcuStudioCopyResult.saved : EcuStudioCopyResult.cancelled);
  }
}

/// Records exports instead of writing files. With a [store], a successful
/// save adds both files to it, as the documents sink adds them to the folder.
class FakeExportSink implements RomStudioExportSink {
  FakeExportSink([this.result]);

  RomStudioSaveResult? result;
  FakeExportStore? store;
  final List<
    ({
      String baseName,
      Uint8List imageBytes,
      String manifestJson,
      String? sourceId,
    })
  >
  saves = [];

  /// What `allowed` answered when each save ran, after [whileSaving].
  final List<bool> allowedAfterwards = [];
  Future<void> Function()? whileSaving;

  @override
  Future<RomStudioSaveResult> save({
    required String baseName,
    required Uint8List imageBytes,
    required String manifestJson,
    required String? sourceId,
    bool Function() allowed = ecuStudioAlwaysAllowed,
  }) async {
    await whileSaving?.call();
    allowedAfterwards.add(allowed());
    saves.add((
      baseName: baseName,
      imageBytes: imageBytes,
      manifestJson: manifestJson,
      sourceId: sourceId,
    ));
    final answer =
        result ??
        RomStudioSaved(
          imageLocation: '$romStudioExportFolder/$baseName.bin',
          manifestLocation: '$romStudioExportFolder/$baseName.manifest.json',
        );
    if (answer is RomStudioSaved) {
      store?.addPair(baseName, imageBytes, utf8.encode(manifestJson));
    }
    return answer;
  }
}

/// Runs the task on the calling isolate, so tests stay synchronous.
Future<R> inlineRunner<R>(R Function() task) async => task();

/// The fixture definition XML (RomRaider format, id `TTWS1`) as file bytes.
List<int> definitionBytes({String romId = matchingRomId, String? tables}) =>
    utf8.encode(
      '<roms><rom><romid><xmlid>TTWS1</xmlid>$romId</romid>'
      '${tables ?? fixtureTables}</rom></roms>',
    );

/// A profile document shaped like the workspace fixture's, sealed with the
/// engine's canonical hash. [offlineEdit] false leaves the grant out.
String profileJson({
  String profileId = 'workspace_test_ecu',
  int totalSize = imageLength,
  bool offlineEdit = true,
  bool revoked = false,
}) {
  Map<String, Object?> region(int start, int length, String kind) => {
    'interval': {'start': start, 'length': length},
    'kind': kind,
  };
  final document = <String, Object?>{
    'profile_id': profileId,
    'schema_version': 1,
    'revision': 1,
    'display': {
      'label_key': 'ecu_studio.profile.$profileId',
      'family_label_key': 'ecu_studio.family.test',
    },
    'family': 'test_family',
    'hardware': {
      'mcu': 'SYNTH-MCU-1',
      'part_numbers': ['SYNTH-PN-0001'],
    },
    'rom_geometry': {
      'total_size': totalSize,
      'regions': [
        region(0x000, 0x100, 'protected'),
        region(0x100, 0x100, 'unreadable_over_obd'),
        region(0x200, 0xC00, 'calibration_and_code'),
        region(0xE00, totalSize - 0xE00, 'checksum_table'),
      ],
    },
    'addressing': {
      'bus': 'can_11bit_500k',
      'request_id': '7E2',
      'response_id': '7EA',
    },
    'applicability': {
      'markets': ['synthetic_market'],
      'model_years': [2000],
      'transmissions': ['manual'],
    },
    'calibration_ids': ['SYNTHCAL00000001'],
    'operations': {
      for (final operation in [
        'generic_obd_read',
        'enhanced_logging',
        'rom_backup',
        if (offlineEdit) 'offline_edit',
        'bench_program',
        'live_program',
      ])
        operation: {
          'qualification': 'syntheticFixture',
          'evidence': <Object?>[],
        },
    },
    'sources': <Object?>[],
    'supersedes': null,
    'is_revoked': revoked,
  };
  return jsonEncode({
    ...document,
    'canonical_hash': EcuProfile.computeCanonicalHash(document),
  });
}

/// A registry holding one profile per document.
EcuProfileRegistry registryOf(List<String> documents) =>
    EcuProfileRegistry.fromJsonStrings(documents);

/// Settings has ECU Studio switched on, as the app requires before any ROM
/// route opens. A test switches it off through the notifier; the write
/// below stands in for the preference store.
class _SwitchedOnAccess extends EcuStudioAccess {
  @override
  bool build() => true;
}

/// The ROM workspace controllers over fakes for every seam.
class RomHarness {
  RomHarness({
    EcuProfileRegistry? registry,
    RomStudioExportSink? sink,
    EcuStudioExportStore? store,
    bool inlineBackground = true,
    // The production picker over a fake platform, in place of [picker].
    RomStudioFilePicker? filePicker,
    List<Override> extraOverrides = const [],
  }) : registry = registry ?? registryOf([profileJson()]),
       sink = sink ?? FakeExportSink() {
    final fakeSink = this.sink;
    if (fakeSink is FakeExportSink) fakeSink.store ??= exportStore;
    container = ProviderContainer(
      overrides: [
        ecuStudioAccessProvider.overrideWith(_SwitchedOnAccess.new),
        ecuStudioAccessPersistenceProvider.overrideWithValue((_) async => true),
        romStudioFilePickerProvider.overrideWithValue(filePicker ?? picker),
        romStudioExportSinkProvider.overrideWithValue(this.sink),
        // The in-memory folder unless a test brings a real one.
        romStudioExportStoreProvider.overrideWithValue(store ?? exportStore),
        ecuStudioFileSaverProvider.overrideWithValue(saver),
        romStudioClockProvider.overrideWithValue(
          () => DateTime.utc(2026, 12, 2, 10, 15, 30),
        ),
        romStudioToolInfoProvider.overrideWithValue(
          RomToolInfo(name: 'telltale-test', version: '0'),
        ),
        if (inlineBackground)
          romStudioBackgroundRunnerProvider.overrideWithValue(inlineRunner),
        romStudioProfileLoaderProvider.overrideWithValue(
          () async => this.registry,
        ),
        ...extraOverrides,
      ],
    );
    // The providers are auto-disposed; the screen keeps them alive, and so
    // does this.
    container
      ..listen(romStudioImageProvider, (_, _) {})
      ..listen(romStudioDefinitionProvider, (_, _) {})
      ..listen(romStudioWorkspaceProvider, (_, _) {})
      ..listen(romStudioCompareProvider, (_, _) {})
      ..listen(romStudioProfilesProvider, (_, _) {});
  }

  final FakeRomPicker picker = FakeRomPicker();
  final FakeExportStore exportStore = FakeExportStore();
  final FakeFileSaver saver = FakeFileSaver();
  final EcuProfileRegistry registry;
  final RomStudioExportSink sink;
  late final ProviderContainer container;

  RomStudioImageState get image => container.read(romStudioImageProvider);
  RomStudioDefinitionState get definition =>
      container.read(romStudioDefinitionProvider);
  RomStudioWorkspaceState get workspace =>
      container.read(romStudioWorkspaceProvider);
  RomStudioCompareState get compare => container.read(romStudioCompareProvider);

  RomStudioImageController get imageController =>
      container.read(romStudioImageProvider.notifier);
  RomStudioDefinitionController get definitionController =>
      container.read(romStudioDefinitionProvider.notifier);
  RomStudioWorkspaceController get workspaceController =>
      container.read(romStudioWorkspaceProvider.notifier);
  RomStudioCompareController get compareController =>
      container.read(romStudioCompareProvider.notifier);

  /// Opens [bytes] (the fixture image by default) as `stock.bin`.
  Future<void> openImage({List<int>? bytes, String? sourceId}) async {
    picker.willReturn(
      pickedFile(
        'stock.bin',
        bytes ?? baselineBytes(),
        sourceId: sourceId ?? '/storage/roms/stock.bin',
      ),
    );
    await imageController.openImage();
  }

  /// Imports the fixture definition file.
  Future<void> importDefinition({List<int>? bytes}) async {
    picker.willReturnMany([
      pickedFile('fixture.xml', bytes ?? definitionBytes()),
    ]);
    await definitionController.importFiles();
  }

  /// States the registry's single profile.
  void chooseProfile() => imageController.chooseProfile(
    registry.matchableProfiles.single,
    registry: registry,
  );

  /// Image, matching definition and a granting profile: tables editable.
  Future<void> ready() async {
    await openImage();
    await importDefinition();
    chooseProfile();
  }

  /// Turns ECU Studio off, as the Settings switch does.
  Future<void> switchStudioOff() =>
      container.read(ecuStudioAccessProvider.notifier).setEnabled(false);

  /// Disposes the providers, then fails the test when a controller left the
  /// platform's copy of a picked file behind on any path.
  void dispose() {
    container.dispose();
    expect(
      picker.undiscarded,
      isEmpty,
      reason: 'a picked file whose temporary copy was never discarded',
    );
  }
}
