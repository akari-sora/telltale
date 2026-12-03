import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/flash/programming_journal.dart';
import 'package:torque_obd/ecu_studio/flash/simulation/file_journal_store.dart';

class _AppendHandle extends Fake implements RandomAccessFile {
  final flushing = Completer<void>();
  final release = Completer<void>();
  final bytes = <int>[];
  bool closed = false;

  @override
  Future<int> length() async => bytes.length;

  @override
  Future<RandomAccessFile> writeFrom(
    List<int> buffer, [
    int start = 0,
    int? end,
  ]) async {
    bytes.addAll(buffer.sublist(start, end));
    return this;
  }

  @override
  Future<RandomAccessFile> flush() async {
    flushing.complete();
    await release.future;
    return this;
  }

  @override
  Future<void> close() async => closed = true;
}

class _AppendFile extends Fake implements File {
  _AppendFile(this.path, this.handle);

  @override
  final String path;
  final _AppendHandle handle;

  @override
  Future<RandomAccessFile> open({FileMode mode = FileMode.read}) async {
    expect(mode, FileMode.append);
    return handle;
  }
}

void main() {
  test(
    'append acknowledges the record only after its file flush completes',
    () async {
      final support = await Directory.systemTemp.createTemp('journal-flush-');
      addTearDown(() => support.delete(recursive: true));
      final store = FileJournalStore(support);
      expect(
        await store.replace(const JournalStoreContent.firstUse(), []),
        isTrue,
      );
      final handle = _AppendHandle();
      final file = _AppendFile(
        File.fromUri(support.uri.resolve('ecu-studio-simulator/journal.jsonl'))
            .path,
        handle,
      );
      await IOOverrides.runZoned(
        () async {
          var completed = false;
          final append = store
              .append('record')
              .whenComplete(() => completed = true);
          try {
            await Future.any([
              handle.flushing.future,
              append.then<void>((_) {}),
            ]);
            await Future<void>.delayed(Duration.zero);
            expect(handle.bytes, utf8.encode('record\n'));
            expect(
              handle.flushing.isCompleted,
              isTrue,
              reason: 'flush must start',
            );
            expect(completed, isFalse, reason: 'flush is still pending');
            expect(handle.closed, isFalse);
          } finally {
            handle.release.complete();
            await append;
          }
          expect(await append, 6);
          expect(handle.closed, isTrue);
        },
        createFile: (path) {
          expect(path, file.path);
          return file;
        },
      );
    },
  );
}
