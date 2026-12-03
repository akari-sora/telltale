library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:torque_obd/ecu_studio/core/adapter_byte_pipe.dart';

/// An [AdapterBytePipe] over a local TCP socket.
///
/// Test support for the opt-in oracle run only (see
/// tool/ecu_studio/openport_oracle/run_oracle.py): the runner bridges this
/// socket to the pty of an independent cable simulator. It is not a
/// production transport.
final class SocketAdapterBytePipe implements AdapterBytePipe {
  final Socket _socket;
  final StreamController<Uint8List> _incoming = StreamController<Uint8List>();
  final Completer<PipeClosure> _closed = Completer<PipeClosure>();
  int _writeAttempts = 0;

  /// Includes refused writes so a journey can prove admission stopped before I/O.
  int get writeAttempts => _writeAttempts;

  @override
  final int generation;

  SocketAdapterBytePipe._(
    this._socket,
    this.generation,
    void Function(Uint8List)? observe,
  ) {
    _socket.listen(
      (chunk) {
        observe?.call(chunk);
        if (!_incoming.isClosed) _incoming.add(Uint8List.fromList(chunk));
      },
      onError: (Object error) => _finish(PipeClosureCause.ioFailure, '$error'),
      onDone: () => _finish(PipeClosureCause.detached, 'peer_closed'),
      cancelOnError: true,
    );
  }

  /// Connects to the bridge listening on the loopback interface.
  static Future<SocketAdapterBytePipe> connect(
    int port, {
    int generation = 1,
    void Function(Uint8List)? observe,
  }) async {
    final socket = await Socket.connect(InternetAddress.loopbackIPv4, port);
    socket.setOption(SocketOption.tcpNoDelay, true);
    return SocketAdapterBytePipe._(socket, generation, observe);
  }

  void _finish(PipeClosureCause cause, [String? detail]) {
    if (_closed.isCompleted) return;
    _closed.complete(PipeClosure(cause, detail));
    unawaited(_incoming.close());
  }

  @override
  bool get isOpen => !_closed.isCompleted;

  @override
  Stream<Uint8List> get incoming => _incoming.stream;

  @override
  Future<PipeClosure> get closed => _closed.future;

  @override
  Future<PipeWriteResult> write(
    Uint8List bytes, {
    required Duration timeout,
  }) async {
    _writeAttempts++;
    if (_closed.isCompleted) {
      return const PipeWriteResult(
        disposition: PipeWriteDisposition.provenNotWritten,
        bytesAccepted: 0,
        reason: 'closed',
      );
    }
    try {
      _socket.add(bytes);
      await _socket.flush().timeout(timeout);
      return PipeWriteResult(
        disposition: PipeWriteDisposition.written,
        bytesAccepted: bytes.length,
      );
    } on Object {
      return const PipeWriteResult(
        disposition: PipeWriteDisposition.partialOrUnknown,
        bytesAccepted: 0,
        reason: 'socket_write_failed',
      );
    }
  }

  @override
  Future<void> close() async {
    _finish(PipeClosureCause.closedByOwner);
    _socket.destroy();
  }
}
