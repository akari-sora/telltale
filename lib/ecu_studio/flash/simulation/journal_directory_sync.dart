library;

import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';

// dart:io flushes file descriptors but does not open directories. POSIX
// requires a separate fsync on the containing directory after a rename.
final _libc = DynamicLibrary.process();
final _allocate = _libc
    .lookupFunction<
      Pointer<Uint8> Function(IntPtr),
      Pointer<Uint8> Function(int)
    >('malloc');
final _free = _libc
    .lookupFunction<
      Void Function(Pointer<Uint8>),
      void Function(Pointer<Uint8>)
    >('free');
final _opendir = _libc
    .lookupFunction<
      Pointer<Void> Function(Pointer<Uint8>),
      Pointer<Void> Function(Pointer<Uint8>)
    >('opendir');
final _dirfd = _libc
    .lookupFunction<Int32 Function(Pointer<Void>), int Function(Pointer<Void>)>(
      'dirfd',
    );
final _fsync = _libc.lookupFunction<Int32 Function(Int32), int Function(int)>(
  'fsync',
);
final _closedir = _libc
    .lookupFunction<Int32 Function(Pointer<Void>), int Function(Pointer<Void>)>(
      'closedir',
    );
final _flock = _libc
    .lookupFunction<Int32 Function(Int32, Int32), int Function(int, int)>(
      'flock',
    );

Pointer<Void> _openDirectory(Directory directory) {
  final bytes = [...utf8.encode(directory.path), 0];
  final path = _allocate(bytes.length);
  if (path == nullptr) throw StateError('journal path allocation failed');
  try {
    path.asTypedList(bytes.length).setAll(0, bytes);
    final dir = _opendir(path);
    if (dir == nullptr) {
      throw FileSystemException('open directory', directory.path);
    }
    return dir;
  } finally {
    _free(path);
  }
}

/// Distinguish a missing directory entry from a failed lookup. dart:io's
/// type() can report notFound for both, even when a rename would overwrite it.
Future<FileSystemEntityType> checkedEntryType(FileSystemEntity entry) async {
  final type = await FileSystemEntity.type(entry.path, followLinks: false);
  if (type != FileSystemEntityType.notFound) return type;
  try {
    await entry.resolveSymbolicLinks();
  } on PathNotFoundException {
    return FileSystemEntityType.notFound;
  }
  throw FileSystemException('entry type unavailable', entry.path);
}

Future<void> syncJournalDirectory(Directory directory) async {
  // Windows uses dart:io's native file flush and same-volume rename.
  if (Platform.isWindows) return;
  await Isolate.run(() => _syncDirectory(directory));
}

void _syncDirectory(Directory directory) {
  final dir = _openDirectory(directory);
  try {
    if (_fsync(_dirfd(dir)) != 0) {
      throw FileSystemException('sync directory', directory.path);
    }
  } finally {
    _closedir(dir);
  }
}

/// POSIX dart:io record locks belong to the process and admit two isolates
/// in the same app. flock belongs to an open file description. Independent
/// opens of the stable directory therefore exclude each other across both
/// isolates and processes, including while the journal inode is replaced.
Future<T> withJournalLock<T>(
  Directory support,
  Future<T> Function() action,
) async {
  if (Platform.isWindows) {
    final file = File.fromUri(support.uri.resolve('ecu-studio-simulator.lock'));
    final lock = await file.open(mode: FileMode.append);
    try {
      await lock.lock(FileLock.blockingExclusive);
      return await action();
    } finally {
      await lock.close();
    }
  }
  final dir = _openDirectory(support);
  try {
    final fd = _dirfd(dir);
    const exclusive = 2;
    const nonBlocking = 4;
    if (_flock(fd, exclusive | nonBlocking) != 0 && !await _waitForLock(fd)) {
      throw FileSystemException('lock journal directory', support.path);
    }
    return await action();
  } finally {
    _closedir(dir);
  }
}

Future<bool> _waitForLock(int fd) => Isolate.run(() => _flock(fd, 2) == 0);
