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
import 'dart:collection';
import 'dart:math';

import 'package:flutter/services.dart';

import '../core/adapter_byte_pipe.dart';
import '../openport/openport_adapter.dart'
    show OpenPortOwnerHandoff, OpenPortWithdrawableWrites;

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
  // A BinaryMessenger has one handler per name, even across wrapper instances.
  static final _subscriptions = Expando<Map<String, _UsbSubscription>>();
  Map<String, _UsbSubscription> get _events =>
      _subscriptions[channel.binaryMessenger] ??= {};
  _UsbSubscription? _subscription;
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
    if (status != 'ok') {
      return UsbCandidatesRefused(_reason(status), detail: _detail(reply));
    }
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
    return UsbPermissionRefused(_reason(status), detail: _detail(reply));
  }

  /// Opens the pipe to [candidate], or throws [UsbOpenRefused].
  ///
  /// Requires a grant from [requestPermission] made in this process for the
  /// current attachment of the device.
  Future<AdapterBytePipe> open(UsbCandidate candidate) async {
    final verdictRefusal = candidate.verdict.refusal;
    if (verdictRefusal != null) throw UsbOpenRefused(verdictRefusal);
    if (_events.containsKey(eventChannelName)) {
      throw const UsbOpenRefused(UsbRefusalReason.alreadyOpen);
    }
    final sub = _UsbSubscription();
    _subscription = _events[eventChannelName] = sub;
    var opened = false;
    try {
      channel.binaryMessenger.setMessageHandler(
        eventChannelName,
        (message) => _onMessage(sub, message),
      );
      final reply = await Future.any([
        _listenAndOpen(sub, candidate),
        sub.failure.future.then<Map<Object?, Object?>>(
          (failure) => throw failure,
        ),
      ]);
      if (sub.failure.isCompleted) throw await sub.failure.future;
      final status = reply['status'];
      if (status != 'opened') {
        throw UsbOpenRefused(_reason(status), detail: _detail(reply));
      }
      final generation = reply['generation'];
      if (generation is! int || generation < 1) {
        throw const UsbOpenRefused(UsbRefusalReason.malformedReply);
      }
      // Named by native when another engine of the process held the cable
      // last (r13 item 5).
      final pipe = _pipe = _UsbBytePipe(
        this,
        generation,
        afterOtherOwner: reply['handoff'] == true,
      );
      // Routing a held closure can cancel the subscription and clear its buffer.
      final held = sub.held.toList(growable: false);
      sub.held.clear();
      for (final event in held) {
        if (!pipe.isOpen) break;
        _route(event);
      }
      opened = true;
      return pipe;
    } on _Refusal catch (failure) {
      throw UsbOpenRefused(failure.reason, detail: failure.detail);
    } finally {
      if (!opened) await _stopEvents(sub);
    }
  }

  String? _detail(Map<Object?, Object?> reply) =>
      reply['detail'] is String ? reply['detail'] as String : null;

  Future<Map<Object?, Object?>> _listenAndOpen(
    _UsbSubscription sub,
    UsbCandidate candidate,
  ) async {
    try {
      await _eventControl
          .invokeMethod<void>('listen', sub.token)
          .timeout(callTimeout);
    } on MissingPluginException {
      throw const UsbOpenRefused(UsbRefusalReason.usbHostUnavailable);
    } on PlatformException catch (error) {
      throw UsbOpenRefused(UsbRefusalReason.platformError, detail: error.code);
    } on TimeoutException {
      throw const UsbOpenRefused(UsbRefusalReason.timedOut);
    } on FormatException {
      throw const UsbOpenRefused(UsbRefusalReason.malformedReply);
    } on RangeError {
      throw const UsbOpenRefused(UsbRefusalReason.malformedReply);
    }
    if (sub.failure.isCompleted) throw await sub.failure.future;
    return _call('open', {
      ..._identity(candidate),
      'subscription': sub.token,
    }, callTimeout);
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
    } on FormatException {
      throw const _Refusal(UsbRefusalReason.malformedReply);
    } on RangeError {
      throw const _Refusal(UsbRefusalReason.malformedReply);
    }
    if (reply is! Map<Object?, Object?>) {
      throw const _Refusal(UsbRefusalReason.malformedReply);
    }
    return reply;
  }

  MethodChannel get _eventControl => MethodChannel(
    eventChannelName,
    const StandardMethodCodec(),
    channel.binaryMessenger,
  );

  Future<void> _stopEvents(_UsbSubscription sub) async {
    if (!identical(_events[eventChannelName], sub)) return;
    _subscription = null;
    _events.remove(eventChannelName);
    sub.held.clear();
    channel.binaryMessenger.setMessageHandler(eventChannelName, null);
    try {
      await _eventControl
          .invokeMethod<void>('cancel', sub.token)
          .timeout(callTimeout);
    } on Exception {
      // Native cancellation carries this subscription's token even if delivered late.
    }
  }

  void _streamLost(_UsbSubscription sub, String detail) {
    final pipe = _pipe;
    if (pipe != null) {
      pipe._fail(detail);
    } else if (!sub.failure.isCompleted) {
      sub.held.clear();
      sub.failure.complete(
        UsbOpenRefused(UsbRefusalReason.platformError, detail: detail),
      );
    }
  }

  Future<ByteData?> _onMessage(_UsbSubscription sub, ByteData? message) async {
    if (!identical(_subscription, sub) || sub.failure.isCompleted) return null;
    if (message == null) {
      _streamLost(sub, 'event_stream_ended');
      return null;
    }
    final Object? event;
    try {
      event = const StandardMethodCodec().decodeEnvelope(message);
    } on PlatformException catch (error) {
      _streamLost(sub, error.code);
      return null;
    } on FormatException {
      _malformedEvents += 1;
      _streamLost(sub, 'malformed_event_envelope');
      return null;
    } on RangeError {
      _malformedEvents += 1;
      _streamLost(sub, 'malformed_event_envelope');
      return null;
    }
    if (event is! Map<Object?, Object?>) {
      _malformedEvents += 1;
      return null;
    }
    if (_pipe == null) {
      final data = event['data'];
      final size = data is Uint8List ? data.length : 0;
      if (sub.held.length >= _maxHeldEvents ||
          size > maxBufferedIncomingBytes - sub.heldBytes) {
        _streamLost(sub, 'opening_buffer_overflow');
      } else {
        sub.held.add(event);
        sub.heldBytes += size;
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
        pipe._onNativeClosure(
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
    final sub = _subscription;
    if (sub != null) unawaited(_stopEvents(sub));
  }
}

final class _UsbSubscription {
  static final _random = Random.secure();
  // Tokens survive delayed messenger traffic across Dart isolate restarts.
  final token = List.generate(
    16,
    (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  final failure = Completer<UsbOpenRefused>();
  final held = <Map<Object?, Object?>>[];
  int heldBytes = 0;
}

final class _Refusal implements Exception {
  const _Refusal(this.reason, [this.detail]);

  final UsbRefusalReason reason;
  final String? detail;
}

final class _UsbBytePipe
    implements
        AdapterBytePipe,
        OpenPortWithdrawableWrites,
        OpenPortOwnerHandoff {
  _UsbBytePipe(this._platform, this.generation, {this.afterOtherOwner = false}) {
    _incoming = StreamController<Uint8List>(
      sync: true,
      onListen: _scheduleDrain,
      onResume: _scheduleDrain,
      onCancel: _discardPending,
    );
  }

  final OpenPortUsbPlatform _platform;
  @override
  final int generation;
  @override
  final bool afterOtherOwner;

  late final StreamController<Uint8List> _incoming;
  final _pending = Queue<Uint8List>();
  final _closed = Completer<PipeClosure>();
  Future<bool>? _release;
  Future<void>? _closing;
  PipeClosure? _ownerClosure;
  int _bufferedBytes = 0;
  bool _drainScheduled = false;
  bool _delivering = false;
  bool _retiring = false;

  /// Stamped on every write. A withdrawal moves it on, and the native writer
  /// refuses a write of an earlier epoch immediately before its first bulk
  /// OUT transfer (Q4).
  int _writeEpoch = 0;

  @override
  bool get isOpen => !_retiring && !_closed.isCompleted;

  @override
  Stream<Uint8List> get incoming => _incoming.stream;

  @override
  Future<PipeClosure> get closed => _closed.future;

  void _discardPending() {
    _pending.clear();
    _bufferedBytes = 0;
  }

  void _scheduleDrain() {
    if (_drainScheduled || !_incoming.hasListener || _incoming.isPaused) return;
    _drainScheduled = true;
    scheduleMicrotask(() {
      _drainScheduled = false;
      while (isOpen &&
          _incoming.hasListener &&
          !_incoming.isPaused &&
          _pending.isNotEmpty) {
        final next = _pending.removeFirst();
        _bufferedBytes -= next.length;
        _deliver(next);
      }
    });
  }

  void _deliver(Uint8List data) {
    _delivering = true;
    try {
      _incoming.add(data);
    } finally {
      _delivering = false;
    }
  }

  void _onBytes(Uint8List data) {
    if (!isOpen || data.isEmpty) return;
    if (_pending.isEmpty &&
        !_delivering &&
        _incoming.hasListener &&
        !_incoming.isPaused) {
      _deliver(data);
      return;
    }
    if (data.length > _platform.maxBufferedIncomingBytes - _bufferedBytes) {
      _fail('incoming_buffer_overflow');
      return;
    }
    _pending.add(data);
    _bufferedBytes += data.length;
    _scheduleDrain();
  }

  void _fail(String detail) {
    if (_closed.isCompleted) return;
    unawaited(_releaseOnce());
    _finish(PipeClosure(PipeClosureCause.ioFailure, detail));
  }

  void _onNativeClosure(PipeClosure closure) {
    if (closure.cause == PipeClosureCause.closedByOwner) {
      _ownerClosure = closure;
      unawaited(close());
    } else {
      _finish(closure);
    }
  }

  void _finish(PipeClosure closure) {
    if (_closed.isCompleted) return;
    _retiring = true;
    _discardPending();
    _closed.complete(closure);
    // A synchronous listener can initiate close while a chunk is being delivered.
    scheduleMicrotask(() => unawaited(_incoming.close()));
    _platform._pipeFinished(this);
  }

  Future<bool> _releaseOnce() => _release ??= _nativeClose();

  Future<bool> _nativeClose() async {
    try {
      final reply = await _platform._call('close', {
        'generation': generation,
      }, _platform.callTimeout);
      return reply['status'] == 'closed';
    } on Exception {
      return false;
    } on Error {
      // A truncated binary envelope may raise a range error in the codec.
      return false;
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
            'epoch': _writeEpoch,
          })
          .timeout(timeout + _platform.writeReplyMargin);
    } on MissingPluginException {
      // An empty binary reply can follow a native handler failure after dispatch.
      return _unknown('channel_unavailable');
    } on PlatformException catch (e) {
      // `bad_arguments` is answered by the native validator before any
      // transfer. Any other error may have come after one.
      if (e.code == 'bad_arguments') return _notWritten('bad_arguments');
      return _unknown('platform_error');
    } on TimeoutException {
      // The call is still queued or running natively; bytes may yet leave.
      return _unknown('channel_timeout');
    } on FormatException {
      return _unknown('malformed_reply');
    } on Error {
      return _unknown('malformed_reply');
    }
    return _parse(reply, bytes.length);
  }

  PipeWriteResult _parse(Object? reply, int length) {
    if (reply is! Map<Object?, Object?> || !reply.containsKey('reason')) {
      return _unknown('malformed_reply');
    }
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
        if (accepted != length || reason != null) {
          return _unknown('malformed_reply');
        }
        return PipeWriteResult(
          disposition: PipeWriteDisposition.written,
          bytesAccepted: accepted,
        );
      case 'provenNotWritten':
        const preTransfer = {
          'closed',
          'empty',
          'oversize',
          'timeout_out_of_range',
          'write_queue_full',
          'not_open',
          'wrong_generation',
          'deadline_before_first_transfer',
          'revoked',
        };
        if (accepted != 0 ||
            reason is! String ||
            !preTransfer.contains(reason)) {
          return _unknown('malformed_reply');
        }
        return _notWritten(reason);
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

  /// Every write handed over before this call that has not begun its first
  /// transfer is answered as proven not written (`revoked`). Completes once
  /// native confirms that none of them can begin and that every older write
  /// already in its transfer has settled (r11 row 6). If it cannot confirm,
  /// the pipe is retired: its closure is published only once native has
  /// answered the release, and says `release_unconfirmed` when native did
  /// not confirm it. On a pipe this side is already closing, completes once
  /// native has answered that close.
  @override
  Future<void> withdrawQueuedWrites() async {
    final epoch = ++_writeEpoch;
    if (!isOpen) {
      // A pipe that native closed itself has no transfer left to start; one
      // this side is closing is no proof until native answers the close.
      final release = _release;
      if (release != null) await release;
      return;
    }
    try {
      // Native answers once an older write in its transfer has settled,
      // which may take that write's whole budget.
      final reply = await _platform._call('withdrawWrites', {
        'generation': generation,
        'epoch': epoch,
      }, OpenPortUsbPlatform.maxWriteTimeout + _platform.writeReplyMargin);
      // `notOpen`: this generation holds no writes any more.
      if (reply['status'] == 'withdrawn' || reply['status'] == 'notOpen') {
        return;
      }
    } on Exception {
      // Unconfirmed; handled below.
    } on Error {
      // A truncated binary envelope may raise a range error in the codec.
    }
    if (_closed.isCompleted) {
      await _release;
      return;
    }
    _retiring = true;
    _discardPending();
    final released = await _releaseOnce();
    _finish(
      PipeClosure(
        PipeClosureCause.ioFailure,
        released ? 'withdraw_unconfirmed' : 'release_unconfirmed',
      ),
    );
  }

  @override
  Future<void> close() => _closing ??= _close();

  Future<void> _close() async {
    _retiring = true;
    _discardPending();
    final acknowledged = await _releaseOnce();
    _finish(
      acknowledged
          ? _ownerClosure ?? const PipeClosure(PipeClosureCause.closedByOwner)
          : const PipeClosure(
              PipeClosureCause.ioFailure,
              'release_unconfirmed',
            ),
    );
  }
}
