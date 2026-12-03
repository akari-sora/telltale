library;

import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/flash/programming_journal.dart';
import 'package:torque_obd/ecu_studio/flash/simulation/file_journal_store.dart';
import 'package:torque_obd/ecu_studio/flash/simulation/journal_directory_sync.dart';

class _WorkerDirectory extends Fake implements Directory {
  _WorkerDirectory(this.realPath, this.caller);
  final String realPath;
  final SendPort caller;

  @override
  String get path {
    if (Isolate.current.controlPort == caller) {
      throw StateError('directory fsync ran on the caller isolate');
    }
    return realPath;
  }
}

Future<bool> _provisionInIsolate(String path, String label) => Isolate.run(
  () =>
      FileJournalStore(Directory(path))
          .replace(const JournalStoreContent.firstUse(), [label]),
);

void main() {
  late Directory support;
  late FileJournalStore store;
  late File history;
  setUp(() async {
    support = await Directory.systemTemp.createTemp('simulator-journal-');
    store = FileJournalStore(support);
    history = File.fromUri(
      support.uri.resolve('ecu-studio-simulator/journal.jsonl'),
    );
  });
  tearDown(() => support.delete(recursive: true));

  test('directory fsync finishes on a worker isolate before returning', () async {
    final directory = _WorkerDirectory(support.path, Isolate.current.controlPort);
    await Future<void>.sync(() => syncJournalDirectory(directory));
    final missing = Directory.fromUri(support.uri.resolve('missing/'));
    await expectLater(Future<void>.sync(() => syncJournalDirectory(missing)),
        throwsA(isA<FileSystemException>()));
  }, skip: Platform.isWindows);

  test(
    'only a never-provisioned directory may initialize an empty history',
    () async {
      final virgin = await store.readAll();
      expect(virgin.firstUse, isTrue);
      expect(
        (await ProgrammingJournal(store).assessRestart()).kind,
        RestartKind.noPriorSession,
      );
      expect(await history.readAsBytes(), isEmpty);
      await history.delete();
      final reopened = FileJournalStore(support);
      expect((await reopened.readAll()).firstUse, isFalse);
      expect(
        (await ProgrammingJournal(reopened).assessRestart()).kind,
        RestartKind.journalMissing,
      );
      expect(await reopened.replace(virgin, const []), isFalse);
      await expectLater(
        reopened.append('lost'),
        throwsA(isA<FileSystemException>()),
      );
      expect(await history.exists(), isFalse);
    },
  );

  test('an ambiguous lookup error cannot report a missing journal', () async {
    await ProgrammingJournal(store).assessRestart();
    await store.append('retained evidence');
    final parent = Zone.current;
    final read = IOOverrides.runZoned(
      store.readAll,
      fseGetType: (path, followLinks) => path == history.path
          ? Future.value(FileSystemEntityType.notFound)
          : parent.run(() => FileSystemEntity.type(path, followLinks: followLinks)),
    );
    await expectLater(read, throwsA(isA<FileSystemException>()));
    expect((await store.readAll()).lines, ['retained evidence']);
  });

  test('first use installs its empty journal before its provisioning marker', () async {
    final storeWithFailure = FileJournalStore(support, renameFile: (staged, target) async {
      expect(await staged.readAsString(), 'simulator-journal-v1\n');
      throw FileSystemException('marker install failed', target);
    });
    final prior = await ProgrammingJournal(storeWithFailure).assessRestart();
    expect(prior.journalReadable, isFalse);
    expect(prior.needsObservation, isTrue);
    expect(await history.exists(), isTrue, reason: 'the journal must precede the marker');
    expect(await history.readAsBytes(), isEmpty);
    expect((await ProgrammingJournal(store).assessRestart()).kind, RestartKind.noPriorSession);
  });

  test('only the exact empty first-use stage rolls forward beside a legacy marker', () async {
    final marker = File.fromUri(support.uri.resolve('ecu-studio-simulator.provisioned'));
    await marker.writeAsString('simulator-journal-v1\n', flush: true);
    final staged = File.fromUri(support.uri.resolve('ecu-studio-simulator.new/journal.jsonl'));
    await staged.create(recursive: true);
    await staged.writeAsString('not an empty first use');
    expect((await store.readSnapshot()).directoryMissing, isTrue);
    await staged.writeAsString('', flush: true);
    final alien = File.fromUri(staged.parent.uri.resolve('unrecognised'))..writeAsStringSync('keep');
    expect((await store.readSnapshot()).directoryMissing, isTrue);
    await alien.delete();
    final snapshot = await store.readSnapshot();
    expect(snapshot.directoryMissing, isFalse);
    expect(snapshot.content.exists, isTrue);
    expect(await history.readAsBytes(), isEmpty);
    await history.parent.delete(recursive: true);
    expect((await store.readSnapshot()).directoryMissing, isTrue);
  });

  for (final legacy in [false, true]) {
    test('loss of the journal directory cannot provision again (legacy=$legacy)', () async {
      if (legacy) {
        await history.create(recursive: true);
        await history.writeAsString('legacy evidence\n', flush: true);
        expect((await store.readAll()).lines, ['legacy evidence']);
      } else {
        final virgin = await store.readAll();
        expect(await store.replace(virgin, ['evidence']), isTrue);
      }
      await history.parent.delete(recursive: true);
      final reopened = FileJournalStore(support);
      expect((await reopened.readAll()).firstUse, isFalse);
      expect((await ProgrammingJournal(reopened).assessRestart()).kind, RestartKind.journalMissing);
      expect(await reopened.replace(const JournalStoreContent.firstUse(), []), isFalse);
      expect(await history.parent.exists(), isFalse);
    });
  }

  test('two wrappers serialize appends and stale replacement loses', () async {
    final second = FileJournalStore(support);
    expect(second.storageIdentity, same(store.storageIdentity));
    final virgin = await store.readAll();
    final races = await Future.wait([
      store.replace(virgin, []),
      second.replace(virgin, []),
    ]);
    expect(races, [true, false]);
    final empty = await second.readAll();
    expect(await Future.wait([store.append('one'), second.append('two')]), [
      3,
      3,
    ]);
    expect(await second.replace(empty, ['lost']), isFalse);
    expect(await history.readAsString(), 'one\ntwo\n');
  });

  test('journal-only compaction preserves the durable simulator model', () async {
    await ProgrammingJournal(store).assessRestart();
    await store.saveModel(null, 'checkpoint');
    await store.append('old audit');
    expect(await store.replace(await store.readAll(), const []), isTrue);
    expect(await store.readModel(), 'checkpoint');
    final empty = await store.readAll();
    expect(await store.resetSimulator(empty, 'stale'), isFalse);
    expect(await store.resetSimulator(empty, 'checkpoint'), isTrue);
    expect(await store.readModel(), isNull);
  });

  test('a torn final record stays damaged even if only the LF was lost', () async {
    await ProgrammingJournal(store).assessRestart();
    // A complete, legal v1 preflight record requires no recovery with its LF.
    const line =
        '{"schema_version":1,"sequence":0,"session_id":"session-0001","simulated":true,"backend_kind":"simulated","state":"preflight","monotonic_us":0,"wall_time":"2026-01-01T00:00:00Z","image_sha256":null,"profile_id":"fixture","profile_revision":1,"profile_hash":"0000000000000000000000000000000000000000000000000000000000000000","last_verified_region":null,"last_dispatch_certainty":null}';
    await store.append(line);
    expect(
      (await ProgrammingJournal(store).assessRestart()).kind,
      RestartKind.priorSessionClosed,
    );
    for (final torn in [line.substring(0, 70), line]) {
      await history.writeAsString('$line\n$torn', flush: true);
      final reopened = ProgrammingJournal(FileJournalStore(support));
      final assessment = await reopened.assessRestart();
      expect(assessment.kind, RestartKind.outcomeUnknown);
      expect(assessment.journalReadable, isFalse);
      await store.append('another record');
      final damaged = (await store.readAll()).lines[1];
      expect(
        () => JournalRecord.parse(damaged),
        throwsA(isA<JournalRecordRejected>()),
      );
    }
  });

  test(
    'competing isolates cannot both replace the same first-use snapshot',
    () async {
      final path = support.path;
      final writes = await Future.wait([
        for (final label in ['first', 'second'])
          _provisionInIsolate(path, label),
      ]);
      expect(writes.where((won) => won), hasLength(1));
      expect((await store.readAll()).lines, [
        writes.first ? 'first' : 'second',
      ]);
    },
  );

  test('failed rename preserves the committed file and a later replacement succeeds', () async {
    await ProgrammingJournal(store).assessRestart();
    await store.append('original');
    final expected = await store.readAll();
    final failed = FileJournalStore(
      support,
      renameFile: (staged, _) async {
        expect(await staged.readAsString(), 'replacement\n');
        return staged.rename('${support.path}/absent/journal.jsonl');
      },
    );
    await expectLater(
      failed.replace(expected, ['replacement']),
      throwsA(isA<FileSystemException>()),
    );
    expect(await history.readAsString(), 'original\n');
    expect((await FileJournalStore(support).readAll()).lines, ['original']);
    expect(await store.replace(expected, ['replacement']), isTrue);
    expect(await history.readAsString(), 'replacement\n');
  });
}
