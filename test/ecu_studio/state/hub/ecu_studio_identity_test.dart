import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/diagnostics/diagnostic_link.dart';
import 'package:torque_obd/ecu_studio/core/adapter_byte_pipe.dart';
import 'package:torque_obd/ecu_studio/core/ecu_operation.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_identity_reader.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_profile_registry.dart';
import 'package:torque_obd/ecu_studio/identity/mode09_codec.dart';
import 'package:torque_obd/ecu_studio/identity/operation_eligibility.dart';
import 'package:torque_obd/ecu_studio/platform/ecu_studio_usb.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_active_link.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_identity.dart';

import '../../identity/support/identity_fixtures.dart';
import '../../identity/support/scripted_diagnostic_link.dart';
import '../../openport/support/openport_test_support.dart';
import 'hub_fakes.dart';

class _DelayedLink extends ScriptedDiagnosticLink {
  final release = Completer<void>();
  @override
  Future<DiagnosticResponse> send(DiagnosticRequest request) async {
    final response = await super.send(request);
    await release.future;
    return response;
  }
}

class _RigPipe implements SimulatedAdapterPipe {
  _RigPipe(this.inner);
  final FakeAdapterBytePipe inner;
  @override
  int get generation => inner.generation;
  @override
  bool get isOpen => inner.isOpen;
  @override
  Stream<Uint8List> get incoming => inner.incoming;
  @override
  Future<PipeClosure> get closed => inner.closed;
  @override
  Future<PipeWriteResult> write(Uint8List bytes, {required Duration timeout}) =>
      inner.write(bytes, timeout: timeout);
  @override
  Future<void> close() => inner.close();
}

EcuStudioActiveLink _active(ScriptedDiagnosticLink link) => EcuStudioActiveLink(
  link: link,
  connectionGeneration: link.connectionGeneration,
  origin: IdentityOrigin.liveVehicle,
  ownership: const DiagnosticOwnership(
    mode: DiagnosticOwnershipMode.oneShot,
    token: 'test',
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a simulated pipe publishes rig provenance and can match only the reference fixture', () async {
    final rig = await HubRig.create();
    addTearDown(rig.container.dispose);
    rig.listen();
    final pipe = FakeAdapterBytePipe();
    final cable = ScriptedCable(pipe);
    rig.usb.opening = Completer<AdapterBytePipe>()..complete(_RigPipe(pipe));
    rig.container.listen(ecuStudioIdentityProvider, (_, _) {});
    await rig.connect();
    expect(rig.state.simulated, isTrue);
    expect(
      rig.container.read(ecuStudioActiveLinkProvider)!.origin,
      IdentityOrigin.rigNetwork,
    );
    cable.onTransmit = (tx) {
      final payload = tx.data.last == 0
          ? [0x49, 0, 0x10, 0, 0, 0]
          : calibrationSynthPdu;
      return cat([
        ...segmentedFrames(0x7EA, payload),
        for (final id in [0x7E8, 0x7E9, 0x7EB, 0x7EC, 0x7ED, 0x7EE, 0x7EF])
          singleFrame(id, [0x7F, 9, 0x11]),
      ]);
    };
    final read = rig.container.read(ecuStudioIdentityProvider.notifier).read();
    for (final pid in [0, 4]) {
      await settle();
      expect(cable.transmits.last.data, [9, pid]);
      rig.clock.elapse(const Duration(milliseconds: 500));
    }
    await read;
    final state = rig.container.read(ecuStudioIdentityProvider);
    expect(state.snapshot!.origin, IdentityOrigin.rigNetwork);
    expect(state.snapshot!.connectionGeneration, pipe.generation);
    final match = state.match as ProfileCandidate;
    expect(match.profile.profileId, 'synthetic_reference_ecu');
    expect(match.registry!.profiles.map((p) => p.profileId), [
      'synthetic_reference_ecu',
    ]);
    expect(
      state.operations[EcuStudioOperation.enhancedLogging]!.blockers,
      isEmpty,
    );
    for (final op in [
      EcuStudioOperation.romBackup,
      EcuStudioOperation.benchProgram,
      EcuStudioOperation.liveProgram,
    ]) {
      expect(
        state.operations[op]!.blockers,
        contains(EligibilityBlocker.identityNotFromLiveVehicle),
      );
    }
  });

  test('a match cannot supply its own active registry to the hub', () {
    final snapshot = snapshotWith();
    final registry = EcuProfileRegistry.fromJsonStrings([
      seal(profileDocument()),
    ]);
    final result = EcuStudioIdentityState(
      snapshot: snapshot,
      match: registry.match(snapshot),
    );
    expect(result.operations[EcuStudioOperation.offlineEdit]!.blockers, [
      EligibilityBlocker.profileNotCurrent,
    ]);
  });

  test(
    'hub eligibility follows the live generation after a completed read',
    () async {
      final c = ProviderContainer.test();
      c.listen(ecuStudioIdentityProvider, (_, _) {});
      final link = ScriptedDiagnosticLink();
      c.read(ecuStudioActiveLinkProvider.notifier).publish(_active(link));
      await c.read(ecuStudioIdentityProvider.notifier).read();
      final result = c.read(ecuStudioIdentityProvider);
      expect(result.snapshot!.connectionGeneration, 1);
      expect(
        result.operations[EcuStudioOperation.genericObdRead]!.allowed,
        isTrue,
      );

      link.generation = 2;
      expect(
        c
            .read(ecuStudioIdentityProvider)
            .operations[EcuStudioOperation.genericObdRead]!
            .blockers,
        [EligibilityBlocker.noLiveIdentity],
      );
    },
  );

  test('replacing the active registry invalidates a published match on the same link', () async {
    final first = EcuProfileRegistry.fromJsonStrings([seal(profileDocument())]);
    final withdrawn = EcuProfileRegistry.fromJsonStrings([
      seal(profileDocument(revoked: true)),
    ]);
    final c = ProviderContainer.test(
      overrides: [
        ecuStudioProfilesProvider.overrideWithValue(() async => first),
      ],
    );
    c.listen(ecuStudioIdentityProvider, (_, _) {});
    final link = ScriptedDiagnosticLink()
      ..reply('0900', [from('7EA', supportAllPdu)])
      ..reply('0904', [from('7EA', calibrationSynthPdu)]);
    c.read(ecuStudioActiveLinkProvider.notifier).publish(_active(link));
    final controller = c.read(ecuStudioIdentityProvider.notifier);
    await controller.read();
    final earlier = c.read(ecuStudioIdentityProvider);
    expect(earlier.match.registry, same(first));
    expect(
      earlier.operations[EcuStudioOperation.offlineEdit]!.blockers,
      isEmpty,
    );

    c.updateOverrides([
      ecuStudioProfilesProvider.overrideWithValue(() async => withdrawn),
    ]);
    await c.pump();
    expect(earlier.operations[EcuStudioOperation.offlineEdit]!.blockers, [
      EligibilityBlocker.profileNotCurrent,
    ]);
    expect(
      c.read(ecuStudioIdentityProvider).match,
      same(ProfileMatch.notEvaluated),
    );
    await controller.read();
    final current = c.read(ecuStudioIdentityProvider);
    expect(current.match.registry, same(withdrawn));
    expect(current.operations[EcuStudioOperation.offlineEdit]!.blockers, [
      EligibilityBlocker.profileRevoked,
    ]);
  });

  test('unanswered functional addresses delay the next identity request until their guard has passed', () async {
    final rig = await HubRig.create();
    addTearDown(rig.container.dispose);
    rig.listen();
    rig.container.listen(ecuStudioIdentityProvider, (_, _) {});
    await rig.connect();
    final cable = rig.usb.cables.single;
    // Six of the eight addresses never answer, so each broadcast leaves them
    // inside the 250 ms guard when the next request is due.
    cable.onTransmit = (tx) => tx.data.last == 0
        ? cat([
            singleFrame(0x7ea, supportVinOnlyPdu),
            singleFrame(0x7ef, supportVinOnlyPdu),
          ])
        : cat(segmentedFrames(0x7ea, vin1Pdu));
    final reading = rig.container
        .read(ecuStudioIdentityProvider.notifier)
        .read();
    await settle();
    rig.clock.elapse(const Duration(milliseconds: 500));
    await settle();
    // 09 02 was refused before transmission; the reader waits out the guard.
    expect(cable.transmits.map((tx) => tx.data), [
      [9, 0],
    ]);
    rig.clock.elapse(const Duration(milliseconds: 249));
    await settle();
    expect(cable.transmits, hasLength(1));
    rig.clock.elapse(const Duration(milliseconds: 1));
    await settle();
    expect(cable.transmits.map((tx) => tx.data), [
      [9, 0],
      [9, 2],
    ]);
    rig.clock.elapse(const Duration(milliseconds: 500));
    await reading;
    final result = rig.container.read(ecuStudioIdentityProvider);
    // Each request went out once.
    expect(cable.transmits, hasLength(2));
    expect(result.snapshot!.isComplete, isTrue);
    expect(result.snapshot!.requestsSent, 2);
    expect(result.snapshot!.vin, syntheticVin1);
    expect(result.snapshot!.responders.map((r) => r.sourceAddress!.value), [
      '7EA',
      '7EF',
    ]);
    // The refusal did not end the session.
    expect(rig.container.read(ecuStudioActiveLinkProvider), isNotNull);
  });

  test('a 09 00 the link could not send ends the read: no VIN fallback', () async {
    // Q6. Inbound slicing holds 09 00 past its 30 s bound. That is not
    // silence from the vehicle, so 09 02 must not be tried in its place.
    final rig = await HubRig.create();
    addTearDown(rig.container.dispose);
    rig.listen();
    rig.container.listen(ecuStudioIdentityProvider, (_, _) {});
    await rig.connect();
    final cable = rig.usb.cables.single;
    cable.onTransmit = (_) => cat(segmentedFrames(0x7ea, vin1Pdu));
    rig.usb.pipes.single.inject(
      cat([for (var i = 0; i < 1000; i++) ascii('aro 300\r\n')]),
    );
    final reading = rig.container
        .read(ecuStudioIdentityProvider.notifier)
        .read();
    // Only microtasks: the slicer's next turn has not run yet.
    for (var i = 0; i < 40; i++) {
      await null;
    }
    rig.clock.elapse(const Duration(seconds: 30));
    await settle();
    rig.clock.elapse(const Duration(milliseconds: 500));
    await settle();
    await reading;
    final snapshot = rig.container.read(ecuStudioIdentityProvider).snapshot!;
    expect(cable.transmits, isEmpty);
    expect(snapshot.isComplete, isFalse);
    expect(snapshot.interruption, IdentityReadInterruption.linkFailure);
    expect(snapshot.failureKind, DiagnosticFailureKind.responseTimeout);
    expect(
      snapshot.readStates[Mode09InfoType.vin],
      InfoTypeReadState.notRead,
    );
  });

  test('a VIN held back as a possible late reply leaves the identity incomplete', () async {
    // r11 row 1. 0x7EF does not answer the first read's 09 02, so its reply
    // forms are held for five seconds. In the next read it answers 09 02
    // with another VIN, and that reply is withheld. The other ECU's VIN must
    // not then stand as the vehicle's one VIN, nor the identity as complete.
    final rig = await HubRig.create();
    addTearDown(rig.container.dispose);
    rig.listen();
    rig.container.listen(ecuStudioIdentityProvider, (_, _) {});
    await rig.connect();
    final cable = rig.usb.cables.single;
    const unsupported = [0x7f, 0x09, 0x11];
    var secondEcuAnswers = false;
    cable.onTransmit = (transmit) {
      final bitmap = transmit.data.last == 0;
      return cat([
        if (bitmap)
          singleFrame(0x7ea, supportVinOnlyPdu)
        else
          ...segmentedFrames(0x7ea, vin1Pdu),
        if (bitmap)
          singleFrame(0x7ef, supportVinOnlyPdu)
        else if (secondEcuAnswers)
          ...segmentedFrames(0x7ef, vin2Pdu),
        for (final id in [0x7e8, 0x7e9, 0x7eb, 0x7ec, 0x7ed, 0x7ee])
          singleFrame(id, unsupported),
      ]);
    };
    Future<VehicleIdentitySnapshot> readIdentity() async {
      final reading = rig.container
          .read(ecuStudioIdentityProvider.notifier)
          .read();
      for (var i = 0; i < 2; i++) {
        await settle();
        rig.clock.elapse(const Duration(milliseconds: 500));
      }
      await reading;
      return rig.container.read(ecuStudioIdentityProvider).snapshot!;
    }

    final first = await readIdentity();
    expect(first.isComplete, isTrue);
    expect(first.vin, syntheticVin1);
    rig.clock.elapse(const Duration(milliseconds: 300));
    secondEcuAnswers = true;
    final second = await readIdentity();
    expect(cable.transmits.map((tx) => tx.data.last), [0, 2, 0, 2]);
    expect(second.isComplete, isFalse);
    expect(second.interruption?.stableId, 'uncertain_reply');
    expect(second.vinVerdict, isNot(VinVerdict.singleVin));
    expect(second.vin, isNull);
  });

  test('a 09 00 answered only in part is not silence: no VIN fallback', () async {
    // r11 row 1, Q6. 0x7EA's answer to 09 00 starts and never ends. Something
    // came, so it is not silence, and 09 02 is not tried in its place.
    final rig = await HubRig.create();
    addTearDown(rig.container.dispose);
    rig.listen();
    rig.container.listen(ecuStudioIdentityProvider, (_, _) {});
    await rig.connect();
    final cable = rig.usb.cables.single;
    cable.onTransmit = (_) => cat([
      canFrame(6, 0x80, 0, canId(0x7ea)),
      for (final id in [0x7e8, 0x7e9, 0x7eb, 0x7ec, 0x7ed, 0x7ee, 0x7ef])
        singleFrame(id, const [0x7f, 0x09, 0x11]),
    ]);
    final reading = rig.container
        .read(ecuStudioIdentityProvider.notifier)
        .read();
    for (var i = 0; i < 2; i++) {
      await settle();
      rig.clock.elapse(const Duration(milliseconds: 500));
    }
    await reading;
    final snapshot = rig.container.read(ecuStudioIdentityProvider).snapshot!;
    expect(cable.transmits.map((tx) => tx.data.last), [0]);
    expect(snapshot.isComplete, isFalse);
    expect(snapshot.interruption?.stableId, 'uncertain_reply');
    expect(
      snapshot.readStates[Mode09InfoType.vin],
      InfoTypeReadState.notRead,
    );
  });

  test('a link lost during the identity read is reported, not forgotten', () async {
    // DEV-1: the panel went back to "not read" without a word.
    final c = ProviderContainer.test();
    c.listen(ecuStudioIdentityProvider, (_, _) {});
    final link = _DelayedLink()..reply('0900', [from('7EA', supportAllPdu)]);
    final links = c.read(ecuStudioActiveLinkProvider.notifier);
    links.publish(_active(link));
    final read = c.read(ecuStudioIdentityProvider.notifier).read();
    await null;
    expect(c.read(ecuStudioIdentityProvider).reading, isTrue);
    links.retire(link.connectionGeneration);
    final state = c.read(ecuStudioIdentityProvider);
    expect(state.reading, isFalse);
    expect(state.snapshot, isNull);
    expect(state.failure, StudioIdentityFailure.readFailed);
    link.release.complete();
    await read;
    expect(c.read(ecuStudioIdentityProvider).failure, StudioIdentityFailure.readFailed);
  });

  test('published USB link reads conflicting VINs and matches the bundled profile when every address replies', () async {
    final rig = await HubRig.create();
    addTearDown(rig.container.dispose);
    rig.listen();
    rig.container.listen(ecuStudioIdentityProvider, (_, _) {});
    await rig.connect();
    final cable = rig.usb.cables.single;
    cable.onTransmit = (transmit) {
      final pid = transmit.data.last;
      final engine = switch (pid) {
        0 => supportAllPdu,
        2 => vin1Pdu,
        4 => calibrationSynthPdu,
        6 => cvnPdu,
        10 => ecuNamePdu,
        _ => throw StateError('unexpected identity request'),
      };
      // A negative reply is attributable. Silence would quarantine that
      // address before the reader's next functional request.
      const unsupported = [0x7f, 0x09, 0x11];
      return cat([
        if (engine.length <= 7)
          singleFrame(0x7ea, engine)
        else
          ...segmentedFrames(0x7ea, engine),
        if (pid == 2)
          ...segmentedFrames(0x7ef, vin2Pdu)
        else
          singleFrame(0x7ef, pid == 0 ? supportVinOnlyPdu : unsupported),
        for (final id in [0x7e8, 0x7e9, 0x7eb, 0x7ec, 0x7ed, 0x7ee])
          singleFrame(id, unsupported),
      ]);
    };
    expect(cable.transmits, isEmpty);
    final reading = rig.container
        .read(ecuStudioIdentityProvider.notifier)
        .read();
    for (final pid in [0, 2, 4, 6, 10]) {
      await settle();
      expect(cable.transmits.last.data, [9, pid]);
      rig.clock.elapse(const Duration(milliseconds: 500));
    }
    await reading;
    final result = rig.container.read(ecuStudioIdentityProvider);
    expect(result.snapshot!.vinVerdict, VinVerdict.conflictingVins);
    expect(result.snapshot!.isComplete, isTrue);
    expect(
      result.snapshot!.responders
          .where((r) => r.vin.isOk)
          .map((r) => r.sourceAddress!.value),
      ['7EA', '7EF'],
    );
    expect(result.match, isA<ProfileCandidate>());
    expect(
      result.operations[EcuStudioOperation.liveProgram]!.blockers,
      containsAll([
        EligibilityBlocker.vinConflict,
        EligibilityBlocker.profileCandidateOnly,
        EligibilityBlocker.syntheticProfile,
      ]),
    );
    await rig.session.close();
    expect(rig.container.read(ecuStudioIdentityProvider).snapshot, isNull);
  });

  test('user request reads once, loads the bundled registry and evaluates all six grants', () async {
    final c = ProviderContainer.test();
    c.listen(ecuStudioIdentityProvider, (_, _) {});
    final controller = c.read(ecuStudioIdentityProvider.notifier);
    await controller.read();
    final link = _DelayedLink()
      ..reply('0900', [
        from('7EA', supportAllPdu),
        from('7EC', supportVinOnlyPdu),
      ])
      ..reply('0902', [from('7EA', vin1Pdu), from('7EC', bmsNotAVinPdu)])
      ..reply('0904', [from('7EA', calibrationSynthPdu)])
      ..reply('0906', [from('7EA', cvnPdu)])
      ..reply('090A', [from('7EA', ecuNamePdu)]);
    c.read(ecuStudioActiveLinkProvider.notifier).publish(_active(link));
    await c.pump();
    expect(link.requests, isEmpty);
    final read = controller.read();
    await controller.read();
    expect(link.sentHex, ['0900']);
    expect(c.read(ecuStudioIdentityProvider).reading, isTrue);
    link.release.complete();
    await read;
    final result = c.read(ecuStudioIdentityProvider);
    expect(result.failure, isNull);
    expect(result.snapshot!.responders, hasLength(2));
    expect(result.snapshot!.vin, syntheticVin1);
    expect(link.sentHex, ['0900', '0902', '0904', '0906', '090A']);
    expect(result.match, isA<ProfileCandidate>());
    expect(
      (result.match as ProfileCandidate).unresolved.map((f) => f.kind),
      ProfileFactKind.values,
    );
    expect(
      result.match.registry!.profiles.map((p) => p.profileId),
      contains('synthetic_reference_ecu'),
    );
    expect(result.operations.keys, EcuStudioOperation.realOperations);
    for (final op in EcuStudioOperation.realOperations.where(
      (op) => op.risk.name == 'program',
    )) {
      expect(
        result.operations[op]!.blockers,
        contains(EligibilityBlocker.syntheticProfile),
      );
    }
    c.read(ecuStudioActiveLinkProvider.notifier).retire(1);
    expect(c.read(ecuStudioIdentityProvider).snapshot, isNull);
    expect(c.read(ecuStudioIdentityProvider).match, isA<ProfileUnknown>());
  });

  test('changing generation while reading drops the late reply and cancels remaining requests', () async {
    final c = ProviderContainer.test();
    c.listen(ecuStudioIdentityProvider, (_, _) {});
    final old = _DelayedLink()..reply('0900', [from('7EA', supportAllPdu)]);
    final links = c.read(ecuStudioActiveLinkProvider.notifier);
    links.publish(_active(old));
    final read = c.read(ecuStudioIdentityProvider.notifier).read();
    final fresh = ScriptedDiagnosticLink(generation: 2);
    links.publish(_active(fresh));
    expect(c.read(ecuStudioIdentityProvider).reading, isFalse);
    old.release.complete();
    await read;
    expect(old.sentHex, ['0900']);
    expect(old.requests.single.cancellation.isCancelled, isTrue);
    expect(c.read(ecuStudioIdentityProvider).snapshot, isNull);
    expect(fresh.requests, isEmpty);
  });

  test('stale profile load cannot overwrite a new generation', () async {
    final profiles = Completer<EcuProfileRegistry>();
    final started = Completer<void>();
    final c = ProviderContainer.test(
      overrides: [
        ecuStudioProfilesProvider.overrideWithValue(() {
          started.complete();
          return profiles.future;
        }),
      ],
    );
    c.listen(ecuStudioIdentityProvider, (_, _) {});
    final links = c.read(ecuStudioActiveLinkProvider.notifier);
    links.publish(_active(ScriptedDiagnosticLink()));
    final reading = c.read(ecuStudioIdentityProvider.notifier).read();
    await started.future;
    links.publish(_active(ScriptedDiagnosticLink(generation: 2)));
    profiles.complete(EcuProfileRegistry.fromJsonStrings(const []));
    await reading;
    expect(c.read(ecuStudioIdentityProvider).snapshot, isNull);
  });

  test('profile load failure preserves the observation and blocks profile-dependent work', () async {
    final c = ProviderContainer.test(
      overrides: [
        ecuStudioProfilesProvider.overrideWithValue(
          () async => throw StateError('private failure'),
        ),
      ],
    );
    c.listen(ecuStudioIdentityProvider, (_, _) {});
    c
        .read(ecuStudioActiveLinkProvider.notifier)
        .publish(_active(ScriptedDiagnosticLink()));
    await c.read(ecuStudioIdentityProvider.notifier).read();
    final result = c.read(ecuStudioIdentityProvider);
    expect(result.snapshot, isNotNull);
    expect(result.failure, StudioIdentityFailure.profilesUnavailable);
    expect(
      result.operations[EcuStudioOperation.benchProgram]!.allowed,
      isFalse,
    );
  });
}
