import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show appFlavor;
import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/core/adapter_byte_pipe.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_identity_reader.dart';
import 'package:torque_obd/ecu_studio/platform/ecu_studio_usb.dart';
import 'package:torque_obd/ecu_studio/platform/network_openport.dart';
import 'package:torque_obd/ecu_studio/platform/openport_usb_platform.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_identity.dart';

import '../identity/support/identity_fixtures.dart';
import '../openport/support/openport_test_support.dart';
import '../state/hub/hub_fakes.dart';

// Socket destruction and delivery of the native EOF callback are separate
// events. The fixture delivers EOF at a chosen point after a reconnect.
class _HeldSocket extends Fake implements Socket {
  final peer = FakeAdapterBytePipe();
  final _eofDelivered = Completer<void>();
  Future<void> _flushed = Future.value();

  @override
  StreamSubscription<Uint8List> listen(
    void Function(Uint8List)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => peer.incoming.listen(
    onData,
    onError: onError,
    onDone: () {
      onDone?.call();
      _eofDelivered.complete();
    },
    cancelOnError: cancelOnError,
  );

  @override
  bool setOption(SocketOption option, bool enabled) => true;
  @override
  Future<void> get done => _eofDelivered.future;
  @override
  void destroy() {}
  @override
  void add(List<int> bytes) {
    _flushed = peer
        .write(Uint8List.fromList(bytes), timeout: const Duration(seconds: 1))
        .then<void>((_) {});
  }

  @override
  Future<void> flush() => _flushed;

  Future<void> deliverEof() {
    peer.closeWith(PipeClosureCause.detached);
    return _eofDelivered.future;
  }
}

Future<void> _withSockets(
  List<_HeldSocket> sockets,
  Future<void> Function(EcuStudioUsb) body,
) {
  final next = sockets.iterator;
  return IOOverrides.runZoned(
    () => body(createRigNetworkUsb(host: '127.0.0.1', port: 1)),
    socketConnect:
        (host, port, {sourceAddress, sourcePort = 0, timeout}) async {
          expect(host, '127.0.0.1');
          expect(port, 1);
          expect(next.moveNext(), isTrue);
          return next.current;
        },
  );
}

Future<AdapterBytePipe> _open(EcuStudioUsb usb) async {
  final listing = await usb.listCandidates();
  expect(listing, isA<UsbCandidatesListed>());
  final device = (listing as UsbCandidatesListed).candidates.single;
  expect(await usb.requestPermission(device), isA<UsbPermissionGranted>());
  return usb.open(device);
}

void main() {
  if (appFlavor != 'rig' || !const bool.fromEnvironment('TELLTALE_TEST_RIG')) {
    test('this build rejects even a discovery-only network endpoint', () {
      expect(() => createRigNetworkUsb(port: 0), throwsUnsupportedError);
    });
    return;
  }

  test(
    'delayed EOF from the old socket leaves its replacement usable',
    () async {
      final old = _HeldSocket();
      final next = _HeldSocket();
      await _withSockets([old, next], (usb) async {
        final original = await _open(usb);
        await original.close();
        expect((await original.closed).cause, PipeClosureCause.closedByOwner);
        final replacement = await _open(usb);
        try {
          expect(replacement.generation, greaterThan(original.generation));
          await old.deliverEof();
          expect(replacement.isOpen, isTrue);
          final sent = await replacement.write(
            Uint8List(1),
            timeout: const Duration(seconds: 1),
          );
          expect(sent.disposition, PipeWriteDisposition.written);
        } finally {
          await replacement.close();
          await next.deliverEof();
        }
      });
    },
  );

  test(
    'the identity reader stamps a real network pipe as rigNetwork',
    () async {
      final socket = _HeldSocket();
      final cable = ScriptedCable(socket.peer);
      cable.onTransmit = (tx) => cat([
        ...segmentedFrames(
          0x7EA,
          tx.data.last == 0 ? [0x49, 0, 0x10, 0, 0, 0] : calibrationSynthPdu,
        ),
        for (final id in [0x7E8, 0x7E9, 0x7EB, 0x7EC, 0x7ED, 0x7EE, 0x7EF])
          singleFrame(id, [0x7F, 9, 0x11]),
      ]);
      await _withSockets([socket], (usb) async {
        final pipe = await _open(usb);
        final rig = await HubRig.create();
        addTearDown(rig.container.dispose);
        rig.usb.opening = Completer<AdapterBytePipe>()..complete(pipe);
        rig.listen();
        rig.container.listen(ecuStudioIdentityProvider, (_, _) {});
        try {
          await rig.connect();
          final read = rig.container
              .read(ecuStudioIdentityProvider.notifier)
              .read();
          for (final pid in [0, 4]) {
            await settle();
            expect(cable.transmits.last.data, [9, pid]);
            rig.clock.elapse(const Duration(milliseconds: 500));
          }
          await read;
          final snapshot = rig.container
              .read(ecuStudioIdentityProvider)
              .snapshot;
          expect(snapshot, isNotNull);
          expect(snapshot!.connectionGeneration, pipe.generation);
          expect(snapshot.origin, IdentityOrigin.rigNetwork);
        } finally {
          await rig.session.close();
          await socket.deliverEof();
        }
      });
    },
  );
}
