import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/flash/programming_journal.dart';
import 'package:torque_obd/ecu_studio/flash/programming_state.dart';
import 'package:torque_obd/ecu_studio/flash/simulation/file_journal_store.dart';

import '../flash/programming_journal_test.dart' show record;

void main() {
  test(
    'a valid terminal record takes effect only after its commit newline',
    () async {
      final support = await Directory.systemTemp.createTemp(
        'journal-terminal-',
      );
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
      final terminal = record(state: ProgrammingState.refused, sequence: 1);
      final history = File.fromUri(
        support.uri.resolve('ecu-studio-simulator/journal.jsonl'),
      );
      await history.writeAsString(
        terminal.encode(),
        mode: FileMode.append,
        flush: true,
      );
      final torn = await reopen().assessRestart();
      expect(torn.kind, RestartKind.outcomeUnknown);
      expect(torn.journalReadable, isFalse);
      expect(torn.lastRecord?.state, ProgrammingState.awaitingAuthorization);

      await history.writeAsString('\n', mode: FileMode.append, flush: true);
      final committed = await reopen().assessRestart();
      expect(committed.kind, RestartKind.priorSessionClosed);
      expect(committed.journalReadable, isTrue);
      expect(committed.lastRecord?.state, ProgrammingState.refused);
    },
  );
}
