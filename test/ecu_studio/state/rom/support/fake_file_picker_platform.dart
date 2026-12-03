/// A file_picker platform that behaves like file_picker 12 on Android: every
/// pick is first copied into `<copyRoot>/<n>/<name>`, and the copy is what the
/// app is handed. The save dialog records what it was given.
///
/// Installed in place of the real platform so the production seams run
/// unchanged against files a test can look at.
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart' show PlatformException;

/// A picked file whose path is the platform's copy.
final class FakePickedCopy extends PlatformFile {
  FakePickedCopy(this.file);

  final File file;

  @override
  String get name => file.path.split(Platform.pathSeparator).last;

  @override
  Uri get uri => Uri.file(file.path);

  @override
  get xFile => throw UnimplementedError('not used by the app');

  @override
  Future<int> length() => file.length();

  @override
  Future<Uint8List> readAsBytes() => file.readAsBytes();

  @override
  Stream<Uint8List> readAsByteStream() =>
      file.openRead().map(Uint8List.fromList);
}

/// A picked file whose size claim and content are set by the test. The
/// content is produced in chunks on demand and counted, so a test sees how
/// much of it a reader pulled; reading it whole is refused, because that is
/// the unbounded read the bounded readers replace.
final class StreamedPlatformFile extends PlatformFile {
  StreamedPlatformFile(
    this.name, {
    required this.contentLength,
    this.claimedLength,
    this.chunk = 64 * 1024,
    this.fill = 0,
    this.allowWholeRead = false,
  });

  /// Lets [readAsBytes] answer, for a test about the bytes, not the read.
  final bool allowWholeRead;

  @override
  final String name;

  /// What [length] answers; null makes it throw, as for a size the platform
  /// does not know.
  final int? claimedLength;

  /// How many bytes the content really has.
  final int contentLength;
  final int chunk;
  final int fill;

  /// Bytes handed out so far.
  int pulled = 0;

  @override
  Uri get uri => Uri.parse('content://test/$name');

  @override
  get xFile => throw UnimplementedError('not used by the app');

  @override
  Future<int> length() async =>
      claimedLength ?? (throw const FileSystemException('size unknown'));

  @override
  Future<Uint8List> readAsBytes() async {
    if (!allowWholeRead) throw StateError('a whole-file read of $name');
    pulled += contentLength;
    return Uint8List(contentLength)..fillRange(0, contentLength, fill);
  }

  @override
  Stream<Uint8List> readAsByteStream() async* {
    var left = contentLength;
    while (left > 0) {
      final size = left < chunk ? left : chunk;
      left -= size;
      pulled += size;
      yield Uint8List(size)..fillRange(0, size, fill);
    }
  }
}

final class FakeFilePickerPlatform extends FilePickerPlatform {
  FakeFilePickerPlatform({this.copyRoot});

  /// Where picks are copied, as file_picker does on Android.
  final Directory? copyRoot;

  /// When set, the next dialog returns these files as they are, uncopied.
  List<PlatformFile>? nextFiles;

  /// What the next dialog returns: name to content, or a failure.
  Map<String, List<int>> nextPick = const {};

  /// Copies made before [failAfterCopies] are left behind and the dialog then
  /// throws [failure], as file_picker does when a later file of a pick fails.
  int? failAfterCopies;
  Object failure = StateError('file_picker_error');

  /// Names whose copy fails part way: half the bytes are left in the copy
  /// folder and the member is left out of the answer, as android_file_picker
  /// 1.0.1 does (`openFileStream` returns null, `addFile` skips it).
  Set<String> dropMembers = const {};

  /// Copies sit directly in [copyRoot], named after the picked file, as
  /// file_picker_darwin does on iOS; otherwise each pick gets a folder.
  bool flatCopies = false;

  int _pickCount = 0;
  int clearCalls = 0;
  final List<File> copies = [];

  /// Answer of the save dialog: a location, null when dismissed, or a throw.
  Uri? saveAnswer = Uri.parse('content://saved/document');
  bool saveFails = false;

  /// Called with the file name before the dialog answers, as iOS does when
  /// it stages the bytes in a temporary file.
  void Function(String fileName, Uint8List bytes)? onSave;
  final List<({String fileName, Uint8List bytes, String mimeType})> saves = [];

  Future<List<PlatformFile>> _pick() async {
    final files = nextFiles;
    if (files != null) {
      nextFiles = null;
      return files;
    }
    final root = copyRoot;
    if (root == null) throw StateError('no copy root');
    final folder = flatCopies
        ? root
        : (Directory('${root.path}/${1000 + _pickCount++}')
            ..createSync(recursive: true));
    final picked = <PlatformFile>[];
    var copied = 0;
    for (final entry in nextPick.entries) {
      if (failAfterCopies != null && copied == failAfterCopies) {
        throw failure;
      }
      final copy = File('${folder.path}/${entry.key}');
      if (dropMembers.contains(entry.key)) {
        copy.writeAsBytesSync(entry.value.sublist(0, entry.value.length ~/ 2));
        copies.add(copy);
        continue;
      }
      copy.writeAsBytesSync(entry.value);
      copies.add(copy);
      copied++;
      picked.add(FakePickedCopy(copy));
    }
    return picked;
  }

  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    final picked = await _pick();
    // The plugin answers a single pick whose copy failed with an error
    // (`handleFileResult`, "unknown_path"), not with "dismissed".
    if (picked.isEmpty && dropMembers.isNotEmpty) {
      throw PlatformException(code: 'unknown_path');
    }
    return picked.isEmpty ? null : picked.first;
  }

  @override
  Future<List<PlatformFile>> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) => _pick();

  @override
  Future<void> clearTemporaryFiles() async => clearCalls++;

  /// Answer of the folder dialog: a path, or null when dismissed.
  String? directoryAnswer;
  int directoryCalls = 0;

  @override
  Future<String?> getDirectoryPath({
    String? dialogTitle,
    String? initialDirectory,
    AndroidOptions androidOptions = const AndroidOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    directoryCalls++;
    return directoryAnswer;
  }

  @override
  Future<Uri?> saveFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    String? dialogTitle,
    String? initialDirectory,
    Function(FilePickerStatus)? onFileSaving,
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    saves.add((fileName: fileName, bytes: bytes, mimeType: mimeType));
    onSave?.call(fileName, bytes);
    if (saveFails) throw StateError('save_file_error');
    return saveAnswer;
  }
}
