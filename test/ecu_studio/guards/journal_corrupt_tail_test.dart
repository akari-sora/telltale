import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/flash/programming_journal.dart';
import 'package:torque_obd/ecu_studio/flash/programming_state.dart';
import 'package:torque_obd/ecu_studio/flash/simulation/in_memory_journal_store.dart';

import '../flash/programming_journal_test.dart' show record;

void main() {
  test(
    'a corrupt suffix reopens a legally closed session for observation',
    () async {
      final store = InMemoryJournalStore();
      final journal = ProgrammingJournal(store);
      expect(
        await journal.append(
          record(state: ProgrammingState.awaitingAuthorization, sequence: 0),
        ),
        isTrue,
      );
      expect(
        await journal.append(
          record(state: ProgrammingState.refused, sequence: 1),
        ),
        isTrue,
      );
      expect(
        (await journal.assessRestart()).kind,
        RestartKind.priorSessionClosed,
      );

      await store.append('{"schema_version":');
      final restart = await ProgrammingJournal(store).assessRestart();
      expect(restart.kind, RestartKind.outcomeUnknown);
      expect(restart.journalReadable, isFalse);
      expect(restart.lastRecord?.state, ProgrammingState.refused);
    },
  );
}
