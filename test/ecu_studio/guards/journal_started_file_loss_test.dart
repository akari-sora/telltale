import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/flash/programming_journal.dart';
import 'package:torque_obd/ecu_studio/flash/programming_state.dart';
import 'package:torque_obd/ecu_studio/flash/simulation/file_journal_store.dart';

import '../flash/programming_journal_test.dart' show record;

void main() {
  test(
    'loss of the committed file after a prepared session is never first use',
    () async {
      final support = await Directory.systemTemp.createTemp('journal-loss-');
      addTearDown(() => support.delete(recursive: true));
      ProgrammingJournal reopen() =>
          ProgrammingJournal(FileJournalStore(support));
      final journal = reopen();
      expect((await journal.assessRestart()).kind, RestartKind.noPriorSession);
      expect(
        await journal.append(
          record(state: ProgrammingState.awaitingAuthorization, sequence: 0),
        ),
        isTrue,
      );
      expect(
        await journal.append(
          record(state: ProgrammingState.prepared, sequence: 1),
        ),
        isTrue,
      );
      expect((await reopen().assessRestart()).kind, RestartKind.outcomeUnknown);
      final history = File.fromUri(
        support.uri.resolve('ecu-studio-simulator/journal.jsonl'),
      );
      await history.delete();
      final relaunched = reopen();
      expect(
        (await relaunched.assessRestart()).kind,
        RestartKind.journalMissing,
      );
      expect(await history.exists(), isFalse);
      expect(await relaunched.admitsSequence('session-0002', 0), isFalse);
    },
  );
}
