import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/core/adapter_byte_pipe.dart';
import 'package:torque_obd/ecu_studio/platform/ecu_studio_usb.dart';

/// The same loopback assertions run on the bare pipe and through rig discovery.
Future<void> checkRigSocketContract(AdapterBytePipe pipe, Socket peer,
    Future<(AdapterBytePipe, Socket)> Function() connect) async {
  final received = pipe.incoming.expand((bytes) => bytes).toList();
  final request = peer.expand((bytes) => bytes).take(3).toList();
  final result = await pipe.write(
    Uint8List.fromList([0, 127, 255]),
    timeout: const Duration(seconds: 1),
  );
  expect(result.disposition, PipeWriteDisposition.written);
  expect(result.bytesAccepted, 3);
  expect(await request, [0, 127, 255]);
  peer.add([0x41, 0x42]);
  await peer.flush();
  peer.add([0x43]);
  await peer.close();
  expect((await pipe.closed).cause, PipeClosureCause.detached);
  expect(await received, [0x41, 0x42, 0x43]);
  final refused = await pipe.write(
    Uint8List(1),
    timeout: const Duration(seconds: 1),
  );
  expect(refused.disposition, PipeWriteDisposition.provenNotWritten);
  expect(refused.bytesAccepted, 0);
  await pipe.close();
  final (replacement, _) = await connect();
  expect(replacement.generation, greaterThan(pipe.generation));
  for (final (length, deadline) in [
    (0, const Duration(seconds: 1)),
    (4401, const Duration(seconds: 1)),
    (1, Duration.zero),
  ]) {
    final invalid = await replacement.write(
      Uint8List(length),
      timeout: deadline,
    );
    expect(invalid.disposition, PipeWriteDisposition.provenNotWritten);
  }
  final inFlight = replacement.write(
    Uint8List(128),
    timeout: const Duration(seconds: 1),
  );
  final busy = replacement.write(
    Uint8List(1),
    timeout: const Duration(seconds: 1),
  );
  await Future.wait([replacement.close(), replacement.close()]);
  expect((await inFlight).disposition, PipeWriteDisposition.partialOrUnknown);
  expect((await busy).disposition, PipeWriteDisposition.provenNotWritten);
  expect((await replacement.closed).cause, PipeClosureCause.closedByOwner);
}

void testRigSocketPipe(AdapterBytePipe Function(Socket, int) wrap) {
  test('ordered bytes, write certainty, detach and idempotent close', () async {
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final peers = StreamIterator(server);
    addTearDown(() async {
      await peers.cancel();
      await server.close();
    });
    var generation = 0;
    Future<(AdapterBytePipe, Socket)> connect() async {
      final accepted = peers.moveNext();
      final socket = await Socket.connect(server.address, server.port);
      addTearDown(socket.destroy);
      final pipe = wrap(socket, ++generation);
      expect(pipe, isA<SimulatedAdapterPipe>());
      expect(await accepted, isTrue);
      addTearDown(peers.current.destroy);
      return (pipe, peers.current);
    }

    final (pipe, peer) = await connect();
    await checkRigSocketContract(pipe, peer, connect);
  });
}
