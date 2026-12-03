library;

import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'dart:typed_data';

import '../../obd/session_evidence.dart' show isObdTestRigBuild;
import '../core/adapter_byte_pipe.dart';
import 'ecu_studio_usb.dart';
import 'openport_usb_platform.dart';

EcuStudioUsb createRigNetworkUsb({String? host, int? port}) {
  if (!isObdTestRigBuild ||
      const String.fromEnvironment('FLUTTER_APP_FLAVOR') != 'rig') {
    throw UnsupportedError('rig_network_adapter_unavailable');
  }
  final platform = _RigNetworkOpenPort(
    host ??
        const String.fromEnvironment(
          'TELLTALE_OPENPORT_HOST',
          defaultValue: '127.0.0.1',
        ),
    port ??
        const int.fromEnvironment(
          'TELLTALE_OPENPORT_PORT',
          defaultValue: 35100,
        ),
  );
  return (
    listCandidates: platform.listCandidates,
    requestPermission: platform.requestPermission,
    open: platform.open,
  );
}

final class _RigNetworkOpenPort {
  _RigNetworkOpenPort(this.host, this.port);
  final String host;
  final int port;
  static int _generation = 0;
  bool _granted = false;
  bool _opening = false;
  _NetworkPipe? _pipe;

  Future<UsbCandidateList> listCandidates() async =>
      const UsbCandidatesListed([SimulatedAdapterPipe.candidate]);

  Future<UsbPermissionResult> requestPermission(UsbCandidate candidate) async {
    if (!identical(candidate, SimulatedAdapterPipe.candidate)) {
      return const UsbPermissionRefused(UsbRefusalReason.deviceNotFound);
    }
    _granted = true;
    return const UsbPermissionGranted();
  }

  Future<AdapterBytePipe> open(UsbCandidate candidate) async {
    if (!identical(candidate, SimulatedAdapterPipe.candidate)) {
      throw const UsbOpenRefused(UsbRefusalReason.deviceNotFound);
    }
    if (_opening || (_pipe?.isOpen ?? false)) {
      throw const UsbOpenRefused(UsbRefusalReason.alreadyOpen);
    }
    if (!_granted) {
      throw const UsbOpenRefused(UsbRefusalReason.permissionNotGranted);
    }
    _opening = true;
    _granted = false;
    try {
      if (host.isEmpty || port < 1 || port > 65535) {
        throw const UsbOpenRefused(UsbRefusalReason.openFailed);
      }
      final socket = await Socket.connect(
        host,
        port,
        timeout: const Duration(seconds: 5),
      );
      socket.setOption(SocketOption.tcpNoDelay, true);
      return _pipe = _NetworkPipe(socket, ++_generation);
    } on SocketException {
      throw const UsbOpenRefused(UsbRefusalReason.openFailed);
    } finally {
      _opening = false;
    }
  }
}

final class _NetworkPipe implements SimulatedAdapterPipe {
  _NetworkPipe(this._socket, this.generation) {
    _incoming = StreamController<Uint8List>(
      sync: true,
      onListen: () => scheduleMicrotask(_drain),
      onResume: _drain,
      onCancel: close,
    );
    _socket.listen(
      _receive,
      onError: _socketError,
      onDone: () => _finish(PipeClosureCause.detached),
      cancelOnError: true,
    );
    unawaited(
      _socket.done.then<void>(
        (_) {},
        onError: (Object error, StackTrace _) => _socketError(error),
      ),
    );
  }

  final Socket _socket;
  @override
  final int generation;
  late final StreamController<Uint8List> _incoming;
  final _pending = Queue<Uint8List>();
  int _buffered = 0;
  bool _writing = false;
  final _closed = Completer<PipeClosure>();

  @override
  bool get isOpen => !_closed.isCompleted;
  @override
  Stream<Uint8List> get incoming => _incoming.stream;
  @override
  Future<PipeClosure> get closed => _closed.future;

  void _socketError(Object error) => _finish(
    error is SocketException
        ? PipeClosureCause.detached
        : PipeClosureCause.ioFailure,
  );

  void _receive(Uint8List bytes) {
    if (!isOpen) return;
    _buffered += bytes.length;
    if (_buffered > 1024 * 1024) {
      _finish(PipeClosureCause.ioFailure);
      return;
    }
    _pending.add(bytes);
    _drain();
  }

  void _drain() {
    while (isOpen &&
        _incoming.hasListener &&
        !_incoming.isPaused &&
        _pending.isNotEmpty) {
      final bytes = _pending.removeFirst();
      _buffered -= bytes.length;
      _incoming.add(bytes);
    }
  }

  void _finish(PipeClosureCause cause) {
    if (!isOpen) return;
    _closed.complete(PipeClosure(cause));
    _pending.clear();
    _socket.destroy();
    scheduleMicrotask(() => unawaited(_incoming.close()));
  }

  @override
  Future<PipeWriteResult> write(
    Uint8List bytes, {
    required Duration timeout,
  }) async {
    String? refusal;
    if (!isOpen) {
      refusal = 'closed';
    } else if (_writing) {
      refusal = 'busy';
    } else if (bytes.isEmpty ||
        bytes.length > OpenPortUsbPlatform.maxWriteBytes) {
      refusal = 'invalid_length';
    } else if (timeout.inMilliseconds < 1 ||
        timeout > OpenPortUsbPlatform.maxWriteTimeout) {
      refusal = 'invalid_timeout';
    }
    if (refusal != null) {
      return PipeWriteResult(
        disposition: PipeWriteDisposition.provenNotWritten,
        bytesAccepted: 0,
        reason: refusal,
      );
    }
    _writing = true;
    try {
      _socket.add(Uint8List.fromList(bytes));
      await _socket.flush().timeout(timeout);
      if (isOpen) {
        return PipeWriteResult(
          disposition: PipeWriteDisposition.written,
          bytesAccepted: bytes.length,
        );
      }
    } on Object catch (error) {
      _socketError(error);
    } finally {
      _writing = false;
    }
    return const PipeWriteResult(
      disposition: PipeWriteDisposition.partialOrUnknown,
      bytesAccepted: 0,
      reason: 'socket_write_uncertain',
    );
  }

  @override
  Future<void> close() async => _finish(PipeClosureCause.closedByOwner);
}
