library;

import 'dart:convert';
import 'dart:io';

import '../../core/content_hash.dart';
import '../programming_journal.dart';
import 'journal_directory_sync.dart';
import 'model_checkpoint.dart';
import 'simulated_history_archive.dart';

/// A durable marker in app support survives loss of the journal directory.
/// It is installed before a new journal or a legacy journal is accepted.
final class FileJournalStore implements SimulatorJournalStore {
  FileJournalStore(
    Directory support, {
    Future<File> Function(File, String)? renameFile,
  }) : _support = support.absolute,
       _renameFile = renameFile ?? ((file, path) => file.rename(path)),
       _owner = _owners.putIfAbsent(
         support.absolute.uri.normalizePath().toFilePath(),
         _StoreOwner.new,
       );

  static final _owners = <String, _StoreOwner>{};
  final _StoreOwner _owner;
  final Directory _support;
  final Future<File> Function(File, String) _renameFile;
  Directory get _dir =>
      Directory.fromUri(_support.uri.resolve('ecu-studio-simulator'));
  Directory get _firstStage =>
      Directory.fromUri(_support.uri.resolve('ecu-studio-simulator.new/'));
  File get _marker =>
      File.fromUri(_support.uri.resolve('ecu-studio-simulator.provisioned'));
  static const _markerBody = 'simulator-journal-v1\n';
  File get _file => File.fromUri(_dir.uri.resolve('journal.jsonl'));
  File get _model => File.fromUri(_dir.uri.resolve('model.json'));
  File get _recipes => File.fromUri(_dir.uri.resolve('recipes.jsonl'));
  static const _maxBytes =
      ProgrammingJournal.maxLines * (JournalRecord.maxLineLength + 1);

  @override
  Object get storageIdentity => _owner;

  // Keep submission order across wrappers in the app isolate. The OS lock
  // covers other isolates and processes and survives a journal rename.
  Future<T> _locked<T>(Future<T> Function() action) {
    final result = _owner.pending.then(
      (_) => withJournalLock(_support, action),
    );
    _owner.pending = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return result;
  }

  @override
  Future<JournalStoreContent> readAll() => _locked(_read);

  @override
  Future<SimulatorJournalSnapshot> readSnapshot() => _locked(_readSnapshot);

  Future<JournalStoreContent> _read() async => (await _readSnapshot()).content;

  Future<bool> _hasMarker() async {
    final type = await checkedEntryType(_marker);
    if (type == FileSystemEntityType.notFound) return false;
    if (type == FileSystemEntityType.file) {
      final handle = await _marker.open();
      try {
        final bytes = await handle.read(_markerBody.length + 1);
        if (latin1.decode(bytes) == _markerBody) return true;
      } finally {
        await handle.close();
      }
    }
    throw FileSystemException('invalid journal provisioning marker', _marker.path);
  }

  Future<void> _installMarker() async {
    final staging = await _support.createTemp('ecu-studio-marker-');
    try {
      final next = File.fromUri(staging.uri.resolve('marker'));
      await next.writeAsString(_markerBody, flush: true);
      await _renameFile(next, _marker.path);
      await syncJournalDirectory(_support);
    } finally {
      await staging.delete(recursive: true);
    }
  }

  Future<SimulatorJournalSnapshot> _readSnapshot() async {
    final provisioned = await _hasMarker();
    var directoryType = await checkedEntryType(_dir);
    if (directoryType == FileSystemEntityType.notFound && provisioned &&
        await checkedEntryType(_firstStage) == FileSystemEntityType.directory) {
      // Older versions installed the marker first. The only first-use
      // journal they staged was an empty regular file in this exact folder.
      final entries = await _firstStage.list(followLinks: false).take(2).toList();
      final empty = File.fromUri(_firstStage.uri.resolve('journal.jsonl'));
      if (entries.length == 1 && entries.single is File &&
          entries.single.path == empty.path && await empty.length() == 0) {
        await _firstStage.rename(_dir.path);
        await syncJournalDirectory(_support);
        directoryType = FileSystemEntityType.directory;
      }
    }
    if (directoryType == FileSystemEntityType.notFound) {
      return (
        content: provisioned
            ? const JournalStoreContent.missing()
            : const JournalStoreContent.firstUse(),
        directoryMissing: provisioned,
      );
    }
    if (directoryType != FileSystemEntityType.directory) {
      throw FileSystemException('invalid journal directory', _dir.path);
    }
    if (!provisioned) {
      await syncJournalDirectory(_support);
      await _installMarker();
    }
    final current = await _readFile(_file);
    final receipt = SimulatedHistoryArchive.atEndOf(current.lines) ??
        (current.lines.isEmpty ? await _pendingArchive() : null);
    if (receipt == null) return (content: current, directoryMissing: false);
    await _finishArchive(receipt, current);
    return (content: await _readFile(_file), directoryMissing: false);
  }

  Future<JournalStoreContent> _readFile(File file) async {
    final type = await checkedEntryType(file);
    if (type == FileSystemEntityType.notFound) {
      return const JournalStoreContent.missing();
    }
    if (type != FileSystemEntityType.file) {
      throw FileSystemException('invalid journal', file.path);
    }
    final handle = await file.open();
    try {
      final length = await handle.length();
      if (length > _maxBytes) {
        throw FileSystemException('journal too large', file.path);
      }
      final bytes = await handle.read(length);
      if (bytes.length != length) {
        throw FileSystemException('short journal read', file.path);
      }
      final lines = <String>[];
      var start = 0;
      while (start < length) {
        if (lines.length == ProgrammingJournal.maxLines + 1) {
          // Keep compare-and-replace bound to this particular oversized history.
          lines.add('overflow-${sha256Hex(bytes)}');
          break;
        }
        final end = bytes.indexOf(10, start);
        if (end == -1) {
          // Even complete JSON without its commit newline is a torn append.
          lines.add('${latin1.decode(bytes.sublist(start))}\x00');
          break;
        }
        final raw = bytes.sublist(start, end);
        try {
          lines.add(utf8.decode(raw));
        } on FormatException {
          lines.add('\x00${latin1.decode(raw)}');
        }
        start = end + 1;
      }
      return JournalStoreContent.lines(lines);
    } finally {
      await handle.close();
    }
  }

  @override
  Future<int> append(String line) => _locked(() => _appendFile(_file, line));

  Future<int> _appendFile(File file, String line) async {
    final bytes = _recordBytes(line);
    if (await FileSystemEntity.type(file.path, followLinks: false) !=
        FileSystemEntityType.file) {
      throw FileSystemException('journal missing', file.path);
    }
    final handle = await file.open(mode: FileMode.append);
    try {
      final length = await handle.length();
      if (length + bytes.length + 3 > _maxBytes) {
        throw StateError('journal full');
      }
      if (length > 0) {
        await handle.setPosition(length - 1);
        if (await handle.readByte() != 10) {
          // Preserve torn evidence as an invalid line when observation later
          // appends a resolution. Adding just a newline could bless torn JSON.
          await handle.writeFrom(const [0, 10]);
        }
      }
      await handle.writeFrom([...bytes, 10]);
      // Dart's Android File::Flush calls fsync on this already-linked inode.
      await handle.flush();
      return bytes.length;
    } finally {
      await handle.close();
    }
  }

  @override
  Future<String?> readModel() => _locked(_readModel);

  Future<String?> _readModel() async {
    final file = _model;
    final type = await checkedEntryType(file);
    if (type == FileSystemEntityType.notFound) return null;
    if (type != FileSystemEntityType.file) {
      throw FileSystemException('invalid simulator model', file.path);
    }
    final stat = await file.stat();
    if (stat.size > 256 * 1024) {
      // Still allow a deliberate, journal-bound repair of oversized data.
      // This token cannot parse as a checkpoint or match a valid model.
      return 'oversized:${stat.size}:${stat.modified.microsecondsSinceEpoch}';
    }
    final bytes = await file.readAsBytes();
    try {
      return utf8.decode(bytes);
    } on FormatException {
      return 'invalid-encoding:${sha256Hex(bytes)}';
    }
  }

  @override
  Future<void> saveModel(String? expected, String next, {SimulatedRecipeRequest? recipe}) =>
      _locked(() async {
        if (await _readModel() != expected) throw StateError('model changed');
        if (recipe != null) {
          final history = await _read();
          if (!history.exists || !recipe.matches(history.lines)) {
            throw StateError('recipe history changed');
          }
          if (!await _recipes.exists()) await _recipes.create(exclusive: true);
          await _appendFile(_recipes, recipe.encode());
          await syncJournalDirectory(_dir);
        }
        final staged = File.fromUri(_dir.uri.resolve('model.next'));
        await staged.writeAsString(next, flush: true);
        await _renameFile(staged, _model.path);
        await syncJournalDirectory(_dir);
      });

  @override
  Future<int> appendObserved(String line, String expectedModel) => _locked(() async {
    if (await _readModel() != expectedModel) throw StateError('observed model changed');
    if (!followsObservedSession(line, (await _read()).lines)) {
      throw StateError('observed journal changed');
    }
    return _appendFile(_file, line);
  });

  static List<int> _recordBytes(String line) {
    final bytes = utf8.encode(line);
    if (bytes.length > JournalRecord.maxLineLength || bytes.contains(10)) {
      throw const FormatException('invalid journal line');
    }
    return bytes;
  }

  @override
  Future<bool> archiveSimulator(
    List<String> expectedLines, String? expectedModel, SimulatedHistoryArchive receipt,
  ) => _locked(() async {
    final current = (await _readSnapshot()).content;
    if (!current.exists || !sameJournalLines(current.lines, expectedLines) ||
        !receipt.follows(current.lines.reversed) || await _readModel() != expectedModel) {
      return false;
    }
    final archive = Directory.fromUri(_dir.uri.resolve(receipt.directoryName));
    if (await checkedEntryType(archive) != FileSystemEntityType.notFound) return false;

    // The final audit line is flushed on the original journal's inode before
    // creating the archive, moving its checkpoint, or resetting any state.
    await _appendFile(_file, receipt.encode());
    await _finishArchive(receipt, await _readFile(_file));
    return true;
  });

  // While the active journal is missing or empty, only an unfinished move
  // with a matching operator receipt can create or finish the new journal.
  // Completed archives never authorize provisioning after subsequent loss.
  Future<SimulatedHistoryArchive?> _pendingArchive() async {
    SimulatedHistoryArchive? found;
    await for (final entry in _dir.list(followLinks: false)) {
      if (entry is! Directory) continue;
      final name = entry.path.split(Platform.pathSeparator).last;
      if (!SimulatedHistoryArchive.isArchiveDirectoryName(name)) continue;
      final pending = File.fromUri(entry.uri.resolve('journal.pending'));
      if (await checkedEntryType(pending) != FileSystemEntityType.file) continue;
      final receipt = SimulatedHistoryArchive.atEndOf((await _readFile(pending)).lines);
      if (receipt == null || receipt.directoryName != name) continue;
      if (found != null) throw StateError('multiple unfinished simulator archives');
      found = receipt;
    }
    return found;
  }

  Future<void> _finishArchive(SimulatedHistoryArchive receipt, JournalStoreContent current) async {
    final archive = Directory.fromUri(_dir.uri.resolve(receipt.directoryName));
    final pending = File.fromUri(archive.uri.resolve('journal.pending'));
    final finished = File.fromUri(archive.uri.resolve('journal.jsonl'));
    if (current.lines.isNotEmpty) {
      if (SimulatedHistoryArchive.atEndOf(current.lines)?.encode() != receipt.encode()) {
        throw StateError('simulator archive boundary changed');
      }
      // Retrying after a failed flush must also commit the audit before moving anything.
      await _flushFile(_file);
    }
    final directoryType = await checkedEntryType(archive);
    if (directoryType == FileSystemEntityType.notFound) {
      await archive.create();
    } else if (directoryType != FileSystemEntityType.directory) {
      throw FileSystemException('invalid simulator archive', archive.path);
    }
    await syncJournalDirectory(_dir);
    if (await checkedEntryType(finished) != FileSystemEntityType.notFound) {
      throw StateError('simulator archive already exists');
    }
    if (current.lines.isNotEmpty) {
      if (await checkedEntryType(pending) != FileSystemEntityType.notFound) {
        throw StateError('simulator archive boundary changed');
      }
      for (final name in ['model.json', 'recipes.jsonl', 'model.next', 'journal.next']) {
        final source = File.fromUri(_dir.uri.resolve(name));
        final type = await checkedEntryType(source);
        if (type == FileSystemEntityType.notFound) continue;
        final dest = File.fromUri(archive.uri.resolve(name));
        if (type != FileSystemEntityType.file || await checkedEntryType(dest) != FileSystemEntityType.notFound) {
          throw FileSystemException('invalid simulator archive entry', source.path);
        }
        await _renameFile(source, dest.path);
      }
      await syncJournalDirectory(archive);
      await syncJournalDirectory(_dir);
      await _renameFile(_file, pending.path);
    }
    // At this point the dated archive holds the original journal inode.
    // Its pending name is a durable receipt until the fresh journal is durable.
    await syncJournalDirectory(archive);
    await syncJournalDirectory(_dir);
    if (await checkedEntryType(_file) == FileSystemEntityType.notFound) {
      await _file.create(exclusive: true);
    }
    if (await checkedEntryType(_file) != FileSystemEntityType.file || await _file.length() != 0) {
      throw StateError('fresh simulator journal changed');
    }
    await _flushFile(_file);
    await syncJournalDirectory(_dir);
    await _renameFile(pending, finished.path);
    await syncJournalDirectory(archive);
  }

  static Future<void> _flushFile(File file) async {
    final handle = await file.open(mode: FileMode.append);
    try {
      await handle.flush();
    } finally {
      await handle.close();
    }
  }

  @override
  Future<bool> replace(JournalStoreContent expected, List<String> lines) =>
      _replace(expected, lines);

  @override
  Future<bool> resetSimulator(JournalStoreContent expected, String? expectedModel) =>
      _replace(expected, const [], reset: true, expectedModel: expectedModel);

  Future<bool> _replace(JournalStoreContent expected, List<String> lines, {
    bool reset = false,
    String? expectedModel,
  }) =>
      _locked(() async {
        final snapshot = await _readSnapshot();
        if (snapshot.directoryMissing) return false;
        final current = snapshot.content;
        if (reset && (!current.exists || await _readModel() != expectedModel)) return false;
        if (current.firstUse != expected.firstUse ||
            current.exists != expected.exists ||
            !sameJournalLines(current.lines, expected.lines) ||
            lines.length > ProgrammingJournal.maxLines) {
          return false;
        }
        final directory = current.firstUse ? await _firstStage.create() : _dir;
        if (await checkedEntryType(directory) != FileSystemEntityType.directory) {
          throw FileSystemException('invalid journal stage', directory.path);
        }
        final next = File.fromUri(
          directory.uri.resolve(
            current.firstUse ? 'journal.jsonl' : 'journal.next',
          ),
        );
        if (current.firstUse) {
          await for (final entry in directory.list(followLinks: false)) {
            if (entry is! File || entry.path != next.path) {
              throw FileSystemException('unrecognised first-use stage', entry.path);
            }
          }
        }
        final handle = await next.open(mode: FileMode.write);
        try {
          for (final line in lines) {
            await handle.writeFrom([..._recordBytes(line), 10]);
          }
          await handle.flush();
        } finally {
          await handle.close();
        }
        if (current.firstUse) {
          await syncJournalDirectory(directory);
          await directory.rename(_dir.path);
          await syncJournalDirectory(_support);
          await _installMarker();
        } else {
          await _renameFile(next, _file.path);
          await syncJournalDirectory(_dir);
          if (reset) {
            for (final file in [_model, _recipes]) {
              if (await file.exists()) await file.delete();
            }
            await syncJournalDirectory(_dir);
          }
        }
        return true;
      });
}

final class _StoreOwner {
  Future<void> pending = Future.value();
}
