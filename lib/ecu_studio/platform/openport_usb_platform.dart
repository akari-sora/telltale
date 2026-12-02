/// Dart side of the Android USB Host byte pipe to one OpenPort 2.0.
///
/// This directory is the platform seam of ECU Studio: the one place under
/// `lib/ecu_studio/` that may import `package:flutter/services.dart`. It
/// lists candidate devices, asks for permission, opens the pipe and moves
/// bytes. It knows nothing of the OpenPort command protocol, and the native
/// side offers no method beyond those five.
///
/// Everything a caller can be told is a typed value with a stable reason
/// code. Nothing here returns a sentence for a screen.
library;

import 'dart:async';

import 'package:flutter/services.dart';

import '../core/adapter_byte_pipe.dart';

/// Why the platform would not do what was asked.
///
/// [code] is the wire value shared with the Kotlin side and is what logs and
/// receipts should record; the enum name is free to change.
enum UsbRefusalReason {
  /// No USB host on this device (a watch, a desktop build, a test binding).
  usbHostUnavailable('usbHostUnavailable'),
  deviceNotFound('deviceNotFound'),

  /// The named device no longer has the vendor/product ids it was listed with.
  identityMismatch('identityMismatch'),
  notOpenPort('notOpenPort'),
  bootloaderMode('bootloaderMode'),
  storageModeRemoveSdCard('storageModeRemoveSdCard'),
  dataInterfaceMissing('dataInterfaceMissing'),
  endpointsUnexpected('endpointsUnexpected'),
  permissionDenied('permissionDenied'),

  /// `open` needs a grant obtained by `requestPermission` in this process for
  /// this attachment of the device.
  permissionNotGranted('permissionNotGranted'),
  permissionRevoked('permissionRevoked'),
  permissionRequestPending('permissionRequestPending'),
  permissionRequestFailed('permissionRequestFailed'),
  permissionTimedOut('permissionTimedOut'),
  detached('detached'),
  alreadyOpen('alreadyOpen'),

  /// A previous pipe is closed but its interface is not released yet.
  releaseInProgress('releaseInProgress'),
  eventStreamNotListening('eventStreamNotListening'),
  openFailed('openFailed'),
  claimFailed('claimFailed'),
  deviceChanged('deviceChanged'),
  openCancelled('openCancelled'),

  /// The platform call itself failed; the detail carries the platform code.
  platformError('platformError'),

  /// The platform answered with something this side does not understand.
  malformedReply('malformedReply'),
  timedOut('timedOut');

  const UsbRefusalReason(this.code);

  final String code;

  static UsbRefusalReason? fromCode(Object? code) {
    for (final reason in values) {
      if (reason.code == code) return reason;
    }
    return null;
  }
}

/// What the descriptors of a listed device say about it.
enum UsbCandidateVerdict {
  openPort('openPort', null),
  bootloaderMode('bootloaderMode', UsbRefusalReason.bootloaderMode),
  storageModeRemoveSdCard(
    'storageModeRemoveSdCard',
    UsbRefusalReason.storageModeRemoveSdCard,
  ),
  dataInterfaceMissing(
    'dataInterfaceMissing',
    UsbRefusalReason.dataInterfaceMissing,
  ),
  endpointsUnexpected(
    'endpointsUnexpected',
    UsbRefusalReason.endpointsUnexpected,
  ),
  notOpenPort('notOpenPort', UsbRefusalReason.notOpenPort);

  const UsbCandidateVerdict(this.code, this.refusal);

  final String code;

  /// Null only for [openPort], the one verdict that may be opened.
  final UsbRefusalReason? refusal;

  static UsbCandidateVerdict? fromCode(Object? code) {
    for (final verdict in values) {
      if (verdict.code == code) return verdict;
    }
    return null;
  }
}

/// One attached device of the OpenPort family.
///
/// [deviceName] is the operating system's transient name for this
/// attachment. It is not stable across re-plugging and is not an identifier
/// of the cable; the USB serial number is deliberately never read.
final class UsbCandidate {
  const UsbCandidate({
    required this.deviceName,
    required this.vendorId,
    required this.productId,
    required this.verdict,
  });

  final String deviceName;
  final int vendorId;
  final int productId;
  final UsbCandidateVerdict verdict;

  bool get isClaimable => verdict == UsbCandidateVerdict.openPort;

  @override
  String toString() =>
      'UsbCandidate($deviceName, ${vendorId.toRadixString(16)}:'
      '${productId.toRadixString(16)}, ${verdict.code})';
}

sealed class UsbCandidateList {
  const UsbCandidateList();
}

final class UsbCandidatesListed extends UsbCandidateList {
  const UsbCandidatesListed(this.candidates);

  final List<UsbCandidate> candidates;
}

final class UsbCandidatesRefused extends UsbCandidateList {
  const UsbCandidatesRefused(this.reason, {this.detail});

  final UsbRefusalReason reason;
  final String? detail;
}

sealed class UsbPermissionResult {
  const UsbPermissionResult();
}

final class UsbPermissionGranted extends UsbPermissionResult {
  const UsbPermissionGranted();
}

final class UsbPermissionRefused extends UsbPermissionResult {
  const UsbPermissionRefused(this.reason, {this.detail});

  final UsbRefusalReason reason;
  final String? detail;
}

/// Thrown by [OpenPortUsbPlatform.open] when no pipe was opened.
final class UsbOpenRefused implements Exception {
  const UsbOpenRefused(this.reason, {this.detail});

  final UsbRefusalReason reason;
  final String? detail;

  @override
  String toString() =>
      'UsbOpenRefused(${reason.code}${detail == null ? '' : ', $detail'})';
}

/// Typed wrapper over `com.cbstudio.telltale/openport_usb` and its event
/// channel.
///
/// One instance carries at most one open pipe, matching the native rule of
/// one owner per process.
final class OpenPortUsbPlatform {
  OpenPortUsbPlatform({
    this.channel = const MethodChannel('com.cbstudio.telltale/openport_usb'),
    this.eventChannelName = 'com.cbstudio.telltale/openport_usb/events',
    this.callTimeout = const Duration(seconds: 5),
    this.permissionTimeout = const Duration(seconds: 150),
    this.writeReplyMargin = const Duration(seconds: 2),
    this.maxBufferedIncomingBytes = 1024 * 1024,
  });

  /// Largest single write the native side accepts: a 4,099-byte ISO-TP
  /// message plus its command line. Mirrored here so an oversize write is
  /// refused without crossing the channel.
  static const int maxWriteBytes = 4400;

  /// Longest write timeout the native side accepts.
  static const Duration maxWriteTimeout = Duration(seconds: 30);

  static const int _maxHeldEvents = 64;

  final MethodChannel channel;
  final String eventChannelName;

  /// Bound on calls the native side answers at once.
  final Duration callTimeout;

  /// Bound on the permission dialog. Longer than the native 120 s bound, so
  /// the native `permissionTimedOut` normally arrives first.
  final Duration permissionTimeout;

  /// How long past its own timeout a write reply is waited for.
  final Duration writeReplyMargin;

  /// How many received bytes may wait for a listener before the pipe is
  /// closed rather than growing without bound.
  final int maxBufferedIncomingBytes;

  _UsbBytePipe? _pipe;
  bool _opening = false;
  bool _eventsStarted = false;
  final List<Map<Object?, Object?>> _heldEvents = <Map<Object?, Object?>>[];
  int _droppedForeignEvents = 0;
  int _malformedEvents = 0;

  /// Events that named a generation other than the open pipe's. They are
  /// never delivered; the count exists so the loss is observable.
  int get droppedForeignEvents => _droppedForeignEvents;

  /// Events that could not be understood at all.
  int get malformedEvents => _malformedEvents;

  Future<UsbCandidateList> listCandidates() async {
    final Map<Object?, Object?> reply;
    try {
      reply = await _call('listCandidates', null, callTimeout);
    } on _Refusal catch (refusal) {
      return UsbCandidatesRefused(refusal.reason, detail: refusal.detail);
    }
    final status = reply['status'];
    if (status != 'ok') return UsbCandidatesRefused(_reason(status));
    final raw = reply['candidates'];
    if (raw is! List<Object?>) {
      return const UsbCandidatesRefused(UsbRefusalReason.malformedReply);
    }
    final candidates = <UsbCandidate>[];
    for (final entry in raw) {
      final candidate = _candidate(entry);
      // One entry that cannot be read spoils the list: a partial list would
      // present "what is attached" with something silently missing.
      if (candidate == null) {
        return const UsbCandidatesRefused(UsbRefusalReason.malformedReply);
      }
      candidates.add(candidate);
    }
    return UsbCandidatesListed(List<UsbCandidate>.unmodifiable(candidates));
  }

  /// Shows the system permission dialog for [candidate].
  Future<UsbPermissionResult> requestPermission(UsbCandidate candidate) async {
    final refusal = candidate.verdict.refusal;
    if (refusal != null) return UsbPermissionRefused(refusal);
    final Map<Object?, Object?> reply;
    try {
      reply = await _call(
        'requestPermission',
        _identity(candidate),
        permissionTimeout,
      );
    } on _Refusal catch (failure) {
      return UsbPermissionRefused(failure.reason, detail: failure.detail);
    }
    final status = reply['status'];
    if (status == 'granted') return const UsbPermissionGranted();
    return UsbPermissionRefused(_reason(status));
  }

  /// Opens the pipe to [candidate], or throws [UsbOpenRefused].
  ///
  /// Requires a grant from [requestPermission] made in this process for the
  /// current attachment of the device.
  Future<AdapterBytePipe> open(UsbCandidate candidate) async {
    final verdictRefusal = candidate.verdict.refusal;
    if (verdictRefusal != null) throw UsbOpenRefused(verdictRefusal);
    if (_opening || (_pipe?.isOpen ?? false)) {
      throw const UsbOpenRefused(UsbRefusalReason.alreadyOpen);
    }
    _opening = true;
    _heldEvents.clear();
    var opened = false;
    try {
      // Listening is confirmed before `open` is sent, so the native side
      // never has a chunk with nowhere to go.
      if (!await _startEvents()) {
        throw const UsbOpenRefused(UsbRefusalReason.usbHostUnavailable);
      }
      final Map<Object?, Object?> reply;
      try {
        reply = await _call('open', _identity(candidate), callTimeout);
      } on _Refusal catch (refusal) {
        throw UsbOpenRefused(refusal.reason, detail: refusal.detail);
      }
      final status = reply['status'];
      if (status != 'opened') throw UsbOpenRefused(_reason(status));
      final generation = reply['generation'];
      if (generation is! int || generation < 1) {
        throw const UsbOpenRefused(UsbRefusalReason.malformedReply);
      }
      final pipe = _UsbBytePipe(this, generation);
      _pipe = pipe;
      _opening = false;
      final held = List<Map<Object?, Object?>>.of(_heldEvents);
      _heldEvents.clear();
      held.forEach(_route);
      opened = true;
      return pipe;
    } finally {
      if (!opened) {
        _opening = false;
        _heldEvents.clear();
        // Cancelling the stream also makes the native side close anything
        // a timed-out `open` may still have opened.
        await _stopEvents();
      }
    }
  }

  Map<String, Object?> _identity(UsbCandidate candidate) => <String, Object?>{
    'deviceName': candidate.deviceName,
    'vendorId': candidate.vendorId,
    'productId': candidate.productId,
  };

  UsbCandidate? _candidate(Object? entry) {
    if (entry is! Map<Object?, Object?>) return null;
    final deviceName = entry['deviceName'];
    final vendorId = entry['vendorId'];
    final productId = entry['productId'];
    final verdict = UsbCandidateVerdict.fromCode(entry['verdict']);
    if (deviceName is! String || deviceName.isEmpty) return null;
    if (vendorId is! int || vendorId < 0 || vendorId > 0xFFFF) return null;
    if (productId is! int || productId < 0 || productId > 0xFFFF) return null;
    if (verdict == null) return null;
    return UsbCandidate(
      deviceName: deviceName,
      vendorId: vendorId,
      productId: productId,
      verdict: verdict,
    );
  }

  /// An unknown status is never mapped to the nearest known one.
  UsbRefusalReason _reason(Object? status) =>
      UsbRefusalReason.fromCode(status) ?? UsbRefusalReason.malformedReply;

  Future<Map<Object?, Object?>> _call(
    String method,
    Map<String, Object?>? arguments,
    Duration timeout,
  ) async {
    final Object? reply;
    try {
      reply = await channel
          .invokeMethod<Object?>(method, arguments)
          .timeout(timeout);
    } on MissingPluginException {
      // Desktop, iOS, a test binding, or an older native side without the
      // channel: there is no USB host to talk to.
      throw const _Refusal(UsbRefusalReason.usbHostUnavailable);
    } on PlatformException catch (e) {
      throw _Refusal(UsbRefusalReason.platformError, e.code);
    } on TimeoutException {
      throw const _Refusal(UsbRefusalReason.timedOut);
    }
    if (reply is! Map<Object?, Object?>) {
      throw const _Refusal(UsbRefusalReason.malformedReply);
    }
    return reply;
  }

  // The event channel is driven by hand instead of through
  // `EventChannel.receiveBroadcastStream`, which reports a failed `listen`
  // to `FlutterError` where it cannot be turned into `usbHostUnavailable`.
  // The wire protocol is the standard one, so the native side is a plain
  // `EventChannel.StreamHandler`.
  MethodChannel get _eventControl => MethodChannel(
    eventChannelName,
    const StandardMethodCodec(),
    channel.binaryMessenger,
  );

  Future<bool> _startEvents() async {
    if (_eventsStarted) return true;
    channel.binaryMessenger.setMessageHandler(eventChannelName, _onMessage);
    try {
      await _eventControl.invokeMethod<void>('listen').timeout(callTimeout);
    } on MissingPluginException {
      channel.binaryMessenger.setMessageHandler(eventChannelName, null);
      return false;
    } on PlatformException {
      channel.binaryMessenger.setMessageHandler(eventChannelName, null);
      return false;
    } on TimeoutException {
      channel.binaryMessenger.setMessageHandler(eventChannelName, null);
      return false;
    }
    _eventsStarted = true;
    return true;
  }

  Future<void> _stopEvents() async {
    if (!_eventsStarted) return;
    _eventsStarted = false;
    channel.binaryMessenger.setMessageHandler(eventChannelName, null);
    try {
      await _eventControl.invokeMethod<void>('cancel').timeout(callTimeout);
    } on MissingPluginException {
      // The handler vanished with the engine; there is nothing to cancel.
    } on PlatformException {
      // Nothing is listening on this side any more either way.
    } on TimeoutException {
      // The queued cancel still lands when the platform thread recovers.
    }
  }

  Future<ByteData?> _onMessage(ByteData? message) async {
    if (message == null) return null;
    final Object? event;
    try {
      event = const StandardMethodCodec().decodeEnvelope(message);
    } on PlatformException {
      _malformedEvents += 1;
      return null;
    } on FormatException {
      _malformedEvents += 1;
      return null;
    }
    if (event is! Map<Object?, Object?>) {
      _malformedEvents += 1;
      return null;
    }
    if (_opening) {
      // The generation is unknown until `open` returns. Held, bounded, and
      // routed then; anything beyond the bound is counted as dropped.
      if (_heldEvents.length < _maxHeldEvents) {
        _heldEvents.add(event);
      } else {
        _droppedForeignEvents += 1;
      }
      return null;
    }
    _route(event);
    return null;
  }

  void _route(Map<Object?, Object?> event) {
    final kind = event['event'];
    final generation = event['generation'];
    if (kind is! String || generation is! int) {
      _malformedEvents += 1;
      return;
    }
    final pipe = _pipe;
    // A chunk or closure of another opening is never attributed to this one.
    if (pipe == null || pipe.generation != generation) {
      _droppedForeignEvents += 1;
      return;
    }
    switch (kind) {
      case 'bytes':
        final data = event['data'];
        if (data is! Uint8List) {
          _malformedEvents += 1;
          // Bytes of this pipe were lost in transit; it cannot continue as
          // if they had not been sent.
          pipe._fail('malformed_bytes_event');
          return;
        }
        pipe._onBytes(data);
      case 'closed':
        final detail = event['detail'];
        pipe._finish(
          PipeClosure(_cause(event['cause']), detail is String ? detail : null),
        );
      default:
        _malformedEvents += 1;
    }
  }

  /// An unknown cause is an I/O failure: the pipe is gone and the reason
  /// given is not one this side can vouch for.
  PipeClosureCause _cause(Object? code) => switch (code) {
    'closedByOwner' => PipeClosureCause.closedByOwner,
    'detached' => PipeClosureCause.detached,
    'permissionRevoked' => PipeClosureCause.permissionRevoked,
    _ => PipeClosureCause.ioFailure,
  };

  void _pipeFinished(_UsbBytePipe pipe) {
    if (!identical(_pipe, pipe)) return;
    _pipe = null;
    if (!_opening) unawaited(_stopEvents());
  }
}

final class _Refusal implements Exception {
  const _Refusal(this.reason, [this.detail]);

  final UsbRefusalReason reason;
  final String? detail;
}

final class _UsbBytePipe implements AdapterBytePipe {
  _UsbBytePipe(this._platform, this.generation) {
    _incoming = StreamController<Uint8List>(
      onListen: _drained,
      onResume: _drained,
    );
  }

  final OpenPortUsbPlatform _platform;

  @override
  final int generation;

  late final StreamController<Uint8List> _incoming;
  final Completer<PipeClosure> _closed = Completer<PipeClosure>();
  Future<void>? _closing;
  int _bufferedBytes = 0;

  @override
  bool get isOpen => !_closed.isCompleted;

  @override
  Stream<Uint8List> get incoming => _incoming.stream;

  @override
  Future<PipeClosure> get closed => _closed.future;

  void _drained() => _bufferedBytes = 0;

  void _onBytes(Uint8List data) {
    if (!isOpen) return;
    if (!_incoming.hasListener || _incoming.isPaused) {
      _bufferedBytes += data.length;
      if (_bufferedBytes > _platform.maxBufferedIncomingBytes) {
        _fail('incoming_buffer_overflow');
        return;
      }
    }
    _incoming.add(data);
  }

  /// Ends the pipe from this side and tells the native side to let go.
  void _fail(String detail) {
    if (!isOpen) return;
    // Sent before the closure stops the event stream, so the native side
    // sees an explicit close for this generation first.
    final released = _nativeClose();
    _finish(PipeClosure(PipeClosureCause.ioFailure, detail));
    unawaited(released);
  }

  void _finish(PipeClosure closure) {
    if (_closed.isCompleted) return;
    _closed.complete(closure);
    // Not awaited: with no listener the close future never completes.
    unawaited(_incoming.close());
    _platform._pipeFinished(this);
  }

  Future<void> _nativeClose() async {
    try {
      await _platform.channel
          .invokeMethod<Object?>('close', <String, Object?>{
            'generation': generation,
          })
          .timeout(_platform.callTimeout);
    } on MissingPluginException {
      // Nothing native exists to release.
    } on PlatformException {
      // The closure below is still true: this side has let go.
    } on TimeoutException {
      // Cancelling the event stream afterwards closes it natively as well.
    }
  }

  @override
  Future<PipeWriteResult> write(
    Uint8List bytes, {
    required Duration timeout,
  }) async {
    String? refusal;
    if (!isOpen) {
      refusal = 'closed';
    } else if (bytes.isEmpty) {
      refusal = 'empty';
    } else if (bytes.length > OpenPortUsbPlatform.maxWriteBytes) {
      refusal = 'oversize';
    } else if (timeout < const Duration(milliseconds: 1) ||
        timeout > OpenPortUsbPlatform.maxWriteTimeout) {
      refusal = 'timeout_out_of_range';
    }
    if (refusal != null) return _notWritten(refusal);
    final Object? reply;
    try {
      reply = await _platform.channel
          .invokeMethod<Object?>('write', <String, Object?>{
            'generation': generation,
            'data': bytes,
            'timeoutMs': timeout.inMilliseconds,
          })
          .timeout(timeout + _platform.writeReplyMargin);
    } on MissingPluginException {
      // No handler ran, so no transfer call was made.
      return _notWritten('channel_unavailable');
    } on PlatformException catch (e) {
      // `bad_arguments` is answered by the native validator before any
      // transfer. Any other error may have come after one.
      if (e.code == 'bad_arguments') return _notWritten('bad_arguments');
      return _unknown('platform_error');
    } on TimeoutException {
      // The call is still queued or running natively; bytes may yet leave.
      return _unknown('channel_timeout');
    }
    return _parse(reply, bytes.length);
  }

  PipeWriteResult _parse(Object? reply, int length) {
    if (reply is! Map<Object?, Object?>) return _unknown('malformed_reply');
    final accepted = reply['bytesAccepted'];
    final reason = reply['reason'];
    if (accepted is! int || accepted < 0 || accepted > length) {
      return _unknown('malformed_reply');
    }
    if (reason != null && reason is! String) return _unknown('malformed_reply');
    switch (reply['disposition']) {
      case 'written':
        // "Written" with fewer bytes than were sent is a contradiction, and
        // a contradiction is not a success.
        if (accepted != length) return _unknown('malformed_reply');
        return PipeWriteResult(
          disposition: PipeWriteDisposition.written,
          bytesAccepted: accepted,
        );
      case 'provenNotWritten':
        if (accepted != 0) return _unknown('malformed_reply');
        return _notWritten(reason is String ? reason : 'unspecified');
      case 'partialOrUnknown':
        return PipeWriteResult(
          disposition: PipeWriteDisposition.partialOrUnknown,
          bytesAccepted: accepted,
          reason: reason is String ? reason : 'unspecified',
        );
      default:
        return _unknown('malformed_reply');
    }
  }

  PipeWriteResult _notWritten(String reason) => PipeWriteResult(
    disposition: PipeWriteDisposition.provenNotWritten,
    bytesAccepted: 0,
    reason: reason,
  );

  PipeWriteResult _unknown(String reason) => PipeWriteResult(
    disposition: PipeWriteDisposition.partialOrUnknown,
    bytesAccepted: 0,
    reason: reason,
  );

  @override
  Future<void> close() => _closing ??= _close();

  Future<void> _close() async {
    if (!isOpen) return;
    await _nativeClose();
    // The native closure event normally arrives first; this covers a native
    // side that could not answer.
    _finish(const PipeClosure(PipeClosureCause.closedByOwner));
  }
}
