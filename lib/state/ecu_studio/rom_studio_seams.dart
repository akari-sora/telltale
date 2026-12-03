/// Seams of the offline ROM workspace: file picking, the export target, the
/// clock, background work and the bundled ECU profiles. The removal of the
/// picker's copies and the system "save as" dialog are shared with the
/// logger, which picks and exports files the same way.
///
/// Every one is a provider so a test replaces it. Nothing here logs or
/// reports: a file system error text carries a path, so failures leave this
/// file as an enum value only.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../ecu_studio/core/content_hash.dart';
import '../../ecu_studio/flash/simulation/journal_directory_sync.dart'
    show syncJournalDirectory;
import '../../ecu_studio/identity/ecu_profile_registry.dart';
import '../../ecu_studio/rom/image/rom_backup_manifest.dart';
import '../../ecu_studio/rom/image/rom_image.dart';
import '../artifact_operation_gate.dart';
import 'ecu_studio_access.dart';

/// What the operator is asked to pick; it only selects the dialog filter.
enum RomStudioPickKind { romImage, manifest, definition }

/// A failure that is not an engine verdict about the content.
enum RomStudioFileFailure {
  /// The system file dialog could not be shown or returned an error.
  pickerFailed,

  /// The chosen file could not be read.
  readFailed,

  /// Two chosen definition files carry the same file name.
  duplicateFileName,

  /// The system could not hand over every chosen file. Nothing of the pick
  /// is used: a definition set missing one file is a different set.
  pickIncomplete,

  /// The bytes read differ in number from the size the system stated for
  /// the file: the read was cut short or the file changed while it was read.
  lengthMismatch,
}

/// A read stopped because the source held more than its limit.
final class EcuStudioReadLimitExceeded implements Exception {
  const EcuStudioReadLimitExceeded(this.limit);

  /// Most bytes the reader would take.
  final int limit;
}

/// Reads [source] into one buffer and stops at the first chunk that would
/// take it past [maxBytes]. The limit binds the read itself: a size the
/// platform states, understates or does not know never decides how much is
/// buffered.
Future<Uint8List> ecuStudioReadAtMost(
  Stream<List<int>> source,
  int maxBytes,
) async {
  final chunks = <List<int>>[];
  var length = 0;
  await for (final chunk in source) {
    if (chunk.length > maxBytes - length) {
      throw EcuStudioReadLimitExceeded(maxBytes);
    }
    chunks.add(chunk);
    length += chunk.length;
  }
  final bytes = Uint8List(length);
  var offset = 0;
  for (final chunk in chunks) {
    bytes.setRange(offset, offset + chunk.length, chunk);
    offset += chunk.length;
  }
  return bytes;
}

/// A file the operator chose.
final class RomStudioPickedFile {
  const RomStudioPickedFile({
    required this.name,
    required this.length,
    required this.read,
    required this.discard,
    this.sourceId,
  });

  /// Base name only. Never a path.
  final String name;

  /// Size in bytes when the platform knows it without reading the file.
  final int? length;

  /// Reads the bytes once, at most the given number of them; more throws
  /// [EcuStudioReadLimitExceeded] without buffering the rest. On Android the
  /// copy the picker returned is removed as soon as the read ends, whether
  /// it succeeded or not.
  final Future<Uint8List> Function(int maxBytes) read;

  /// Removes the copy the picker returned for this file, read or not; safe
  /// to call more than once. A controller calls it on every path once it is
  /// done with the file, because on Android the picker copies each pick into
  /// the app's cache and never removes it, so a file refused unread would
  /// otherwise stay there. See [FilePickerCopyRemover] for what is removed.
  final Future<void> Function() discard;

  /// Where the file came from, as an opaque string. It is compared with an
  /// export target and never shown, logged or put in a key.
  final String? sourceId;
}

/// Calls [RomStudioPickedFile.discard] of every file and never throws: a copy
/// that cannot be removed must not turn a finished pick into a failure.
Future<void> romStudioDiscardAll(Iterable<RomStudioPickedFile> files) async {
  for (final file in files) {
    try {
      await file.discard();
    } on Object {
      // The remover already fails quietly; a fake may not.
    }
  }
}

/// A pick the platform answered without every file the operator chose.
final class EcuStudioPickIncomplete implements Exception {
  const EcuStudioPickIncomplete();
}

/// Removes the copies file_picker makes of picked files, and of those only
/// the ones a pick returned.
///
/// On Android, file_picker 12 copies every pick into
/// `<cache>/file_picker/<time>/<name>` before the app sees it and never
/// removes it (`FileUtils.openFileStream`). Its `clearTemporaryFiles()`
/// empties that folder for every feature of the app at once, so it is not
/// used. This removes exactly one returned path, and only after checking that
/// it lies inside [copyRoot]: elsewhere a picker may return the operator's
/// own file, which must never be deleted. Nothing else is removed: not the
/// per-pick folder, and not what a pick that failed or dropped a member left
/// behind, because nothing proves which pick wrote it. The system clears the
/// cache folder.
final class FilePickerCopyRemover {
  const FilePickerCopyRemover(this.copyRoot, {this.flat = false});

  /// The folder the platform's picker copies into; null where picks are not
  /// this app's copies to remove.
  final Future<Directory?> Function() copyRoot;

  /// The copies sit directly in [copyRoot], a folder shared with everything
  /// else using temporary files, instead of a folder per pick:
  /// file_picker_darwin copies each iOS pick to
  /// `NSTemporaryDirectory()/<name>` and first removes whatever has that name
  /// (`IOSFilePickerHandler`). The file at a returned path may therefore
  /// belong to a later pick by the time this one is done with it, so such
  /// copies are never removed here; the system clears that folder.
  final bool flat;

  /// Most entries of [copyRoot] that [guardPick] looks at. Above that a pick
  /// counts as incomplete rather than unchecked.
  static const int maxListedEntries = 4096;

  static final String _separator = Platform.pathSeparator;

  Future<String?> _root() async {
    final root = await copyRoot();
    if (root == null || !await root.exists()) return null;
    return root.resolveSymbolicLinks();
  }

  /// Removes [path] when it is a regular file inside a per-pick folder of
  /// [copyRoot]. Never throws: a copy that stays is the lesser failure, the
  /// pick itself worked.
  Future<void> remove(String? path) async {
    if (flat || path == null || path.isEmpty) return;
    try {
      final root = await _root();
      if (root == null) return;
      final file = File(path);
      final name = file.path.split(_separator).last;
      if (name.isEmpty || name == '.' || name == '..') return;
      // The folder is resolved, not compared as written, so `..` or a link
      // cannot carry the check outside the copy folder.
      final folder = await file.parent.resolveSymbolicLinks();
      if (!folder.startsWith('$root$_separator')) return;
      final target = '$folder$_separator$name';
      if (await FileSystemEntity.type(target, followLinks: false) ==
          FileSystemEntityType.file) {
        await File(target).delete();
      }
    } on Object {
      // See the method comment: nothing more can be done here.
    }
  }

  /// Runs [pick]. A pick that throws returned nothing, so nothing is removed
  /// for it: whatever it had copied is left to the system.
  ///
  /// With [handedOver], which names the copies the answer carries, a pick
  /// that did not throw is checked: android_file_picker 1.0.1 answers with
  /// the members it could copy, leaves a member that failed half written in
  /// its folder and says nothing (`FileUtils.openFileStream` returns null,
  /// `addFile` skips it). A folder that appeared while the pick ran and holds
  /// a file the answer does not name, or nothing, shows such a member. The
  /// copies the answer named are then removed and [EcuStudioPickIncomplete]
  /// thrown, so a subset is never taken for the whole; what the answer did
  /// not name stays.
  Future<T> guardPick<T>(
    Future<T> Function() pick, {
    Iterable<String?> Function(T picked)? handedOver,
  }) async {
    if (flat || handedOver == null) return pick();
    final before = await _entries();
    final picked = await pick();
    if (before != null && await _strayCopies(before, handedOver(picked))) {
      for (final path in handedOver(picked)) {
        await remove(path);
      }
      throw const EcuStudioPickIncomplete();
    }
    return picked;
  }

  /// Paths directly inside [copyRoot]; empty when it does not exist yet, null
  /// when it cannot be listed within [maxListedEntries].
  Future<Set<String>?> _entries() async {
    try {
      final base = await copyRoot();
      if (base == null) return null;
      final root = await _root();
      if (root == null) return <String>{};
      final names = <String>{};
      await for (final entity in Directory(root).list(followLinks: false)) {
        names.add(entity.path);
        if (names.length > maxListedEntries) return null;
      }
      return names;
    } on Object {
      return null;
    }
  }

  static Future<String> _resolved(String path) async {
    try {
      return await File(path).resolveSymbolicLinks();
    } on FileSystemException {
      return File(path).absolute.path;
    }
  }

  /// Whether a folder made during the pick holds a file the answer does not
  /// name, or nothing. Fails closed: what cannot be accounted for counts as
  /// a stray copy. It only reads; nothing it finds is removed.
  Future<bool> _strayCopies(
    Set<String> before,
    Iterable<String?> handedOver,
  ) async {
    try {
      final root = await _root();
      if (root == null) return false;
      final named = <String>{
        for (final path in handedOver)
          if (path != null && path.isNotEmpty) await _resolved(path),
      };
      var looked = 0;
      await for (final entity in Directory(root).list(followLinks: false)) {
        if (before.contains(entity.path)) continue;
        if (++looked > maxListedEntries) return true;
        if (entity is! Directory) return true;
        var held = 0;
        await for (final inner in entity.list(
          recursive: true,
          followLinks: false,
        )) {
          if (++looked > maxListedEntries) return true;
          if (inner is Directory) continue;
          held++;
          if (!named.contains(await _resolved(inner.path))) return true;
        }
        if (held == 0) return true;
      }
      return false;
    } on Object {
      return true;
    }
  }
}

/// The folder file_picker copies Android picks into.
Future<Directory?> _androidPickerCopyRoot() async {
  if (!Platform.isAndroid) return null;
  final cache = await getTemporaryDirectory();
  return Directory('${cache.path}/file_picker');
}

/// The folder file_picker_darwin copies iOS picks into,
/// `NSTemporaryDirectory()`; Dart's system temporary folder is that folder
/// in an iOS app (both read `TMPDIR`).
Future<Directory?> _iosPickerCopyRoot() async =>
    Platform.isIOS ? Directory.systemTemp : null;

/// Shared by every ECU Studio pick: the ROM workspace and the logger. On a
/// desktop the picked path is the operator's own file, and on iOS the copy
/// may already be another pick's, so nothing is removed there.
final ecuStudioPickerCopyRemoverProvider = Provider<FilePickerCopyRemover>(
  (ref) => Platform.isIOS
      ? const FilePickerCopyRemover(_iosPickerCopyRoot, flat: true)
      : const FilePickerCopyRemover(_androidPickerCopyRoot),
);

abstract interface class RomStudioFilePicker {
  /// Null when the operator dismissed the dialog.
  Future<RomStudioPickedFile?> pickOne(RomStudioPickKind kind);

  /// Empty when the operator dismissed the dialog.
  Future<List<RomStudioPickedFile>> pickMany(RomStudioPickKind kind);
}

/// Strips any directory part a platform may leave in a file name.
String romStudioBaseName(String name) {
  final cut = name.lastIndexOf(RegExp(r'[/\\]'));
  final base = cut < 0 ? name : name.substring(cut + 1);
  return base.isEmpty ? 'file' : base;
}

final class SystemRomStudioFilePicker implements RomStudioFilePicker {
  const SystemRomStudioFilePicker(this.copies);

  /// Removes the copy the platform made of each pick.
  final FilePickerCopyRemover copies;

  static List<String>? _extensions(RomStudioPickKind kind) => switch (kind) {
    RomStudioPickKind.romImage => null,
    RomStudioPickKind.manifest => const ['json'],
    RomStudioPickKind.definition => const ['xml'],
  };

  Future<RomStudioPickedFile> _wrap(PlatformFile file) async {
    int? length;
    try {
      length = await file.length();
    } on Object {
      // Unknown size: only the read's own limit then bounds the file.
      length = null;
    }
    // android_file_picker answers 0 when it cannot tell the size
    // (AndroidPlatformFile.length), and an empty file is refused by every
    // reader anyway, so 0 is taken as "unknown", not as a size to match.
    if (length != null && length <= 0) length = null;
    final copy = file.path;
    Future<void> discard() => copies.remove(copy);
    return RomStudioPickedFile(
      name: romStudioBaseName(file.name),
      length: length,
      read: (maxBytes) async {
        try {
          return await ecuStudioReadAtMost(file.readAsByteStream(), maxBytes);
        } finally {
          await discard();
        }
      },
      discard: discard,
      sourceId: file.path ?? file.uri.toString(),
    );
  }

  @override
  Future<RomStudioPickedFile?> pickOne(RomStudioPickKind kind) async {
    final extensions = _extensions(kind);
    final picked = await copies.guardPick(
      () => FilePicker.pickFile(
        type: extensions == null ? FileType.any : FileType.custom,
        allowedExtensions: extensions,
      ),
      handedOver: (file) => [file?.path],
    );
    return picked == null ? null : _wrap(picked);
  }

  @override
  Future<List<RomStudioPickedFile>> pickMany(RomStudioPickKind kind) async {
    final extensions = _extensions(kind);
    final picked = await copies.guardPick(
      () => FilePicker.pickFiles(
        type: extensions == null ? FileType.any : FileType.custom,
        allowedExtensions: extensions,
      ),
      handedOver: (files) => [for (final file in files) file.path],
    );
    return [for (final file in picked) await _wrap(file)];
  }
}

final romStudioFilePickerProvider = Provider<RomStudioFilePicker>(
  (ref) =>
      SystemRomStudioFilePicker(ref.watch(ecuStudioPickerCopyRemoverProvider)),
);

/// Why an export was not written.
enum RomStudioSaveFailure {
  /// The target would be the file the image was opened from.
  targetIsSource,

  /// Another recording, export or share owns the app's files right now.
  artifactBusy,

  /// The files could not be created or written.
  storageFailure,

  /// The working copy changed after the export was prepared and shown, so
  /// what would be written is not what the operator confirmed.
  stale,

  /// ECU Studio was switched off in Settings while the export was written;
  /// it stopped there and kept nothing.
  accessWithdrawn,
}

sealed class RomStudioSaveResult {
  const RomStudioSaveResult();
}

final class RomStudioSaved extends RomStudioSaveResult {
  const RomStudioSaved({
    required this.imageLocation,
    required this.manifestLocation,
  });

  /// Location relative to the app's documents folder.
  final String imageLocation;
  final String manifestLocation;
}

final class RomStudioSaveFailed extends RomStudioSaveResult {
  const RomStudioSaveFailed(this.failure);
  final RomStudioSaveFailure failure;
}

/// Always true: an operation nobody can withdraw.
bool ecuStudioAlwaysAllowed() => true;

abstract interface class RomStudioExportSink {
  /// Writes the image and its manifest as two NEW files, both or neither.
  ///
  /// [sourceId] is the [RomStudioPickedFile.sourceId] of the opened image; a
  /// target equal to it is refused. [allowed] is asked right before each
  /// step that creates, writes or publishes a file; once it answers false
  /// the save stops and keeps nothing.
  Future<RomStudioSaveResult> save({
    required String baseName,
    required Uint8List imageBytes,
    required String manifestJson,
    required String? sourceId,
    bool Function() allowed = ecuStudioAlwaysAllowed,
  });
}

/// Folder of exports below the app's documents folder.
const String romStudioExportFolder = 'ecu_studio/exports';

/// Folder inside the export folder where a save stages its two files before
/// it publishes them. A folder, so the listing of files never shows it.
const String romStudioExportStagingFolder = '.staging';

/// The record a save writes into its own staging folder before anything
/// else: the names, lengths and SHA-256 of the two files it is about to
/// write. Only a folder holding a valid one is ever finished or cleared by a
/// later save.
const String romStudioExportRecordName = 'export-record.json';

const String _recordKind = 'telltale-rom-export';
const int _recordVersion = 1;
const int _maxRecordBytes = 4096;

/// One file a save recorded.
typedef _RecordedFile = ({String name, int length, String sha256});

/// What a save recorded before it wrote anything.
typedef _ExportRecord = ({_RecordedFile image, _RecordedFile manifest});

String _encodeRecord(String save, _ExportRecord record) => jsonEncode({
  'record': _recordKind,
  'version': _recordVersion,
  'save': save,
  'files': [
    for (final file in [record.image, record.manifest])
      {'name': file.name, 'length': file.length, 'sha256': file.sha256},
  ],
});

bool _plainExportName(String name) =>
    name.isNotEmpty &&
    name != '.' &&
    name != '..' &&
    !name.startsWith('.') &&
    !name.contains('/') &&
    !name.contains(r'\') &&
    !name.contains('\u0000');

_RecordedFile? _recordedFile(Object? json, {required int maxLength}) {
  if (json is! Map<String, Object?> || json.length != 3) return null;
  final name = json['name'];
  final length = json['length'];
  final sha256 = json['sha256'];
  if (name is! String || !_plainExportName(name)) return null;
  if (length is! int || length < 0 || length > maxLength) return null;
  if (sha256 is! String || !isSha256Hex(sha256)) return null;
  return (name: name, length: length, sha256: sha256);
}

/// The record in [save], or null when [save] holds none this app wrote for
/// that very folder: a missing, unreadable, foreign or malformed record.
Future<_ExportRecord?> _readRecord(Directory save) async {
  try {
    final file = File('${save.path}/$romStudioExportRecordName');
    if (await FileSystemEntity.type(file.path, followLinks: false) !=
        FileSystemEntityType.file) {
      return null;
    }
    final bytes = await ecuStudioReadAtMost(file.openRead(), _maxRecordBytes);
    final json = jsonDecode(utf8.decode(bytes));
    if (json is! Map<String, Object?> || json.length != 4) return null;
    if (json['record'] != _recordKind || json['version'] != _recordVersion) {
      return null;
    }
    if (json['save'] != _leaf(save.path)) return null;
    final files = json['files'];
    if (files is! List<Object?> || files.length != 2) return null;
    final image = _recordedFile(files[0], maxLength: RomImage.maxLength);
    final manifest = _recordedFile(
      files[1],
      maxLength: RomBackupManifest.maxJsonLength,
    );
    if (image == null || manifest == null) return null;
    if (!image.name.endsWith('.bin')) return null;
    final stem = image.name.substring(0, image.name.length - 4);
    if (stem.isEmpty || manifest.name != '$stem.manifest.json') return null;
    return (image: image, manifest: manifest);
  } on Object {
    return null;
  }
}

/// Whether [save], a folder in the staging folder, holds a record this app
/// wrote for it. The export listing counts the other entries as left alone.
Future<bool> romStudioIsRecordedSave(Directory save) async =>
    await _isPlainFolder(save.path) && await _readRecord(save) != null;

/// Whether [path] is a regular file holding exactly [expected]: its length
/// and SHA-256. Reads at most the expected length.
Future<bool> _holds(String path, _RecordedFile expected) async {
  try {
    if (await FileSystemEntity.type(path, followLinks: false) !=
        FileSystemEntityType.file) {
      return false;
    }
    final file = File(path);
    if (await file.length() != expected.length) return false;
    final bytes = await ecuStudioReadAtMost(file.openRead(), expected.length);
    return bytes.length == expected.length &&
        sha256Hex(bytes) == expected.sha256;
  } on Object {
    return false;
  }
}

/// Commits the entries of [folder] (a rename into it, a removal from it) to
/// storage, the way the logger and the simulator journal do. dart:io flushes
/// files but cannot open a folder, so this is the same libc `fsync` of the
/// folder they use; on Windows it does nothing.
Future<void> _syncFolder(Directory folder) => syncJournalDirectory(folder);

/// A save that stopped because ECU Studio was switched off.
final class _Withdrawn implements Exception {
  const _Withdrawn();
}

/// Points of a save at which a test may act as a writer racing it.
enum RomStudioSaveStep {
  /// Both files are complete in this save's staging folder.
  staged,

  /// The image is in the export folder, the manifest still staged.
  imagePublished,
}

Future<bool> _isPlainFolder(String path) async =>
    await FileSystemEntity.type(path, followLinks: false) ==
    FileSystemEntityType.directory;

Future<bool> _exists(String path) async =>
    await FileSystemEntity.type(path, followLinks: false) !=
    FileSystemEntityType.notFound;

/// The last segment of [path], whichever separator the platform lists with.
String _leaf(String path) => path.split(RegExp(r'[/\\]')).last;

/// The export folder below [documents]. Each app-owned level of its path
/// (`ecu_studio/`, `exports/`) must be a plain folder: a link there would
/// carry writes, reads and deletes to files elsewhere. [create] makes a
/// missing level. Null when a level is a link or anything but a folder.
Future<Directory?> romStudioVerifiedExportFolder(
  Directory documents, {
  bool create = false,
}) async {
  var path = documents.path;
  for (final segment in romStudioExportFolder.split('/')) {
    path = '$path/$segment';
    if (create && !await _exists(path)) {
      try {
        await Directory(path).create();
      } on FileSystemException {
        // Made meanwhile or refused; the check below decides.
      }
    }
    if (!await _isPlainFolder(path)) return null;
  }
  return Directory(path);
}

/// Writes exports below the app's documents folder.
///
/// The app's share path (`AppShareCoordinator`) accepts only its fixed list
/// of text kinds, so a ROM image cannot go through it without changing that
/// module. This sink follows the same ownership rule instead: it holds the
/// app-wide artifact gate for the whole write.
///
/// A save works in a staging folder of its own. It first writes a record
/// there ([romStudioExportRecordName]: both file names, lengths and SHA-256)
/// and commits it, then writes both files complete, then moves them into the
/// export folder, image first and manifest last. A file is moved only to a
/// name that is free: a rename replaces what it lands on, so the name is
/// checked first, and the artifact gate keeps this app's other writers out
/// meanwhile. Another program writing into the folder in the moment between
/// that check and the rename is the race that remains; Android lets apps
/// create no hard link, which is what an atomic "move unless taken" needs.
///
/// A save cut short is finished or withdrawn by the next one, and only where
/// its record says what it was (see [_finishInterrupted]). A failure removes
/// only what this save created, and a file it had moved into the folder only
/// while that file still holds what this save wrote.
final class DocumentsRomStudioExportSink implements RomStudioExportSink {
  DocumentsRomStudioExportSink({
    required this.documentsDirectory,
    required this.gate,
    this.onStep,
  });

  final Future<Directory> Function() documentsDirectory;
  final ArtifactOperationGate gate;

  /// Runs at each [RomStudioSaveStep]; tests use it to act as a writer that
  /// races this save. Null in the app.
  @visibleForTesting
  final Future<void> Function(RomStudioSaveStep step)? onStep;

  static const int _maxNameAttempts = 1000;

  /// Most staging folders of interrupted saves one save looks at.
  static const int _maxLeftovers = 64;

  static String _canonical(String path) => File(path).absolute.path;

  @override
  Future<RomStudioSaveResult> save({
    required String baseName,
    required Uint8List imageBytes,
    required String manifestJson,
    required String? sourceId,
    bool Function() allowed = ecuStudioAlwaysAllowed,
  }) async {
    final acquired = gate.tryAcquire(
      'ecu-studio-rom-export',
      ArtifactOperation.export,
    );
    final token = acquired.token;
    if (token == null) {
      return const RomStudioSaveFailed(RomStudioSaveFailure.artifactBusy);
    }
    Directory? work;
    _ExportRecord? record;
    // Only what this save moved into the export folder is ever rolled back:
    // a file of that name that another writer made stays.
    final published = <(File, _RecordedFile)>[];
    void stopIfWithdrawn() {
      if (!allowed()) throw const _Withdrawn();
    }

    try {
      stopIfWithdrawn();
      final folder = await romStudioVerifiedExportFolder(
        await documentsDirectory(),
        create: true,
      );
      if (folder == null) {
        return const RomStudioSaveFailed(RomStudioSaveFailure.storageFailure);
      }
      final staging = Directory('${folder.path}/$romStudioExportStagingFolder');
      if (!await _exists(staging.path)) await staging.create();
      if (!await _isPlainFolder(staging.path)) {
        return const RomStudioSaveFailed(RomStudioSaveFailure.storageFailure);
      }
      await _finishInterrupted(folder, staging, stopIfWithdrawn);
      final source = sourceId == null ? null : _canonical(sourceId);
      String? name;
      for (var attempt = 0; attempt < _maxNameAttempts; attempt++) {
        final candidate = attempt == 0 ? baseName : '$baseName-$attempt';
        final image = '${folder.path}/$candidate.bin';
        final manifest = '${folder.path}/$candidate.manifest.json';
        if (source != null &&
            (_canonical(image) == source || _canonical(manifest) == source)) {
          return const RomStudioSaveFailed(RomStudioSaveFailure.targetIsSource);
        }
        if (!await _exists(image) && !await _exists(manifest)) {
          name = candidate;
          break;
        }
      }
      if (name == null) {
        return const RomStudioSaveFailed(RomStudioSaveFailure.storageFailure);
      }
      final manifestBytes = utf8.encode(manifestJson);
      final planned = (
        image: (
          name: '$name.bin',
          length: imageBytes.length,
          sha256: sha256Hex(imageBytes),
        ),
        manifest: (
          name: '$name.manifest.json',
          length: manifestBytes.length,
          sha256: sha256Hex(manifestBytes),
        ),
      );
      stopIfWithdrawn();
      final made = await staging.createTemp('save-');
      work = made;
      // The record first, committed before any byte of the export exists, so
      // whatever a crash leaves in this folder is recognisably this save's.
      await File('${made.path}/$romStudioExportRecordName')
          .writeAsString(_encodeRecord(_leaf(made.path), planned), flush: true);
      record = planned;
      await _syncFolder(made);
      await _syncFolder(staging);
      final stagedImage = File('${made.path}/${planned.image.name}');
      final stagedManifest = File('${made.path}/${planned.manifest.name}');
      stopIfWithdrawn();
      await stagedImage.writeAsBytes(imageBytes, flush: true);
      stopIfWithdrawn();
      await stagedManifest.writeAsBytes(manifestBytes, flush: true);
      await _syncFolder(made);
      await onStep?.call(RomStudioSaveStep.staged);
      stopIfWithdrawn();
      await _publish(
        stagedImage,
        folder,
        planned.image,
        published,
        stopIfWithdrawn,
      );
      await onStep?.call(RomStudioSaveStep.imagePublished);
      stopIfWithdrawn();
      await _publish(
        stagedManifest,
        folder,
        planned.manifest,
        published,
        stopIfWithdrawn,
      );
      // The pair is complete; the record has done its work.
      work = null;
      await _clearSave(made, planned);
      return RomStudioSaved(
        imageLocation: '$romStudioExportFolder/${planned.image.name}',
        manifestLocation: '$romStudioExportFolder/${planned.manifest.name}',
      );
    } on _Withdrawn {
      await _rollBack(published, work, record);
      return const RomStudioSaveFailed(RomStudioSaveFailure.accessWithdrawn);
    } on Object {
      await _rollBack(published, work, record);
      return const RomStudioSaveFailed(RomStudioSaveFailure.storageFailure);
    } finally {
      gate.release(token);
    }
  }

  /// Moves [staged] into [folder] under [file]'s name unless something is
  /// already there, then commits the move. ECU Studio access is asked last,
  /// right before the rename, with the artifact gate held: switched off
  /// meanwhile, nothing more is published.
  static Future<void> _publish(
    File staged,
    Directory folder,
    _RecordedFile file,
    List<(File, _RecordedFile)> published,
    void Function() stopIfWithdrawn,
  ) async {
    final target = File('${folder.path}/${file.name}');
    if (await _exists(target.path)) {
      throw const FileSystemException('export name taken');
    }
    stopIfWithdrawn();
    await staged.rename(target.path);
    published.add((target, file));
    await _syncFolder(folder);
  }

  /// Takes back what a failed save did: each file it moved into the export
  /// folder, while that file still holds the bytes the save wrote, and its
  /// staging folder as far as the save made it.
  static Future<void> _rollBack(
    List<(File, _RecordedFile)> published,
    Directory? work,
    _ExportRecord? record,
  ) async {
    for (final (file, recorded) in published.reversed) {
      if (await _holds(file.path, recorded)) await _removeFileQuietly(file);
    }
    if (work != null) await _clearSave(work, record);
  }

  /// Removes from [save] the files [record] names, then the record, then the
  /// folder if nothing else is in it. Never recursive: whatever this app did
  /// not record there stays.
  static Future<void> _clearSave(Directory save, _ExportRecord? record) async {
    try {
      if (!await _isPlainFolder(save.path)) return;
      if (record != null) {
        for (final file in [record.image, record.manifest]) {
          await _removeFileQuietly(File('${save.path}/${file.name}'));
        }
      }
      // The record goes last: until then it still says what the folder is.
      await _removeFileQuietly(File('${save.path}/$romStudioExportRecordName'));
      await save.delete();
      await _syncFolder(save.parent);
    } on Object {
      // Something unrecorded is left in it, or it is gone already.
    }
  }

  /// Finishes or withdraws what interrupted saves left in [staging], and only
  /// where a save's record says what it was.
  ///
  /// A folder without a valid record, a file lying in [staging] itself or a
  /// link is left exactly as it is; the export listing reports such items.
  /// For a recorded save, once one of its files is in [folder] holding the
  /// recorded bytes, the other is moved there too if its staged copy holds
  /// the recorded bytes and its name is free. When that cannot be done, the
  /// file the save had moved out is taken back (it is no export alone), but
  /// only while it still holds the recorded bytes. Then the save's own files
  /// and its record are removed from its folder.
  static Future<void> _finishInterrupted(
    Directory folder,
    Directory staging,
    void Function() stopIfWithdrawn,
  ) async {
    final saves = <Directory>[];
    await for (final entity in staging.list(followLinks: false)) {
      if (entity is Directory) saves.add(entity);
      if (saves.length >= _maxLeftovers) break;
    }
    for (final save in saves) {
      final record = await _readRecord(save);
      if (record == null) continue;
      final files = [record.image, record.manifest];
      final out = [
        for (final file in files)
          await _holds('${folder.path}/${file.name}', file),
      ];
      if (out.contains(true)) {
        var complete = true;
        for (var i = 0; i < files.length; i++) {
          if (out[i]) continue;
          final staged = File('${save.path}/${files[i].name}');
          final target = '${folder.path}/${files[i].name}';
          if (await _holds(staged.path, files[i]) && !await _exists(target)) {
            stopIfWithdrawn();
            await staged.rename(target);
            await _syncFolder(folder);
          } else {
            complete = false;
          }
        }
        if (!complete) {
          for (final file in files) {
            final path = '${folder.path}/${file.name}';
            if (await _holds(path, file)) await _removeFileQuietly(File(path));
          }
        }
      }
      await _clearSave(save, record);
    }
  }

  static Future<void> _removeFileQuietly(File file) async {
    try {
      if (await FileSystemEntity.type(file.path, followLinks: false) ==
          FileSystemEntityType.file) {
        await file.delete();
      }
    } on Object {
      // Nothing more can be done; the caller reports a storage failure.
    }
  }
}

/// The app's documents folder, below which exports are written.
final romStudioDocumentsDirectoryProvider =
    Provider<Future<Directory> Function()>(
      (ref) => getApplicationDocumentsDirectory,
    );

final romStudioExportSinkProvider = Provider<RomStudioExportSink>(
  (ref) => DocumentsRomStudioExportSink(
    documentsDirectory: ref.watch(romStudioDocumentsDirectoryProvider),
    gate: ref.watch(artifactOperationGateProvider),
  ),
);

/// What became of one "save a copy". Each value claims only what this app
/// checked.
enum EcuStudioCopyResult {
  /// The system dialog took the bytes and reported a place. This app could
  /// not read them back there (iOS, macOS).
  saved,

  /// Written into the document the operator chose and read back unchanged
  /// (Android). Says nothing about a cloud folder's upload, or about what
  /// the place keeps later.
  readBack,

  /// The operator closed the dialog without choosing a place, or ECU Studio
  /// was switched off before anything was written.
  cancelled,

  /// The save screen came back without a document. Nothing was made.
  refused,

  /// The document the operator chose already holds data, possibly the file
  /// the image was opened from. Nothing was written into it or removed.
  exists,

  /// Writing failed, or what the place holds afterwards is not the bytes
  /// handed over. The document made for the copy was removed.
  failed,

  /// No copy was saved, and the document the screen handed back remains at
  /// the chosen place: this app left it there because it cannot prove it
  /// made it (what it held could not be checked, ECU Studio was switched
  /// off, or the place gave no way to write), or removing an incomplete copy
  /// failed. The operator is never told to delete it.
  leftBehind,
}

/// Hands one file to the system "save as" dialog.
abstract interface class EcuStudioFileSaver {
  /// Never writes over or removes a document this copy did not make. Throws
  /// only when the dialog could not be shown at all. [allowed] is asked right
  /// before the dialog opens and before anything is written; once it answers
  /// false the copy stops.
  Future<EcuStudioCopyResult> saveCopy({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    bool Function() allowed = ecuStudioAlwaysAllowed,
  });
}

/// The operating system the app runs on, as the savers tell them apart.
enum EcuStudioHostOs { android, iOS, macOS, windows, linux, other }

EcuStudioHostOs ecuStudioHostOs() {
  if (Platform.isAndroid) return EcuStudioHostOs.android;
  if (Platform.isIOS) return EcuStudioHostOs.iOS;
  if (Platform.isMacOS) return EcuStudioHostOs.macOS;
  if (Platform.isWindows) return EcuStudioHostOs.windows;
  if (Platform.isLinux) return EcuStudioHostOs.linux;
  return EcuStudioHostOs.other;
}

/// What a document of the Storage Access Framework holds.
typedef EcuStudioDocumentDigest = ({int length, String sha256, bool longer});

/// The Storage Access Framework steps of a copy on Android, done by this
/// app's own Android code (`DocumentCopyChannel.kt`).
///
/// android_file_picker 1.0.1 cannot be used for this: it writes nothing when
/// the provider gives no output stream and still answers with the document
/// (`FileUtils.writeBytesData`), and it answers with the path part of the
/// document's URI only (`FilePickerDelegate.saveFile`, `renamedUri.path`),
/// so the document cannot be opened again to check what it holds.
abstract interface class EcuStudioAndroidDocuments {
  /// Shows the system "create document" screen. The new document's URI, or
  /// null when the operator closed the screen. Throws a [PlatformException]
  /// coded `no_document` when the screen came back without a document.
  Future<String?> create({required String fileName, required String mimeType});

  /// Writes [bytes] as the whole content of [uri]. False when the provider
  /// gave no way to write; throws when writing or closing failed.
  Future<bool> write(String uri, Uint8List bytes);

  /// Length and SHA-256 of what [uri] holds now, reading at most
  /// [maxBytes] + 1 bytes; `longer` when there was more.
  Future<EcuStudioDocumentDigest> digest(String uri, {required int maxBytes});

  /// Removes [uri]. False when the provider would not.
  Future<bool> delete(String uri);
}

final class ChannelEcuStudioAndroidDocuments
    implements EcuStudioAndroidDocuments {
  const ChannelEcuStudioAndroidDocuments();

  static const MethodChannel _channel = MethodChannel(
    'com.cbstudio.telltale/document_copy',
  );

  @override
  Future<String?> create({
    required String fileName,
    required String mimeType,
  }) => _channel.invokeMethod<String>('create', {
    'fileName': fileName,
    'mimeType': mimeType,
  });

  @override
  Future<bool> write(String uri, Uint8List bytes) async {
    final answer = await _channel.invokeMethod<String>('write', {
      'uri': uri,
      'bytes': bytes,
    });
    return switch (answer) {
      'written' => true,
      'refused' => false,
      _ => throw PlatformException(code: 'unexpected_answer'),
    };
  }

  @override
  Future<EcuStudioDocumentDigest> digest(
    String uri, {
    required int maxBytes,
  }) async {
    final answer = await _channel.invokeMapMethod<String, Object?>('digest', {
      'uri': uri,
      'maxBytes': maxBytes,
    });
    final length = answer?['length'];
    final sha256 = answer?['sha256'];
    final longer = answer?['longer'];
    if (length is! int || sha256 is! String || longer is! bool) {
      throw PlatformException(code: 'unexpected_answer');
    }
    return (length: length, sha256: sha256, longer: longer);
  }

  @override
  Future<bool> delete(String uri) async =>
      await _channel.invokeMethod<bool>('delete', {'uri': uri}) ?? false;
}

/// [FilePicker] and this app's own Android code, with the bytes in hand.
///
/// The app's share path (`AppShareCoordinator`) takes only its own fixed
/// text kinds and keeps a staged copy in the cache for 15 minutes to 24
/// hours, so ECU Studio exports go through the system dialog instead.
///
/// - Android: the Storage Access Framework's create-document screen. That
///   screen can hand back an existing document (the operator taps one and
///   confirms replacing it), so the document is read first and written only
///   when it holds nothing; one that holds data is left untouched. After the
///   write the document is read back, and the copy counts only when it
///   holds exactly the bytes handed over. A document is never removed for
///   holding nothing when it came back (that does not prove this copy made
///   it); only one this copy wrote into and that failed is removed, and a
///   removal that fails is reported.
/// - iOS: file_picker_darwin writes the bytes to
///   `NSTemporaryDirectory()/<fileName>`, removing any file already there,
///   and never removes its own. Each copy gets a temporary folder of its own
///   for that and the folder goes afterwards, whatever the outcome.
/// - Windows and Linux: not offered (see [ecuStudioSaveCopyAvailability]).
///   The exports already sit in the operator's Documents folder there.
/// - macOS: this build holds only the read-only user-selected file
///   entitlement and the plugin refuses the save panel, so the action is not
///   offered.
final class SystemEcuStudioFileSaver implements EcuStudioFileSaver {
  const SystemEcuStudioFileSaver({
    this.os = ecuStudioHostOs,
    this.temporaryDirectory = _systemTemp,
    this.documents = const ChannelEcuStudioAndroidDocuments(),
  });

  final EcuStudioHostOs Function() os;

  /// The folder iOS gives the app for temporary files.
  final Directory Function() temporaryDirectory;

  final EcuStudioAndroidDocuments documents;

  static Directory _systemTemp() => Directory.systemTemp;

  static bool _plainName(String name) =>
      name.isNotEmpty &&
      name != '.' &&
      name != '..' &&
      !name.contains('/') &&
      !name.contains(r'\') &&
      !name.contains('\u0000');

  @override
  Future<EcuStudioCopyResult> saveCopy({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    bool Function() allowed = ecuStudioAlwaysAllowed,
  }) async {
    if (!_plainName(fileName)) return EcuStudioCopyResult.failed;
    return switch (os()) {
      EcuStudioHostOs.android => _saveOnAndroid(
        fileName,
        bytes,
        mimeType,
        allowed,
      ),
      EcuStudioHostOs.iOS => _saveOnIOS(fileName, bytes, mimeType, allowed),
      // No dialog at all: the plugin's would write over the chosen file
      // before this app sees the path.
      EcuStudioHostOs.windows ||
      EcuStudioHostOs.linux => EcuStudioCopyResult.refused,
      EcuStudioHostOs.macOS || EcuStudioHostOs.other => _saveThroughPlugin(
        fileName,
        bytes,
        mimeType,
        allowed,
      ),
    };
  }

  Future<EcuStudioCopyResult> _saveOnAndroid(
    String fileName,
    Uint8List bytes,
    String mimeType,
    bool Function() allowed,
  ) async {
    if (!allowed()) return EcuStudioCopyResult.cancelled;
    final String? uri;
    try {
      uri = await documents.create(fileName: fileName, mimeType: mimeType);
    } on PlatformException catch (error) {
      // The screen came back without a document: nothing to remove.
      if (error.code == 'no_document') return EcuStudioCopyResult.refused;
      rethrow;
    }
    if (uri == null) return EcuStudioCopyResult.cancelled;
    // One byte or none: whether the document already holds anything.
    final EcuStudioDocumentDigest before;
    try {
      before = await documents.digest(uri, maxBytes: 0);
    } on Object {
      return EcuStudioCopyResult.leftBehind;
    }
    if (before.longer) return EcuStudioCopyResult.exists;
    // Asked right before the bytes are handed over. Switched off now, or
    // refused below, nothing of this copy is in the document; that it held
    // nothing when it came back does not prove this copy made it, so it
    // stays where it is and the outcome says it may remain.
    if (!allowed()) return EcuStudioCopyResult.leftBehind;
    try {
      if (!await documents.write(uri, bytes)) {
        return EcuStudioCopyResult.leftBehind;
      }
      // What the provider holds now decides, not that the write returned:
      // a provider may accept a stream and keep nothing.
      final held = await documents.digest(uri, maxBytes: bytes.length);
      if (held.longer ||
          held.length != bytes.length ||
          held.sha256 != sha256Hex(bytes)) {
        return await _removeOwn(uri, EcuStudioCopyResult.failed);
      }
      return EcuStudioCopyResult.readBack;
    } on Object {
      return _removeOwn(uri, EcuStudioCopyResult.failed);
    }
  }

  /// Removes [uri] after this copy wrote into it and the write failed or did
  /// not read back: it held nothing before and holds only this copy's
  /// incomplete bytes now, which must not pass for a copy. Answers
  /// [outcome]; [EcuStudioCopyResult.leftBehind] when it stays.
  Future<EcuStudioCopyResult> _removeOwn(
    String uri,
    EcuStudioCopyResult outcome,
  ) async {
    try {
      if (await documents.delete(uri)) return outcome;
    } on Object {
      // Reported below.
    }
    return EcuStudioCopyResult.leftBehind;
  }

  Future<EcuStudioCopyResult> _saveOnIOS(
    String fileName,
    Uint8List bytes,
    String mimeType,
    bool Function() allowed,
  ) async {
    if (!allowed()) return EcuStudioCopyResult.cancelled;
    final staging = await temporaryDirectory().createTemp('ecu_studio_copy_');
    try {
      final saved = await FilePicker.saveFile(
        // Relative to the temporary folder the plugin stages in.
        fileName: '${staging.path.split('/').last}/$fileName',
        bytes: bytes,
        mimeType: mimeType,
      );
      return saved == null
          ? EcuStudioCopyResult.cancelled
          : EcuStudioCopyResult.saved;
    } finally {
      try {
        await staging.delete(recursive: true);
      } on Object {
        // The copy was handed over or refused; a stray staged file is the
        // lesser failure.
      }
    }
  }

  Future<EcuStudioCopyResult> _saveThroughPlugin(
    String fileName,
    Uint8List bytes,
    String mimeType,
    bool Function() allowed,
  ) async {
    if (!allowed()) return EcuStudioCopyResult.cancelled;
    final saved = await FilePicker.saveFile(
      fileName: fileName,
      bytes: bytes,
      mimeType: mimeType,
    );
    return saved == null
        ? EcuStudioCopyResult.cancelled
        : EcuStudioCopyResult.saved;
  }
}

final ecuStudioFileSaverProvider = Provider<EcuStudioFileSaver>(
  (ref) => const SystemEcuStudioFileSaver(),
);

/// Whether "Save a copy" is offered, and why not where it is not.
enum EcuStudioSaveCopyAvailability {
  offered,

  /// macOS: `macos/Runner/Release.entitlements` and
  /// `DebugProfile.entitlements` grant only
  /// `com.apple.security.files.user-selected.read-only`, and
  /// file_picker_darwin refuses the save panel without the read-write grant
  /// (`MacOSFilePickerHandler.handleSaveFile`). A test reads both files and
  /// fails when they change, so this answer cannot drift from the build.
  readOnlyBuild,

  /// Windows and Linux: the app's documents folder is the operator's own
  /// Documents folder (path_provider's `FOLDERID_Documents` and XDG
  /// `DOCUMENTS`), so the exports are already where the operator can copy
  /// them, and a copy written next to the operator's files could meet one
  /// of them.
  exportsInDocuments,
}

EcuStudioSaveCopyAvailability ecuStudioSaveCopyAvailability(
  TargetPlatform platform,
) => switch (platform) {
  TargetPlatform.android ||
  TargetPlatform.iOS => EcuStudioSaveCopyAvailability.offered,
  TargetPlatform.windows ||
  TargetPlatform.linux => EcuStudioSaveCopyAvailability.exportsInDocuments,
  TargetPlatform.macOS ||
  TargetPlatform.fuchsia => EcuStudioSaveCopyAvailability.readOnlyBuild,
};

/// Whether this build offers "Save a copy" on [platform].
bool ecuStudioSaveCopyOffered(TargetPlatform platform) =>
    ecuStudioSaveCopyAvailability(platform) ==
    EcuStudioSaveCopyAvailability.offered;

final ecuStudioSaveCopyAvailabilityProvider =
    Provider<EcuStudioSaveCopyAvailability>(
      (ref) => ecuStudioSaveCopyAvailability(defaultTargetPlatform),
    );

/// ECU Studio access as one operation holds it.
///
/// Taken when the operation starts, it is lost for good the first time
/// access is withdrawn, even if the operator switches ECU Studio on again
/// before the operation ends, and once the provider that took it is gone.
/// [live] never throws.
final class EcuStudioAccessHold {
  EcuStudioAccessHold._(this._ref, this._required);

  final Ref _ref;

  /// Whether access had to be on when the hold was taken and must stay on.
  final bool _required;
  bool _lost = false;
  ProviderSubscription<bool>? _subscription;

  /// Null when [requireAccess] and ECU Studio is off.
  static EcuStudioAccessHold? take(Ref ref, {bool requireAccess = true}) {
    if (requireAccess && !ref.read(ecuStudioAccessProvider)) return null;
    final hold = EcuStudioAccessHold._(ref, requireAccess);
    hold._subscription = ref.listen<bool>(ecuStudioAccessProvider, (_, on) {
      if (!on) hold._lost = true;
    });
    return hold;
  }

  /// Whether the operation may still act.
  bool live() {
    if (_lost) return false;
    try {
      if (!_ref.mounted) return false;
      return !_required || _ref.read(ecuStudioAccessProvider);
    } on Object {
      return false;
    }
  }

  void release() {
    try {
      _subscription?.close();
    } on Object {
      // Already gone with the provider that took the hold.
    }
    _subscription = null;
  }
}

/// Wall clock for the `captured_at` of an export manifest.
final romStudioClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

/// The tool entry written into an export manifest.
final romStudioToolInfoProvider = Provider<RomToolInfo>(
  (ref) => RomToolInfo(name: 'telltale', version: 'unknown'),
);

/// Runs a self-contained task away from the UI isolate.
///
/// The task must be built by a top-level function so it captures only its
/// arguments; a closure made inside a notifier would drag the notifier along.
typedef RomStudioBackgroundRunner = Future<R> Function<R>(R Function() task);

Future<R> _runInIsolate<R>(R Function() task) => Isolate.run(task);

final romStudioBackgroundRunnerProvider = Provider<RomStudioBackgroundRunner>(
  (ref) => _runInIsolate,
);

/// Asset folder of the bundled ECU profiles.
const String romStudioProfileAssetFolder = 'assets/ecu_studio/profiles/';

/// Loads the bundled profiles as one registry. The registry itself is kept,
/// not only its profiles: the offline-edit rule accepts a profile only when
/// it is identical to a current profile of the registry it is judged by.
typedef RomStudioProfileLoader = Future<EcuProfileRegistry> Function();

Future<EcuProfileRegistry> _loadBundledProfiles() async {
  final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
  final paths = [
    for (final path in manifest.listAssets())
      if (path.startsWith(romStudioProfileAssetFolder) &&
          path.endsWith('.json'))
        path,
  ]..sort();
  final documents = <String>[
    for (final path in paths) await rootBundle.loadString(path),
  ];
  return EcuProfileRegistry.fromJsonStrings(documents);
}

final romStudioProfileLoaderProvider = Provider<RomStudioProfileLoader>(
  (ref) => _loadBundledProfiles,
);

/// The bundled registry. Its `matchableProfiles` are what the operator can
/// choose from; empty when none is bundled.
final romStudioProfilesProvider =
    FutureProvider.autoDispose<EcuProfileRegistry>(
      (ref) => ref.watch(romStudioProfileLoaderProvider)(),
    );
