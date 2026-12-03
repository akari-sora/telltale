import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/flash/programming_journal.dart';
import 'package:torque_obd/ecu_studio/flash/simulation/file_journal_store.dart';

// An independent process opens the stable directory and attempts a shared
// POSIX lock. Only an exclusive writer can prevent that acquisition.
Future<bool> _readerCanLock(Directory support) async {
  final result = await Process.run('python3', [
    '-c',
    '''
import fcntl, os, sys
fd = os.open(sys.argv[1], os.O_RDONLY)
try:
    fcntl.flock(fd, fcntl.LOCK_SH | fcntl.LOCK_NB)
except BlockingIOError:
    sys.exit(75)
finally:
    os.close(fd)
''',
    support.path,
  ]);
  expect(result.exitCode, isIn([0, 75]), reason: result.stderr.toString());
  return result.exitCode == 0;
}

void main() {
  test(
    'an independent reader is locked out until the journal rename commits',
    () async {
      final support = await Directory.systemTemp.createTemp('journal-lock-');
      addTearDown(() => support.delete(recursive: true));
      bool? readerDuringRename;
      final store = FileJournalStore(
        support,
        renameFile: (staged, path) async {
          readerDuringRename = await _readerCanLock(support);
          return staged.rename(path);
        },
      );
      expect(
        await store.replace(const JournalStoreContent.firstUse(), ['old']),
        isTrue,
      );
      expect(await _readerCanLock(support), isTrue);
      expect(await store.replace(await store.readAll(), ['new']), isTrue);
      expect(readerDuringRename, isFalse);
      expect(await _readerCanLock(support), isTrue);
    },
    skip: Platform.isWindows,
  );
}
