library;

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/flash/programming_state.dart';

/// Hand-typed copy of the transition table, as stable ids. It is written
/// from the packet's rules, not generated from the code.
const List<(String, String)> handTypedTransitions = [
  ('preflight', 'unsupported'),
  ('preflight', 'refused'),
  ('preflight', 'awaiting_authorization'),
  ('awaiting_authorization', 'prepared'),
  ('awaiting_authorization', 'refused'),
  ('awaiting_authorization', 'preflight'),
  ('prepared', 'backing_up'),
  ('prepared', 'preflight'),
  ('prepared', 'refused'),
  ('prepared', 'interrupted'),
  ('prepared', 'outcome_unknown'),
  ('backing_up', 'backup_verified'),
  ('backing_up', 'refused'),
  ('backing_up', 'interrupted'),
  ('backing_up', 'outcome_unknown'),
  ('backup_verified', 'erasing'),
  ('backup_verified', 'verified'),
  ('backup_verified', 'completed_simulated'),
  ('backup_verified', 'refused'),
  ('backup_verified', 'interrupted'),
  ('backup_verified', 'outcome_unknown'),
  ('erasing', 'writing'),
  ('erasing', 'outcome_unknown'),
  ('erasing', 'recovery_required'),
  ('writing', 'verifying'),
  ('writing', 'outcome_unknown'),
  ('writing', 'recovery_required'),
  ('verifying', 'verified'),
  ('verifying', 'completed_simulated'),
  ('verifying', 'outcome_unknown'),
  ('verifying', 'recovery_required'),
  ('interrupted', 'preflight'),
  ('interrupted', 'recovery_required'),
  ('outcome_unknown', 'recovery_required'),
];

void main() {
  test('there are exactly fifteen states with these stable ids', () {
    expect(
      [for (final state in ProgrammingState.values) state.stableId],
      [
        'unsupported',
        'preflight',
        'awaiting_authorization',
        'prepared',
        'backing_up',
        'backup_verified',
        'erasing',
        'writing',
        'verifying',
        'verified',
        'refused',
        'interrupted',
        'outcome_unknown',
        'recovery_required',
        'completed_simulated',
      ],
    );
    expect(ProgrammingState.values, hasLength(15));
    for (final state in ProgrammingState.values) {
      expect(ProgrammingState.fromStableId(state.stableId), state);
    }
    expect(ProgrammingState.fromStableId('Verified'), isNull);
    expect(ProgrammingState.fromStableId(null), isNull);
  });

  test('the transition table equals the hand-typed copy', () {
    expect([
      for (final transition in programmingTransitions)
        (transition.from.stableId, transition.to.stableId),
    ], handTypedTransitions);
    expect(programmingTransitions, hasLength(34));
    expect(programmingTransitions.toSet(), hasLength(34));
  });

  test('every move outside the table throws, every move inside passes', () {
    final allowed = handTypedTransitions.toSet();
    var refused = 0;
    for (final from in ProgrammingState.values) {
      for (final to in ProgrammingState.values) {
        void move() => checkProgrammingTransition(from, to);
        if (allowed.contains((from.stableId, to.stableId))) {
          expect(move, returnsNormally, reason: '$from -> $to');
        } else {
          refused++;
          expect(
            move,
            throwsA(
              isA<IllegalProgrammingTransition>()
                  .having((e) => e.from, 'from', from)
                  .having((e) => e.to, 'to', to),
            ),
            reason: '$from -> $to',
          );
        }
      }
    }
    // 15 * 15 = 225 ordered pairs, 34 allowed, 191 refused.
    expect(refused, 191);
  });

  test('the moves that must never exist are refused', () {
    const forbidden = [
      // Acknowledgement or a finished write is not success.
      (ProgrammingState.writing, ProgrammingState.verified),
      (ProgrammingState.writing, ProgrammingState.completedSimulated),
      (ProgrammingState.erasing, ProgrammingState.verified),
      // An uncertain or failed run never continues.
      (ProgrammingState.outcomeUnknown, ProgrammingState.prepared),
      (ProgrammingState.outcomeUnknown, ProgrammingState.erasing),
      (ProgrammingState.outcomeUnknown, ProgrammingState.writing),
      (ProgrammingState.outcomeUnknown, ProgrammingState.preflight),
      (ProgrammingState.recoveryRequired, ProgrammingState.preflight),
      (ProgrammingState.recoveryRequired, ProgrammingState.erasing),
      (ProgrammingState.interrupted, ProgrammingState.prepared),
      (ProgrammingState.interrupted, ProgrammingState.backingUp),
      // No way round the authorization or the backup check.
      (ProgrammingState.preflight, ProgrammingState.prepared),
      (ProgrammingState.awaitingAuthorization, ProgrammingState.backingUp),
      (ProgrammingState.prepared, ProgrammingState.erasing),
      (ProgrammingState.backingUp, ProgrammingState.erasing),
      // No clean stop once the destructive phase began.
      (ProgrammingState.erasing, ProgrammingState.refused),
      (ProgrammingState.writing, ProgrammingState.refused),
      (ProgrammingState.verifying, ProgrammingState.refused),
      (ProgrammingState.erasing, ProgrammingState.interrupted),
      (ProgrammingState.writing, ProgrammingState.preflight),
    ];
    for (final (from, to) in forbidden) {
      expect(
        () => checkProgrammingTransition(from, to),
        throwsA(isA<IllegalProgrammingTransition>()),
        reason: '$from -> $to',
      );
    }
  });

  test('terminal and destructive sets are as specified', () {
    expect(
      [
        for (final state in ProgrammingState.values)
          if (state.isTerminal) state.stableId,
      ],
      [
        'unsupported',
        'verified',
        'refused',
        'recovery_required',
        'completed_simulated',
      ],
    );
    expect(
      [
        for (final state in ProgrammingState.values)
          if (state.isDestructivePhase) state.stableId,
      ],
      ['erasing', 'writing', 'verifying'],
    );
    // No move leaves a terminal state.
    for (final (from, _) in handTypedTransitions) {
      expect(ProgrammingState.fromStableId(from)!.isTerminal, isFalse);
    }
    expect(
      [for (final state in programmingEntryStates) state.stableId],
      ['preflight', 'outcome_unknown', 'recovery_required'],
    );
  });

  test('the coverage summary reports reachability, exits and what ran', () {
    final recorder = ProgrammingCoverageRecorder();
    final empty = recorder.summary();
    expect(empty.stateCount, 15);
    expect(empty.transitionCount, 34);
    // Structural: every state can be reached and every non-terminal state
    // has a way out.
    expect(empty.unreachableStates, isEmpty);
    expect(empty.deadEndStates, isEmpty);
    expect(empty.visitedStates, isEmpty);
    expect(empty.unvisitedStates, hasLength(15));
    expect(empty.unexercisedTransitions, hasLength(34));

    recorder
      ..recordEntry(ProgrammingState.preflight)
      ..recordTransition(ProgrammingState.preflight, ProgrammingState.refused);
    final one = recorder.summary();
    expect(one.visitedStates, [
      ProgrammingState.preflight,
      ProgrammingState.refused,
    ]);
    expect(one.unvisitedStates, hasLength(13));
    expect(one.exercisedTransitions, [
      const ProgrammingTransition(
        ProgrammingState.preflight,
        ProgrammingState.refused,
      ),
    ]);
    expect(one.unexercisedTransitions, hasLength(33));
  });
}
