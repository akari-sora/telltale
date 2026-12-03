import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/diagnostics/diagnostic_link.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_identity_reader.dart';
import 'package:torque_obd/state/artifact_operation_gate.dart';
import 'package:torque_obd/state/ecu_studio/logger_export_controller.dart';

import 'support/logger_harness.dart';

// Interrupt the file write after bytes reach disk, before the exporter can publish.
class _InterruptedWrite extends Fake implements File {
  _InterruptedWrite(this.file, this.written, this.release);
  final File file;
  final Completer<String> written;
  final Completer<void> release;

  @override
  String get path => file.path;

  @override
  Future<File> create({bool recursive = false, bool exclusive = false}) async {
    await file.create(recursive: recursive, exclusive: exclusive);
    return this;
  }

  @override
  Future<FileSystemEntity> delete({bool recursive = false}) => file.delete(recursive: recursive);

  @override
  Future<File> writeAsBytes(List<int> bytes, {FileMode mode = FileMode.write, bool flush = false}) async {
    await file.writeAsBytes(bytes.take(3).toList(), flush: true);
    written.complete(path);
    await release.future;
    throw const FileSystemException('partial CSV');
  }
}

class _PublishProbe extends Fake implements File {
  _PublishProbe(this.file, this.onRename);
  final File file;
  final Future<void> Function(File, String) onRename;

  @override
  String get path => file.path;
  @override
  Uri get uri => file.uri;
  @override
  Future<String> resolveSymbolicLinks() => file.resolveSymbolicLinks();
  @override
  Future<File> create({bool recursive = false, bool exclusive = false}) async {
    await file.create(recursive: recursive, exclusive: exclusive);
    return this;
  }

  bool flushed = false;
  @override
  Future<File> writeAsBytes(List<int> bytes, {FileMode mode = FileMode.write, bool flush = false}) async {
    await file.writeAsBytes(bytes, mode: mode, flush: flush);
    flushed = flush;
    return this;
  }

  @override
  Future<File> rename(String newPath) async {
    expect(flushed, isTrue);
    await onRename(file, newPath);
    return file.rename(newPath);
  }
}

class _SyncFailureDirectory extends Fake implements Directory {
  _SyncFailureDirectory(this.folder) : caller = Isolate.current.controlPort;
  final Directory folder;
  final SendPort caller;
  @override
  String get path {
    if (Isolate.current.controlPort != caller) throw const FileSystemException('directory fsync failed');
    return folder.path;
  }
  @override
  Uri get uri => folder.uri;
  @override
  Directory get parent => folder.parent;
  @override
  Future<Directory> createTemp([String? prefix]) => folder.createTemp(prefix);
  @override
  Stream<FileSystemEntity> list({bool recursive = false, bool followLinks = true}) =>
      folder.list(recursive: recursive, followLinks: followLinks);
}

const _interval = Duration(milliseconds: 100);

void main() {
  late Directory root;
  late Directory logs;
  late LoggerHarness h;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('logger_export_test');
    logs = Directory('${root.path}/ecu_studio/logs');
    h = LoggerHarness(exportDirectory: logs);
  });

  tearDown(() async {
    expect(h.link.unscripted, 0);
    h.dispose();
    await root.delete(recursive: true);
  });

  LoggerExportController controller() =>
      h.container.read(ecuStudioLoggerExportProvider.notifier);

  /// Three cycles 100 ms apart: two answered, one not.
  Future<void> tinySession() async {
    await h.ready();
    h.select(['P1', 'P2']);
    await h.start();
    h.link.script
      ..add(LinkStep.reply([0xE8, 0x80, 0x3C]))
      ..add(LinkStep.reply([0xE8, 0xFF, 0x00]))
      ..add(LinkStep.status(DiagnosticResponseStatus.noData));
    await h.time.advance(_interval * 2);
    h.runController.stop();
  }

  test('an interrupted CSV is private during writing and after failure', () async {
    await tinySession();
    final written = Completer<String>();
    final release = Completer<void>();
    final parent = Zone.current;
    final pending = IOOverrides.runZoned(
      () => controller().export(),
      createFile: (path) {
        final file = parent.run(() => File(path));
        return path.endsWith('/data') ? _InterruptedWrite(file, written, release) : file;
      },
    );
    final partial = await written.future;
    // An independent reader has no shared artifact gate. Its view of the
    // partial disk contents is also what a new process would see after a crash.
    final observer = LoggerHarness(exportDirectory: logs);
    addTearDown(observer.dispose);
    final store = observer.container.read(ecuStudioLoggerExportStoreProvider);
    final relativePath = partial.substring(logs.path.length + 1);
    final inFlight = await store.list();
    final copyByFinalName = await store.read('ssm-log-20261202T101530Z.csv');
    final copyByStagingPath = await store.read(relativePath);
    release.complete();
    await pending;
    expect(inFlight.files, isEmpty);
    expect(copyByFinalName.bytes, isNull);
    expect(copyByStagingPath.bytes, isNull);
    expect(h.export.failure, LoggerExportFailure.storageFailure);
    expect(h.export.path, isNull);
    expect((await store.list()).files, isEmpty);
    expect((await store.read('ssm-log-20261202T101530Z.csv')).bytes, isNull);
    expect((await store.read(relativePath)).bytes, isNull);
  });

  test('CSV publication renames the flushed private file under the artifact gate', () async {
    await tinySession();
    await logs.create(recursive: true);
    final occupied = Link('${logs.path}/ssm-log-20261202T101530Z.csv');
    await occupied.create('${root.path}/absent');
    final parent = Zone.current;
    final gate = h.container.read(artifactOperationGateProvider);
    String? renamedFrom;
    await IOOverrides.runZoned(
      () => controller().export(),
      createFile: (path) {
        final file = parent.run(() => File(path));
        if (!path.endsWith('/data')) return file;
        return _PublishProbe(file, (staged, destination) async {
          expect(gate.snapshot.isIdle, isFalse);
          expect(await staged.readAsString(), startsWith('Time (msec),'));
          expect(await FileSystemEntity.type(destination, followLinks: false), FileSystemEntityType.notFound);
          renamedFrom = staged.path;
        });
      },
    );
    expect(renamedFrom, isNotNull, reason: 'publication must call File.rename on the flushed CSV');
    expect(h.export.path, '${logs.path}/ssm-log-20261202T101530Z-1.csv');
    expect(await File(renamedFrom!).exists(), isFalse);
    expect(await occupied.target(), '${root.path}/absent');
  }, skip: Platform.isWindows);

  test('a directory sync failure after CSV rename cannot report a successful export', () async {
    h.dispose();
    await logs.create(recursive: true);
    h = LoggerHarness(exportDirectory: _SyncFailureDirectory(logs));
    await tinySession();
    await controller().export();
    final published = File('${logs.path}/ssm-log-20261202T101530Z.csv');
    expect(await published.readAsString(), startsWith('Time (msec),'));
    expect(h.export.failure, LoggerExportFailure.storageFailure);
    expect(h.export.path, isNull);
    expect(h.container.read(artifactOperationGateProvider).snapshot.isIdle, isTrue);
  }, skip: Platform.isWindows);

  test('the next CSV export removes only its recorded interrupted payload', () async {
    await tinySession();
    controller().setIncludeEcuId(true);
    final written = Completer<String>();
    final release = Completer<void>();
    final parent = Zone.current;
    final pending = IOOverrides.runZoned(
      () => controller().export(),
      createFile: (path) {
        final file = parent.run(() => File(path));
        return path.endsWith('/data') ? _InterruptedWrite(file, written, release) : file;
      },
    );
    final staged = File(await written.future);
    // Save precisely the directory entries a new process would inherit.
    final captured = <String, List<int>>{
      await for (final file in staged.parent.list())
        if (file is File) file.uri.pathSegments.last: await file.readAsBytes(),
    };
    release.complete();
    await pending;
    await staged.parent.create();
    for (final entry in captured.entries) {
      await File.fromUri(staged.parent.uri.resolve(entry.key)).writeAsBytes(entry.value);
    }
    await staged.writeAsString('# ECU ID: 5B125A4007');
    final extra = File.fromUri(staged.parent.uri.resolve('unrelated'))..writeAsStringSync('keep');
    final legacy = File('${logs.path}/.pending-unrecorded/data');
    await legacy.create(recursive: true);
    await legacy.writeAsString('foreign');
    final linked = Link('${logs.path}/.pending-linked');
    await linked.create(legacy.parent.path);

    h.dispose();
    h = LoggerHarness(exportDirectory: logs);
    await tinySession();
    await controller().export();
    expect(h.export.failure, isNull);
    expect(await staged.exists(), isFalse, reason: 'the recorded staging payload survived the next export');
    expect(await extra.readAsString(), 'keep');
    expect(await legacy.readAsString(), 'foreign');
    expect(await linked.target(), legacy.parent.path);
  }, skip: Platform.isWindows);

  test('the file name carries the UTC second and a collision suffix', () {
    final local = DateTime.utc(2026, 1, 2, 3, 4, 5).toLocal();
    expect(loggerExportFileName(local, 0), 'ssm-log-20260102T030405Z.csv');
    expect(loggerExportFileName(local, 2), 'ssm-log-20260102T030405Z-2.csv');
  });

  test('the export is the session as CSV, without the ECU id', () async {
    await tinySession();
    await controller().export();
    expect(h.export.failure, isNull);
    expect(h.export.rowCount, 3);
    expect(h.export.path, '${logs.path}/ssm-log-20261202T101530Z.csv');
    // 0x80*100/255 = 50.196 -> 50.20; 0x3C-40 = 20; 0xFF -> 100.00; 0 -> -40.
    expect(
      await File(h.export.path!).readAsString(),
      'Time (msec),Test Load (%),Test Temp (C)\n'
      '0,50.20,20\n'
      '100,100.00,-40\n'
      '200,,\n',
    );
  });

  test('the ECU id is written only when the option is ticked', () async {
    await tinySession();
    expect(h.export.includeEcuId, isFalse);
    controller().setIncludeEcuId(true);
    await controller().export();
    expect(
      await File(h.export.path!).readAsString(),
      '# ECU ID: 5B125A4007\n'
      'Time (msec),Test Load (%),Test Temp (C)\n'
      '0,50.20,20\n'
      '100,100.00,-40\n'
      '200,,\n',
    );
    expect(h.export.path, isNot(contains('5B125A4007')));
  });

  test('disconnected rig samples retain simulated CSV and file provenance', () async {
    await h.ready(origin: IdentityOrigin.rigNetwork);
    h.select(['P1']);
    await h.start();
    h.link.script.add(LinkStep.reply([0xE8, 0x80]));
    await h.time.advance(Duration.zero);
    h.retireLink();
    expect(h.run.bufferedCount, 1);
    await controller().export();
    final file = File(h.export.path!);
    expect((await file.readAsLines()).first,
        '# Source: simulated adapter (rig build, network simulator)');
    expect(file.uri.pathSegments.last, startsWith('ssm-log-simulated-rig-network-'));
    expect(h.run.origin, IdentityOrigin.rigNetwork);
  });

  test('a refused new start keeps the origin and columns of the buffered run', () async {
    await h.ready(origin: IdentityOrigin.rigNetwork);
    h.select(['P1']);
    await h.start();
    h.link.script.add(LinkStep.reply([0xE8, 0x80]));
    await h.time.advance(Duration.zero);
    h.runController.stop();
    h.select(['P1']); // Deselect the only signal, then attempt a new run.
    await h.runController.start();
    expect(h.run.startFailure, isNotNull);
    h.retireLink();
    await controller().export();
    expect(await File(h.export.path!).readAsLines(), [
      '# Source: simulated adapter (rig build, network simulator)',
      'Time (msec),Test Load (%)',
      '0,50.20',
    ]);
  });

  test('a second export never overwrites the first', () async {
    await tinySession();
    await controller().export();
    final first = h.export.path!;
    controller().setIncludeEcuId(true);
    await controller().export();
    final second = h.export.path!;
    expect(second, '${logs.path}/ssm-log-20261202T101530Z-1.csv');
    expect(await File(first).readAsString(), isNot(contains('ECU ID')));
    expect(await File(second).readAsString(), contains('ECU ID'));
    expect(logs.listSync(), hasLength(2));
  });

  test('the export covers only what the bounded buffer still holds', () async {
    h.dispose();
    h = LoggerHarness(
      exportDirectory: logs,
      profile: testProfile(sampleBufferCap: 2),
    );
    await tinySession();
    expect(h.run.droppedCount, 1);
    await controller().export();
    expect(h.export.rowCount, 2);
    expect(
      await File(h.export.path!).readAsString(),
      'Time (msec),Test Load (%),Test Temp (C)\n'
      '0,100.00,-40\n'
      '100,,\n',
    );
  });

  test('nothing is written without samples', () async {
    await h.ready();
    await controller().export();
    expect(h.export.failure, LoggerExportFailure.noSamples);
    expect(h.export.path, isNull);
    expect(logs.existsSync(), isFalse);
  });

  test('nothing is written by logging alone', () async {
    await tinySession();
    expect(logs.existsSync(), isFalse);
  });

  test('a busy artifact gate refuses the export', () async {
    await tinySession();
    final gate = h.container.read(artifactOperationGateProvider);
    final other = gate.tryAcquire('other', ArtifactOperation.record);
    await controller().export();
    expect(h.export.failure, LoggerExportFailure.busy);
    expect(logs.existsSync(), isFalse);
    gate.release(other.token!);
    await controller().export();
    expect(h.export.failure, isNull);
    expect(gate.snapshot.isIdle, isTrue);
  });

  test('a storage failure is reported and releases the gate', () async {
    h.dispose();
    // A regular file where the directory should be.
    final blocker = File('${root.path}/blocked')..writeAsStringSync('x');
    h = LoggerHarness(exportDirectory: Directory('${blocker.path}/logs'));
    await tinySession();
    await controller().export();
    expect(h.export.failure, LoggerExportFailure.storageFailure);
    expect(h.export.path, isNull);
    expect(
      h.container.read(artifactOperationGateProvider).snapshot.isIdle,
      isTrue,
    );
  });

  test('starting a new run clears the last export result', () async {
    await tinySession();
    controller().setIncludeEcuId(true);
    await controller().export();
    expect(h.export.path, isNotNull);
    await h.start();
    expect(h.export.path, isNull);
    expect(h.export.includeEcuId, isTrue);
    h.runController.stop();
  });
}
