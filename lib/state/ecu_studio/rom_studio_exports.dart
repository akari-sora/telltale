/// The files ECU Studio exported into the app's private storage, and the two
/// ways the operator can deal with them: hand one file to the system "save
/// as" dialog, or delete it.
///
/// Without this an export could leave the folder only when the app's data was
/// cleared, and nothing could take it off the phone. A ROM image is the
/// operator's private data, so nothing here hands a file over on its own:
/// each copy is one file, one tap and one choice in the system dialog. The
/// ROM workspace and the logger each list their own folder through it.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ecu_studio/rom/image/rom_backup_manifest.dart';
import '../../ecu_studio/rom/image/rom_image.dart';
import '../artifact_operation_gate.dart';
import 'rom_studio_seams.dart';
import 'rom_studio_workspace.dart';

/// One file in an export folder.
final class EcuStudioExportedFile {
  const EcuStudioExportedFile({
    required this.name,
    required this.length,
    required this.modified,
    this.partner,
  });

  /// Base name, never a path.
  final String name;
  final int length;
  final DateTime modified;

  /// The other file of the export this one belongs to, which a deletion
  /// removes with it; null for an export of one file.
  final String? partner;
}

/// What a folder holds.
final class EcuStudioExportListing {
  const EcuStudioExportListing({
    required this.files,
    required this.total,
    this.withheld = 0,
  });

  /// Newest first, at most [DirectoryEcuStudioExportStore.maxListed].
  final List<EcuStudioExportedFile> files;

  /// Files that could be listed, listed or not.
  final int total;

  /// Items found in the folder that are not offered: a file that is not part
  /// of a complete export this store could check, everything when the check
  /// could not be finished, or what a save's recovery left alone.
  final int withheld;
}

/// What became of the last copy or deletion the operator asked for.
enum EcuStudioExportFileOutcome {
  /// The system dialog took the copy and reported a place; this app could
  /// not read it back there.
  copySaved,

  /// The copy was written where the operator chose and read back unchanged.
  copyReadBack,

  /// No copy was saved, and a document made for it may remain at the chosen
  /// place because it could not be removed or checked.
  copyLeftBehind,

  /// The dialog was closed without choosing a place; nothing was handed over.
  copyCancelled,

  /// The dialog could not be shown or the copy could not be written. The
  /// dialog may already have created the target file.
  copyFailed,

  /// The place chosen in the dialog gave no way to write the file, so no
  /// copy was saved. This is the place refusing, not the operator closing
  /// the dialog.
  copyRefused,

  /// A file of that name is already where the operator chose, possibly the
  /// file the open ROM came from. Nothing was replaced.
  copyExists,

  /// The file could not be read, or is larger than a copy is allowed to be,
  /// so the dialog was not opened.
  unreadable,

  /// The file was removed from the app's storage.
  deleted,

  /// The file and the other file of its export were removed together.
  pairDeleted,

  /// The file no longer holds what its export recorded, so it was not
  /// handed over.
  damaged,

  /// The file could not be removed.
  deleteFailed,

  /// Another recording, export or share holds the app's files.
  busy,

  /// The file is no longer in the folder.
  missing,
}

/// The bytes of a file, or why there are none.
typedef EcuStudioExportRead = ({
  Uint8List? bytes,
  EcuStudioExportFileOutcome? refusal,
});

/// One app-private folder of exports.
abstract interface class EcuStudioExportStore {
  Future<EcuStudioExportListing> list();

  Future<EcuStudioExportRead> read(String name);

  /// [EcuStudioExportFileOutcome.deleted] or why the file stays.
  Future<EcuStudioExportFileOutcome> delete(String name);
}

/// The MIME type the save dialog is given for [name].
String ecuStudioExportMimeType(String name) {
  final lower = name.toLowerCase();
  if (lower.endsWith('.csv')) return 'text/csv';
  if (lower.endsWith('.json')) return 'application/json';
  return 'application/octet-stream';
}

/// An export folder on the file system.
///
/// Reading for a copy and deleting hold the app-wide artifact gate, the way
/// writing an export does, so neither runs while a recording, an export or a
/// share owns the app's files. Only regular files directly in the folder are
/// listed, read or deleted; a link is never followed, neither as the file
/// nor as the folder or the folder above it, which the app owns: through a
/// linked folder a delete would reach someone else's file.
///
/// A file whose export still has a file in the folder's staging folder
/// ([romStudioExportStagingFolder]) is part of an export that is not
/// finished, so it is neither listed, read nor deleted; when that staging
/// folder is too large to check, no file is.
///
/// With [romPairs] the folder holds ROM exports, each an image and its
/// manifest, and the staging folder is not consulted: only a complete pair
/// is offered. A pair is listed, and a file of it read for a copy, only when
/// its manifest parses and its image is the file the manifest describes in
/// every byte (`validateAgainst`); a copy hands out the very buffers that
/// were checked. Deleting either file removes both. A lone file, a pair that does not fit, and what a save's
/// recovery left alone in the staging folder are not offered, only counted.
/// Deleting resolves the name again: a file another program put there under
/// that name since the listing is what goes, which is the deletion the
/// operator confirmed by name.
final class DirectoryEcuStudioExportStore implements EcuStudioExportStore {
  DirectoryEcuStudioExportStore({
    required this.directory,
    required this.gate,
    required this.ownerId,
    this.romPairs = false,
  });

  final Future<Directory> Function() directory;
  final ArtifactOperationGate gate;

  /// Names this store when it holds the artifact gate.
  final String ownerId;

  /// The folder holds ROM exports as image and manifest pairs.
  final bool romPairs;

  /// Most files the listing returns.
  static const int maxListed = 200;

  /// Most folder entries looked at; the rest is not listed.
  static const int maxScanned = 10000;

  /// Largest file handed to the dialog. An export is far smaller: a ROM
  /// image is capped at 8 MiB and a log by its sample buffer.
  static const int maxCopyBytes = 32 * 1024 * 1024;

  static bool _plainName(String name) =>
      name.isNotEmpty &&
      name != '.' &&
      name != '..' &&
      !name.contains('/') &&
      !name.contains(r'\') &&
      !name.contains('\u0000');

  /// Most staged files looked at to tell unfinished exports apart.
  static const int maxStaged = 256;

  static Future<FileSystemEntityType> _typeOf(String path) =>
      FileSystemEntity.type(path, followLinks: false);

  /// The folder, when it and the folder above it are plain folders; null
  /// when the folder does not exist. Throws when either is anything else.
  Future<Directory?> _verifiedFolder() async {
    final folder = await directory();
    final type = await _typeOf(folder.path);
    if (type == FileSystemEntityType.notFound) return null;
    if (type != FileSystemEntityType.directory ||
        await _typeOf(folder.parent.path) != FileSystemEntityType.directory) {
      throw const FileSystemException('export folder is not a plain folder');
    }
    return folder;
  }

  /// The part of [name] that an export's files share: the name without
  /// `.manifest.json` or its last extension.
  static String _exportStem(String name) {
    const manifest = '.manifest.json';
    if (name.endsWith(manifest)) {
      return name.substring(0, name.length - manifest.length);
    }
    final dot = name.lastIndexOf('.');
    return dot > 0 ? name.substring(0, dot) : name;
  }

  /// Stems of the exports that still have a file in the staging folder;
  /// null when the staging folder holds more than [maxStaged] files, so that
  /// no file can be told finished.
  static Future<Set<String>?> _unfinished(Directory folder) async {
    final staging = '${folder.path}/$romStudioExportStagingFolder';
    if (await _typeOf(staging) != FileSystemEntityType.directory) {
      return const {};
    }
    final stems = <String>{};
    var looked = 0;
    await for (final work in Directory(staging).list(followLinks: false)) {
      if (work is! Directory) continue;
      await for (final entity in work.list(followLinks: false)) {
        if (++looked > maxStaged) return null;
        if (entity is File) {
          stems.add(
            _exportStem(entity.path.split(Platform.pathSeparator).last),
          );
        }
      }
    }
    return stems;
  }

  /// Most staging items the ROM listing looks at to count the ones a save's
  /// recovery left alone.
  static const int maxStagingItems = 64;

  /// Staging items that are not a save this app recorded: what recovery
  /// leaves alone. At most [maxStagingItems] + 1.
  static Future<int> _leftAlone(Directory folder) async {
    final staging = '${folder.path}/$romStudioExportStagingFolder';
    if (await _typeOf(staging) != FileSystemEntityType.directory) return 0;
    var count = 0;
    var looked = 0;
    await for (final entity in Directory(staging).list(followLinks: false)) {
      if (++looked > maxStagingItems) return count + 1;
      if (entity is Directory && await romStudioIsRecordedSave(entity)) {
        continue;
      }
      count++;
    }
    return count;
  }

  /// Whether [image] and its manifest in a folder form a pair this store
  /// offers (see [_checkedPair]). Remembered per name, size and time of both
  /// files, so a listing reads a pair again only when either file changed.
  final Map<String, bool> _checkedPairs = {};

  static String? _manifestOf(String image) => image.endsWith('.bin')
      ? '${image.substring(0, image.length - 4)}.manifest.json'
      : null;

  static String? _imageOf(String manifest) {
    const suffix = '.manifest.json';
    return manifest.endsWith(suffix)
        ? '${manifest.substring(0, manifest.length - suffix.length)}.bin'
        : null;
  }

  /// Both files of a pair, each read once, when the manifest is one the
  /// engine accepts and the image is the file it describes
  /// ([RomBackupManifest.validateAgainst]: its length, its SHA-256 and every
  /// fill byte it states). Null otherwise. The reads are bounded by the
  /// manifest cap and by the image length the manifest records, which the
  /// manifest itself keeps within [RomImage.maxLength].
  static Future<({Uint8List image, Uint8List manifest})?> _checkedPair(
    String imagePath,
    String manifestPath,
  ) async {
    try {
      final manifestBytes = await ecuStudioReadAtMost(
        File(manifestPath).openRead(),
        RomBackupManifest.maxJsonLength,
      );
      final manifest = RomBackupManifest.parse(utf8.decode(manifestBytes));
      final imageBytes = await ecuStudioReadAtMost(
        File(imagePath).openRead(),
        manifest.imageLength,
      );
      manifest.validateAgainst(RomImage.fromBytes(imageBytes));
      return (image: imageBytes, manifest: manifestBytes);
    } on Object {
      return null;
    }
  }

  Future<bool> _pairFits(
    Directory folder,
    String image,
    FileStat imageStat,
    FileStat manifestStat,
  ) async {
    final key =
        '$image|${imageStat.size}|${imageStat.modified.microsecondsSinceEpoch}'
        '|${manifestStat.size}|${manifestStat.modified.microsecondsSinceEpoch}';
    final known = _checkedPairs[key];
    if (known != null) return known;
    final fits =
        await _checkedPair(
          '${folder.path}/$image',
          '${folder.path}/${_manifestOf(image)}',
        ) !=
        null;
    if (_checkedPairs.length > 4 * maxListed) _checkedPairs.clear();
    _checkedPairs[key] = fits;
    return fits;
  }

  /// The image and manifest paths of the pair [name] belongs to, when both
  /// are regular files in the verified folder.
  Future<(String, String)?> _pairOf(String name) async {
    if (!_plainName(name)) return null;
    final Directory? folder;
    try {
      folder = await _verifiedFolder();
    } on FileSystemException {
      return null;
    }
    if (folder == null) return null;
    final image = _imageOf(name) ?? (_manifestOf(name) == null ? null : name);
    final manifest = image == null ? null : _manifestOf(image);
    if (image == null || manifest == null) return null;
    final imagePath = '${folder.path}/$image';
    final manifestPath = '${folder.path}/$manifest';
    if (await _typeOf(imagePath) != FileSystemEntityType.file ||
        await _typeOf(manifestPath) != FileSystemEntityType.file) {
      return null;
    }
    return (imagePath, manifestPath);
  }

  Future<String?> _regularFile(String name) async {
    if (!_plainName(name)) return null;
    final Directory? folder;
    try {
      folder = await _verifiedFolder();
    } on FileSystemException {
      return null;
    }
    if (folder == null) return null;
    final path = '${folder.path}/$name';
    if (await _typeOf(path) != FileSystemEntityType.file) return null;
    final unfinished = await _unfinished(folder);
    if (unfinished == null || unfinished.contains(_exportStem(name))) {
      return null;
    }
    return path;
  }

  @override
  Future<EcuStudioExportListing> list() async {
    final folder = await _verifiedFolder();
    if (folder == null) {
      return const EcuStudioExportListing(files: [], total: 0);
    }
    final unfinished = romPairs ? const <String>{} : await _unfinished(folder);
    final stats = <String, FileStat>{};
    var scanned = 0;
    var cut = false;
    await for (final entity in folder.list(followLinks: false)) {
      if (++scanned > maxScanned) {
        cut = true;
        break;
      }
      if (entity is! File) continue;
      final name = entity.path.split(Platform.pathSeparator).last;
      if (!_plainName(name)) continue;
      final stat = await entity.stat();
      if (stat.type != FileSystemEntityType.file) continue;
      stats[name] = stat;
    }
    final found = <EcuStudioExportedFile>[];
    if (romPairs) {
      for (final MapEntry(key: image, value: imageStat) in stats.entries) {
        final manifest = _manifestOf(image);
        final manifestStat = manifest == null ? null : stats[manifest];
        if (manifest == null || manifestStat == null) continue;
        if (!await _pairFits(folder, image, imageStat, manifestStat)) continue;
        found
          ..add(
            EcuStudioExportedFile(
              name: image,
              length: imageStat.size,
              modified: imageStat.modified,
              partner: manifest,
            ),
          )
          ..add(
            EcuStudioExportedFile(
              name: manifest,
              length: manifestStat.size,
              modified: manifestStat.modified,
              partner: image,
            ),
          );
      }
    } else if (unfinished != null) {
      for (final MapEntry(key: name, value: stat) in stats.entries) {
        if (unfinished.contains(_exportStem(name))) continue;
        found.add(
          EcuStudioExportedFile(
            name: name,
            length: stat.size,
            modified: stat.modified,
          ),
        );
      }
    }
    found.sort((a, b) {
      final byTime = b.modified.compareTo(a.modified);
      return byTime != 0 ? byTime : a.name.compareTo(b.name);
    });
    var withheld = stats.length - found.length + (cut ? 1 : 0);
    if (romPairs) withheld += await _leftAlone(folder);
    return EcuStudioExportListing(
      files: List.unmodifiable(found.take(maxListed)),
      total: found.length,
      withheld: withheld,
    );
  }

  @override
  Future<EcuStudioExportRead> read(String name) async {
    final token = gate
        .tryAcquire('$ownerId-copy', ArtifactOperation.export)
        .token;
    if (token == null) {
      return (bytes: null, refusal: EcuStudioExportFileOutcome.busy);
    }
    try {
      if (romPairs) return await _readFromPair(name);
      final path = await _regularFile(name);
      if (path == null) {
        return (bytes: null, refusal: EcuStudioExportFileOutcome.missing);
      }
      final file = File(path);
      if (await file.length() > maxCopyBytes) {
        return (bytes: null, refusal: EcuStudioExportFileOutcome.unreadable);
      }
      // The read itself is bounded: the file may have grown since its length
      // was taken, and the cap must hold for what is buffered.
      final bytes = await ecuStudioReadAtMost(file.openRead(), maxCopyBytes);
      return (bytes: bytes, refusal: null);
    } on Object {
      return (bytes: null, refusal: EcuStudioExportFileOutcome.unreadable);
    } finally {
      gate.release(token);
    }
  }

  /// [name]'s bytes when its pair checks out ([_checkedPair]): exactly the
  /// buffer that was checked, never a second read of the file.
  Future<EcuStudioExportRead> _readFromPair(String name) async {
    final pair = await _pairOf(name);
    if (pair == null) {
      return (bytes: null, refusal: EcuStudioExportFileOutcome.missing);
    }
    final (imagePath, manifestPath) = pair;
    final checked = await _checkedPair(imagePath, manifestPath);
    if (checked == null) {
      return (bytes: null, refusal: EcuStudioExportFileOutcome.damaged);
    }
    return (
      bytes: _imageOf(name) == null ? checked.image : checked.manifest,
      refusal: null,
    );
  }

  @override
  Future<EcuStudioExportFileOutcome> delete(String name) async {
    final token = gate
        .tryAcquire('$ownerId-delete', ArtifactOperation.delete)
        .token;
    if (token == null) return EcuStudioExportFileOutcome.busy;
    try {
      if (romPairs) {
        final pair = await _pairOf(name);
        if (pair == null) return EcuStudioExportFileOutcome.missing;
        final (imagePath, manifestPath) = pair;
        // The manifest first: what an interrupted deletion leaves is a lone
        // image, which is not offered as an export.
        await File(manifestPath).delete();
        await File(imagePath).delete();
        return EcuStudioExportFileOutcome.pairDeleted;
      }
      final path = await _regularFile(name);
      if (path == null) return EcuStudioExportFileOutcome.missing;
      await File(path).delete();
      return EcuStudioExportFileOutcome.deleted;
    } on Object {
      return EcuStudioExportFileOutcome.deleteFailed;
    } finally {
      gate.release(token);
    }
  }
}

/// The listing of one export folder and the last action's outcome.
final class EcuStudioExportFiles {
  const EcuStudioExportFiles({
    this.files = const [],
    this.total = 0,
    this.withheld = 0,
    this.listFailed = false,
    this.working = false,
    this.subject,
    this.outcome,
  });

  final List<EcuStudioExportedFile> files;
  final int total;

  /// See [EcuStudioExportListing.withheld].
  final int withheld;

  /// The folder could not be read; [files] is then empty, not "no files".
  final bool listFailed;

  /// A copy or a deletion is running.
  final bool working;

  /// The file [outcome] is about.
  final String? subject;
  final EcuStudioExportFileOutcome? outcome;

  bool contains(String name) => files.any((file) => file.name == name);
}

/// Lists one export folder and runs the copy and delete actions on it. The
/// providers below build one per folder.
///
/// Each action holds ECU Studio access while it runs (see
/// [EcuStudioAccessHold]): switching ECU Studio off in Settings stops it
/// before it writes or deletes anything more.
final class EcuStudioExportFilesController
    extends AsyncNotifier<EcuStudioExportFiles> {
  EcuStudioExportFilesController(this._storeOf, {this.requireAccess = false});

  /// The folder, read inside [build] so its dependencies re-list it.
  final EcuStudioExportStore Function(Ref ref) _storeOf;
  late EcuStudioExportStore _store;

  /// ECU Studio must be on for an action to start at all. Either way an
  /// action stops once access is withdrawn while it runs.
  final bool requireAccess;

  @override
  Future<EcuStudioExportFiles> build() {
    _store = _storeOf(ref);
    return _list(null, null);
  }

  Future<EcuStudioExportFiles> _list(
    String? subject,
    EcuStudioExportFileOutcome? outcome,
  ) async {
    try {
      final listing = await _store.list();
      return EcuStudioExportFiles(
        files: listing.files,
        total: listing.total,
        withheld: listing.withheld,
        subject: subject,
        outcome: outcome,
      );
    } on Object {
      // Caught here, not left to the provider, so a failed listing is a
      // state the panel names instead of an error Riverpod retries.
      return EcuStudioExportFiles(
        listFailed: true,
        subject: subject,
        outcome: outcome,
      );
    }
  }

  /// Lists the folder again, keeping the last outcome.
  Future<void> refresh() async {
    final current = state.value;
    if (current == null || current.working) return;
    final next = await _list(current.subject, current.outcome);
    if (ref.mounted) state = AsyncData(next);
  }

  /// Hands a copy of [name] to the system "save as" dialog.
  Future<void> saveCopy(String name) async {
    final hold = EcuStudioAccessHold.take(ref, requireAccess: requireAccess);
    if (hold == null) return;
    try {
      if (!_begin(name)) return;
      final read = await _store.read(name);
      if (!ref.mounted) return;
      final bytes = read.bytes;
      EcuStudioExportFileOutcome outcome;
      if (bytes == null) {
        outcome = read.refusal ?? EcuStudioExportFileOutcome.unreadable;
      } else {
        try {
          final result = await ref
              .read(ecuStudioFileSaverProvider)
              .saveCopy(
                fileName: name,
                bytes: bytes,
                mimeType: ecuStudioExportMimeType(name),
                allowed: hold.live,
              );
          outcome = switch (result) {
            EcuStudioCopyResult.saved => EcuStudioExportFileOutcome.copySaved,
            EcuStudioCopyResult.readBack =>
              EcuStudioExportFileOutcome.copyReadBack,
            EcuStudioCopyResult.cancelled =>
              EcuStudioExportFileOutcome.copyCancelled,
            EcuStudioCopyResult.refused =>
              EcuStudioExportFileOutcome.copyRefused,
            EcuStudioCopyResult.exists => EcuStudioExportFileOutcome.copyExists,
            EcuStudioCopyResult.failed => EcuStudioExportFileOutcome.copyFailed,
            EcuStudioCopyResult.leftBehind =>
              EcuStudioExportFileOutcome.copyLeftBehind,
          };
        } on Object {
          outcome = EcuStudioExportFileOutcome.copyFailed;
        }
      }
      await _finish(name, outcome);
    } finally {
      hold.release();
    }
  }

  /// Removes [name] from the app's storage, with the other file of its
  /// export where there is one. The screen asks first.
  Future<void> delete(String name) async {
    final hold = EcuStudioAccessHold.take(ref, requireAccess: requireAccess);
    if (hold == null) return;
    try {
      if (!_begin(name)) return;
      if (!hold.live()) {
        // Switched off since the question was asked: nothing is deleted.
        if (ref.mounted) state = AsyncData(await _list(null, null));
        return;
      }
      await _finish(name, await _store.delete(name));
    } finally {
      hold.release();
    }
  }

  bool _begin(String name) {
    final current = state.value;
    if (current == null || current.working || !ref.mounted) return false;
    state = AsyncData(
      EcuStudioExportFiles(
        files: current.files,
        total: current.total,
        withheld: current.withheld,
        listFailed: current.listFailed,
        working: true,
        subject: name,
      ),
    );
    return true;
  }

  Future<void> _finish(String name, EcuStudioExportFileOutcome outcome) async {
    if (!ref.mounted) return;
    final next = await _list(name, outcome);
    if (ref.mounted) state = AsyncData(next);
  }
}

/// The ROM workspace's export folder: image and manifest pairs.
final romStudioExportStoreProvider = Provider<EcuStudioExportStore>((ref) {
  final documents = ref.watch(romStudioDocumentsDirectoryProvider);
  return DirectoryEcuStudioExportStore(
    directory: () async =>
        Directory('${(await documents()).path}/$romStudioExportFolder'),
    gate: ref.watch(artifactOperationGateProvider),
    ownerId: 'ecu-studio-rom-files',
    romPairs: true,
  );
});

/// The ROM workspace's exported files. Listed again after every save.
final romStudioExportFilesProvider =
    AsyncNotifierProvider.autoDispose<
      EcuStudioExportFilesController,
      EcuStudioExportFiles
    >(
      () => EcuStudioExportFilesController((ref) {
        ref.watch(romStudioWorkspaceProvider.select((state) => state.lastSave));
        return ref.watch(romStudioExportStoreProvider);
      }, requireAccess: true),
      // A failed listing is already a state; nothing is retried behind the
      // operator's back.
      retry: (_, _) => null,
    );
