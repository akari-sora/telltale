library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/core/address_interval.dart';
import 'package:torque_obd/ecu_studio/core/ecu_operation.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_identity_reader.dart';
import 'package:torque_obd/ecu_studio/identity/operation_eligibility.dart';
import 'package:torque_obd/ecu_studio/flash/programming_backend.dart';
import 'package:torque_obd/ecu_studio/flash/programming_journal.dart';
import 'package:torque_obd/ecu_studio/flash/programming_preflight.dart';
import 'package:torque_obd/ecu_studio/flash/programming_session.dart';
import 'package:torque_obd/ecu_studio/flash/programming_requirements.dart';
import 'package:torque_obd/ecu_studio/flash/programming_state.dart';
import 'package:torque_obd/ecu_studio/flash/simulation/in_memory_journal_store.dart';
import 'package:torque_obd/ecu_studio/flash/simulation/simulated_backend.dart';

import 'support/flash_fixtures.dart';

class _PausedStore implements JournalStore {
  _PausedStore([this.pauseState = 'awaiting_authorization']);
  final String pauseState;
  final inner = InMemoryJournalStore();
  final entered = Completer<void>();
  final resume = Completer<void>();

  @override
  Object get storageIdentity => inner.storageIdentity;

  @override
  Future<int> append(String line) async {
    if (!entered.isCompleted &&
        JournalRecord.parse(line).state.stableId == pauseState) {
      entered.complete();
      await resume.future;
    }
    return inner.append(line);
  }

  @override
  Future<JournalStoreContent> readAll() => inner.readAll();
  @override
  Future<bool> replace(JournalStoreContent expected, List<String> lines) =>
      inner.replace(expected, lines);
}

void main() {
  setUpAll(mintFixtureBackups);

  test('F1 both factories require a concrete simulated backend', () {
    for (final factory in [
      ProgrammingSession.open,
      ProgrammingSession.reenter,
    ]) {
      expect(
        factory.runtimeType.toString(),
        contains('required SimulatedBackend backend'),
      );
    }
  });

  test('F2 backup accepts only the selected calibration', () async {
    final rig = Rig(ecuFlash: otherUnitBytes());
    final session = rig.open(rig.backupJob());
    expect(
      (await session.runPreflight()).report!.blockers,
      contains(PreflightBlocker.backendIdentityMismatch),
    );
    expect(rig.backend.mutatingCalls, 0);
  });

  test(
    'F2 a replacement unit with the edited calibration cannot complete',
    () async {
      final rig = Rig(
        plan: FaultPlan([
          FaultInjection(
            kind: FaultKind.identityChanged,
            step: BackendStep.observe,
            occurrence: 0,
            replacementInstanceId: 'unit-b',
            replacementFlash: buildImage(lastDigit: 0x32, marker: 0x22),
          ),
        ]),
      );
      final session = await rig.prepared(rig.flashJob());
      await session.start();
      expect(rig.ecu.snapshotFlash()[0x2000], 0x22);
      expect(
        session.snapshot.stopReason,
        SessionStopReason.postIdentityMismatch,
      );
      expect(rig.journalStates, isNot(contains('completed_simulated')));
    },
  );

  test('F3 unread erase targets never acquire backup_verified', () async {
    final rig = Rig(ecuFlash: buildImage(marker: 0x33));
    final session = await rig.prepared(
      rig.flashJob(
        requirements: requirementsFor(
          rig.profile,
          readable: [AddressInterval(start: 0, length: 4096)],
        ),
      ),
    );
    await session.start();
    expect(rig.ecu.counters.erases, 0);
    expect(rig.ecu.snapshotFlash()[0x2000], 0x33);
    expect(rig.journalStates, isNot(contains('backup_verified')));
  });

  for (final cancel in [false, true]) {
    test(
      'F4 leave ACK without effect cannot report a clean stop (cancel=$cancel)',
      () async {
        final rig = Rig(
          plan: FaultPlan([
            FaultInjection(
              kind: FaultKind.acknowledgedWithoutEffect,
              step: BackendStep.leaveProgramming,
              occurrence: 0,
            ),
          ]),
        );
        final session = await rig.prepared(rig.backupJob());
        rig.onCall = (call) {
          if (cancel &&
              call.step == BackendStep.readRegion &&
              call.occurrence == 1) {
            unawaited(session.requestCancel());
          }
        };
        await session.start();
        expect(rig.ecu.inProgrammingMode, isTrue);
        expect(rig.ecu.counters.leaves, 0);
        if (!cancel) {
          final data = session.backupOutcome as VerifiedBackupRead;
          expect(data.sessionCompleted, isFalse);
          final other = Rig();
          final next = other.open(other.flashJob(backup: data));
          expect(
            (await next.runPreflight()).report!.blockers,
            contains(PreflightBlocker.backupNotVerified),
          );
        }
        expect(session.backupCleanup, BackupCleanupStatus.outcomeUnknown);
        expect(session.state, ProgrammingState.outcomeUnknown);
      },
    );
  }

  for (final backup in [true, false]) {
    test('F5 terminal append must be durable (backup=$backup)', () async {
      final rig = Rig();
      final session = await rig.prepared(
        backup ? rig.backupJob() : rig.flashJob(),
      );
      // Awaiting, prepared, backing up, backup verified; flash adds erasing,
      // writing, verifying and two independently verified regions.
      rig.store.failAppend(backup ? 4 : 9, JournalFaultMode.shortWrite);
      await session.start();
      expect(session.snapshot.journalHealthy, isFalse);
      expect(session.state, ProgrammingState.outcomeUnknown);
      expect((await rig.journal.assessRestart()).needsObservation, isTrue);
    });
  }

  test('F6 an exceptional handoff closes the spent attempt', () async {
    final rig = Rig();
    final session = await rig.prepared(rig.backupJob());
    rig.onCall = (call) {
      if (call.step == BackendStep.enterProgramming) {
        throw StateError('backend stopped');
      }
    };
    await session.start();
    expect(session.state, ProgrammingState.outcomeUnknown);
    expect((await session.start()).status, StartStatus.notPrepared);
    expect(rig.backend.mutatingSteps, [BackendStep.enterProgramming]);
  });

  for (final reconnect in [true, false]) {
    test(
      'F7 preflight invalidated while identifying (reconnect=$reconnect)',
      () async {
        final rig = Rig();
        rig.onCall = (call) {
          if (call.step == BackendStep.identify) {
            if (reconnect) {
              rig.environment.connectionGeneration++;
            } else {
              rig.environment.lifecycleEpoch++;
            }
          }
        };
        final session = rig.open(rig.backupJob());
        expect((await session.runPreflight()).report!.clear, isFalse);
        expect(session.state, ProgrammingState.refused);
        expect(rig.backend.mutatingCalls, 0);
      },
    );
  }

  test('F8 moving during the backup check stops the first erase', () async {
    final rig = Rig();
    final session = await rig.prepared(rig.flashJob());
    rig.onCall = (call) {
      if (call.step == BackendStep.readRegion) {
        rig.environment.stationaryObservation = null;
      }
    };
    await session.start();
    expect(rig.ecu.counters.erases, 0);
    expect(rig.ecu.counters.bytesWritten, 0);
  });

  test(
    'F9 even a trusted live grant cannot enter either simulator job',
    () async {
      final rig = Rig(
        profileJson: qualifiedProfileJson(tier: 'vehicleQualified'),
        identityOrigin: IdentityOrigin.liveVehicle,
      );
      final vehicle = rig.identified;
      for (final op in [
        EcuStudioOperation.romBackup,
        EcuStudioOperation.benchProgram,
        EcuStudioOperation.liveProgram,
      ]) {
        expect(
          evaluateOperation(
            operation: op,
            identity: vehicle.identity,
            match: vehicle.match,
            registry: vehicle.registry,
            liveConnectionGeneration: rig.environment.connectionGeneration,
          ).allowed,
          isTrue,
        );
        final job = op == EcuStudioOperation.romBackup
            ? BackupJob(
                operation: op,
                match: vehicle.match,
                identity: vehicle.identity,
                registry: vehicle.registry,
                requirements: requirementsFor(rig.profile),
                tool: testTool(),
                capturedAt: testCapturedAt,
              )
            : rig.flashJob(operation: op, withBackup: false);
        final report = await rig.open(job).runPreflight();
        expect(
          report.report!.blockers,
          contains(PreflightBlocker.operationNotSupported),
        );
      }
      expect(rig.backend.totalCalls, 0);
    },
  );

  test(
    'F10 a changed requirements document needs an independent trust pin',
    () async {
      final rig = Rig();
      final session = rig.open(
        rig.backupJob(
          requirements: requirementsFor(rig.profile, programmable: []),
        ),
      );
      expect((await session.runPreflight()).report!.clear, isFalse);
      expect(rig.backend.totalCalls, 0);
    },
  );

  test('F11 only one grant is issued for a preflight', () async {
    final rig = Rig();
    final session = rig.open(rig.backupJob());
    await session.runPreflight();
    expect(rig.authorize(session), isNotNull);
    expect(rig.authorize(session), isNull);
  });

  test('F12 separate registries cannot lease the same transport', () async {
    final rig = Rig();
    final first = rig.open(rig.backupJob());
    await first.runPreflight();
    final second = ProgrammingSession.open(
      sessionId: 'second-0001',
      job: rig.backupJob(),
      backend: rig.backend,
      environment: rig.environment,
      journal: rig.journal,
      trustedRequirements: {requirementsFor(rig.profile).digest},
      registry: ProgrammingSessionRegistry(),
    );
    expect(
      (await second.runPreflight()).report!.blockers,
      contains(PreflightBlocker.competingSession),
    );
  });

  test(
    'F13 a recovery-required dispatch result keeps the gate closed',
    () async {
      final rig = Rig(
        plan: FaultPlan([
          FaultInjection(
            kind: FaultKind.linkLossBeforeBytes,
            step: BackendStep.eraseRegion,
            occurrence: 0,
          ),
        ]),
      );
      final session = await rig.prepared(rig.flashJob());
      await session.start();
      expect(session.state, ProgrammingState.recoveryRequired);
      expect((await rig.journal.assessRestart()).needsObservation, isTrue);
      await session.observeForRecovery();
      expect((await rig.journal.assessRestart()).needsObservation, isTrue);
    },
  );

  test(
    'F16 cancellation during the awaiting-authorization append is distinct',
    () async {
      final rig = Rig();
      final store = _PausedStore();
      final session = ProgrammingSession.open(
        sessionId: 'cancel-0001',
        job: rig.backupJob(),
        backend: rig.backend,
        environment: rig.environment,
        journal: ProgrammingJournal(store),
        trustedRequirements: {requirementsFor(rig.profile).digest},
        registry: rig.registry,
      );
      final pending = session.runPreflight();
      await store.entered.future;
      expect(await session.requestCancel(), CancelResult.stopRequested);
      store.resume.complete();
      final result = await pending;
      expect(result.status.name, 'cancelled');
      expect(result.report, isNull);
      expect(session.state, ProgrammingState.refused);
    },
  );

  for (final handoff in [BackendStep.eraseRegion, BackendStep.writeBlock]) {
    test(
      'F8 ownership cannot expire between the check and ${handoff.name}',
      () async {
        final rig = Rig();
        final session = await rig.prepared(rig.flashJob());
        var expired = false;
        var dispatchedAfterExpiry = false;
        var entrySupplySeen = false;
        rig.onCall = (call) {
          if (call.step == BackendStep.measureSupply && call.occurrence == 2) {
            entrySupplySeen = true;
          }
          if (call.step == handoff && expired) dispatchedAfterExpiry = true;
        };
        final phase = handoff == BackendStep.eraseRegion
            ? ProgrammingState.erasing
            : ProgrammingState.writing;
        rig.environment.onOwnershipCheck = () {
          if (session.state != phase || !entrySupplySeen) return;
          rig.environment.onOwnershipCheck = null;
          scheduleMicrotask(() {
            expired = true;
            rig.environment.connectionGeneration++;
          });
        };
        await session.start();
        expect(expired, isTrue);
        expect(dispatchedAfterExpiry, isFalse);
        expect(rig.backend.calls.where((c) => c.step == handoff), hasLength(1));
        expect(
          session.snapshot.stopReason,
          SessionStopReason.connectionGenerationChanged,
        );
      },
    );
  }

  test('F8 supply is measured again after the erase journal write', () async {
    final rig = Rig();
    final store = _PausedStore('erasing');
    final session = ProgrammingSession.open(
      sessionId: 'supply-0001',
      job: rig.flashJob(),
      backend: rig.backend,
      environment: rig.environment,
      journal: ProgrammingJournal(store),
      trustedRequirements: {requirementsFor(rig.profile).digest},
      registry: rig.registry,
    );
    await session.runPreflight();
    await session.confirm(rig.authorize(session));
    final pending = session.start();
    await store.entered.future;
    rig.ecu.supplyMillivolts = 12000;
    store.resume.complete();
    await pending;
    expect(rig.ecu.counters.erases, 0);
    expect(session.snapshot.stopReason, SessionStopReason.supplyOutOfRange);
  });

  test('F10 reservations hold capacity until the owning job ends', () async {
    final rig = Rig();
    rig.environment.freeStorageBytes = 1000000;
    final session = rig.open(rig.backupJob());
    await session.runPreflight();
    final storage = rig.environment.storageReservations;
    final other = Object();
    expect(storage.reserve(other, 1, 1000000), isFalse);
    await session.requestCancel();
    expect(storage.reserve(other, 1000000, 1000000), isTrue);
    final next = rig.open(rig.backupJob(), sessionId: 'capacity-0002');
    expect(
      (await next.runPreflight()).report!.blockers,
      contains(PreflightBlocker.storageInsufficient),
    );
  });

  test(
    'F10 blank adapter and firmware identifiers cannot grant eligibility',
    () {
      final rig = Rig();
      for (final adapter in const [
        AdapterDescriptor(model: ' ', firmware: 'build'),
        AdapterDescriptor(model: 'adapter', firmware: ''),
      ]) {
        expect(
          () => requirementsFor(rig.profile, adapters: [adapter]),
          throwsArgumentError,
        );
      }
    },
  );

  for (final changed in ['none', 'unit', 'calibration', 'unanswered']) {
    test(
      'F13 durable recovery requires the observed target and its policy ($changed)',
      () async {
        final rig = Rig(
          plan: FaultPlan([
            FaultInjection(
              kind: FaultKind.negativeResponse,
              step: BackendStep.enterProgramming,
              occurrence: 0,
            ),
            if (changed == 'unanswered')
              FaultInjection(
                kind: FaultKind.missingResponse,
                step: BackendStep.observe,
                occurrence: 0,
              ),
          ]),
        );
        final policy = requirementsFor(
          rig.profile,
          recipes: [
            ValidatedRecoveryRecipe(
              recipeId: 'simulated_observe',
              validatedFor: [InterruptionClass.potentiallyAccepted],
            ),
          ],
        );
        final session = await rig.prepared(rig.backupJob(requirements: policy));
        await session.start();
        expect((await rig.journal.assessRestart()).needsObservation, isTrue);
        if (changed == 'unit' || changed == 'calibration') {
          rig.ecu.replaceUnit(
            instanceId: changed == 'unit' ? 'unit-b' : 'unit-a',
            flash: changed == 'calibration'
                ? otherUnitBytes()
                : originalBytes(),
          );
        }
        final report = await session.observeForRecovery();
        if (changed == 'unit' || changed == 'unanswered') {
          expect(report.guidance!.recipeIds, isEmpty);
        }
        expect(report.resolved, changed == 'none');
        final records = rig.store.lines.map(JournalRecord.parse);
        expect(
          records.where((r) => r.resolution == RecoveryResolution.observed),
          hasLength(changed == 'none' ? 1 : 0),
        );
        expect(
          (await rig.journal.assessRestart()).needsObservation,
          changed != 'none',
        );
        expect(rig.backend.mutatingSteps, [BackendStep.enterProgramming]);
        if (changed == 'unanswered') {
          final recovered = await ProgrammingSession.reenter(
            backend: rig.backend,
            environment: rig.environment,
            journal: rig.journal,
            registry: ProgrammingSessionRegistry(),
            requirements: policy,
            trustedRequirements: {policy.digest},
          );
          expect(
            (await recovered.session!.observeForRecovery()).resolved,
            isTrue,
          );
          final calls = rig.backend.totalCalls;
          final lines = rig.store.lines;
          expect(
            (await session.observeForRecovery()).status,
            RecoveryStatus.notApplicable,
          );
          expect(rig.backend.totalCalls, calls);
          expect(rig.store.lines, lines);
        }
      },
    );
  }

  test(
    'F12 recovery cannot observe while another owner holds this transport',
    () async {
      final rig = Rig(
        plan: FaultPlan([
          FaultInjection(
            kind: FaultKind.linkLossBeforeBytes,
            step: BackendStep.eraseRegion,
            occurrence: 0,
          ),
        ]),
      );
      final failed = await rig.prepared(rig.flashJob());
      await failed.start();
      expect(failed.state, ProgrammingState.recoveryRequired);
      final other = Rig(ecu: rig.ecu);
      final fresh = other.open(other.backupJob(), sessionId: 'holder-0001');
      expect(
        (await fresh.runPreflight()).report!.blockers,
        contains(PreflightBlocker.priorSessionUnresolved),
      );
      expect(other.backend.totalCalls, 0);
      final replacement = await ProgrammingSession.reenter(
        backend: other.backend,
        environment: other.environment,
        journal: rig.journal,
        registry: other.registry,
      );
      final holder = replacement.session!;
      final calls = rig.backend.totalCalls;
      expect(
        (await failed.observeForRecovery()).status,
        RecoveryStatus.linkNotOwned,
      );
      expect(rig.backend.totalCalls, calls);
      expect(holder.detach(), isTrue);
      rig.backend.restoreLink();
      await failed.observeForRecovery();
      expect(rig.backend.totalCalls, calls + 1);
      expect((await rig.journal.assessRestart()).needsObservation, isTrue);
    },
  );

  test(
    'F13 a reconnect during observation cannot publish a resolution',
    () async {
      final rig = Rig(
        plan: FaultPlan([
          FaultInjection(
            kind: FaultKind.negativeResponse,
            step: BackendStep.enterProgramming,
            occurrence: 0,
          ),
        ]),
      );
      final policy = requirementsFor(
        rig.profile,
        recipes: [
          ValidatedRecoveryRecipe(
            recipeId: 'simulated_observe',
            validatedFor: [InterruptionClass.potentiallyAccepted],
          ),
        ],
      );
      final session = await rig.prepared(rig.backupJob(requirements: policy));
      await session.start();
      rig.onCall = (call) {
        if (call.step == BackendStep.observe) {
          rig.environment.connectionGeneration++;
        }
      };
      expect((await session.observeForRecovery()).resolved, isFalse);
      expect((await rig.journal.assessRestart()).needsObservation, isTrue);
    },
  );

  test(
    'F14 dropping a single verified region cannot close programming',
    () async {
      final rig = Rig();
      final session = await rig.prepared(rig.flashJob());
      await session.start();
      final store = InMemoryJournalStore();
      var sequence = 0;
      for (final line in rig.store.lines) {
        final fields = jsonDecode(line) as Map<String, Object?>;
        if (fields['state'] == 'verifying' &&
            (fields['last_verified_region'] as Map?)?['start'] == 4096) {
          continue;
        }
        fields['sequence'] = sequence++;
        await store.append(jsonEncode(fields));
      }
      expect(
        (await ProgrammingJournal(store).assessRestart()).kind,
        RestartKind.outcomeUnknown,
      );
    },
  );

  test(
    'F14 a closed session id cannot start a different sequence zero',
    () async {
      final rig = Rig();
      final first = await rig.prepared(rig.backupJob());
      await first.start();
      final second = rig.open(rig.backupJob());
      expect((await second.runPreflight()).report!.clear, isFalse);
      expect(rig.journalStates.last, 'completed_simulated');
      expect(
        (await rig.journal.assessRestart()).kind,
        RestartKind.priorSessionClosed,
      );
    },
  );

  test(
    'F15 compaction preserves live consent and removes abandoned preflights',
    () async {
      final rig = Rig();
      final live = rig.open(rig.backupJob());
      expect((await live.runPreflight()).report!.clear, isTrue);
      final fields = jsonDecode(rig.store.lines.single) as Map<String, Object?>;
      for (var i = 0; i < 4000; i++) {
        fields['session_id'] = 'abandoned-$i';
        await rig.store.append(jsonEncode(fields));
      }
      expect(
        (await rig.journal.assessRestart()).kind,
        RestartKind.priorSessionClosed,
      );
      expect(
        rig.store.lines.map((line) => JournalRecord.parse(line).sessionId),
        [live.sessionId, 'abandoned-3999'],
      );
      expect(
        (await live.confirm(rig.authorize(live))).status,
        ConfirmStatus.accepted,
      );
      await live.start();
      expect(live.state, ProgrammingState.completedSimulated);
      expect(
        (await rig.journal.assessRestart()).kind,
        RestartKind.priorSessionClosed,
      );
    },
  );

  for (final damage in ['missing', 'corrupt', 'overlimit']) {
    test(
      'F15 only explicit observed store recovery releases a $damage store',
      () async {
        final rig = Rig();
        if (damage == 'missing') {
          rig.store.deleteFile();
        } else {
          final count = damage == 'corrupt' ? 1 : 4097;
          for (var i = 0; i < count; i++) {
            await rig.store.append('{');
          }
        }
        final policy = requirementsFor(
          rig.profile,
          recipes: [
            ValidatedRecoveryRecipe(
              recipeId: 'simulated_observe',
              validatedFor: [InterruptionClass.unknownOutcome],
            ),
          ],
        );
        final blocked = rig.open(rig.backupJob());
        expect((await blocked.runPreflight()).report!.clear, isFalse);
        expect(rig.backend.totalCalls, 0);
        final session = rig.open(
          rig.backupJob(requirements: policy),
          reviewedPolicy: policy,
          sessionId: 'recovery-0001',
        );
        expect(
          await session.recoverLostStore(expectedUnitId: 'unit-b'),
          isFalse,
        );
        expect(
          await session.recoverLostStore(expectedUnitId: 'unit-a'),
          isTrue,
        );
        final audit = JournalRecord.parse(rig.store.lines.single);
        expect(audit.resolution, RecoveryResolution.storeLoss);
        expect(audit.state, ProgrammingState.recoveryRequired);
        expect(
          (await rig.journal.assessRestart()).kind,
          RestartKind.priorSessionClosed,
        );
        expect(rig.backend.mutatingCalls, 0);
        expect(rig.ecu.counters, counters());
      },
    );
  }
}
