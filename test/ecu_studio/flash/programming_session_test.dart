library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/core/address_interval.dart';
import 'package:torque_obd/ecu_studio/core/content_hash.dart';
import 'package:torque_obd/ecu_studio/flash/programming_backend.dart';
import 'package:torque_obd/ecu_studio/flash/programming_journal.dart';
import 'package:torque_obd/ecu_studio/flash/programming_preflight.dart';
import 'package:torque_obd/ecu_studio/flash/programming_requirements.dart';
import 'package:torque_obd/ecu_studio/flash/programming_session.dart';
import 'package:torque_obd/ecu_studio/flash/programming_state.dart';
import 'package:torque_obd/ecu_studio/flash/simulation/in_memory_journal_store.dart';
import 'package:torque_obd/ecu_studio/flash/simulation/simulated_backend.dart';
import 'package:torque_obd/ecu_studio/flash/simulation/simulated_ecu.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_identity_reader.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_backup_manifest.dart';

import 'support/flash_fixtures.dart';

// Every expectation in this file is hand-typed from the geometry in
// support/flash_fixtures.dart:
//   reads per pass  65536 / 4096            = 16
//   erases          2 regions               = 2   (61184 + 256 = 61440 bytes)
//   writes          61184 / 256 + 256 / 256 = 240 (61440 bytes)
//   a complete run  identify, supply, enter, 16 reads, supply, identify,
//                   2 erases, 240 writes, 2 verifies, leave, observe
//                                           = 268 calls, 244 of them mutating
// None is derived from the session's own region lists or counters.

/// The journal of every run up to and including `backup_verified`.
const List<String> p4 = [
  'awaiting_authorization',
  'prepared',
  'backing_up',
  'backup_verified',
];

typedef Mutating = ({int enter, int erase, int write, int leave});

/// One row of the fault matrix: a fault at a named step, and the
/// hand-typed result.
final class FaultRow {
  final String name;
  final FaultKind kind;
  final BackendStep step;
  final int occurrence;
  final int? partialBytes;
  final int? millivolts;
  final bool replaceUnit;

  final ProgrammingState state;
  final SessionStopReason reason;
  final DispatchCertainty certainty;
  final InterruptionClass? interruption;
  final Mutating mutating;
  final SimulatedEcuCounters ecu;
  final List<String> journal;

  /// Whether the flash ends up holding the whole edited image. True in
  /// some rows that must still not be reported as success.
  final bool flashHoldsEditedImage;

  /// Where observation leaves the session. Only a run that provably sent
  /// nothing, with the ECU then seen untouched, goes back to preflight.
  final ProgrammingState afterObservation;

  const FaultRow(
    this.name, {
    required this.kind,
    required this.step,
    required this.occurrence,
    required this.state,
    required this.reason,
    required this.certainty,
    required this.interruption,
    required this.mutating,
    required this.ecu,
    required this.journal,
    this.partialBytes,
    this.millivolts,
    this.replaceUnit = false,
    this.flashHoldsEditedImage = false,
    this.afterObservation = ProgrammingState.recoveryRequired,
  });

  FaultPlan get plan => FaultPlan([
    FaultInjection(
      kind: kind,
      step: step,
      occurrence: occurrence,
      partialBytes: partialBytes,
      millivolts: millivolts,
      replacementInstanceId: replaceUnit ? 'unit-b' : null,
      replacementFlash: replaceUnit ? otherUnitBytes() : null,
    ),
  ]);
}

const DispatchCertainty ack = DispatchCertainty.sentAndAcknowledged;

/// All 240 writes and both erases happened.
final SimulatedEcuCounters allWritten = counters(
  enters: 1,
  erases: 2,
  writes: 240,
  bytesErased: 61440,
  bytesWritten: 61440,
);

final List<FaultRow> faultMatrix = [
  // --- link loss -----------------------------------------------------------
  FaultRow(
    'link lost before the enter request left',
    kind: FaultKind.linkLossBeforeBytes,
    step: BackendStep.enterProgramming,
    occurrence: 0,
    state: ProgrammingState.interrupted,
    reason: SessionStopReason.dispatchNotSent,
    certainty: DispatchCertainty.provenNotSent,
    interruption: InterruptionClass.provenNotSent,
    mutating: (enter: 1, erase: 0, write: 0, leave: 0),
    ecu: counters(),
    journal: const ['awaiting_authorization', 'prepared', 'interrupted'],
  ),
  FaultRow(
    'link lost before the first erase left',
    kind: FaultKind.linkLossBeforeBytes,
    step: BackendStep.eraseRegion,
    occurrence: 0,
    state: ProgrammingState.recoveryRequired,
    reason: SessionStopReason.dispatchNotSent,
    certainty: DispatchCertainty.provenNotSent,
    interruption: InterruptionClass.programmingInProgress,
    mutating: (enter: 1, erase: 1, write: 0, leave: 0),
    ecu: counters(enters: 1),
    journal: const [...p4, 'erasing', 'recovery_required'],
  ),
  FaultRow(
    'link lost before write block 5 left',
    kind: FaultKind.linkLossBeforeBytes,
    step: BackendStep.writeBlock,
    occurrence: 5,
    state: ProgrammingState.recoveryRequired,
    reason: SessionStopReason.dispatchNotSent,
    certainty: DispatchCertainty.provenNotSent,
    interruption: InterruptionClass.programmingInProgress,
    mutating: (enter: 1, erase: 2, write: 6, leave: 0),
    // 5 blocks of 256 = 1280 bytes.
    ecu: counters(
      enters: 1,
      erases: 2,
      writes: 5,
      bytesErased: 61440,
      bytesWritten: 1280,
    ),
    journal: const [...p4, 'erasing', 'writing', 'recovery_required'],
  ),
  FaultRow(
    'link lost after 100 bytes of write block 5',
    kind: FaultKind.linkLossAfterPartialBytes,
    step: BackendStep.writeBlock,
    occurrence: 5,
    partialBytes: 100,
    state: ProgrammingState.outcomeUnknown,
    reason: SessionStopReason.dispatchUncertain,
    certainty: DispatchCertainty.partiallySentOrUnknown,
    interruption: InterruptionClass.unknownOutcome,
    mutating: (enter: 1, erase: 2, write: 6, leave: 0),
    // 5 * 256 + 100 = 1380 bytes; the partial block counts as a write.
    ecu: counters(
      enters: 1,
      erases: 2,
      writes: 6,
      bytesErased: 61440,
      bytesWritten: 1380,
    ),
    journal: const [...p4, 'erasing', 'writing', 'outcome_unknown'],
  ),
  FaultRow(
    'link lost part way through the second erase request',
    kind: FaultKind.linkLossAfterPartialBytes,
    step: BackendStep.eraseRegion,
    occurrence: 1,
    state: ProgrammingState.outcomeUnknown,
    reason: SessionStopReason.dispatchUncertain,
    certainty: DispatchCertainty.partiallySentOrUnknown,
    interruption: InterruptionClass.unknownOutcome,
    mutating: (enter: 1, erase: 2, write: 0, leave: 0),
    ecu: counters(enters: 1, erases: 1, bytesErased: 61184),
    journal: const [...p4, 'erasing', 'outcome_unknown'],
  ),
  FaultRow(
    'link lost after the ECU accepted the first erase, before its reply',
    kind: FaultKind.linkLossAfterAcceptanceBeforeReply,
    step: BackendStep.eraseRegion,
    occurrence: 0,
    state: ProgrammingState.outcomeUnknown,
    reason: SessionStopReason.dispatchUncertain,
    certainty: DispatchCertainty.sentNoAnswer,
    interruption: InterruptionClass.unknownOutcome,
    mutating: (enter: 1, erase: 1, write: 0, leave: 0),
    // The erase happened although no acknowledgement was seen.
    ecu: counters(enters: 1, erases: 1, bytesErased: 61184),
    journal: const [...p4, 'erasing', 'outcome_unknown'],
  ),
  FaultRow(
    'link lost after the ECU accepted the enter request, before its reply',
    kind: FaultKind.linkLossAfterAcceptanceBeforeReply,
    step: BackendStep.enterProgramming,
    occurrence: 0,
    state: ProgrammingState.outcomeUnknown,
    reason: SessionStopReason.dispatchUncertain,
    certainty: DispatchCertainty.sentNoAnswer,
    interruption: InterruptionClass.potentiallyAccepted,
    mutating: (enter: 1, erase: 0, write: 0, leave: 0),
    ecu: counters(enters: 1),
    journal: const ['awaiting_authorization', 'prepared', 'outcome_unknown'],
  ),
  // --- negative and missing responses, timeouts ---------------------------
  FaultRow(
    'negative response to the enter request',
    kind: FaultKind.negativeResponse,
    step: BackendStep.enterProgramming,
    occurrence: 0,
    state: ProgrammingState.outcomeUnknown,
    reason: SessionStopReason.dispatchRefusedByEcu,
    certainty: DispatchCertainty.refusedByEcu,
    interruption: InterruptionClass.potentiallyAccepted,
    mutating: (enter: 1, erase: 0, write: 0, leave: 0),
    ecu: counters(),
    journal: const ['awaiting_authorization', 'prepared', 'outcome_unknown'],
  ),
  FaultRow(
    'negative response to the first write block',
    kind: FaultKind.negativeResponse,
    step: BackendStep.writeBlock,
    occurrence: 0,
    state: ProgrammingState.outcomeUnknown,
    reason: SessionStopReason.dispatchRefusedByEcu,
    certainty: DispatchCertainty.refusedByEcu,
    interruption: InterruptionClass.unknownOutcome,
    mutating: (enter: 1, erase: 2, write: 1, leave: 0),
    ecu: counters(enters: 1, erases: 2, bytesErased: 61440),
    journal: const [...p4, 'erasing', 'writing', 'outcome_unknown'],
  ),
  FaultRow(
    'no response to the first erase (the request never arrived)',
    kind: FaultKind.missingResponse,
    step: BackendStep.eraseRegion,
    occurrence: 0,
    state: ProgrammingState.outcomeUnknown,
    reason: SessionStopReason.dispatchUncertain,
    certainty: DispatchCertainty.sentNoAnswer,
    interruption: InterruptionClass.unknownOutcome,
    mutating: (enter: 1, erase: 1, write: 0, leave: 0),
    ecu: counters(enters: 1),
    journal: const [...p4, 'erasing', 'outcome_unknown'],
  ),
  FaultRow(
    'timeout on the first erase (the erase was carried out)',
    kind: FaultKind.timeout,
    step: BackendStep.eraseRegion,
    occurrence: 0,
    state: ProgrammingState.outcomeUnknown,
    reason: SessionStopReason.dispatchUncertain,
    certainty: DispatchCertainty.sentNoAnswer,
    interruption: InterruptionClass.unknownOutcome,
    mutating: (enter: 1, erase: 1, write: 0, leave: 0),
    ecu: counters(enters: 1, erases: 1, bytesErased: 61184),
    journal: const [...p4, 'erasing', 'outcome_unknown'],
  ),
  FaultRow(
    'timeout on leaving programming mode after a full verify',
    kind: FaultKind.timeout,
    step: BackendStep.leaveProgramming,
    occurrence: 0,
    state: ProgrammingState.outcomeUnknown,
    reason: SessionStopReason.dispatchUncertain,
    certainty: DispatchCertainty.sentNoAnswer,
    interruption: InterruptionClass.unknownOutcome,
    mutating: (enter: 1, erase: 2, write: 240, leave: 1),
    ecu: counters(
      enters: 1,
      leaves: 1,
      erases: 2,
      writes: 240,
      bytesErased: 61440,
      bytesWritten: 61440,
    ),
    journal: const [
      ...p4,
      'erasing',
      'writing',
      'verifying',
      'verifying',
      'verifying',
      'outcome_unknown',
    ],
    flashHoldsEditedImage: true,
  ),
  FaultRow(
    'no response to the first verify',
    kind: FaultKind.missingResponse,
    step: BackendStep.verifyRegion,
    occurrence: 0,
    state: ProgrammingState.outcomeUnknown,
    reason: SessionStopReason.verifyNotObserved,
    certainty: ack,
    interruption: InterruptionClass.completedNotVerified,
    mutating: (enter: 1, erase: 2, write: 240, leave: 0),
    ecu: allWritten,
    journal: const [
      ...p4,
      'erasing',
      'writing',
      'verifying',
      'outcome_unknown',
    ],
    flashHoldsEditedImage: true,
  ),
  FaultRow(
    'no response to the observation after programming',
    kind: FaultKind.missingResponse,
    step: BackendStep.observe,
    occurrence: 0,
    state: ProgrammingState.outcomeUnknown,
    reason: SessionStopReason.postObservationFailed,
    certainty: ack,
    interruption: InterruptionClass.verifiedNonresponsive,
    mutating: (enter: 1, erase: 2, write: 240, leave: 1),
    ecu: counters(
      enters: 1,
      leaves: 1,
      erases: 2,
      writes: 240,
      bytesErased: 61440,
      bytesWritten: 61440,
    ),
    journal: const [
      ...p4,
      'erasing',
      'writing',
      'verifying',
      'verifying',
      'verifying',
      'outcome_unknown',
    ],
    flashHoldsEditedImage: true,
  ),
  // --- watchdog and bus errors --------------------------------------------
  FaultRow(
    'watchdog expires before write block 3',
    kind: FaultKind.watchdogExpiry,
    step: BackendStep.writeBlock,
    occurrence: 3,
    state: ProgrammingState.outcomeUnknown,
    reason: SessionStopReason.dispatchRefusedByEcu,
    certainty: DispatchCertainty.refusedByEcu,
    interruption: InterruptionClass.unknownOutcome,
    mutating: (enter: 1, erase: 2, write: 4, leave: 0),
    // 3 blocks of 256 = 768 bytes, then one refusal outside the mode.
    ecu: counters(
      enters: 1,
      erases: 2,
      writes: 3,
      bytesErased: 61440,
      bytesWritten: 768,
      refusals: 1,
      watchdogResets: 1,
    ),
    journal: const [...p4, 'erasing', 'writing', 'outcome_unknown'],
  ),
  FaultRow(
    'bus error on the first write block',
    kind: FaultKind.busError,
    step: BackendStep.writeBlock,
    occurrence: 0,
    state: ProgrammingState.outcomeUnknown,
    reason: SessionStopReason.dispatchUncertain,
    certainty: DispatchCertainty.partiallySentOrUnknown,
    interruption: InterruptionClass.unknownOutcome,
    mutating: (enter: 1, erase: 2, write: 1, leave: 0),
    ecu: counters(enters: 1, erases: 2, bytesErased: 61440),
    journal: const [...p4, 'erasing', 'writing', 'outcome_unknown'],
  ),
  FaultRow(
    'bus error on read block 3 of the backup check',
    kind: FaultKind.busError,
    step: BackendStep.readRegion,
    occurrence: 3,
    state: ProgrammingState.interrupted,
    reason: SessionStopReason.readFailed,
    certainty: ack,
    interruption: InterruptionClass.programmingInProgress,
    mutating: (enter: 1, erase: 0, write: 0, leave: 0),
    ecu: counters(enters: 1),
    journal: const [
      'awaiting_authorization',
      'prepared',
      'backing_up',
      'interrupted',
    ],
  ),
  // --- identity -------------------------------------------------------------
  FaultRow(
    'another unit answers at the last check before the erase',
    kind: FaultKind.identityChanged,
    step: BackendStep.identify,
    occurrence: 1,
    replaceUnit: true,
    state: ProgrammingState.interrupted,
    reason: SessionStopReason.identityChanged,
    certainty: ack,
    interruption: InterruptionClass.programmingInProgress,
    // Nothing is sent to the unit that was not authorized, not even leave.
    mutating: (enter: 1, erase: 0, write: 0, leave: 0),
    ecu: counters(enters: 1),
    journal: const [...p4, 'interrupted'],
  ),
  FaultRow(
    'another unit answers the observation after programming',
    kind: FaultKind.identityChanged,
    step: BackendStep.observe,
    occurrence: 0,
    replaceUnit: true,
    state: ProgrammingState.recoveryRequired,
    reason: SessionStopReason.postIdentityMismatch,
    certainty: ack,
    interruption: InterruptionClass.verifiedNonresponsive,
    mutating: (enter: 1, erase: 2, write: 240, leave: 1),
    ecu: counters(
      enters: 1,
      leaves: 1,
      erases: 2,
      writes: 240,
      bytesErased: 61440,
      bytesWritten: 61440,
    ),
    journal: const [
      ...p4,
      'erasing',
      'writing',
      'verifying',
      'verifying',
      'verifying',
      'recovery_required',
    ],
  ),
  // --- competing requests ---------------------------------------------------
  FaultRow(
    'a competing request keeps the enter request off the bus',
    kind: FaultKind.competingRequest,
    step: BackendStep.enterProgramming,
    occurrence: 0,
    state: ProgrammingState.interrupted,
    reason: SessionStopReason.dispatchNotSent,
    certainty: DispatchCertainty.provenNotSent,
    interruption: InterruptionClass.provenNotSent,
    mutating: (enter: 1, erase: 0, write: 0, leave: 0),
    ecu: counters(),
    journal: const ['awaiting_authorization', 'prepared', 'interrupted'],
    // The link is up and the ECU answers as it did before.
    afterObservation: ProgrammingState.preflight,
  ),
  FaultRow(
    'a competing request keeps write block 7 off the bus',
    kind: FaultKind.competingRequest,
    step: BackendStep.writeBlock,
    occurrence: 7,
    state: ProgrammingState.recoveryRequired,
    reason: SessionStopReason.dispatchNotSent,
    certainty: DispatchCertainty.provenNotSent,
    interruption: InterruptionClass.programmingInProgress,
    mutating: (enter: 1, erase: 2, write: 8, leave: 0),
    // 7 blocks of 256 = 1792 bytes. Block 7 is not sent a second time.
    ecu: counters(
      enters: 1,
      erases: 2,
      writes: 7,
      bytesErased: 61440,
      bytesWritten: 1792,
    ),
    journal: const [...p4, 'erasing', 'writing', 'recovery_required'],
  ),
  // --- supply ---------------------------------------------------------------
  FaultRow(
    'supply falls below the declared range before the erase',
    kind: FaultKind.supplyDrop,
    step: BackendStep.measureSupply,
    occurrence: 1,
    // Below the declared 12500 mV, above the model's 9000 mV brown-out.
    millivolts: 11000,
    state: ProgrammingState.refused,
    reason: SessionStopReason.supplyOutOfRange,
    certainty: ack,
    interruption: null,
    mutating: (enter: 1, erase: 0, write: 0, leave: 1),
    ecu: counters(enters: 1, leaves: 1),
    journal: const [...p4, 'refused'],
  ),
  FaultRow(
    'supply collapses at write block 10',
    kind: FaultKind.supplyDrop,
    step: BackendStep.writeBlock,
    occurrence: 10,
    millivolts: 5000,
    state: ProgrammingState.outcomeUnknown,
    reason: SessionStopReason.dispatchUncertain,
    certainty: DispatchCertainty.sentNoAnswer,
    interruption: InterruptionClass.unknownOutcome,
    mutating: (enter: 1, erase: 2, write: 11, leave: 0),
    // 10 blocks of 256 = 2560 bytes.
    ecu: counters(
      enters: 1,
      erases: 2,
      writes: 10,
      bytesErased: 61440,
      bytesWritten: 2560,
    ),
    journal: const [...p4, 'erasing', 'writing', 'outcome_unknown'],
  ),
  // --- data damage and verification ---------------------------------------
  FaultRow(
    'write block 2 is damaged in transit and acknowledged',
    kind: FaultKind.corruptedImageBlock,
    step: BackendStep.writeBlock,
    occurrence: 2,
    state: ProgrammingState.recoveryRequired,
    reason: SessionStopReason.verifyMismatch,
    certainty: ack,
    interruption: InterruptionClass.completedNotVerified,
    mutating: (enter: 1, erase: 2, write: 240, leave: 0),
    ecu: allWritten,
    journal: const [
      ...p4,
      'erasing',
      'writing',
      'verifying',
      'recovery_required',
    ],
  ),
  FaultRow(
    'the ECU reports a mismatch for the second region',
    kind: FaultKind.verificationMismatch,
    step: BackendStep.verifyRegion,
    occurrence: 1,
    state: ProgrammingState.recoveryRequired,
    reason: SessionStopReason.verifyMismatch,
    certainty: ack,
    interruption: InterruptionClass.completedNotVerified,
    mutating: (enter: 1, erase: 2, write: 240, leave: 0),
    ecu: allWritten,
    journal: const [
      ...p4,
      'erasing',
      'writing',
      'verifying',
      'verifying',
      'recovery_required',
    ],
    flashHoldsEditedImage: true,
  ),
  FaultRow(
    'write block 4 is acknowledged and not written',
    kind: FaultKind.acknowledgedWithoutEffect,
    step: BackendStep.writeBlock,
    occurrence: 4,
    state: ProgrammingState.recoveryRequired,
    reason: SessionStopReason.verifyMismatch,
    certainty: ack,
    interruption: InterruptionClass.completedNotVerified,
    mutating: (enter: 1, erase: 2, write: 240, leave: 0),
    // 239 blocks of 256 = 61184 bytes reached the flash.
    ecu: counters(
      enters: 1,
      erases: 2,
      writes: 239,
      bytesErased: 61440,
      bytesWritten: 61184,
    ),
    journal: const [
      ...p4,
      'erasing',
      'writing',
      'verifying',
      'recovery_required',
    ],
  ),
  FaultRow(
    'the first erase is acknowledged and not carried out',
    kind: FaultKind.acknowledgedWithoutEffect,
    step: BackendStep.eraseRegion,
    occurrence: 0,
    state: ProgrammingState.outcomeUnknown,
    reason: SessionStopReason.dispatchRefusedByEcu,
    certainty: DispatchCertainty.refusedByEcu,
    interruption: InterruptionClass.unknownOutcome,
    // The first write meets flash that was never erased and is refused.
    mutating: (enter: 1, erase: 2, write: 1, leave: 0),
    ecu: counters(enters: 1, erases: 1, bytesErased: 256, refusals: 1),
    journal: const [...p4, 'erasing', 'writing', 'outcome_unknown'],
  ),
  FaultRow(
    'read block 2 comes back with a flipped bit',
    kind: FaultKind.corruptedReadBlock,
    step: BackendStep.readRegion,
    occurrence: 2,
    state: ProgrammingState.refused,
    reason: SessionStopReason.backupMismatch,
    certainty: ack,
    interruption: null,
    mutating: (enter: 1, erase: 0, write: 0, leave: 1),
    ecu: counters(enters: 1, leaves: 1),
    journal: const [
      'awaiting_authorization',
      'prepared',
      'backing_up',
      'refused',
    ],
  ),
];

/// The fourteen documented journal keys, hand-typed. Holding exactly these
/// means no line carries the operation, the backup digest, the connection
/// generation, the lifecycle epoch, an issue or expiry time or a consent:
/// the facts an authorization is bound to that would be needed to rebuild
/// one after a restart.
const Set<String> journalKeys = {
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
  'target',
  'resolution',
  'interruption',
};

/// Asserts what a restart would read: every line parses, is labelled
/// simulated, is refused by the live gate, carries no VIN and nothing an
/// authorization could be rebuilt from.
List<JournalRecord> expectTruthfulJournal(Rig rig) {
  final records = <JournalRecord>[];
  for (final line in rig.store.lines) {
    expect(line, isNot(contains(syntheticVin)));
    expect((jsonDecode(line) as Map).keys.toSet(), journalKeys);
    final record = JournalRecord.parse(line);
    expect(record.simulated, isTrue);
    expect(record.backendKind, BackendKind.simulated);
    expect(record.state, isNot(ProgrammingState.verified));
    expect(acceptsAsLiveEvidence(record), isFalse);
    expect((jsonDecode(line) as Map)['simulated'], isTrue);
    records.add(record);
  }
  expect(
    [for (final r in records) r.sequence],
    [for (var i = 0; i < records.length; i++) i],
  );
  return records;
}

Future<void> runFaultRow(
  FaultRow row,
  ProgrammingCoverageRecorder? coverage,
) async {
  final rig = Rig(plan: row.plan, coverage: coverage);
  final session = await rig.prepared(rig.flashJob());
  expect(session.state, ProgrammingState.prepared, reason: row.name);
  final outcome = await session.start();
  final snapshot = outcome.snapshot!;

  expect(snapshot.state, row.state, reason: row.name);
  expect(snapshot.stopReason, row.reason, reason: row.name);
  expect(snapshot.lastDispatchCertainty, row.certainty, reason: row.name);
  expect(snapshot.interruption, row.interruption, reason: row.name);
  expect(snapshot.simulated, isTrue);
  expect(snapshot.state, isNot(ProgrammingState.verified));
  expect(snapshot.state, isNot(ProgrammingState.completedSimulated));

  // The oracle, kept by the backend and the model, not by the session.
  expect(mutatingCounts(rig.backend), row.mutating, reason: row.name);
  expect(rig.ecu.counters, row.ecu, reason: row.name);
  expect(
    _listEquals(rig.ecu.snapshotFlash(), editedBytes()),
    row.flashHoldsEditedImage,
    reason: row.name,
  );
  final believed =
      row.mutating.enter +
      row.mutating.erase +
      row.mutating.write +
      row.mutating.leave;
  expect(snapshot.mutatingDispatches, believed, reason: row.name);

  expect(rig.journalStates, row.journal, reason: row.name);
  final records = expectTruthfulJournal(rig);
  expect(records.last.lastDispatchCertainty, row.certainty, reason: row.name);

  // Nothing more can be made to happen: no second start, no stale
  // confirmation, no cancel that would send something.
  final before = rig.backend.totalCalls;
  expect((await session.start()).status, StartStatus.notPrepared);
  expect(
    (await session.confirm(null)).status,
    ConfirmStatus.notAwaitingAuthorization,
  );
  expect((await session.runPreflight()).status, PreflightStatus.notInPreflight);
  await session.requestCancel();
  expect(rig.backend.totalCalls, before, reason: row.name);
  expect(session.state, row.state, reason: row.name);

  if (row.state == ProgrammingState.refused) return;

  // Re-entry is observation first, and observation only.
  final report = await session.observeForRecovery();
  expect(report.status, RecoveryStatus.observed);
  expect(report.simulated, isTrue);
  expect(rig.backend.totalCalls, before + 1, reason: row.name);
  expect(rig.backend.calls.last.step, BackendStep.observe);
  expect(mutatingCounts(rig.backend), row.mutating, reason: row.name);
  expect(rig.ecu.counters, row.ecu, reason: row.name);
  expect(report.stateAfter, row.afterObservation, reason: row.name);
  if (row.afterObservation == ProgrammingState.preflight) {
    // Back to a fresh preflight; there is nothing to recover from.
    expect(report.guidance, isNull);
    expect((await session.start()).status, StartStatus.notPrepared);
    expect(mutatingCounts(rig.backend), row.mutating, reason: row.name);
    return;
  }
  // The fixture profile declares no demonstrated recovery.
  expect(report.guidance!.kind, RecoveryGuidanceKind.externalServiceRequired);
  expect(report.guidance!.recipeIds, isEmpty);
}

bool _listEquals(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// A named scenario. [kind] is set when it stands for a fault of the
/// matrix that only the test harness can produce.
final class Scenario {
  final String name;
  final FaultKind? kind;
  final Future<void> Function(ProgrammingCoverageRecorder? coverage) run;

  const Scenario(this.name, this.run, {this.kind});
}

/// A journal store that reports each append before it is made.
final class _WatchedStore implements JournalStore {
  final InMemoryJournalStore inner = InMemoryJournalStore();
  void Function(int index)? beforeAppend;
  int _index = 0;

  @override
  Object get storageIdentity => inner.storageIdentity;

  @override
  Future<int> append(String line) {
    beforeAppend?.call(_index++);
    return inner.append(line);
  }

  @override
  Future<JournalStoreContent> readAll() => inner.readAll();
  @override
  Future<bool> replace(JournalStoreContent expected, List<String> lines) =>
      inner.replace(expected, lines);
}

final ValidatedRecoveryRecipe unknownOutcomeRecipe = ValidatedRecoveryRecipe(
  recipeId: 'bench_recipe_a',
  validatedFor: const [InterruptionClass.unknownOutcome],
);

FaultPlan planOf(FaultKind kind, BackendStep step, int occurrence) =>
    FaultPlan([FaultInjection(kind: kind, step: step, occurrence: occurrence)]);

// ---------------------------------------------------------------------------
// Journal storage failures (FaultKind.journalStorageFailure).
//
// Append indices of a complete run, hand-counted:
//   0 awaiting_authorization, 1 prepared, 2 backing_up, 3 backup_verified,
//   4 erasing (written before the first erase), 5 writing, 6 verifying,
//   7 verifying + region 1, 8 verifying + region 2, 9 completed_simulated.

final List<Scenario> journalScenarios = [
  Scenario(
    'journal: the line opening the destructive phase cannot be written',
    kind: FaultKind.journalStorageFailure,
    (coverage) async {
      final rig = Rig(coverage: coverage);
      rig.store.failAppend(4, JournalFaultMode.appendThrows);
      final session = await rig.prepared(rig.flashJob());
      final snapshot = (await session.start()).snapshot!;
      // Before the destructive phase a storage failure blocks progress:
      // nothing is erased and programming mode is left.
      expect(snapshot.state, ProgrammingState.outcomeUnknown);
      expect(snapshot.stopReason, SessionStopReason.journalFailure);
      expect(snapshot.journalHealthy, isFalse);
      expect(mutatingCounts(rig.backend), (
        enter: 1,
        erase: 0,
        write: 0,
        leave: 1,
      ));
      expect(rig.ecu.counters, counters(enters: 1, leaves: 1));
      expect(rig.ecu.snapshotFlash(), originalBytes());
      expect(rig.journalStates, p4);
      // A cancel is available again: the destructive phase never began.
      expect(await session.requestCancel(), CancelResult.nothingToCancel);
    },
  ),
  Scenario(
    'journal: short write of the first line after the erase',
    kind: FaultKind.journalStorageFailure,
    (coverage) async {
      final rig = Rig(coverage: coverage);
      rig.store.failAppend(5, JournalFaultMode.shortWrite);
      final session = await rig.prepared(rig.flashJob());
      final snapshot = (await session.start()).snapshot!;
      // During the destructive phase: remember the failure, send nothing
      // further that mutates, end outcome-unknown.
      expect(snapshot.state, ProgrammingState.outcomeUnknown);
      expect(snapshot.stopReason, SessionStopReason.journalFailure);
      expect(snapshot.journalHealthy, isFalse);
      expect(mutatingCounts(rig.backend), (
        enter: 1,
        erase: 2,
        write: 0,
        leave: 0,
      ));
      expect(
        rig.ecu.counters,
        counters(enters: 1, erases: 2, bytesErased: 61440),
      );
      expect(rig.journalStates, const [...p4, 'erasing', '<torn>']);
      // What a restart makes of the torn line.
      final assessment = await ProgrammingJournal(rig.store).assessRestart();
      expect(assessment.kind, RestartKind.outcomeUnknown);
      expect(assessment.journalReadable, isFalse);
      final report = await session.observeForRecovery();
      expect(report.stateAfter, ProgrammingState.outcomeUnknown);
      expect(rig.backend.mutatingCalls, 3);
    },
  ),
  Scenario(
    'journal: the record of the first verified region cannot be written',
    kind: FaultKind.journalStorageFailure,
    (coverage) async {
      final rig = Rig(coverage: coverage);
      rig.store.failAppend(7, JournalFaultMode.appendThrows);
      final session = await rig.prepared(rig.flashJob());
      final snapshot = (await session.start()).snapshot!;
      expect(snapshot.state, ProgrammingState.outcomeUnknown);
      expect(snapshot.stopReason, SessionStopReason.journalFailure);
      expect(snapshot.interruption, InterruptionClass.completedNotVerified);
      // Leave is a mutating step and is not sent.
      expect(mutatingCounts(rig.backend), (
        enter: 1,
        erase: 2,
        write: 240,
        leave: 0,
      ));
      expect(rig.ecu.counters, allWritten);
      expect(rig.journalStates, const [
        ...p4,
        'erasing',
        'writing',
        'verifying',
      ]);
    },
  ),
  Scenario(
    'journal: the line for the write phase cannot be written',
    kind: FaultKind.journalStorageFailure,
    (coverage) async {
      final rig = Rig(coverage: coverage);
      rig.store.failAppend(6, JournalFaultMode.appendThrows);
      final session = await rig.prepared(rig.flashJob());
      final snapshot = (await session.start()).snapshot!;
      expect(snapshot.state, ProgrammingState.outcomeUnknown);
      expect(snapshot.interruption, InterruptionClass.completedNotVerified);
      expect(mutatingCounts(rig.backend), (
        enter: 1,
        erase: 2,
        write: 240,
        leave: 0,
      ));
      // No verify was asked for either.
      expect(
        rig.backend.calls.where((c) => c.step == BackendStep.verifyRegion),
        isEmpty,
      );
    },
  ),
  Scenario(
    'journal: failure while backing up preserves an unknown outcome',
    kind: FaultKind.journalStorageFailure,
    (coverage) async {
      final rig = Rig(coverage: coverage);
      rig.store.failAppend(2, JournalFaultMode.appendThrows);
      final session = await rig.prepared(rig.flashJob());
      final snapshot = (await session.start()).snapshot!;
      expect(snapshot.state, ProgrammingState.outcomeUnknown);
      expect(snapshot.stopReason, SessionStopReason.journalFailure);
      expect(mutatingCounts(rig.backend), (
        enter: 1,
        erase: 0,
        write: 0,
        leave: 1,
      ));
      // Not one block was read on the strength of an unrecorded phase.
      expect(
        rig.backend.calls.where((c) => c.step == BackendStep.readRegion),
        isEmpty,
      );
      expect(rig.journalStates, const ['awaiting_authorization', 'prepared']);
    },
  ),
  Scenario(
    'journal: failure when accepting the authorization refuses the run',
    kind: FaultKind.journalStorageFailure,
    (coverage) async {
      final rig = Rig(coverage: coverage);
      rig.store.failAppend(1, JournalFaultMode.shortWrite);
      final session = rig.open(rig.flashJob());
      await session.runPreflight();
      final confirm = await session.confirm(rig.authorize(session));
      expect(confirm.status, ConfirmStatus.journalUnavailable);
      expect(session.state, ProgrammingState.refused);
      expect((await session.start()).status, StartStatus.notPrepared);
      expect(rig.backend.mutatingCalls, 0);
    },
  ),
];

// ---------------------------------------------------------------------------
// Process death (FaultKind.processDeath).

/// Where the process stops, and the last journal line at that moment.
/// Hand-typed. `backup_verified` and `erasing` are the two that matter
/// most: neither may read as "nothing destructive happened".
const List<(BackendStep, int, String, int, int)> deathPoints = [
  // step, occurrence, last journal state, erases done, writes done
  (BackendStep.enterProgramming, 0, 'prepared', 0, 0),
  (BackendStep.readRegion, 5, 'backing_up', 0, 0),
  (BackendStep.measureSupply, 1, 'backup_verified', 0, 0),
  (BackendStep.eraseRegion, 0, 'erasing', 0, 0),
  (BackendStep.eraseRegion, 1, 'erasing', 1, 0),
  (BackendStep.writeBlock, 20, 'writing', 2, 20),
  (BackendStep.verifyRegion, 0, 'verifying', 2, 240),
  (BackendStep.leaveProgramming, 0, 'verifying', 2, 240),
];

final List<Scenario> deathScenarios = [
  for (final (step, occurrence, lastState, erases, writes) in deathPoints)
    Scenario(
      'process death at ${step.name} #$occurrence: restart observes, '
      'never continues',
      kind: FaultKind.processDeath,
      (coverage) async {
        final rig = Rig(coverage: coverage);
        rig.onCall = (call) {
          if (call.step == step && call.occurrence == occurrence) {
            throw const ProcessDied();
          }
        };
        final session = await rig.prepared(rig.flashJob());
        await expectLater(session.start(), throwsA(isA<ProcessDied>()));
        expect(rig.journalStates.last, lastState);
        expect(rig.ecu.counters.erases, erases);
        expect(rig.ecu.counters.writes, writes);
        final physical = rig.ecu.counters;
        final flash = rig.ecu.snapshotFlash();

        // A new process: new issuer, new registry, new backend object. Only
        // the journal store and the ECU survive.
        final restarted = Rig(
          coverage: coverage,
          store: rig.store,
          ecu: rig.ecu,
        );
        final reentry = await ProgrammingSession.reenter(
          backend: restarted.backend,
          environment: restarted.environment,
          journal: restarted.journal,
          registry: restarted.registry,
          coverage: coverage,
        );
        expect(reentry.status, ReentryStatus.reentered);
        expect(reentry.assessment.kind, RestartKind.outcomeUnknown);
        final reentered = reentry.session!;
        expect(reentered.state, ProgrammingState.outcomeUnknown);
        expect(reentered.simulated, isTrue);
        expect(reentered.sessionId, 'session-0001');
        // Rebuilding sent nothing.
        expect(restarted.backend.totalCalls, 0);

        // The rebuilt session has no way to continue.
        expect(reentered.authorizationBinding, isNull);
        expect((await reentered.start()).status, StartStatus.notPrepared);
        expect(
          (await reentered.runPreflight()).status,
          PreflightStatus.notInPreflight,
        );
        // The dead process's authorization means nothing to the new issuer,
        // and the session is not waiting for one anyway.
        expect(
          (await reentered.confirm(null)).status,
          ConfirmStatus.notAwaitingAuthorization,
        );
        expect(restarted.backend.totalCalls, 0);

        final report = await reentered.observeForRecovery();
        expect(report.status, RecoveryStatus.observed);
        expect(report.stateAfter, ProgrammingState.recoveryRequired);
        expect(report.interruption, InterruptionClass.unknownOutcome);
        expect(
          report.guidance!.kind,
          RecoveryGuidanceKind.externalServiceRequired,
        );
        expect(
          [for (final c in restarted.backend.calls) c.step],
          [BackendStep.observe],
        );
        expect(restarted.backend.mutatingCalls, 0);
        expect(rig.ecu.counters, physical);
        expect(rig.ecu.snapshotFlash(), flash);
        expect(rig.journalStates.last, 'recovery_required');
        expectTruthfulJournal(rig);
      },
    ),
  Scenario(
    'restart: the dead process\'s authorization is worthless to the new one',
    kind: FaultKind.processDeath,
    (coverage) async {
      final rig = Rig(coverage: coverage);
      rig.onCall = (call) {
        if (call.step == BackendStep.enterProgramming) {
          throw const ProcessDied();
        }
      };
      final session = rig.open(rig.flashJob());
      await session.runPreflight();
      final authorization = rig.authorize(session)!;
      expect(
        (await session.confirm(authorization)).status,
        ConfirmStatus.accepted,
      );
      await expectLater(session.start(), throwsA(isA<ProcessDied>()));
      // The process stopped before the enter request reached the model.
      expect(rig.ecu.counters, counters());

      final restarted = Rig(coverage: coverage, store: rig.store, ecu: rig.ecu);
      final reentry = await ProgrammingSession.reenter(
        backend: restarted.backend,
        environment: restarted.environment,
        journal: restarted.journal,
        registry: restarted.registry,
        coverage: coverage,
      );
      await reentry.session!.observeForRecovery();
      expect(rig.journalStates.last, 'recovery_required');

      // Same session id, same job, same connection and epoch: the binding
      // is equal in every field. Only the issuer is new, and it has never
      // seen this object.
      final blocked = restarted.open(restarted.flashJob());
      expect(
        (await blocked.runPreflight()).report!.blockers,
        contains(PreflightBlocker.priorSessionUnresolved),
      );
      final cleanProcess = Rig();
      final fresh = cleanProcess.open(cleanProcess.flashJob());
      expect((await fresh.runPreflight()).report!.clear, isTrue);
      expect(fresh.authorizationBinding, authorization.binding);
      final replayed = await fresh.confirm(authorization);
      expect(replayed.status, ConfirmStatus.authorizationRejected);
      expect(replayed.verdict, AuthorizationVerdict.notIssuedHere);
      expect(
        (await fresh.confirm(cleanProcess.authorize(fresh))).status,
        ConfirmStatus.accepted,
      );
      expect(cleanProcess.backend.mutatingCalls, 0);
    },
  ),
  Scenario(
    'restart after a completed run finds nothing to recover',
    kind: FaultKind.processDeath,
    (coverage) async {
      final rig = Rig(coverage: coverage);
      final session = await rig.prepared(rig.flashJob());
      await session.start();
      final restarted = Rig(store: rig.store, ecu: rig.ecu);
      final reentry = await ProgrammingSession.reenter(
        backend: restarted.backend,
        environment: restarted.environment,
        journal: restarted.journal,
        registry: restarted.registry,
      );
      expect(reentry.status, ReentryStatus.nothingToRecover);
      expect(reentry.assessment.kind, RestartKind.priorSessionClosed);
      expect(reentry.session, isNull);
      expect(restarted.backend.totalCalls, 0);
    },
  ),
  Scenario(
    'restart with the journal gone or damaged never yields a continuation',
    kind: FaultKind.processDeath,
    (coverage) async {
      Future<(Rig, Rig)> dieDuringWrite() async {
        final rig = Rig(coverage: coverage);
        rig.onCall = (call) {
          if (call.step == BackendStep.writeBlock && call.occurrence == 9) {
            throw const ProcessDied();
          }
        };
        final session = await rig.prepared(rig.flashJob());
        await expectLater(session.start(), throwsA(isA<ProcessDied>()));
        return (rig, Rig(coverage: coverage, store: rig.store, ecu: rig.ecu));
      }

      Future<ReentryResult> reenter(Rig restarted) =>
          ProgrammingSession.reenter(
            backend: restarted.backend,
            environment: restarted.environment,
            journal: restarted.journal,
            registry: restarted.registry,
            coverage: coverage,
          );

      // Missing file: nothing can be said, and nothing is resumed.
      final (gone, afterGone) = await dieDuringWrite();
      gone.store.deleteFile();
      final missing = await reenter(afterGone);
      expect(missing.status, ReentryStatus.nothingToRecover);
      expect(missing.assessment.kind, RestartKind.journalMissing);
      expect(missing.session, isNull);
      expect(afterGone.backend.totalCalls, 0);
      // And no new session starts over the gap: the store that should
      // describe the dead run is gone, which is damage, not a first run.
      final overTheGap = afterGone.open(
        afterGone.flashJob(),
        sessionId: 'session-0004',
      );
      expect((await overTheGap.runPreflight()).report!.blockers, const [
        PreflightBlocker.journalUnavailable,
      ]);
      expect(afterGone.backend.totalCalls, 0);

      // Damaged last line: outcome unknown, observation only.
      final (torn, afterTorn) = await dieDuringWrite();
      torn.store.corruptLastLine();
      final damaged = await reenter(afterTorn);
      expect(damaged.status, ReentryStatus.reentered);
      expect(damaged.assessment.journalReadable, isFalse);
      expect(damaged.session!.state, ProgrammingState.outcomeUnknown);
      await damaged.session!.observeForRecovery();
      expect(damaged.session!.state, ProgrammingState.recoveryRequired);
      expect(afterTorn.backend.mutatingCalls, 0);
      // Observation records the interrupted state. Its recovery is still unresolved.
      expect(torn.journalStates.last, 'recovery_required');
      final afterObservation = afterTorn.open(
        afterTorn.flashJob(),
        sessionId: 'session-0005',
      );
      expect(
        (await afterObservation.runPreflight()).report!.blockers,
        contains(PreflightBlocker.priorSessionUnresolved),
      );

      // Unreadable store: the same, with no record to go on.
      final (unreadable, afterUnreadable) = await dieDuringWrite();
      unreadable.store.readThrows = true;
      final blind = await reenter(afterUnreadable);
      expect(blind.status, ReentryStatus.reentered);
      expect(blind.assessment.lastRecord, isNull);
      expect(blind.session!.state, ProgrammingState.outcomeUnknown);
      expect(blind.session!.sessionId, 'unreadable-journal');
      await blind.session!.observeForRecovery();
      expect(afterUnreadable.backend.mutatingCalls, 0);
    },
  ),
  Scenario(
    'restart after an interrupted session: observation without resolution keeps the gate closed',
    kind: FaultKind.processDeath,
    (coverage) async {
      final rig = Rig(
        coverage: coverage,
        plan: planOf(FaultKind.busError, BackendStep.readRegion, 3),
      );
      final session = await rig.prepared(rig.flashJob());
      await session.start();
      expect(session.state, ProgrammingState.interrupted);
      expect(rig.journalStates.last, 'interrupted');
      expect(session.detach(), isTrue);

      // The process ends before anyone observed. After the restart the
      // interrupted session is rebuilt, observed, and that observation is
      // recorded, so the journal no longer ends in an unobserved session.
      final restarted = Rig(coverage: coverage, store: rig.store, ecu: rig.ecu);
      final blocked = restarted.open(
        restarted.flashJob(),
        sessionId: 'session-0002',
      );
      expect((await blocked.runPreflight()).report!.blockers, const [
        PreflightBlocker.priorSessionUnresolved,
      ]);
      final reentry = await ProgrammingSession.reenter(
        backend: restarted.backend,
        environment: restarted.environment,
        journal: restarted.journal,
        registry: restarted.registry,
        coverage: coverage,
      );
      expect(reentry.status, ReentryStatus.reentered);
      expect(reentry.session!.state, ProgrammingState.outcomeUnknown);
      final report = await reentry.session!.observeForRecovery();
      expect(report.stateAfter, ProgrammingState.recoveryRequired);
      expect(rig.journalStates.last, 'recovery_required');
      expect(restarted.backend.mutatingCalls, 0);
      expect(restarted.registry.activeSessionFor(restarted.backend), isNull);

      final fresh = restarted.open(
        restarted.flashJob(),
        sessionId: 'session-0003',
      );
      expect(
        (await fresh.runPreflight()).report!.blockers,
        contains(PreflightBlocker.priorSessionUnresolved),
      );
    },
  ),
  Scenario(
    'restart after a recorded recovery-required state stays there',
    kind: FaultKind.processDeath,
    (coverage) async {
      final rig = Rig(
        coverage: coverage,
        plan: planOf(FaultKind.competingRequest, BackendStep.writeBlock, 7),
      );
      final session = await rig.prepared(rig.flashJob());
      await session.start();
      expect(session.state, ProgrammingState.recoveryRequired);

      final restarted = Rig(coverage: coverage, store: rig.store, ecu: rig.ecu);
      final reentry = await ProgrammingSession.reenter(
        backend: restarted.backend,
        environment: restarted.environment,
        journal: restarted.journal,
        registry: restarted.registry,
        requirements: requirementsFor(
          rig.profile,
          recipes: [unknownOutcomeRecipe],
        ),
        coverage: coverage,
      );
      expect(reentry.status, ReentryStatus.reentered);
      expect(reentry.session!.state, ProgrammingState.recoveryRequired);
      final report = await reentry.session!.observeForRecovery();
      expect(report.stateAfter, ProgrammingState.recoveryRequired);
      // A new recovery policy supplied after the interruption has no authority.
      expect(report.interruption, InterruptionClass.programmingInProgress);
      expect(
        report.guidance!.kind,
        RecoveryGuidanceKind.externalServiceRequired,
      );
      expect(report.guidance!.recipeIds, isEmpty);
      expect(restarted.backend.mutatingCalls, 0);
      expect(restarted.backend.totalCalls, 1);
    },
  ),
];

// ---------------------------------------------------------------------------
// Duplicate taps (FaultKind.duplicateConfirmTap).

final List<Scenario> tapScenarios = [
  Scenario(
    'double tap on confirm and on start runs the job once',
    kind: FaultKind.duplicateConfirmTap,
    (coverage) async {
      final rig = Rig(coverage: coverage);
      final session = rig.open(rig.flashJob());
      await session.runPreflight();
      final authorization = rig.authorize(session);

      final firstConfirm = session.confirm(authorization);
      final secondConfirm = session.confirm(authorization);
      expect((await secondConfirm).status, ConfirmStatus.alreadyInFlight);
      expect((await firstConfirm).status, ConfirmStatus.accepted);
      // A third tap after the first finished.
      expect(
        (await session.confirm(authorization)).status,
        ConfirmStatus.notAwaitingAuthorization,
      );

      final firstStart = session.start();
      final secondStart = session.start();
      expect((await secondStart).status, StartStatus.alreadyInFlight);
      final ran = await firstStart;
      expect(ran.status, StartStatus.ran);
      expect(ran.snapshot!.state, ProgrammingState.completedSimulated);
      expect((await session.start()).status, StartStatus.notPrepared);

      // One run's worth of calls, exactly.
      expect(rig.backend.totalCalls, 268);
      expect(rig.backend.mutatingCalls, 244);
      expect(rig.ecu.counters, allWritten.withLeaves(1));
    },
  ),
  Scenario(
    'taps arriving in the middle of the write phase change nothing',
    kind: FaultKind.duplicateConfirmTap,
    (coverage) async {
      final rig = Rig(coverage: coverage);
      final session = rig.open(rig.flashJob());
      await session.runPreflight();
      final authorization = rig.authorize(session);
      await session.confirm(authorization);
      final results = <Object>[];
      rig.onCall = (call) {
        if (call.step == BackendStep.writeBlock && call.occurrence == 3) {
          unawaited(session.start().then((r) => results.add(r.status)));
          unawaited(
            session.confirm(authorization).then((r) => results.add(r.status)),
          );
          unawaited(session.runPreflight().then((r) => results.add(r.status)));
          unawaited(
            session.observeForRecovery().then((r) => results.add(r.status)),
          );
        }
      };
      final ran = await session.start();
      expect(ran.snapshot!.state, ProgrammingState.completedSimulated);
      expect(results, [
        StartStatus.alreadyInFlight,
        ConfirmStatus.alreadyInFlight,
        PreflightStatus.alreadyInFlight,
        RecoveryStatus.alreadyInFlight,
      ]);
      expect(rig.backend.totalCalls, 268);
      expect(rig.backend.mutatingCalls, 244);
    },
  ),
];

extension on SimulatedEcuCounters {
  SimulatedEcuCounters withLeaves(int value) => counters(
    enters: enters,
    leaves: value,
    erases: erases,
    writes: writes,
    bytesErased: bytesErased,
    bytesWritten: bytesWritten,
    refusals: refusals,
    watchdogResets: watchdogResets,
  );
}

// ---------------------------------------------------------------------------
// Rules of the workflow.

final List<Scenario> ruleScenarios = [
  Scenario('a complete simulated run ends completed_simulated, not verified', (
    coverage,
  ) async {
    final rig = Rig(coverage: coverage);
    final session = rig.open(rig.flashJob());
    expect(session.state, ProgrammingState.preflight);
    expect(session.snapshot.simulated, isTrue);
    await session.runPreflight();
    expect(session.state, ProgrammingState.awaitingAuthorization);
    expect(rig.registry.activeSessionFor(rig.backend), 'session-0001');
    expect(
      (await session.confirm(rig.authorize(session))).status,
      ConfirmStatus.accepted,
    );
    expect(session.state, ProgrammingState.prepared);
    // Being authorized sends nothing by itself.
    expect(rig.backend.totalCalls, 2);

    final outcome = await session.start();
    final snapshot = outcome.snapshot!;
    expect(snapshot.state, ProgrammingState.completedSimulated);
    expect(snapshot.simulated, isTrue);
    expect(snapshot.backendKind, BackendKind.simulated);
    expect(snapshot.stopReason, isNull);
    expect(snapshot.mutatingDispatches, 244);
    expect(snapshot.lastVerifiedRegion, checksumRegion);
    expect(snapshot.journalHealthy, isTrue);

    expect(rig.backend.totalCalls, 268);
    expect(mutatingCounts(rig.backend), (
      enter: 1,
      erase: 2,
      write: 240,
      leave: 1,
    ));
    expect(rig.ecu.counters, allWritten.withLeaves(1));
    expect(rig.ecu.snapshotFlash(), editedBytes());
    expect(rig.ecu.calibrationFingerprint, 'SYNTHCAL00000002');
    expect(rig.ecu.inProgrammingMode, isFalse);
    // The exact order of the mutating steps.
    expect(rig.backend.mutatingSteps.first, BackendStep.enterProgramming);
    expect(rig.backend.mutatingSteps.sublist(1, 3), [
      BackendStep.eraseRegion,
      BackendStep.eraseRegion,
    ]);
    expect(rig.backend.mutatingSteps.sublist(3, 243).toSet(), {
      BackendStep.writeBlock,
    });
    expect(rig.backend.mutatingSteps.last, BackendStep.leaveProgramming);
    final erased = [
      for (final call in rig.backend.calls)
        if (call.step == BackendStep.eraseRegion) call.interval,
    ];
    expect(erased, [calibrationRegion, checksumRegion]);
    final firstWrite = rig.backend.calls.firstWhere(
      (c) => c.step == BackendStep.writeBlock,
    );
    expect(firstWrite.interval, AddressInterval(start: 4096, length: 256));

    expect(rig.journalStates, const [
      ...p4,
      'erasing',
      'writing',
      'verifying',
      'verifying',
      'verifying',
      'completed_simulated',
    ]);
    final records = expectTruthfulJournal(rig);
    expect(records[7].lastVerifiedRegion, calibrationRegion);
    expect(records[8].lastVerifiedRegion, checksumRegion);
    expect(records.last.imageSha256, sha256Hex(editedBytes()));
    expect(records.last.profileId, 'flash_test_fixture');
    expect(records.last.wallTime, '2026-01-01T12:00:00Z');
    expect(records.last.monotonic, const Duration(seconds: 100));
    // The slot is free again and the authorization is spent.
    expect(rig.registry.activeSessionFor(rig.backend), isNull);
  }),
  Scenario('the journal line opening the destructive phase precedes the first '
      'erase', (coverage) async {
    final store = _WatchedStore();
    final rig = Rig(coverage: coverage);
    final journal = ProgrammingJournal(store);
    int? erasesWhenLineFiveWasWritten;
    store.beforeAppend = (index) {
      if (index == 4) {
        erasesWhenLineFiveWasWritten = rig.backend.calls
            .where((c) => c.step == BackendStep.eraseRegion)
            .length;
      }
    };
    final session = ProgrammingSession.open(
      sessionId: 'session-0001',
      job: rig.flashJob(),
      trustedRequirements: {requirementsFor(rig.profile).digest},
      backend: rig.backend,
      environment: rig.environment,
      journal: journal,
      registry: rig.registry,
      coverage: coverage,
    );
    await session.runPreflight();
    await session.confirm(rig.authorize(session));
    await session.start();
    expect(erasesWhenLineFiveWasWritten, 0);
    expect((jsonDecode(store.inner.lines[4]) as Map)['state'], 'erasing');
  }),
  Scenario('acknowledgement of every write is not completion', (
    coverage,
  ) async {
    // Every erase and write is acknowledged, and one write did nothing.
    final rig = Rig(
      coverage: coverage,
      plan: planOf(
        FaultKind.acknowledgedWithoutEffect,
        BackendStep.writeBlock,
        239,
      ),
    );
    final session = await rig.prepared(rig.flashJob());
    final snapshot = (await session.start()).snapshot!;
    expect(snapshot.lastDispatchCertainty, ack);
    expect(snapshot.mutatingDispatches, 243);
    expect(snapshot.state, ProgrammingState.recoveryRequired);
    expect(snapshot.stopReason, SessionStopReason.verifyMismatch);
    // The first region verified; the checksum region is the one that
    // was acknowledged and not written.
    expect(snapshot.lastVerifiedRegion, calibrationRegion);
  }),
  Scenario('completion needs the ECU to report the expected calibration', (
    coverage,
  ) async {
    final rig = Rig(coverage: coverage);
    final session = await rig.prepared(
      rig.flashJob(expectedFingerprint: 'SYNTHCAL00000003'),
    );
    final snapshot = (await session.start()).snapshot!;
    // Everything was written and verified against the image, and the ECU
    // answers, but not as what the operator expected.
    expect(rig.ecu.snapshotFlash(), editedBytes());
    expect(snapshot.state, ProgrammingState.recoveryRequired);
    expect(snapshot.stopReason, SessionStopReason.postIdentityMismatch);
    expect(snapshot.interruption, InterruptionClass.verifiedNonresponsive);
  }),
  // --- authorization --------------------------------------------------------
  Scenario('no authorization, no dispatch', (coverage) async {
    final rig = Rig(coverage: coverage);
    final session = rig.open(rig.flashJob());
    await session.runPreflight();
    final confirm = await session.confirm(null);
    expect(confirm.status, ConfirmStatus.authorizationRejected);
    expect(confirm.verdict, AuthorizationVerdict.missing);
    expect(session.state, ProgrammingState.awaitingAuthorization);
    expect((await session.start()).status, StartStatus.notPrepared);
    expect(rig.backend.mutatingCalls, 0);
    expect(rig.backend.totalCalls, 2);
  }),
  Scenario('denied consent yields no authorization and no dispatch', (
    coverage,
  ) async {
    final rig = Rig(coverage: coverage);
    final session = rig.open(rig.flashJob());
    await session.runPreflight();
    expect(rig.authorize(session, granted: false), isNull);
    expect(
      (await session.declineAuthorization()).status,
      ConfirmStatus.stoppedByOperator,
    );
    expect(session.state, ProgrammingState.refused);
    expect(session.snapshot.stopReason, SessionStopReason.consentDenied);
    expect((await session.start()).status, StartStatus.notPrepared);
    expect(rig.backend.mutatingCalls, 0);
    expect(rig.journalStates, const ['awaiting_authorization', 'refused']);
    expect(rig.registry.activeSessionFor(rig.backend), isNull);
  }),
  Scenario('an authorization for another session, or from another issuer, is '
      'rejected', (coverage) async {
    final rig = Rig(coverage: coverage);
    final session = rig.open(rig.flashJob());
    await session.runPreflight();

    final other = rig.open(rig.flashJob(), sessionId: 'session-0002');
    expect(rig.authorize(other), isNull);
    final foreignRig = Rig();
    final foreign = foreignRig.open(foreignRig.flashJob());
    await foreign.runPreflight();
    final rejected = await session.confirm(foreignRig.authorize(foreign));
    expect(rejected.status, ConfirmStatus.authorizationRejected);
    expect(rejected.verdict, AuthorizationVerdict.notIssuedHere);

    expect(session.state, ProgrammingState.awaitingAuthorization);
    expect((await session.start()).status, StartStatus.notPrepared);
    expect(rig.backend.mutatingCalls, 0);
  }),
  Scenario('consent for another image yields no authorization', (
    coverage,
  ) async {
    final rig = Rig(coverage: coverage);
    final session = rig.open(rig.flashJob());
    await session.runPreflight();
    final binding = session.authorizationBinding!;
    expect(binding.imageSha256, sha256Hex(editedBytes()));
    expect(binding.backupSha256, sha256Hex(originalBytes()));
    expect(binding.connectionGeneration, 7);
    expect(binding.lifecycleEpoch, 3);
    final otherRig = Rig();
    final other = otherRig.open(
      otherRig.flashJob(
        image: originalBytes(),
        expectedFingerprint: originalFingerprint,
      ),
    );
    await other.runPreflight();
    final issue = session.issueAuthorization(
      OperatorConsent(binding: other.authorizationBinding!, granted: true),
    );
    expect(issue.authorization, isNull);
    expect(issue.refusal, AuthorizationIssueRefusal.consentBindingMismatch);
    expect(rig.backend.mutatingCalls, 0);
  }),
  Scenario('an authorization that expired before start sends nothing', (
    coverage,
  ) async {
    final rig = Rig(coverage: coverage);
    final session = await rig.prepared(rig.flashJob());
    // Issued at 100 s for 30 s: expired from 130 s on.
    rig.environment.now = const Duration(seconds: 130);
    final snapshot = (await session.start()).snapshot!;
    expect(snapshot.state, ProgrammingState.preflight);
    expect(snapshot.stopReason, SessionStopReason.authorizationInvalid);
    expect(rig.backend.mutatingCalls, 0);
    expect(rig.backend.totalCalls, 2);
    expect(rig.ecu.counters, counters());
    expect(rig.journalStates, const [
      'awaiting_authorization',
      'prepared',
      'preflight',
    ]);
  }),
  Scenario('a reconnect between preflight and confirm sends the session back '
      'to preflight', (coverage) async {
    final rig = Rig(coverage: coverage);
    final session = rig.open(rig.flashJob());
    await session.runPreflight();
    rig.environment.connectionGeneration = 8;
    // Even an authorization issued for the new connection does not help:
    // what preflight established belongs to the old one.
    final confirm = await session.confirm(rig.authorize(session));
    expect(confirm.status, ConfirmStatus.preflightFactsChanged);
    expect(session.state, ProgrammingState.preflight);
    expect(
      session.snapshot.stopReason,
      SessionStopReason.connectionGenerationChanged,
    );
    expect(rig.backend.mutatingCalls, 0);
  }),
  Scenario('a pause and resume between preflight and confirm does the same', (
    coverage,
  ) async {
    final rig = Rig(coverage: coverage);
    final session = rig.open(rig.flashJob());
    await session.runPreflight();
    rig.environment.lifecycleEpoch = 4;
    final confirm = await session.confirm(rig.authorize(session));
    expect(confirm.status, ConfirmStatus.preflightFactsChanged);
    expect(
      session.snapshot.stopReason,
      SessionStopReason.lifecycleEpochChanged,
    );
    expect(rig.backend.mutatingCalls, 0);
  }),
  Scenario('a reconnect, a pause or lost ownership between confirm and start '
      'sends nothing', (coverage) async {
    final changes = <SessionStopReason, void Function(FakeEnvironment)>{
      SessionStopReason.connectionGenerationChanged: (e) =>
          e.connectionGeneration = 8,
      SessionStopReason.lifecycleEpochChanged: (e) => e.lifecycleEpoch = 4,
      SessionStopReason.linkOwnershipLost: (e) =>
          e.exclusiveLinkOwnershipHeld = false,
    };
    for (final entry in changes.entries) {
      final rig = Rig(coverage: coverage);
      final session = await rig.prepared(rig.flashJob());
      entry.value(rig.environment);
      final snapshot = (await session.start()).snapshot!;
      expect(
        snapshot.state,
        ProgrammingState.preflight,
        reason: '${entry.key}',
      );
      expect(snapshot.stopReason, entry.key);
      expect(rig.backend.mutatingCalls, 0, reason: '${entry.key}');
    }
    // Competing diagnostic activity counts as lost ownership.
    final rig = Rig(coverage: coverage);
    final session = await rig.prepared(rig.flashJob());
    rig.environment.competingDiagnosticActivity = true;
    final snapshot = (await session.start()).snapshot!;
    expect(snapshot.stopReason, SessionStopReason.linkOwnershipLost);
    expect(rig.backend.mutatingCalls, 0);
  }),
  Scenario('a supply reading or stationary observation that went stale before '
      'start sends nothing', (coverage) async {
    final rig = Rig(coverage: coverage);
    final session = await rig.prepared(rig.flashJob());
    // Measured at 100 s with a 5 s budget; the authorization (30 s) is
    // still valid at 105.001 s.
    rig.environment
      ..now = const Duration(seconds: 105, milliseconds: 1)
      ..stationaryObservation = const StationaryObservation(
        stationary: true,
        observedAt: Duration(seconds: 105),
      );
    final snapshot = (await session.start()).snapshot!;
    expect(snapshot.state, ProgrammingState.preflight);
    expect(snapshot.stopReason, SessionStopReason.supplyStale);
    expect(rig.backend.mutatingCalls, 0);

    final moving = Rig(coverage: coverage);
    final second = await moving.prepared(moving.flashJob());
    moving.environment.stationaryObservation = const StationaryObservation(
      stationary: false,
      observedAt: Duration(seconds: 100),
    );
    final movingSnapshot = (await second.start()).snapshot!;
    expect(movingSnapshot.state, ProgrammingState.preflight);
    expect(
      movingSnapshot.stopReason,
      SessionStopReason.stationaryObservationStale,
    );
    expect(moving.backend.mutatingCalls, 0);
  }),
  Scenario('an authorization is consumed at the first mutating dispatch and '
      'cannot start a second run', (coverage) async {
    final rig = Rig(
      coverage: coverage,
      plan: planOf(
        FaultKind.linkLossBeforeBytes,
        BackendStep.enterProgramming,
        0,
      ),
    );
    final session = rig.open(rig.flashJob());
    await session.runPreflight();
    final authorization = rig.authorize(session)!;
    await session.confirm(authorization);
    // Held, not yet consumed.
    await session.start();
    expect(session.state, ProgrammingState.interrupted);
    // Consumed by the dispatch, although that dispatch was proven unsent.

    // The cable is back. Observation shows an untouched ECU.
    rig.backend.restoreLink();
    final report = await session.observeForRecovery();
    expect(report.stateAfter, ProgrammingState.preflight);
    expect(report.guidance, isNull);
    expect(rig.backend.mutatingCalls, 1);

    // Back in preflight: not prepared, and the old authorization is dead.
    expect((await session.start()).status, StartStatus.notPrepared);
    expect((await session.runPreflight()).report!.clear, isTrue);
    final reused = await session.confirm(authorization);
    expect(reused.status, ConfirmStatus.authorizationRejected);
    expect(reused.verdict, AuthorizationVerdict.retired);
    expect((await session.start()).status, StartStatus.notPrepared);
    expect(rig.backend.mutatingCalls, 1);

    // A fresh preflight and a fresh authorization run the job.
    expect(
      (await session.confirm(rig.authorize(session))).status,
      ConfirmStatus.accepted,
    );
    final snapshot = (await session.start()).snapshot!;
    expect(snapshot.state, ProgrammingState.completedSimulated);
    // Two enter attempts in total, one of which reached the ECU.
    expect(mutatingCounts(rig.backend), (
      enter: 2,
      erase: 2,
      write: 240,
      leave: 1,
    ));
    expect(rig.ecu.counters, allWritten.withLeaves(1));
  }),
  // --- dispatch discipline --------------------------------------------------
  Scenario('a reconnect during the write phase stops it; nothing is resent', (
    coverage,
  ) async {
    final rig = Rig(coverage: coverage);
    rig.onCall = (call) {
      if (call.step == BackendStep.writeBlock && call.occurrence == 9) {
        rig.environment.connectionGeneration = 8;
      }
    };
    final session = await rig.prepared(rig.flashJob());
    final snapshot = (await session.start()).snapshot!;
    expect(snapshot.state, ProgrammingState.recoveryRequired);
    expect(snapshot.stopReason, SessionStopReason.connectionGenerationChanged);
    // Block 9 was already at the backend when the generation changed.
    // Block 10 is never handed over.
    expect(mutatingCounts(rig.backend), (
      enter: 1,
      erase: 2,
      write: 10,
      leave: 0,
    ));
    expect(rig.ecu.counters.bytesWritten, 2560);
    final report = await session.observeForRecovery();
    expect(report.stateAfter, ProgrammingState.recoveryRequired);
    expect(rig.backend.mutatingCalls, 13);
  }),
  Scenario('a pause and resume during the backup check stops before anything '
      'destructive', (coverage) async {
    final rig = Rig(coverage: coverage);
    rig.onCall = (call) {
      if (call.step == BackendStep.readRegion && call.occurrence == 2) {
        rig.environment.lifecycleEpoch = 4;
      }
    };
    final session = await rig.prepared(rig.flashJob());
    final snapshot = (await session.start()).snapshot!;
    expect(snapshot.state, ProgrammingState.interrupted);
    expect(snapshot.stopReason, SessionStopReason.lifecycleEpochChanged);
    expect(mutatingCounts(rig.backend), (
      enter: 1,
      erase: 0,
      write: 0,
      leave: 0,
    ));
    expect(
      rig.backend.calls.where((c) => c.step == BackendStep.readRegion).length,
      3,
    );
    // The ECU is still in programming mode, which observation shows.
    final report = await session.observeForRecovery();
    expect(report.observation!.inProgrammingMode, isTrue);
    expect(report.stateAfter, ProgrammingState.recoveryRequired);
    expect(rig.backend.mutatingCalls, 1);
  }),
  Scenario('losing link ownership during the erase stops before the first '
      'write', (coverage) async {
    final rig = Rig(coverage: coverage);
    rig.onCall = (call) {
      if (call.step == BackendStep.eraseRegion && call.occurrence == 1) {
        rig.environment.exclusiveLinkOwnershipHeld = false;
      }
    };
    final session = await rig.prepared(rig.flashJob());
    final snapshot = (await session.start()).snapshot!;
    expect(snapshot.state, ProgrammingState.recoveryRequired);
    expect(snapshot.stopReason, SessionStopReason.linkOwnershipLost);
    expect(mutatingCounts(rig.backend), (
      enter: 1,
      erase: 2,
      write: 0,
      leave: 0,
    ));
    expect(rig.journalStates, const [
      ...p4,
      'erasing',
      'writing',
      'recovery_required',
    ]);
  }),
  Scenario('two sessions cannot be active at once', (coverage) async {
    final rig = Rig(coverage: coverage);
    final first = rig.open(rig.flashJob());
    await first.runPreflight();
    expect(first.state, ProgrammingState.awaitingAuthorization);

    final second = rig.open(rig.flashJob(), sessionId: 'session-0002');
    final outcome = await second.runPreflight();
    expect(outcome.report!.blockers, const [PreflightBlocker.competingSession]);
    expect(second.state, ProgrammingState.refused);
    // The second session asked the backend nothing.
    expect(rig.backend.totalCalls, 2);
    // Refusing the second did not free the first one's slot.
    expect(rig.registry.activeSessionFor(rig.backend), 'session-0001');

    await first.confirm(rig.authorize(first));
    await first.start();
    expect(first.state, ProgrammingState.completedSimulated);
    expect(rig.registry.activeSessionFor(rig.backend), isNull);
  }),
  Scenario('a second session object with the same id does not share the slot', (
    coverage,
  ) async {
    final rig = Rig(coverage: coverage);
    final first = rig.open(rig.flashJob());
    await first.runPreflight();
    final twin = rig.open(rig.flashJob());
    expect(twin.sessionId, first.sessionId);
    final outcome = await twin.runPreflight();
    expect(outcome.report!.blockers, const [PreflightBlocker.competingSession]);
    expect(twin.state, ProgrammingState.refused);
    expect(rig.backend.totalCalls, 2);
    // The twin ending did not release the first one's slot.
    expect(rig.registry.activeSessionFor(rig.backend), 'session-0001');
    final blockedAgain = rig.open(rig.flashJob(), sessionId: 'session-0003');
    expect((await blockedAgain.runPreflight()).report!.blockers, const [
      PreflightBlocker.competingSession,
    ]);
  }),
  Scenario(
    'a fresh session cannot start over an unobserved earlier one',
    kind: FaultKind.processDeath,
    (coverage) async {
      final rig = Rig(coverage: coverage);
      rig.onCall = (call) {
        if (call.step == BackendStep.readRegion && call.occurrence == 4) {
          throw const ProcessDied();
        }
      };
      final dead = await rig.prepared(rig.flashJob());
      await expectLater(dead.start(), throwsA(isA<ProcessDied>()));
      expect(rig.journalStates.last, 'backing_up');

      // New process. Opening a fresh session instead of re-entering the old
      // one is refused before anything is sent.
      final restarted = Rig(coverage: coverage, store: rig.store, ecu: rig.ecu);
      final fresh = restarted.open(
        restarted.flashJob(),
        sessionId: 'session-0002',
      );
      final blocked = await fresh.runPreflight();
      expect(blocked.report!.blockers, const [
        PreflightBlocker.priorSessionUnresolved,
      ]);
      expect(blocked.report!.backendCalls, 0);
      expect(fresh.state, ProgrammingState.refused);
      expect(restarted.backend.totalCalls, 0);
      // The refusal left no line, so it cannot hide the unresolved session:
      // a second attempt is refused the same way.
      expect(rig.journalStates.last, 'backing_up');
      final again = restarted.open(
        restarted.flashJob(),
        sessionId: 'session-0003',
      );
      expect((await again.runPreflight()).report!.blockers, const [
        PreflightBlocker.priorSessionUnresolved,
      ]);
      expect(restarted.backend.totalCalls, 0);

      // Re-entry observes the model. This interrupted job has no recovery recipe.
      final reentry = await ProgrammingSession.reenter(
        backend: restarted.backend,
        environment: restarted.environment,
        journal: restarted.journal,
        registry: restarted.registry,
        coverage: coverage,
      );
      expect(reentry.session!.sessionId, 'session-0001');
      await reentry.session!.observeForRecovery();
      expect(rig.journalStates.last, 'recovery_required');
      expect(
        [for (final c in restarted.backend.calls) c.step],
        [BackendStep.observe],
      );
      final afterwards = restarted.open(
        restarted.flashJob(),
        sessionId: 'session-0004',
      );
      expect(
        (await afterwards.runPreflight()).report!.blockers,
        contains(PreflightBlocker.priorSessionUnresolved),
      );
    },
  ),
  Scenario('a session id must be a session id, never a VIN', (coverage) async {
    final rig = Rig(coverage: coverage);
    for (final bad in const [syntheticVin, 'short', 'UPPERCASE-ID', '']) {
      expect(
        () => rig.open(rig.flashJob(), sessionId: bad),
        throwsArgumentError,
        reason: bad,
      );
    }
  }),
  // --- cancel ---------------------------------------------------------------
  Scenario('cancel before start is a clean stop with nothing sent', (
    coverage,
  ) async {
    final rig = Rig(coverage: coverage);
    final session = await rig.prepared(rig.flashJob());
    expect(await session.requestCancel(), CancelResult.stopped);
    expect(session.state, ProgrammingState.refused);
    expect(session.snapshot.stopReason, SessionStopReason.cancelledByOperator);
    expect(rig.backend.mutatingCalls, 0);
    expect(await session.requestCancel(), CancelResult.nothingToCancel);

    final early = Rig(coverage: coverage);
    final beforePreflight = early.open(early.flashJob());
    expect(await beforePreflight.requestCancel(), CancelResult.stopped);
    expect(beforePreflight.state, ProgrammingState.refused);
    expect(early.backend.totalCalls, 0);
  }),
  Scenario('cancel during the backup check leaves programming mode and stops', (
    coverage,
  ) async {
    final rig = Rig(coverage: coverage);
    final session = await rig.prepared(rig.flashJob());
    CancelResult? result;
    rig.onCall = (call) {
      if (call.step == BackendStep.readRegion && call.occurrence == 3) {
        unawaited(session.requestCancel().then((r) => result = r));
      }
    };
    final snapshot = (await session.start()).snapshot!;
    expect(result, CancelResult.stopRequested);
    expect(snapshot.state, ProgrammingState.refused);
    expect(snapshot.stopReason, SessionStopReason.cancelledByOperator);
    expect(mutatingCounts(rig.backend), (
      enter: 1,
      erase: 0,
      write: 0,
      leave: 1,
    ));
    // Read 3 was in flight and finished; read 4 was never asked for.
    expect(
      rig.backend.calls.where((c) => c.step == BackendStep.readRegion).length,
      4,
    );
    expect(rig.ecu.counters, counters(enters: 1, leaves: 1));
    expect(rig.ecu.snapshotFlash(), originalBytes());
    expect(rig.journalStates, const [
      'awaiting_authorization',
      'prepared',
      'backing_up',
      'refused',
    ]);
  }),
  Scenario('cancel at the last check before the erase is still a clean stop', (
    coverage,
  ) async {
    final rig = Rig(coverage: coverage);
    final session = await rig.prepared(rig.flashJob());
    CancelResult? result;
    rig.onCall = (call) {
      // The second identification is the last backend call before the
      // destructive phase is opened.
      if (call.step == BackendStep.identify && call.occurrence == 1) {
        unawaited(session.requestCancel().then((r) => result = r));
      }
    };
    final snapshot = (await session.start()).snapshot!;
    expect(result, CancelResult.stopRequested);
    expect(snapshot.state, ProgrammingState.refused);
    expect(mutatingCounts(rig.backend), (
      enter: 1,
      erase: 0,
      write: 0,
      leave: 1,
    ));
    expect(rig.journalStates, const [...p4, 'refused']);
  }),
  Scenario('cancel during or after the erase is refused and changes nothing', (
    coverage,
  ) async {
    for (final point in const [
      (BackendStep.eraseRegion, 0),
      (BackendStep.eraseRegion, 1),
      (BackendStep.writeBlock, 0),
      (BackendStep.writeBlock, 239),
      (BackendStep.verifyRegion, 1),
      (BackendStep.leaveProgramming, 0),
      (BackendStep.observe, 0),
    ]) {
      final rig = Rig(coverage: coverage);
      final session = await rig.prepared(rig.flashJob());
      CancelResult? result;
      rig.onCall = (call) {
        if (call.step == point.$1 && call.occurrence == point.$2) {
          unawaited(session.requestCancel().then((r) => result = r));
        }
      };
      final snapshot = (await session.start()).snapshot!;
      expect(
        result,
        CancelResult.cancelNotAvailableInDestructivePhase,
        reason: '$point',
      );
      // The run was not disturbed: it finished exactly as without a cancel.
      expect(snapshot.state, ProgrammingState.completedSimulated);
      expect(rig.backend.totalCalls, 268, reason: '$point');
      expect(rig.ecu.snapshotFlash(), editedBytes());
      // Still refused once the run is over.
      expect(
        await session.requestCancel(),
        CancelResult.cancelNotAvailableInDestructivePhase,
      );
    }
  }),
  Scenario('cancel while the line opening the destructive phase is being '
      'written is already refused', (coverage) async {
    final store = _WatchedStore();
    final rig = Rig(coverage: coverage);
    late final ProgrammingSession session;
    CancelResult? result;
    store.beforeAppend = (index) {
      if (index == 4) {
        unawaited(session.requestCancel().then((r) => result = r));
      }
    };
    session = ProgrammingSession.open(
      sessionId: 'session-0001',
      job: rig.flashJob(),
      trustedRequirements: {requirementsFor(rig.profile).digest},
      backend: rig.backend,
      environment: rig.environment,
      journal: ProgrammingJournal(store),
      registry: rig.registry,
      coverage: coverage,
    );
    await session.runPreflight();
    await session.confirm(rig.authorize(session));
    final snapshot = (await session.start()).snapshot!;
    expect(result, CancelResult.cancelNotAvailableInDestructivePhase);
    expect(snapshot.state, ProgrammingState.completedSimulated);
    expect(rig.backend.mutatingCalls, 244);
  }),
  Scenario('cancel after an uncertain enter has nothing to cancel and sends '
      'nothing', (coverage) async {
    final rig = Rig(
      coverage: coverage,
      plan: planOf(FaultKind.missingResponse, BackendStep.enterProgramming, 0),
    );
    final session = await rig.prepared(rig.flashJob());
    await session.start();
    expect(session.state, ProgrammingState.outcomeUnknown);
    expect(await session.requestCancel(), CancelResult.nothingToCancel);
    expect(session.state, ProgrammingState.outcomeUnknown);
    expect(rig.backend.mutatingCalls, 1);
  }),
  Scenario(
    'a clean stop whose leave request gets no answer is outcome-unknown, '
    'not refused',
    (coverage) async {
      // While backing up.
      final reading = Rig(
        coverage: coverage,
        plan: planOf(
          FaultKind.missingResponse,
          BackendStep.leaveProgramming,
          0,
        ),
      );
      final first = await reading.prepared(reading.flashJob());
      reading.onCall = (call) {
        if (call.step == BackendStep.readRegion && call.occurrence == 1) {
          unawaited(first.requestCancel());
        }
      };
      final readingSnapshot = (await first.start()).snapshot!;
      expect(readingSnapshot.state, ProgrammingState.outcomeUnknown);
      expect(readingSnapshot.stopReason, SessionStopReason.dispatchUncertain);
      expect(mutatingCounts(reading.backend), (
        enter: 1,
        erase: 0,
        write: 0,
        leave: 1,
      ));
      expect(reading.journalStates.last, 'outcome_unknown');

      // At the last check before the erase.
      final gate = Rig(
        coverage: coverage,
        plan: FaultPlan([
          FaultInjection(
            kind: FaultKind.supplyDrop,
            step: BackendStep.measureSupply,
            occurrence: 1,
            millivolts: 11000,
          ),
          FaultInjection(
            kind: FaultKind.negativeResponse,
            step: BackendStep.leaveProgramming,
            occurrence: 0,
          ),
        ]),
      );
      final second = await gate.prepared(gate.flashJob());
      final gateSnapshot = (await second.start()).snapshot!;
      expect(gateSnapshot.state, ProgrammingState.outcomeUnknown);
      expect(gateSnapshot.stopReason, SessionStopReason.dispatchRefusedByEcu);
      expect(gate.journalStates, const [...p4, 'outcome_unknown']);
      expect(mutatingCounts(gate.backend), (
        enter: 1,
        erase: 0,
        write: 0,
        leave: 1,
      ));
    },
  ),
  Scenario('a supply reading that cannot be taken before the erase stops the '
      'run without erasing', (coverage) async {
    final rig = Rig(
      coverage: coverage,
      plan: planOf(FaultKind.missingResponse, BackendStep.measureSupply, 1),
    );
    final session = await rig.prepared(rig.flashJob());
    final snapshot = (await session.start()).snapshot!;
    expect(snapshot.state, ProgrammingState.interrupted);
    expect(snapshot.stopReason, SessionStopReason.supplyNotMeasured);
    expect(mutatingCounts(rig.backend), (
      enter: 1,
      erase: 0,
      write: 0,
      leave: 0,
    ));
  }),
  // --- recovery -------------------------------------------------------------
  Scenario('recovery guidance comes from the recipes the profile declares, per '
      'interruption class', (coverage) async {
    Future<RecoveryReport> afterFault(
      FaultPlan plan,
      List<ValidatedRecoveryRecipe> recipes,
    ) async {
      final rig = Rig(coverage: coverage, plan: plan);
      final session = await rig.prepared(
        rig.flashJob(
          requirements: requirementsFor(rig.profile, recipes: recipes),
        ),
      );
      await session.start();
      final mutating = rig.backend.mutatingCalls;
      final report = await session.observeForRecovery();
      // Looking twice is allowed and is still only looking.
      final again = await session.observeForRecovery();
      expect(again.stateAfter, ProgrammingState.recoveryRequired);
      expect(again.guidance!.kind, report.guidance!.kind);
      expect(rig.backend.mutatingCalls, mutating);
      expect(rig.backend.calls.last.step, BackendStep.observe);
      return report;
    }

    final unknownOutcome = planOf(
      FaultKind.missingResponse,
      BackendStep.eraseRegion,
      0,
    );
    final inProgress = planOf(
      FaultKind.competingRequest,
      BackendStep.writeBlock,
      7,
    );

    // A recipe demonstrated for exactly this interruption class.
    final matched = await afterFault(unknownOutcome, [unknownOutcomeRecipe]);
    expect(matched.interruption, InterruptionClass.unknownOutcome);
    expect(
      matched.guidance!.kind,
      RecoveryGuidanceKind.validatedRecipeAvailable,
    );
    expect(matched.guidance!.recipeIds, ['bench_recipe_a']);

    // The same recipe does not cover another class.
    final other = await afterFault(inProgress, [unknownOutcomeRecipe]);
    expect(other.interruption, InterruptionClass.programmingInProgress);
    expect(other.guidance!.kind, RecoveryGuidanceKind.externalServiceRequired);
    expect(other.guidance!.recipeIds, isEmpty);

    // No recipe at all.
    final none = await afterFault(unknownOutcome, const []);
    expect(none.guidance!.kind, RecoveryGuidanceKind.externalServiceRequired);
  }),
  Scenario('every interruption class: observation only, and guidance only from '
      'a recipe declared for exactly that class', (coverage) async {
    // Hand-typed: one fault per class of GitLab #144, the state it stops
    // in, and the id of the recipe a profile declares for that class.
    final cases =
        <(InterruptionClass, FaultPlan, ProgrammingState, String, String)>[
          (
            InterruptionClass.provenNotSent,
            // The link stays down, so observation sees nothing.
            planOf(
              FaultKind.linkLossBeforeBytes,
              BackendStep.enterProgramming,
              0,
            ),
            ProgrammingState.interrupted,
            'recipe_not_sent',
            'recipe_in_progress',
          ),
          (
            InterruptionClass.potentiallyAccepted,
            planOf(FaultKind.negativeResponse, BackendStep.enterProgramming, 0),
            ProgrammingState.outcomeUnknown,
            'recipe_accepted',
            'recipe_not_sent',
          ),
          (
            InterruptionClass.programmingInProgress,
            planOf(FaultKind.competingRequest, BackendStep.writeBlock, 7),
            ProgrammingState.recoveryRequired,
            'recipe_in_progress',
            'recipe_unknown',
          ),
          (
            InterruptionClass.unknownOutcome,
            planOf(FaultKind.missingResponse, BackendStep.eraseRegion, 0),
            ProgrammingState.outcomeUnknown,
            'recipe_unknown',
            'recipe_unverified',
          ),
          (
            InterruptionClass.completedNotVerified,
            planOf(FaultKind.verificationMismatch, BackendStep.verifyRegion, 1),
            ProgrammingState.recoveryRequired,
            'recipe_unverified',
            'recipe_nonresponsive',
          ),
          (
            InterruptionClass.verifiedNonresponsive,
            planOf(FaultKind.missingResponse, BackendStep.observe, 0),
            ProgrammingState.outcomeUnknown,
            'recipe_nonresponsive',
            'recipe_accepted',
          ),
        ];
    expect({for (final c in cases) c.$1}, InterruptionClass.values.toSet());
    // Which class each recipe id above is declared for.
    const classOf = <String, InterruptionClass>{
      'recipe_not_sent': InterruptionClass.provenNotSent,
      'recipe_accepted': InterruptionClass.potentiallyAccepted,
      'recipe_in_progress': InterruptionClass.programmingInProgress,
      'recipe_unknown': InterruptionClass.unknownOutcome,
      'recipe_unverified': InterruptionClass.completedNotVerified,
      'recipe_nonresponsive': InterruptionClass.verifiedNonresponsive,
    };

    for (final (interruption, plan, stoppedIn, ownRecipe, otherRecipe)
        in cases) {
      for (final declared in [ownRecipe, otherRecipe]) {
        final name = '${interruption.stableId} with $declared';
        final rig = Rig(coverage: coverage, plan: plan);
        final session = await rig.prepared(
          rig.flashJob(
            requirements: requirementsFor(
              rig.profile,
              recipes: [
                ValidatedRecoveryRecipe(
                  recipeId: declared,
                  validatedFor: [classOf[declared]!],
                ),
              ],
            ),
          ),
        );
        await session.start();
        expect(session.state, stoppedIn, reason: name);
        expect(session.snapshot.interruption, interruption, reason: name);

        final calls = rig.backend.totalCalls;
        final mutating = rig.backend.mutatingCalls;
        final physical = rig.ecu.counters;
        final report = await session.observeForRecovery();
        expect(rig.backend.totalCalls, calls + 1, reason: name);
        expect(rig.backend.calls.last.step, BackendStep.observe);
        expect(rig.backend.mutatingCalls, mutating, reason: name);
        expect(rig.ecu.counters, physical, reason: name);
        expect(report.interruption, interruption, reason: name);
        expect(report.stateAfter, ProgrammingState.recoveryRequired);
        if (declared == ownRecipe &&
            interruption != InterruptionClass.provenNotSent) {
          expect(
            report.guidance!.kind,
            RecoveryGuidanceKind.validatedRecipeAvailable,
            reason: name,
          );
          expect(report.guidance!.recipeIds, [ownRecipe], reason: name);
        } else {
          expect(
            report.guidance!.kind,
            RecoveryGuidanceKind.externalServiceRequired,
            reason: name,
          );
          expect(report.guidance!.recipeIds, isEmpty, reason: name);
        }
      }
    }
  }),
  Scenario('no observation is sent when the link is not exclusively held', (
    coverage,
  ) async {
    final rig = Rig(
      coverage: coverage,
      plan: planOf(FaultKind.missingResponse, BackendStep.eraseRegion, 0),
    );
    final session = await rig.prepared(rig.flashJob());
    await session.start();
    expect(session.state, ProgrammingState.outcomeUnknown);
    final calls = rig.backend.totalCalls;
    rig.environment.exclusiveLinkOwnershipHeld = false;
    final refused = await session.observeForRecovery();
    expect(refused.status, RecoveryStatus.linkNotOwned);
    expect(refused.stateAfter, ProgrammingState.outcomeUnknown);
    expect(rig.backend.totalCalls, calls);
    rig.environment
      ..exclusiveLinkOwnershipHeld = true
      ..competingDiagnosticActivity = true;
    expect(
      (await session.observeForRecovery()).status,
      RecoveryStatus.linkNotOwned,
    );
    expect(rig.backend.totalCalls, calls);
    rig.environment.competingDiagnosticActivity = false;
    expect(
      (await session.observeForRecovery()).status,
      RecoveryStatus.observed,
    );
    expect(rig.backend.totalCalls, calls + 1);
  }),
  Scenario('after an acknowledged enter, a normal-looking ECU does not send '
      'the session back to preflight', (coverage) async {
    final rig = Rig(
      coverage: coverage,
      plan: planOf(FaultKind.busError, BackendStep.readRegion, 3),
    );
    final session = await rig.prepared(rig.flashJob());
    await session.start();
    expect(session.state, ProgrammingState.interrupted);
    expect(
      session.snapshot.interruption,
      InterruptionClass.programmingInProgress,
    );
    // The model's watchdog (50 ticks) drops programming mode on its own.
    rig.ecu.advance(51);
    final report = await session.observeForRecovery();
    expect(report.observation!.inProgrammingMode, isFalse);
    expect(report.observation!.calibrationFingerprint, originalFingerprint);
    expect(report.observation!.ecuInstanceId, 'unit-a');
    // Everything looks as before, and it is still not a clean slate.
    expect(report.stateAfter, ProgrammingState.recoveryRequired);
    expect(rig.backend.mutatingCalls, 1);
  }),
  Scenario('observation is refused where there is nothing to recover', (
    coverage,
  ) async {
    final rig = Rig(coverage: coverage);
    final session = rig.open(rig.flashJob());
    expect(
      (await session.observeForRecovery()).status,
      RecoveryStatus.notApplicable,
    );
    await session.runPreflight();
    await session.confirm(rig.authorize(session));
    expect(
      (await session.observeForRecovery()).status,
      RecoveryStatus.notApplicable,
    );
    await session.start();
    expect(
      (await session.observeForRecovery()).status,
      RecoveryStatus.notApplicable,
    );
    // No observe beyond the one the run itself makes after programming.
    expect(
      rig.backend.calls.where((c) => c.step == BackendStep.observe).length,
      1,
    );
  }),
  Scenario('an interrupted session returns to preflight only when the ECU is '
      'seen untouched', (coverage) async {
    // Link lost before enter, link still down at observation.
    final down = Rig(
      coverage: coverage,
      plan: planOf(
        FaultKind.linkLossBeforeBytes,
        BackendStep.enterProgramming,
        0,
      ),
    );
    final first = await down.prepared(down.flashJob());
    await first.start();
    final unseen = await first.observeForRecovery();
    expect(unseen.observation!.status, BackendQueryStatus.notSent);
    expect(unseen.stateAfter, ProgrammingState.recoveryRequired);
    expect(unseen.interruption, InterruptionClass.provenNotSent);

    // Another unit answers the observation.
    final swapped = Rig(
      coverage: coverage,
      plan: FaultPlan([
        FaultInjection(
          kind: FaultKind.competingRequest,
          step: BackendStep.enterProgramming,
          occurrence: 0,
        ),
        FaultInjection(
          kind: FaultKind.identityChanged,
          step: BackendStep.observe,
          occurrence: 0,
          replacementInstanceId: 'unit-b',
          replacementFlash: originalBytes(),
        ),
      ]),
    );
    final second = await swapped.prepared(swapped.flashJob());
    await second.start();
    expect(second.state, ProgrammingState.interrupted);
    final other = await second.observeForRecovery();
    // Same calibration text, another unit: not the ECU that was prepared.
    expect(other.observation!.calibrationFingerprint, originalFingerprint);
    expect(other.observation!.ecuInstanceId, 'unit-b');
    expect(other.stateAfter, ProgrammingState.recoveryRequired);
    expect(swapped.backend.mutatingCalls, 1);
  }),
];

// ---------------------------------------------------------------------------
// The mock read path of GitLab #140.

final List<Scenario> readPathScenarios = [
  Scenario('read path: two identical complete passes give a verified backup', (
    coverage,
  ) async {
    final rig = Rig(coverage: coverage);
    final session = await rig.prepared(rig.backupJob());
    expect(session.authorizationBinding!.imageSha256, isNull);
    expect(session.authorizationBinding!.backupSha256, isNull);
    final snapshot = (await session.start()).snapshot!;
    expect(snapshot.state, ProgrammingState.completedSimulated);

    // identify, supply, enter, 2 * 16 reads, leave = 36 calls.
    expect(rig.backend.totalCalls, 37);
    expect(mutatingCounts(rig.backend), (
      enter: 1,
      erase: 0,
      write: 0,
      leave: 1,
    ));
    expect(rig.ecu.counters, counters(enters: 1, leaves: 1));
    expect(rig.ecu.snapshotFlash(), originalBytes());

    final outcome = session.backupOutcome;
    expect(outcome, isA<VerifiedBackupRead>());
    expect(outcome!.simulated, isTrue);
    final backup = (outcome as VerifiedBackupRead).backup;
    expect(backup.image.bytes, originalBytes());
    expect(backup.image.sha256, sha256Hex(originalBytes()));
    final manifest = backup.manifest;
    // The two passes were compared by the session; that is what the
    // VerifiedBackupRead type records. The manifest itself makes no claim:
    // a simulated pass is not a device acquisition, so the image module
    // lets it carry neither `read_twice_identical` nor `read_from_ecu`.
    expect(manifest.verification, RomVerification.unverified);
    expect(manifest.verification.stableId, 'unverified');
    expect(manifest.verifiedInProcess, isFalse);
    expect(manifest.origin.stableId, 'synthetic_fixture');
    expect(manifest.coverage, [
      RomCoverageSegment(
        interval: wholeImage,
        kind: RomCoverageKind.unknownProvenance,
      ),
    ]);
    expect(manifest.calibrationFingerprint, 'SYNTHCAL00000001');
    expect(manifest.profile!.profileId, 'flash_test_fixture');
    expect(manifest.adapter!.model, 'synthetic-adapter');
    // A simulated read is never a complete device readback.
    expect(manifest.isCompleteDeviceReadback, isFalse);
    manifest.validateAgainst(backup.image);

    expect(rig.journalStates, const [...p4, 'completed_simulated']);
    final records = expectTruthfulJournal(rig);
    expect(records.last.imageSha256, isNull);
  }),
  Scenario('read path: a verified backup from the read path is accepted by a '
      'programming preflight', (coverage) async {
    final reader = Rig(coverage: coverage);
    final backupSession = await reader.prepared(reader.backupJob());
    await backupSession.start();
    final backup = backupSession.backupOutcome! as VerifiedBackupRead;

    final rig = Rig(coverage: coverage);
    final session = await rig.prepared(rig.flashJob(backup: backup));
    expect(session.state, ProgrammingState.prepared);
    expect(
      (await session.start()).snapshot!.state,
      ProgrammingState.completedSimulated,
    );
  }),
  Scenario('read path: disconnect in the first pass gives a typed partial', (
    coverage,
  ) async {
    final rig = Rig(
      coverage: coverage,
      plan: planOf(FaultKind.linkLossBeforeBytes, BackendStep.readRegion, 5),
    );
    final session = await rig.prepared(rig.backupJob());
    final snapshot = (await session.start()).snapshot!;
    expect(snapshot.state, ProgrammingState.interrupted);
    expect(snapshot.stopReason, SessionStopReason.readFailed);
    expect(mutatingCounts(rig.backend), (
      enter: 1,
      erase: 0,
      write: 0,
      leave: 0,
    ));

    final outcome = session.backupOutcome;
    expect(outcome, isA<PartialBackupRead>());
    expect(outcome, isNot(isA<VerifiedBackupRead>()));
    final partial = outcome! as PartialBackupRead;
    expect(partial.issue, BackupReadIssue.readInterrupted);
    expect(partial.simulated, isTrue);
    // Blocks 0..4 arrived: 5 * 4096 = 20480 bytes. 65536 - 20480 = 45056.
    expect(partial.readback.missing, [
      AddressInterval(start: 20480, length: 45056),
    ]);
    final manifest = partial.readback.manifest;
    expect(manifest.verification, RomVerification.unverified);
    // Delivered simulated bytes are of unknown device provenance.
    expect(manifest.byteCountOfKind(RomCoverageKind.unknownProvenance), 20480);
    expect(manifest.byteCountOfKind(RomCoverageKind.readFromEcu), 0);
    expect(manifest.byteCountOfKind(RomCoverageKind.notRead), 45056);
    expect(manifest.isCompleteDeviceReadback, isFalse);
    // And a programming preflight refuses it as a backup.
    final flashRig = Rig(coverage: coverage);
    final flash = flashRig.open(flashRig.flashJob(backup: partial));
    final preflight = await flash.runPreflight();
    expect(preflight.report!.blockers, const [
      PreflightBlocker.backupManifestInvalid,
      PreflightBlocker.backupNotVerified,
    ]);
    expect(flashRig.backend.totalCalls, 0);
  }),
  Scenario('read path: timeout in the second pass gives a complete but '
      'unverified read', (coverage) async {
    final rig = Rig(
      coverage: coverage,
      // Read 20 is block 4 of the second pass (16 + 4).
      plan: planOf(FaultKind.timeout, BackendStep.readRegion, 20),
    );
    final session = await rig.prepared(rig.backupJob());
    final snapshot = (await session.start()).snapshot!;
    expect(snapshot.state, ProgrammingState.interrupted);
    final outcome = session.backupOutcome;
    expect(outcome, isA<UnverifiedBackupRead>());
    final unverified = outcome! as UnverifiedBackupRead;
    expect(unverified.issue, BackupReadIssue.secondPassIncomplete);
    expect(
      unverified.readback.manifest.verification,
      RomVerification.unverified,
    );
    expect(unverified.readback.image.bytes, originalBytes());
    expect(
      rig.backend.calls.where((c) => c.step == BackendStep.readRegion).length,
      21,
    );
  }),
  Scenario('read path: a second pass that differs is never called verified', (
    coverage,
  ) async {
    final rig = Rig(
      coverage: coverage,
      plan: planOf(FaultKind.corruptedReadBlock, BackendStep.readRegion, 17),
    );
    final session = await rig.prepared(rig.backupJob());
    final snapshot = (await session.start()).snapshot!;
    expect(snapshot.state, ProgrammingState.refused);
    expect(snapshot.stopReason, SessionStopReason.backupNotRepeatable);
    final outcome = session.backupOutcome;
    expect(outcome, isA<UnverifiedBackupRead>());
    final unverified = outcome! as UnverifiedBackupRead;
    expect(unverified.issue, BackupReadIssue.secondPassDiffers);
    expect(
      unverified.readback.manifest.verification,
      RomVerification.unverified,
    );
    expect(mutatingCounts(rig.backend), (
      enter: 1,
      erase: 0,
      write: 0,
      leave: 1,
    ));
  }),
  Scenario('read path: an operator stop gives a typed partial and a clean '
      'stop', (coverage) async {
    final rig = Rig(coverage: coverage);
    final session = await rig.prepared(rig.backupJob());
    rig.onCall = (call) {
      if (call.step == BackendStep.readRegion && call.occurrence == 7) {
        unawaited(session.requestCancel());
      }
    };
    final snapshot = (await session.start()).snapshot!;
    expect(snapshot.state, ProgrammingState.refused);
    final outcome = session.backupOutcome! as PartialBackupRead;
    expect(outcome.issue, BackupReadIssue.stoppedByOperator);
    // Blocks 0..7 arrived: 8 * 4096 = 32768 bytes; 32768 remain.
    expect(outcome.readback.missing, [
      AddressInterval(start: 32768, length: 32768),
    ]);
    expect(mutatingCounts(rig.backend), (
      enter: 1,
      erase: 0,
      write: 0,
      leave: 1,
    ));
  }),
  Scenario(
    'read path: force-stop of the process leaves no backup and an unknown '
    'outcome',
    kind: FaultKind.processDeath,
    (coverage) async {
      final rig = Rig(coverage: coverage);
      rig.onCall = (call) {
        if (call.step == BackendStep.readRegion && call.occurrence == 9) {
          throw const ProcessDied();
        }
      };
      final session = await rig.prepared(rig.backupJob());
      await expectLater(session.start(), throwsA(isA<ProcessDied>()));
      // Whatever was read died with the process; nothing claims a backup.
      expect(session.backupOutcome, isNull);
      expect(rig.journalStates.last, 'backing_up');

      final restarted = Rig(coverage: coverage, store: rig.store, ecu: rig.ecu);
      final reentry = await ProgrammingSession.reenter(
        backend: restarted.backend,
        environment: restarted.environment,
        journal: restarted.journal,
        registry: restarted.registry,
        coverage: coverage,
      );
      expect(reentry.session!.state, ProgrammingState.outcomeUnknown);
      expect(reentry.session!.backupOutcome, isNull);
      final report = await reentry.session!.observeForRecovery();
      // The model ECU is still in programming mode; observation says so.
      expect(report.observation!.inProgrammingMode, isTrue);
      expect(report.stateAfter, ProgrammingState.recoveryRequired);
      expect(restarted.backend.mutatingCalls, 0);
    },
  ),
  Scenario('read path: a profile with an unreadable part never yields a '
      'complete backup', (coverage) async {
    final rig = Rig(coverage: coverage);
    final session = await rig.prepared(
      rig.backupJob(
        requirements: requirementsFor(
          rig.profile,
          // Everything but the first 4096 bytes.
          readable: [AddressInterval(start: 4096, length: 61440)],
        ),
      ),
    );
    final snapshot = (await session.start()).snapshot!;
    expect(snapshot.state, ProgrammingState.refused);
    expect(snapshot.stopReason, SessionStopReason.backupIncomplete);
    final outcome = session.backupOutcome! as PartialBackupRead;
    expect(outcome.issue, BackupReadIssue.regionsNotReadable);
    expect(outcome.readback.missing, [AddressInterval(start: 0, length: 4096)]);
    // 61440 / 4096 = 15 reads, one pass only.
    expect(
      rig.backend.calls.where((c) => c.step == BackendStep.readRegion).length,
      15,
    );
  }),
  Scenario('rehearsal: the shipped synthetic profile walks the whole workflow '
      'on the simulator and ends completed_simulated', (coverage) async {
    // First the backup, read twice by the engine; then the run that uses
    // it. No manifest is built by hand.
    final reader = Rig(
      coverage: coverage,
      syntheticProfile: true,
      identityOrigin: IdentityOrigin.demo,
    );
    final backupSession = await reader.prepared(reader.backupJob());
    expect(
      (await backupSession.start()).snapshot!.state,
      ProgrammingState.completedSimulated,
    );
    final backup = backupSession.backupOutcome! as VerifiedBackupRead;
    expect(backup.manifest.profile!.profileId, 'synthetic_reference_ecu');

    final rig = Rig(
      coverage: coverage,
      syntheticProfile: true,
      identityOrigin: IdentityOrigin.demo,
    );
    final session = await rig.prepared(rig.flashJob(backup: backup));
    expect(session.state, ProgrammingState.prepared);
    final snapshot = (await session.start()).snapshot!;
    expect(snapshot.state, ProgrammingState.completedSimulated);
    expect(snapshot.simulated, isTrue);
    // The same 268 calls as any complete run (see the top of this file).
    expect(rig.backend.totalCalls, 268);
    expect(rig.backend.mutatingCalls, 244);
    expect(rig.ecu.snapshotFlash(), editedBytes());
    final records = expectTruthfulJournal(rig);
    expect(records.last.profileId, 'synthetic_reference_ecu');
    expect(records.last.state, ProgrammingState.completedSimulated);
  }),
  Scenario('read path: no backup is read without an authorization', (
    coverage,
  ) async {
    final rig = Rig(coverage: coverage);
    final session = rig.open(rig.backupJob());
    await session.runPreflight();
    expect((await session.start()).status, StartStatus.notPrepared);
    expect(rig.backend.mutatingCalls, 0);
    expect(
      rig.backend.calls.where((c) => c.step == BackendStep.readRegion),
      isEmpty,
    );
  }),
];

List<Scenario> get allScenarios => [
  for (final row in faultMatrix)
    Scenario(
      'fault: ${row.name}',
      kind: row.kind,
      (coverage) => runFaultRow(row, coverage),
    ),
  ...journalScenarios,
  ...deathScenarios,
  ...tapScenarios,
  ...ruleScenarios,
  ...readPathScenarios,
];

void main() {
  setUpAll(mintFixtureBackups);

  for (final scenario in allScenarios) {
    test(scenario.name, () => scenario.run(null));
  }

  test('the fault matrix names every fault kind', () {
    final covered = {
      for (final scenario in allScenarios)
        if (scenario.kind != null) scenario.kind!,
    };
    expect(covered, FaultKind.values.toSet());
    // Hand-counted: 28 backend-fault rows, 6 journal cases, 15 process-death
    // cases (13 in the list, 1 in the read path, 1 among the rules) and 2
    // duplicate-tap cases: 51.
    expect(faultMatrix, hasLength(28));
    expect(journalScenarios, hasLength(6));
    expect(deathScenarios, hasLength(13));
    expect(tapScenarios, hasLength(2));
    expect(
      allScenarios.where((scenario) => scenario.kind != null),
      hasLength(51),
    );
  });

  test('no fault ends in a success state', () {
    for (final row in faultMatrix) {
      expect(
        row.state,
        isIn(const [
          ProgrammingState.refused,
          ProgrammingState.interrupted,
          ProgrammingState.outcomeUnknown,
          ProgrammingState.recoveryRequired,
        ]),
        reason: row.name,
      );
    }
  });

  test(
    'state coverage: everything runs except the device-verified state',
    () async {
      final coverage = ProgrammingCoverageRecorder();
      for (final scenario in allScenarios) {
        await scenario.run(coverage);
      }
      // The two tables in programming_preflight_test.dart reach `unsupported`;
      // one representative is run here so this file's coverage stands alone.
      final rig = Rig(coverage: coverage);
      await rig.open(rig.flashJob(withRequirements: false)).runPreflight();

      final summary = coverage.summary();
      expect(summary.stateCount, 15);
      expect(summary.transitionCount, 34);
      expect(summary.unreachableStates, isEmpty);
      expect(summary.deadEndStates, isEmpty);
      // `verified` is unreachable with a simulated backend, and there is no
      // other backend. That is the property, not a gap.
      expect(summary.unvisitedStates, [ProgrammingState.verified]);
      expect(summary.visitedStates, hasLength(14));
      expect(summary.unexercisedTransitions, const [
        ProgrammingTransition(
          ProgrammingState.backupVerified,
          ProgrammingState.verified,
        ),
        ProgrammingTransition(
          ProgrammingState.verifying,
          ProgrammingState.verified,
        ),
      ]);
      expect(summary.exercisedTransitions, hasLength(32));
    },
  );
}
