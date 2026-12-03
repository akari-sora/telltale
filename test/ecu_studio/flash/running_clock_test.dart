// Every other flash test freezes the monotonic clock. On a phone the clock
// keeps running, and the simulator stamps its stationary observation when it
// is read (SimulatorEnvironment.stationaryObservation). A start that read the
// clock before the observation saw an observation newer than "now" and was
// refused as stale every time (device run DEV-1, scenario 6).

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/flash/programming_preflight.dart';
import 'package:torque_obd/ecu_studio/flash/programming_requirements.dart';
import 'package:torque_obd/ecu_studio/flash/programming_session.dart';
import 'package:torque_obd/ecu_studio/flash/programming_state.dart';

import 'support/flash_fixtures.dart';

/// The rig's environment with a clock that advances on every reading, and a
/// stationary observation stamped (with a fresh reading) whenever it is read.
final class _RunningClockEnvironment implements ProgrammingEnvironment {
  _RunningClockEnvironment(this._base);

  final FakeEnvironment _base;

  Duration _tick() => _base.now += const Duration(milliseconds: 1);

  @override
  Duration monotonicNow() => _tick();

  @override
  StationaryObservation? get stationaryObservation =>
      StationaryObservation(stationary: true, observedAt: _tick());

  @override
  DateTime wallNow() => _base.wall;

  @override
  int get connectionGeneration => _base.connectionGeneration;

  @override
  int get lifecycleEpoch => _base.lifecycleEpoch;

  @override
  bool get exclusiveLinkOwnershipHeld => _base.exclusiveLinkOwnershipHeld;

  @override
  bool get competingDiagnosticActivity => _base.competingDiagnosticActivity;

  @override
  int? get freeStorageBytes => _base.freeStorageBytes;

  @override
  ProgrammingStorageReservations get storageReservations =>
      _base.storageReservations;

  @override
  AdapterDescriptor? get adapter => _base.adapter;
}

void main() {
  setUpAll(mintFixtureBackups);

  test('a start with a running clock and an observation stamped on read '
      'is not refused as stale', () async {
    final rig = Rig();
    final job = rig.flashJob();
    final session = ProgrammingSession.open(
      sessionId: 'session-0001',
      job: job,
      backend: rig.backend,
      environment: _RunningClockEnvironment(rig.environment),
      journal: rig.journal,
      trustedRequirements: {job.requirements!.digest},
      registry: rig.registry,
    );
    await session.runPreflight();
    await session.confirm(rig.authorize(session));

    final outcome = await session.start();

    expect(outcome.status, StartStatus.ran);
    final snapshot = outcome.snapshot!;
    expect(snapshot.stopReason, isNot(SessionStopReason.stationaryObservationStale));
    expect(snapshot.state, isNot(ProgrammingState.preflight));
    expect(rig.backend.mutatingCalls, greaterThan(0));
  });

  test('an observation stamped after the clock reading is still refused', () async {
    // The guard itself stays: an observation that claims to be newer than
    // the reading it is judged against is not trusted.
    final rig = Rig();
    final session = await rig.prepared(rig.flashJob());
    rig.environment.stationaryObservation = StationaryObservation(
      stationary: true,
      observedAt: rig.environment.now + const Duration(milliseconds: 1),
    );

    final snapshot = (await session.start()).snapshot!;

    expect(snapshot.state, ProgrammingState.preflight);
    expect(snapshot.stopReason, SessionStopReason.stationaryObservationStale);
    expect(rig.backend.mutatingCalls, 0);
  });
}
