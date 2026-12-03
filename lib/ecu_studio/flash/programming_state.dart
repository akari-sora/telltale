library;

// The states of a programming session and the only moves between them.
//
// The table is data so a test can compare it with a hand-typed copy and so
// the coverage recorder can say which states and moves a test run actually
// exercised (GitLab #142: traceable state coverage).

/// Where a programming session is.
enum ProgrammingState {
  /// The profile, identity or operation cannot be programmed at all.
  unsupported('unsupported'),

  /// Collecting blockers. Nothing was sent.
  preflight('preflight'),

  /// Preflight is clear; waiting for the operator's authorization.
  awaitingAuthorization('awaiting_authorization'),

  /// An authorization is held. Nothing mutating was sent yet.
  prepared('prepared'),

  /// Programming mode was entered and the ECU is being read.
  backingUp('backing_up'),

  /// The readback was checked. The last point from which a clean stop is
  /// possible.
  backupVerified('backup_verified'),
  erasing('erasing'),
  writing('writing'),
  verifying('verifying'),

  /// Verified on a device. Unreachable with a simulated backend.
  verified('verified'),

  /// Stopped before anything destructive, with nothing uncertain.
  refused('refused'),

  /// Stopped before anything destructive; the ECU must be observed before
  /// anything else is decided.
  interrupted('interrupted'),

  /// A mutating step may or may not have been executed.
  outcomeUnknown('outcome_unknown'),

  /// The ECU is known or assumed to be in an incomplete state.
  recoveryRequired('recovery_required'),

  /// The whole flow ran against a simulated backend. Not a device result.
  completedSimulated('completed_simulated');

  const ProgrammingState(this.stableId);

  /// Persisted identifier. Never the enum index or `.name`.
  final String stableId;

  /// No move leaves these.
  bool get isTerminal =>
      this == unsupported ||
      this == refused ||
      this == verified ||
      this == completedSimulated ||
      this == recoveryRequired;

  /// From the first erase on. There is no generic cancel in these states
  /// (GitLab #22, #142).
  bool get isDestructivePhase =>
      this == erasing || this == writing || this == verifying;

  static ProgrammingState? fromStableId(Object? id) {
    for (final value in values) {
      if (value.stableId == id) return value;
    }
    return null;
  }
}

/// One permitted move.
final class ProgrammingTransition {
  final ProgrammingState from;
  final ProgrammingState to;

  const ProgrammingTransition(this.from, this.to);

  @override
  bool operator ==(Object other) =>
      other is ProgrammingTransition && from == other.from && to == other.to;

  @override
  int get hashCode => Object.hash(from, to);

  @override
  String toString() => '${from.stableId} -> ${to.stableId}';
}

/// A move that is not in [programmingTransitions].
final class IllegalProgrammingTransition implements Exception {
  final ProgrammingState from;
  final ProgrammingState to;

  const IllegalProgrammingTransition(this.from, this.to);

  @override
  String toString() =>
      'IllegalProgrammingTransition(${from.stableId} -> ${to.stableId})';
}

/// States a session may begin in. `outcomeUnknown` and `recoveryRequired`
/// are entry states only for a session rebuilt from a journal.
const List<ProgrammingState> programmingEntryStates = [
  ProgrammingState.preflight,
  ProgrammingState.outcomeUnknown,
  ProgrammingState.recoveryRequired,
];

/// Every permitted move. Anything else throws.
const List<ProgrammingTransition> programmingTransitions = [
  ProgrammingTransition(
    ProgrammingState.preflight,
    ProgrammingState.unsupported,
  ),
  ProgrammingTransition(ProgrammingState.preflight, ProgrammingState.refused),
  ProgrammingTransition(
    ProgrammingState.preflight,
    ProgrammingState.awaitingAuthorization,
  ),
  ProgrammingTransition(
    ProgrammingState.awaitingAuthorization,
    ProgrammingState.prepared,
  ),
  ProgrammingTransition(
    ProgrammingState.awaitingAuthorization,
    ProgrammingState.refused,
  ),
  ProgrammingTransition(
    ProgrammingState.awaitingAuthorization,
    ProgrammingState.preflight,
  ),
  ProgrammingTransition(ProgrammingState.prepared, ProgrammingState.backingUp),
  ProgrammingTransition(ProgrammingState.prepared, ProgrammingState.preflight),
  ProgrammingTransition(ProgrammingState.prepared, ProgrammingState.refused),
  ProgrammingTransition(
    ProgrammingState.prepared,
    ProgrammingState.interrupted,
  ),
  ProgrammingTransition(
    ProgrammingState.prepared,
    ProgrammingState.outcomeUnknown,
  ),
  ProgrammingTransition(
    ProgrammingState.backingUp,
    ProgrammingState.backupVerified,
  ),
  ProgrammingTransition(ProgrammingState.backingUp, ProgrammingState.refused),
  ProgrammingTransition(
    ProgrammingState.backingUp,
    ProgrammingState.interrupted,
  ),
  ProgrammingTransition(
    ProgrammingState.backingUp,
    ProgrammingState.outcomeUnknown,
  ),
  ProgrammingTransition(
    ProgrammingState.backupVerified,
    ProgrammingState.erasing,
  ),
  ProgrammingTransition(
    ProgrammingState.backupVerified,
    ProgrammingState.verified,
  ),
  ProgrammingTransition(
    ProgrammingState.backupVerified,
    ProgrammingState.completedSimulated,
  ),
  ProgrammingTransition(
    ProgrammingState.backupVerified,
    ProgrammingState.refused,
  ),
  ProgrammingTransition(
    ProgrammingState.backupVerified,
    ProgrammingState.interrupted,
  ),
  ProgrammingTransition(
    ProgrammingState.backupVerified,
    ProgrammingState.outcomeUnknown,
  ),
  ProgrammingTransition(ProgrammingState.erasing, ProgrammingState.writing),
  ProgrammingTransition(
    ProgrammingState.erasing,
    ProgrammingState.outcomeUnknown,
  ),
  ProgrammingTransition(
    ProgrammingState.erasing,
    ProgrammingState.recoveryRequired,
  ),
  ProgrammingTransition(ProgrammingState.writing, ProgrammingState.verifying),
  ProgrammingTransition(
    ProgrammingState.writing,
    ProgrammingState.outcomeUnknown,
  ),
  ProgrammingTransition(
    ProgrammingState.writing,
    ProgrammingState.recoveryRequired,
  ),
  ProgrammingTransition(ProgrammingState.verifying, ProgrammingState.verified),
  ProgrammingTransition(
    ProgrammingState.verifying,
    ProgrammingState.completedSimulated,
  ),
  ProgrammingTransition(
    ProgrammingState.verifying,
    ProgrammingState.outcomeUnknown,
  ),
  ProgrammingTransition(
    ProgrammingState.verifying,
    ProgrammingState.recoveryRequired,
  ),
  ProgrammingTransition(
    ProgrammingState.interrupted,
    ProgrammingState.preflight,
  ),
  ProgrammingTransition(
    ProgrammingState.interrupted,
    ProgrammingState.recoveryRequired,
  ),
  ProgrammingTransition(
    ProgrammingState.outcomeUnknown,
    ProgrammingState.recoveryRequired,
  ),
];

/// Throws [IllegalProgrammingTransition] unless the move is in the table.
void checkProgrammingTransition(ProgrammingState from, ProgrammingState to) {
  for (final transition in programmingTransitions) {
    if (transition.from == from && transition.to == to) return;
  }
  throw IllegalProgrammingTransition(from, to);
}

/// What a set of runs exercised, against the full table.
final class ProgrammingCoverageSummary {
  final int stateCount;
  final int transitionCount;
  final List<ProgrammingState> visitedStates;
  final List<ProgrammingState> unvisitedStates;
  final List<ProgrammingTransition> exercisedTransitions;
  final List<ProgrammingTransition> unexercisedTransitions;

  /// States no move in the table leads to and that are not entry states.
  final List<ProgrammingState> unreachableStates;

  /// Non-terminal states with no move out.
  final List<ProgrammingState> deadEndStates;

  ProgrammingCoverageSummary._({
    required this.stateCount,
    required this.transitionCount,
    required this.visitedStates,
    required this.unvisitedStates,
    required this.exercisedTransitions,
    required this.unexercisedTransitions,
    required this.unreachableStates,
    required this.deadEndStates,
  });
}

/// Collects the states and moves sessions go through. One recorder may be
/// shared by many sessions; it holds no session state.
final class ProgrammingCoverageRecorder {
  final Set<ProgrammingState> _states = {};
  final Set<ProgrammingTransition> _transitions = {};

  void recordEntry(ProgrammingState state) => _states.add(state);

  void recordTransition(ProgrammingState from, ProgrammingState to) {
    _states.add(to);
    _transitions.add(ProgrammingTransition(from, to));
  }

  ProgrammingCoverageSummary summary() {
    final reachable = <ProgrammingState>{
      ...programmingEntryStates,
      for (final transition in programmingTransitions) transition.to,
    };
    final withExit = <ProgrammingState>{
      for (final transition in programmingTransitions) transition.from,
    };
    return ProgrammingCoverageSummary._(
      stateCount: ProgrammingState.values.length,
      transitionCount: programmingTransitions.length,
      visitedStates: List.unmodifiable([
        for (final state in ProgrammingState.values)
          if (_states.contains(state)) state,
      ]),
      unvisitedStates: List.unmodifiable([
        for (final state in ProgrammingState.values)
          if (!_states.contains(state)) state,
      ]),
      exercisedTransitions: List.unmodifiable([
        for (final transition in programmingTransitions)
          if (_transitions.contains(transition)) transition,
      ]),
      unexercisedTransitions: List.unmodifiable([
        for (final transition in programmingTransitions)
          if (!_transitions.contains(transition)) transition,
      ]),
      unreachableStates: List.unmodifiable([
        for (final state in ProgrammingState.values)
          if (!reachable.contains(state)) state,
      ]),
      deadEndStates: List.unmodifiable([
        for (final state in ProgrammingState.values)
          if (!state.isTerminal && !withExit.contains(state)) state,
      ]),
    );
  }
}
