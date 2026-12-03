library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/core/address_interval.dart';
import 'package:torque_obd/ecu_studio/flash/programming_backend.dart';
import 'package:torque_obd/ecu_studio/flash/programming_journal.dart';
import 'package:torque_obd/ecu_studio/flash/programming_state.dart';
import 'package:torque_obd/ecu_studio/flash/simulation/in_memory_journal_store.dart';

const String imageSha =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const String profileSha =
    'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';

/// A hand-written journal line. Key order is the documented schema order.
String line({
  String state = 'writing',
  String simulated = 'true',
  String backendKind = '"simulated"',
  String sessionId = '"session-0001"',
  int sequence = 5,
}) =>
    '{"schema_version":1,"sequence":$sequence,"session_id":$sessionId,'
    '"simulated":$simulated,"backend_kind":$backendKind,"state":"$state",'
    '"monotonic_us":100000000,"wall_time":"2026-01-01T12:00:00Z",'
    '"image_sha256":"$imageSha","profile_id":"flash_test_fixture",'
    '"profile_revision":1,"profile_hash":"$profileSha",'
    '"last_verified_region":null,'
    '"last_dispatch_certainty":"sent_and_acknowledged"}';

JournalRecord record({
  ProgrammingState state = ProgrammingState.writing,
  int sequence = 5,
  String sessionId = 'session-0001',
  AddressInterval? region,
  DispatchCertainty? certainty = DispatchCertainty.sentAndAcknowledged,
}) => JournalRecord(
  sequence: sequence,
  sessionId: sessionId,
  backendKind: BackendKind.simulated,
  state: state,
  monotonic: const Duration(seconds: 100),
  wallTime: '2026-01-01T12:00:00Z',
  imageSha256: imageSha,
  profileId: 'flash_test_fixture',
  profileRevision: 1,
  profileHash: profileSha,
  lastVerifiedRegion: region,
  lastDispatchCertainty: certainty,
);

void main() {
  group('record', () {
    test('encodes to the documented line', () {
      expect(record().encode(), line());
      expect(
        record(
          state: ProgrammingState.verifying,
          region: AddressInterval(start: 4096, length: 61184),
          certainty: null,
        ).encode(),
        contains(
          '"last_verified_region":{"start":4096,"length":61184},'
          '"last_dispatch_certainty":null}',
        ),
      );
    });

    test('has exactly the fourteen documented keys and no others', () {
      final keys = (jsonDecode(record().encode()) as Map).keys.toList();
      expect(keys, [
        'schema_version',
        'sequence',
        'session_id',
        'simulated',
        'backend_kind',
        'state',
        'monotonic_us',
        'wall_time',
        'image_sha256',
        'profile_id',
        'profile_revision',
        'profile_hash',
        'last_verified_region',
        'last_dispatch_certainty',
      ]);
    });

    test('holds no field an authorization could be rebuilt from', () {
      // Hand-typed: what an authorization is bound to and limited by
      // (GitLab #142: consent is never persisted as authority). A restart
      // would need every one of these; the journal has none of them.
      const authorityOnly = [
        'operation',
        'backup_sha256',
        'connection_generation',
        'lifecycle_epoch',
        'issued_at',
        'expires_at',
        'consent',
        'granted',
        'authorization',
      ];
      final keys = (jsonDecode(record().encode()) as Map).keys.toSet();
      for (final key in authorityOnly) {
        expect(keys, isNot(contains(key)), reason: key);
      }
      // A line carrying one of them is not a journal line at all.
      for (final key in authorityOnly) {
        expect(
          () => JournalRecord.parse(line().replaceFirst('{', '{"$key":1,')),
          throwsA(
            isA<JournalRecordRejected>().having(
              (e) => e.reason,
              'reason',
              JournalRecordRejection.unknownKey,
            ),
          ),
          reason: key,
        );
      }
    });

    test('parses its own line back', () {
      final parsed = JournalRecord.parse(line());
      expect(parsed.sequence, 5);
      expect(parsed.sessionId, 'session-0001');
      expect(parsed.simulated, isTrue);
      expect(parsed.backendKind, BackendKind.simulated);
      expect(parsed.state, ProgrammingState.writing);
      expect(parsed.monotonic, const Duration(seconds: 100));
      expect(parsed.imageSha256, imageSha);
      expect(parsed.profileHash, profileSha);
      expect(parsed.lastVerifiedRegion, isNull);
      expect(
        parsed.lastDispatchCertainty,
        DispatchCertainty.sentAndAcknowledged,
      );
    });

    test('rejects every malformed line with its reason', () {
      final cases = <String, (String, JournalRecordRejection)>{
        'not json': ('{"schema_version":1,', JournalRecordRejection.notJson),
        'torn half': (
          line().substring(0, line().length ~/ 2),
          JournalRecordRejection.notJson,
        ),
        'array': ('[1,2]', JournalRecordRejection.notAnObject),
        'unknown key': (
          line().replaceFirst('{', '{"authorization":"x",'),
          JournalRecordRejection.unknownKey,
        ),
        'missing key': (
          line().replaceFirst('"sequence":5,', ''),
          JournalRecordRejection.missingKey,
        ),
        'wrong type': (
          line().replaceFirst('"sequence":5', '"sequence":"5"'),
          JournalRecordRejection.wrongType,
        ),
        'schema 2': (
          line().replaceFirst('"schema_version":1', '"schema_version":99'),
          JournalRecordRejection.unsupportedSchemaVersion,
        ),
        'unknown state': (
          line(state: 'flashing'),
          JournalRecordRejection.invalidValue,
        ),
        'unknown backend': (
          line(backendKind: '"live"'),
          JournalRecordRejection.invalidValue,
        ),
        'unknown certainty': (
          line().replaceFirst('sent_and_acknowledged', 'ok'),
          JournalRecordRejection.invalidValue,
        ),
        'negative sequence': (
          line(sequence: -1),
          JournalRecordRejection.invalidValue,
        ),
        'negative clock': (
          line().replaceFirst('100000000', '-1'),
          JournalRecordRejection.invalidValue,
        ),
        // A VIN is uppercase and 17 characters; a session id is lowercase.
        'vin as session id': (
          line(sessionId: '"TELLTALE0TEST0001"'),
          JournalRecordRejection.invalidValue,
        ),
        'bad image hash': (
          line().replaceFirst(imageSha, 'abc'),
          JournalRecordRejection.invalidValue,
        ),
        'bad wall time': (
          line().replaceFirst('2026-01-01T12:00:00Z', 'yesterday'),
          JournalRecordRejection.invalidValue,
        ),
        'bad region': (
          line().replaceFirst(
            '"last_verified_region":null',
            '"last_verified_region":{"start":-1,"length":4}',
          ),
          JournalRecordRejection.invalidValue,
        ),
        'region with extra key': (
          line().replaceFirst(
            '"last_verified_region":null',
            '"last_verified_region":{"start":0,"length":4,"next":8}',
          ),
          JournalRecordRejection.invalidValue,
        ),
        'too long': (
          line().replaceFirst('{', '{${' ' * 2048}'),
          JournalRecordRejection.lineTooLong,
        ),
      };
      for (final entry in cases.entries) {
        expect(
          () => JournalRecord.parse(entry.value.$1),
          throwsA(
            isA<JournalRecordRejected>().having(
              (e) => e.reason,
              'reason',
              entry.value.$2,
            ),
          ),
          reason: entry.key,
        );
      }
    });

    test('a simulated record can never carry a live label', () {
      const inconsistent = JournalRecordRejection.inconsistentSimulationLabel;
      // The flag cannot be cleared on a simulated backend's record.
      expect(
        () => JournalRecord.parse(line(simulated: 'false')),
        throwsA(
          isA<JournalRecordRejected>().having(
            (e) => e.reason,
            'reason',
            inconsistent,
          ),
        ),
      );
      // A simulated record cannot name the device-verified state, whether
      // parsed or constructed.
      expect(
        () => JournalRecord.parse(line(state: 'verified')),
        throwsA(
          isA<JournalRecordRejected>().having(
            (e) => e.reason,
            'reason',
            inconsistent,
          ),
        ),
      );
      expect(
        () => record(state: ProgrammingState.verified),
        throwsA(
          isA<JournalRecordRejected>().having(
            (e) => e.reason,
            'reason',
            inconsistent,
          ),
        ),
      );
      // And the live gate accepts no simulated record in any state.
      for (final state in ProgrammingState.values) {
        if (state == ProgrammingState.verified) continue;
        final simulated = record(state: state);
        expect(simulated.simulated, isTrue);
        expect(acceptsAsLiveEvidence(simulated), isFalse, reason: '$state');
      }
    });
  });

  group('append', () {
    test('stores one line per record', () async {
      final store = InMemoryJournalStore();
      final journal = ProgrammingJournal(store);
      expect(await journal.append(record(sequence: 0)), isTrue);
      expect(await journal.append(record(sequence: 1)), isTrue);
      expect(store.lines, [line(sequence: 0), line(sequence: 1)]);
      expect(journal.healthy, isTrue);
    });

    test('a throwing store fails the append and latches', () async {
      final store = InMemoryJournalStore()
        ..failAppend(1, JournalFaultMode.appendThrows);
      final journal = ProgrammingJournal(store);
      expect(await journal.append(record(sequence: 0)), isTrue);
      expect(await journal.append(record(sequence: 1)), isFalse);
      expect(journal.healthy, isFalse);
      // The store works again, but one line is missing: the journal no
      // longer describes the session and stays failed.
      expect(await journal.append(record(sequence: 2)), isFalse);
      expect(store.lines, [line(sequence: 0)]);
      expect(store.appendCalls, 2);
    });

    test('a short write fails the append and leaves a torn line', () async {
      final store = InMemoryJournalStore()
        ..failAppend(0, JournalFaultMode.shortWrite);
      final journal = ProgrammingJournal(store);
      expect(await journal.append(record(sequence: 0)), isFalse);
      expect(journal.healthy, isFalse);
      expect(store.lines, hasLength(1));
      expect(store.lines.single.length, line(sequence: 0).length ~/ 2);
    });
  });

  group('restart assessment', () {
    Future<RestartAssessment> assess(
      List<String> lines, {
      void Function(InMemoryJournalStore store)? damage,
    }) async {
      final store = InMemoryJournalStore();
      for (final stored in lines) {
        await store.append(stored);
      }
      damage?.call(store);
      return ProgrammingJournal(store).assessRestart();
    }

    test('restart validates the path into each recorded phase', () async {
      const paths = {
        'awaiting_authorization': ['awaiting_authorization'],
        'prepared': ['awaiting_authorization', 'prepared'],
        'backing_up': ['awaiting_authorization', 'prepared', 'backing_up'],
        'refused': ['awaiting_authorization', 'refused'],
        'preflight': ['awaiting_authorization', 'preflight'],
        'interrupted': ['awaiting_authorization', 'prepared', 'interrupted'],
        'outcome_unknown': [
          'awaiting_authorization',
          'prepared',
          'outcome_unknown',
        ],
        'recovery_required': [
          'awaiting_authorization',
          'prepared',
          'outcome_unknown',
          'recovery_required',
        ],
      };
      for (final entry in paths.entries) {
        final assessment = await assess([
          for (final (index, state) in entry.value.indexed)
            line(state: state, sequence: index),
        ]);
        expect(assessment.journalReadable, isTrue);
        expect(assessment.lastRecord!.state.stableId, entry.key);
        expect(
          assessment.needsObservation,
          !{
            'awaiting_authorization',
            'refused',
            'preflight',
          }.contains(entry.key),
        );
      }
    });

    test('F14 completion cannot skip verification', () async {
      final assessment = await assess([
        line(state: 'writing', sequence: 0),
        line(state: 'completed_simulated', sequence: 1),
      ]);
      expect(assessment.kind, RestartKind.outcomeUnknown);
      final reopened = await assess([
        line(state: 'completed_simulated', sequence: 0),
        line(state: 'erasing', sequence: 1, sessionId: '"session-0002"'),
      ]);
      expect(reopened.kind, RestartKind.outcomeUnknown);
      expect(reopened.lastRecord!.sessionId, 'session-0001');
    });

    test(
      'F15 a verified first use provisions once; loss stays missing',
      () async {
        final store = InMemoryJournalStore.unprovisioned();
        expect((await store.readAll()).exists, isFalse);
        final journal = ProgrammingJournal(store);
        expect(
          (await journal.assessRestart()).kind,
          RestartKind.noPriorSession,
        );
        expect((await store.readAll()).exists, isTrue);
        store.deleteFile();
        expect(
          (await journal.assessRestart()).kind,
          RestartKind.journalMissing,
        );
        expect((await store.readAll()).exists, isFalse);
      },
    );

    test('F15 resolved history is compacted before exhaustion', () async {
      final store = InMemoryJournalStore();
      for (var i = 0; i < 2020; i++) {
        final id = '"session-${i.toString().padLeft(4, '0')}"';
        await store.append(
          line(state: 'awaiting_authorization', sequence: 0, sessionId: id),
        );
        await store.append(line(state: 'refused', sequence: 1, sessionId: id));
      }
      final assessment = await ProgrammingJournal(store).assessRestart();
      expect(assessment.kind, RestartKind.priorSessionClosed);
      expect(store.lines.length, lessThan(100));
    });

    test('a missing or empty store names no session to recover', () async {
      final missing = await assess(
        const [],
        damage: (store) => store.deleteFile(),
      );
      expect(missing.kind, RestartKind.journalMissing);
      expect(missing.derivedState, isNull);
      final empty = await assess(const []);
      expect(empty.kind, RestartKind.noPriorSession);
      expect(empty.derivedState, isNull);
    });

    test('a damaged journal is outcome-unknown, never a clean bill', () async {
      final torn = await assess([
        line(state: 'backup_verified', sequence: 0),
        line(sequence: 1),
      ], damage: (store) => store.corruptLastLine());
      expect(torn.kind, RestartKind.outcomeUnknown);
      expect(torn.journalReadable, isFalse);
      expect(torn.lastRecord!.state, ProgrammingState.backupVerified);

      // Even when every line before the damage says the session was closed.
      final tornAfterClosed = await assess([
        line(state: 'refused', sequence: 0),
        line(sequence: 1),
      ], damage: (store) => store.corruptLastLine());
      expect(tornAfterClosed.kind, RestartKind.outcomeUnknown);

      final unreadable = await assess([
        line(state: 'refused'),
      ], damage: (store) => store.readThrows = true);
      expect(unreadable.kind, RestartKind.outcomeUnknown);
      expect(unreadable.journalReadable, isFalse);
      expect(unreadable.lastRecord, isNull);

      final tooMany = await assess([
        for (var i = 0; i <= ProgrammingJournal.maxLines; i++)
          line(state: 'refused', sequence: i),
      ]);
      expect(ProgrammingJournal.maxLines, 4096);
      expect(tooMany.kind, RestartKind.outcomeUnknown);
      expect(tooMany.journalReadable, isFalse);
    });

    test('a normal record after journal damage cannot resolve it', () async {
      // What a failed append leaves, followed by the line a rebuilt session
      // writes after observing.
      final observed = await assess([
        line(state: 'erasing', sequence: 0),
        line(sequence: 1).substring(0, 60),
        line(state: 'recovery_required', sequence: 2),
      ]);
      expect(observed.kind, RestartKind.outcomeUnknown);
      expect(observed.lastRecord!.state, ProgrammingState.recoveryRequired);
      // The damage is still reported.
      expect(observed.journalReadable, isFalse);
      expect(observed.needsObservation, isTrue);
      // With the damaged line last, it does block.
      final unobserved = await assess([
        line(state: 'erasing', sequence: 0),
        line(sequence: 1).substring(0, 60),
      ]);
      expect(unobserved.kind, RestartKind.outcomeUnknown);
      expect(unobserved.needsObservation, isTrue);
      // Nothing but damage.
      final onlyDamage = await assess([line().substring(0, 60)]);
      expect(onlyDamage.kind, RestartKind.outcomeUnknown);
      expect(onlyDamage.lastRecord, isNull);
      expect(onlyDamage.needsObservation, isTrue);
    });

    test('a terminal record cannot conceal a sequence gap or another unresolved session', () async {
      final broken = await assess([
        line(state: 'awaiting_authorization', sequence: 0),
        line(state: 'refused', sequence: 2),
      ]);
      expect(broken.needsObservation, isTrue);
      final mixed = await assess([
        line(state: 'awaiting_authorization', sequence: 0),
        line(state: 'prepared', sequence: 1),
        line(
          state: 'awaiting_authorization',
          sequence: 0,
          sessionId: '"second-0001"',
        ),
        line(state: 'refused', sequence: 1, sessionId: '"second-0001"'),
      ]);
      expect(mixed.lastRecord!.sessionId, 'session-0001');
      expect(mixed.needsObservation, isTrue);
    });

    test('an assessment offers nothing that could be executed', () {
      // Structural: the assessment and the journal expose facts only. The
      // public members are listed here so that adding one is a reviewed
      // change.
      final source = RegExp(r'final class RestartAssessment \{([\s\S]*?)\n\}')
          .firstMatch(_journalSource())!
          .group(1)!;
      final members = [
        for (final match in RegExp(
          r'^\s+(?:final\s+[\w<>?]+\s+(\w+);|[\w<>?]+\s+get\s+(\w+))',
          multiLine: true,
        ).allMatches(source))
          match.group(1) ?? match.group(2),
      ];
      expect(members, [
        'kind',
        'lastRecord',
        'journalReadable',
        'needsObservation',
        'derivedState',
      ]);
      for (final word in const ['pending', 'resume', 'remaining', 'nextStep']) {
        expect(_journalSource(), isNot(contains(word)), reason: word);
      }
    });
  });
}

/// The journal library's code without its comments.
String _journalSource() => [
  for (final line in File(
    'lib/ecu_studio/flash/programming_journal.dart',
  ).readAsLinesSync())
    if (!line.trimLeft().startsWith('//')) line,
].join('\n');
