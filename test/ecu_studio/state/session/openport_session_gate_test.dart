import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/diagnostics/diagnostic_link.dart';
import 'package:torque_obd/ecu_studio/core/adapter_byte_pipe.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_active_link.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_session.dart';

import '../../openport/support/openport_test_support.dart';
import '../hub/hub_fakes.dart';
import 'ssm_gate_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late HubRig rig;
  late ProviderSubscription<EcuStudioSessionState> sessionWatch;
  late EcuStudioLoggerAddressGate gate;
  late EcuStudioActiveLink first;
  const addresses = [1, 2, 3, 4, 5, 6, 7];

  setUp(() async {
    rig = await HubRig.create();
    addTearDown(rig.container.dispose);
    sessionWatch = rig.listen();
    rig.usb.setupCable = (cable) {
      cable.onTransmit = (tx) => cat(
        segmentedFrames(tx.canId + 8, [
          0xE8,
          ...List.filled((tx.data.length - 2) ~/ 3, 0x55),
        ]),
      );
    };
    gate = rig.container.read(ecuStudioLoggerAddressGateProvider);
    await rig.connect();
    first = rig.container.read(ecuStudioActiveLinkProvider)!;
  });

  test('a stop after the session dropped its gate waits for that withdrawal', () async {
    // r13 item 7. Retiring the link withdraws the read the pipe still holds.
    // The run's own stop, reported after that, waits for the same withdrawal.
    gate.authorize(first, engineTarget, addresses.toSet());
    final pipe = rig.usb.pipes.single;
    pipe.holdQueued = Completer<void>().future;
    final confirmed = Completer<void>();
    pipe.withdrawalConfirmed = confirmed.future;
    final read = readAddresses(first, addresses);
    unawaited(read.then<void>((_) {}, onError: (Object _) {}));
    await settle();
    rig.container
        .read(ecuStudioActiveLinkProvider.notifier)
        .retire(first.connectionGeneration);
    await settle();
    expect(pipe.withdrawals, 1);
    final withdrawal = gate.revoke(first);
    expect(withdrawal, isNotNull);
    var done = false;
    unawaited(withdrawal!.then((_) => done = true));
    await settle();
    expect(done, isFalse);
    confirmed.complete();
    await settle();
    expect(done, isTrue);
  });

  test('a stop after the session was disposed waits for its withdrawal', () async {
    // r13 item 7. Disposal drops the gate too; the run's stop, which comes
    // after it, waits for the withdrawal that drop started.
    rig.container.listen(ecuStudioLoggerAddressGateProvider, (_, _) {});
    gate.authorize(first, engineTarget, addresses.toSet());
    final pipe = rig.usb.pipes.single;
    pipe.holdQueued = Completer<void>().future;
    final confirmed = Completer<void>();
    pipe.withdrawalConfirmed = confirmed.future;
    final read = readAddresses(first, addresses);
    unawaited(read.then<void>((_) {}, onError: (Object _) {}));
    await settle();
    sessionWatch.close();
    await rig.container.pump();
    await settle();
    expect(rig.container.exists(ecuStudioSessionProvider), isFalse);
    expect(pipe.withdrawals, greaterThanOrEqualTo(1));
    final withdrawal = gate.revoke(first);
    expect(withdrawal, isNotNull);
    var done = false;
    unawaited(withdrawal!.then((_) => done = true));
    await settle();
    expect(done, isFalse);
    confirmed.complete();
    await settle();
    expect(done, isTrue);
  });

  test('a newly opened session refuses A8 before any wire write', () async {
    await expectLater(readAddresses(first, addresses), addressDenied);
    expect(rig.usb.cables.single.transmits, isEmpty);
  });

  test('watching the logger gate lets the last session listener dispose the adapter', () async {
    rig.container.listen(ecuStudioLoggerAddressGateProvider, (_, _) {});
    gate.authorize(first, engineTarget, addresses.toSet());
    expect((await readAddresses(first, addresses)).isSuccess, isTrue);
    sessionWatch.close();
    await rig.container.pump();
    await settle();
    expect(rig.container.exists(ecuStudioSessionProvider), isFalse);
    expect(rig.container.read(ecuStudioActiveLinkProvider), isNull);
    expect(() => gate.authorize(first, engineTarget, {1}), throwsStateError);
    await gate.revoke(first);
    await expectLater(
      readAddresses(first, addresses),
      linkFailure(DiagnosticFailureKind.retiredGeneration),
    );
    expect(rig.usb.cables.single.transmits, hasLength(1));
  });

  for (final detach in [false, true]) {
    test(
      '${detach ? 'detach' : 'close'} retires the old grant across reopen',
      () async {
        gate.authorize(first, engineTarget, addresses.toSet());
        expect((await readAddresses(first, addresses)).isSuccess, isTrue);
        if (detach) {
          rig.usb.pipes.single.closeWith(PipeClosureCause.detached);
          // The pipe is gone even before the session receives its close event.
          expect(
            () => gate.authorize(first, engineTarget, {1}),
            throwsStateError,
          );
          await settle();
        } else {
          await rig.session.close();
        }
        expect(rig.container.read(ecuStudioActiveLinkProvider), isNull);
        expect(
          () => gate.authorize(first, engineTarget, {1}),
          throwsStateError,
        );
        await expectLater(
          readAddresses(first, addresses),
          linkFailure(DiagnosticFailureKind.retiredGeneration),
        );
        await rig.connect();
        final next = rig.container.read(ecuStudioActiveLinkProvider)!;
        expect(
          next.connectionGeneration,
          greaterThan(first.connectionGeneration),
        );
        await expectLater(readAddresses(next, addresses), addressDenied);
        final nextAddresses = [for (final address in addresses) address + 10];
        gate.authorize(next, engineTarget, nextAddresses.toSet());
        expect(
          () => gate.authorize(first, engineTarget, {1}),
          throwsStateError,
        );
        await gate.revoke(first);
        expect((await readAddresses(next, nextAddresses)).isSuccess, isTrue);
        await expectLater(readAddresses(next, addresses), addressDenied);
        expect(rig.usb.cables.map((c) => c.transmits.length), [1, 1]);
      },
    );
  }

  test(
    'retiring the published link clears its grant on the open pipe',
    () async {
      gate.authorize(first, engineTarget, addresses.toSet());
      expect((await readAddresses(first, addresses)).isSuccess, isTrue);
      rig.container
          .read(ecuStudioActiveLinkProvider.notifier)
          .retire(first.connectionGeneration);
      expect(() => gate.authorize(first, engineTarget, {1}), throwsStateError);
      await expectLater(readAddresses(first, addresses), addressDenied);
      expect(rig.usb.cables.single.transmits, hasLength(1));
    },
  );

  test(
    'a copied active link cannot authorize or revoke the session grant',
    () async {
      final copy = EcuStudioActiveLink(
        link: first.link,
        ownership: first.ownership,
        origin: first.origin,
        connectionGeneration: first.connectionGeneration,
      );
      gate.authorize(first, engineTarget, addresses.toSet());
      expect(() => gate.authorize(copy, engineTarget, {9}), throwsStateError);
      await gate.revoke(copy);
      expect((await readAddresses(first, addresses)).isSuccess, isTrue);
      rig.container.read(ecuStudioActiveLinkProvider.notifier).publish(copy);
      expect(() => gate.authorize(copy, engineTarget, {9}), throwsStateError);
      await expectLater(readAddresses(copy, addresses), addressDenied);
    },
  );

  test('a changed pipe generation cannot reuse or reinstall a grant', () async {
    gate.authorize(first, engineTarget, addresses.toSet());
    expect((await readAddresses(first, addresses)).isSuccess, isTrue);
    rig.usb.pipes.single.generation++;
    expect(
      () => gate.authorize(first, engineTarget, addresses.toSet()),
      throwsStateError,
    );
    await expectLater(
      readAddresses(first, addresses),
      linkFailure(DiagnosticFailureKind.retiredGeneration),
    );
    expect(rig.usb.cables.single.transmits, hasLength(1));
  });

  test(
    'hub removal closes admission before the deferred session close',
    () async {
      gate.authorize(first, engineTarget, addresses.toSet());
      rig.session.hubRemoved();
      expect(() => gate.authorize(first, engineTarget, {1}), throwsStateError);
      await expectLater(
        readAddresses(first, addresses),
        linkFailure(DiagnosticFailureKind.retiredGeneration),
      );
      expect(rig.usb.cables.single.transmits, isEmpty);
    },
  );
}
