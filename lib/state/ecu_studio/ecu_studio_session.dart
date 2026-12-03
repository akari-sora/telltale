import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/form_factor.dart';
import '../../diagnostics/diagnostic_link.dart';
import '../../ecu_studio/core/adapter_byte_pipe.dart';
import '../../ecu_studio/identity/ecu_identity_reader.dart';
import '../../ecu_studio/openport/openport_adapter.dart';
import '../../ecu_studio/openport/openport_diagnostic_link.dart';
import '../../ecu_studio/platform/ecu_studio_usb.dart';
import '../../ecu_studio/platform/openport_usb_platform.dart';
import '../obd_session.dart';
import 'ecu_studio_access.dart';
import 'ecu_studio_active_link.dart';

export '../../ecu_studio/platform/ecu_studio_usb.dart' show EcuStudioUsb;

/// The native event channel has one owner, including across route recreation.
final _usb = OpenPortUsbPlatform();
final ecuStudioUsbPlatformProvider = Provider<EcuStudioUsb>(
  (ref) => (
    listCandidates: _usb.listCandidates,
    requestPermission: _usb.requestPermission,
    open: _usb.open,
  ),
);
final ecuStudioHostPlatformProvider = Provider<bool>(
  (ref) =>
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      !FormFactor.isWatch,
);
final ecuStudioClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);
final ecuStudioSchedulerProvider = Provider<OpenPortScheduler>(
  (ref) => SystemOpenPortScheduler(),
);
final ecuStudioAdapterFactoryProvider =
    Provider<OpenPortAdapter Function(AdapterBytePipe)>((ref) {
      final scheduler = ref.watch(ecuStudioSchedulerProvider);
      return (pipe) => OpenPortAdapter(pipe: pipe, scheduler: scheduler);
    });

enum StudioSessionStage {
  unavailable,
  idle,
  listing,
  candidates,
  requestingPermission,
  permissionDenied,
  opening,
  adapterIdentified,
  openingChannel,
  channelOpen,
  closed,
}

enum StudioCloseCause {
  owner,
  detached,
  permissionRevoked,
  ioFailure,
  adapterError,
  writeOutcomeUnknown,
  elmConnected,
  usbRefused,
}

@immutable
final class Pin16Observation {
  const Pin16Observation(this.millivolts, this.observedAt);
  final int millivolts;
  final DateTime observedAt;
}

@immutable
final class EcuStudioSessionState {
  const EcuStudioSessionState(
    this.stage, {
    this.device,
    this.firmware,
    this.pin16,
    this.measuring = false,
    this.simulatedPipe = false,
    this.cause,
    this.usbReason,
    this.adapterReason,
  }) : devices = const [];
  EcuStudioSessionState.candidates(Iterable<UsbCandidate> candidates)
    : devices = List.unmodifiable(candidates),
      stage = StudioSessionStage.candidates,
      device = null,
      firmware = null,
      pin16 = null,
      measuring = false,
      simulatedPipe = false,
      cause = null,
      usbReason = null,
      adapterReason = null;

  static const baudRate = 500000;
  static const identifierBits = 11;
  final StudioSessionStage stage;
  final List<UsbCandidate> devices;
  final UsbCandidate? device;
  final String? firmware;
  final Pin16Observation? pin16;
  final bool measuring;
  final bool simulatedPipe;
  bool get simulated =>
      simulatedPipe ||
      identical(device, SimulatedAdapterPipe.candidate) ||
      devices.contains(SimulatedAdapterPipe.candidate);
  final StudioCloseCause? cause;
  final UsbRefusalReason? usbReason;
  final OpenPortFailureKind? adapterReason;

  EcuStudioSessionState withAdapter(
    StudioSessionStage next, {
    Pin16Observation? observation,
    bool measuring = false,
  }) => EcuStudioSessionState(
    next,
    device: device,
    firmware: firmware,
    pin16: observation ?? pin16,
    measuring: measuring,
    simulatedPipe: simulatedPipe,
  );
}

// The link may outlive its route, but never its own ProviderContainer.
final _retireLinkProvider = Provider<void Function(int)>((ref) {
  final links = ref.watch(ecuStudioActiveLinkProvider.notifier);
  return (generation) {
    if (ref.mounted) links.retire(generation);
  };
});

final ecuStudioSessionProvider =
    NotifierProvider.autoDispose<EcuStudioSession, EcuStudioSessionState>(
      EcuStudioSession.new,
    );

/// The logger installs its resolved selection after ECU init and withdraws it
/// when the run ends. Reading this provider does not keep a USB session alive.
final ecuStudioLoggerAddressGateProvider = Provider<EcuStudioLoggerAddressGate>(
  EcuStudioLoggerAddressGate._,
);

interface class EcuStudioLoggerAddressGate {
  EcuStudioLoggerAddressGate._(this._ref);
  final Ref _ref;

  /// The session last seen, still asked after its disposal for the
  /// withdrawal its drop of the gate started (r13 item 7).
  EcuStudioSession? _session;

  OpenPortSsmAddressGate? _gateFor(EcuStudioActiveLink active) {
    if (!_ref.mounted || !_ref.exists(ecuStudioSessionProvider)) return null;
    final session = _ref.read(ecuStudioSessionProvider.notifier);
    _session = session;
    final opened = session._loggerLink;
    return opened != null && identical(opened.active, active)
        ? opened.gate
        : null;
  }

  /// Grants exactly [addresses] to the run on the current session's link.
  void authorize(
    EcuStudioActiveLink active,
    PhysicalCanDiagnosticTarget target,
    Set<int> addresses,
  ) {
    final gate = _gateFor(active);
    if (gate == null ||
        !identical(active, _ref.read(ecuStudioActiveLinkProvider)) ||
        !_ref.read(ecuStudioAccessProvider)) {
      throw StateError('ecu_studio_session_retired');
    }
    gate.authorizeSsmAddresses(
      addresses,
      target: target,
      ownership: active.ownership,
      generation: active.connectionGeneration,
    );
  }

  /// A late stop from a retired link leaves the current run's grant alone.
  /// Returns what completes once the link has withdrawn a read it still
  /// held, or released the cable; null when it held none (r11 row 6). After
  /// the session dropped this link's gate, that is the withdrawal the drop
  /// started (r13 item 7).
  Future<void>? revoke(EcuStudioActiveLink active) {
    final gate = _gateFor(active);
    if (gate != null) return gate.revokeSsmAddresses();
    final dropped = _session?._dropped;
    return dropped != null && identical(dropped.active, active)
        ? dropped.withdrawal
        : null;
  }
}

class EcuStudioSession extends Notifier<EcuStudioSessionState> {
  int _epoch = 0;
  AdapterBytePipe? _pipe;
  OpenPortAdapter? _adapter;
  ({EcuStudioActiveLink active, OpenPortSsmAddressGate gate})? _loggerLink;

  /// The withdrawal started when the logger gate was last dropped, kept so
  /// that the run's own stop, reported afterwards, waits for it.
  ({EcuStudioActiveLink active, Future<void>? withdrawal})? _dropped;
  StreamSubscription<OpenPortStage>? _stageEvents;
  Future<void> _opening = Future.value();
  Future<void> _releasing = Future.value();
  Future<void> _traffic = Future.value();

  bool _current(int epoch) => epoch == _epoch && ref.mounted;

  @override
  EcuStudioSessionState build() {
    final retire = ref.watch(_retireLinkProvider);
    ref.listen(ecuStudioActiveLinkProvider, (_, active) {
      if (!identical(active, _loggerLink?.active)) _dropLoggerGate();
    });
    ref.listen(obdSessionProvider.select((s) => s.isConnected), (_, connected) {
      if (connected && _usingDevice) {
        unawaited(_finish(StudioCloseCause.elmConnected));
      }
    });
    ref.listen(ecuStudioAccessProvider, (_, enabled) {
      if (!enabled) unawaited(close());
    });
    final lifecycle = AppLifecycleListener(
      onStateChange: (stage) {
        if (stage == AppLifecycleState.detached) unawaited(close());
        if (stage == AppLifecycleState.resumed) unawaited(_revalidate());
      },
    );
    ref.onDispose(() {
      ++_epoch;
      _dropLoggerGate();
      lifecycle.dispose();
      unawaited(_stageEvents?.cancel());
      final adapter = _adapter;
      final pipe = _pipe;
      _adapter = null;
      _pipe = null;
      if (adapter != null) {
        // The gate is already revoked. Publish after widget/container teardown,
        // and only if the provider holding this generation still exists.
        scheduleMicrotask(() => retire(adapter.generation));
        unawaited(adapter.close());
      } else if (pipe != null) {
        unawaited(pipe.close());
      }
    });
    return ref.read(ecuStudioHostPlatformProvider)
        ? const EcuStudioSessionState(StudioSessionStage.idle)
        : const EcuStudioSessionState(
            StudioSessionStage.unavailable,
            usbReason: UsbRefusalReason.usbHostUnavailable,
          );
  }

  bool get _usingDevice => switch (state.stage) {
    StudioSessionStage.requestingPermission ||
    StudioSessionStage.opening ||
    StudioSessionStage.adapterIdentified ||
    StudioSessionStage.openingChannel ||
    StudioSessionStage.channelOpen => true,
    _ => false,
  };

  Future<void> listCandidates() async {
    if (!ref.read(ecuStudioAccessProvider) ||
        _usingDevice ||
        state.stage == StudioSessionStage.unavailable ||
        state.stage == StudioSessionStage.listing) {
      return;
    }
    final epoch = ++_epoch;
    state = const EcuStudioSessionState(StudioSessionStage.listing);
    // A cancelled native open may still return a pipe that must be released.
    await Future.wait([_opening, _releasing]);
    if (!_current(epoch)) return;
    try {
      final result = await ref
          .read(ecuStudioUsbPlatformProvider)
          .listCandidates();
      if (!_current(epoch)) return;
      switch (result) {
        case UsbCandidatesListed(:final candidates):
          state = EcuStudioSessionState.candidates(candidates);
        case UsbCandidatesRefused(:final reason):
          await _usbRefused(reason);
      }
    } on Object {
      if (_current(epoch)) await _usbRefused(UsbRefusalReason.platformError);
    }
  }

  Future<void> selectDevice(UsbCandidate device) {
    if (state.stage != StudioSessionStage.candidates ||
        !state.devices.contains(device) ||
        !device.isClaimable ||
        !ref.read(ecuStudioAccessProvider)) {
      return Future.value();
    }
    if (ref.read(obdSessionProvider).isConnected) {
      return _finish(StudioCloseCause.elmConnected);
    }
    return _opening = _identify(device, ++_epoch);
  }

  Future<void> _identify(UsbCandidate device, int epoch) async {
    final usb = ref.read(ecuStudioUsbPlatformProvider);
    state = EcuStudioSessionState(
      StudioSessionStage.requestingPermission,
      device: device,
    );
    try {
      final permission = await usb.requestPermission(device);
      if (!_current(epoch)) return;
      if (permission case UsbPermissionRefused(:final reason)) {
        await _usbRefused(reason);
        return;
      }
      state = EcuStudioSessionState(StudioSessionStage.opening, device: device);
      final pipe = await usb.open(device);
      if (!_current(epoch)) {
        await pipe.close();
        return;
      }
      _pipe = pipe;
      final adapter = _adapter = ref.read(ecuStudioAdapterFactoryProvider)(
        pipe,
      );
      _stageEvents = adapter.stageChanges.listen((stage) {
        if (_current(epoch) && stage == OpenPortStage.closed) {
          unawaited(_revalidate());
        }
      });
      unawaited(
        pipe.closed.then((closure) async {
          if (_current(epoch)) await _finish(_pipeCause(closure.cause));
        }),
      );
      if (!pipe.isOpen) return;
      await adapter.open();
      if (!_current(epoch)) return;
      state = EcuStudioSessionState(
        StudioSessionStage.adapterIdentified,
        device: device,
        firmware: adapter.firmwareVersion,
        simulatedPipe: pipe is SimulatedAdapterPipe,
      );
    } on UsbOpenRefused catch (error) {
      if (_current(epoch)) await _usbRefused(error.reason);
    } on OpenPortException catch (error) {
      if (_current(epoch)) await _adapterFailed(error);
    } on Object {
      if (_current(epoch)) await _finish(StudioCloseCause.ioFailure);
    }
  }

  Future<void> openChannel() async {
    final adapter = _adapter;
    if (adapter == null ||
        state.stage != StudioSessionStage.adapterIdentified ||
        state.measuring) {
      return;
    }
    final epoch = _epoch;
    state = state.withAdapter(StudioSessionStage.openingChannel);
    try {
      await adapter.openIso15765Channel(
        baudRate: EcuStudioSessionState.baudRate,
        pairs: OpenPortFlowControlPair.legislatedObd(),
      );
      if (!_current(epoch)) return;
      final ownership = DiagnosticOwnership(
        mode: DiagnosticOwnershipMode.oneShot,
        token: UniqueKey(),
      );
      final gate = OpenPortSsmAddressGate();
      final link = _SessionLink(
        adapter: adapter,
        ssmAddressGate: gate,
        now: ref.read(ecuStudioClockProvider),
        mayTransmit: (claim) =>
            _current(epoch) && identical(claim.token, ownership.token),
        run: (send) => _serialize(epoch, () async {
          try {
            return await send();
          } on DiagnosticLinkException catch (error) {
            if (_current(epoch)) await _linkFailure(adapter, error);
            rethrow;
          }
        }),
      );
      final active = EcuStudioActiveLink(
        link: link,
        connectionGeneration: adapter.generation,
        ownership: ownership,
        origin: _pipe is SimulatedAdapterPipe
            ? IdentityOrigin.rigNetwork
            : IdentityOrigin.liveVehicle,
      );
      _loggerLink = (active: active, gate: gate);
      ref.read(ecuStudioActiveLinkProvider.notifier).publish(active);
      if (_current(epoch)) {
        state = state.withAdapter(StudioSessionStage.channelOpen);
      }
    } on OpenPortException catch (error) {
      if (_current(epoch)) await _adapterFailed(error);
    } on Object {
      if (_current(epoch)) await _finish(StudioCloseCause.ioFailure);
    }
  }

  /// Identity, logger and the adapter ADC share one ordered command stream.
  /// Each queued request is admitted again when it reaches the wire.
  Future<T> _serialize<T>(int epoch, Future<T> Function() action) {
    final result = _traffic.then((_) {
      if (!_current(epoch)) {
        throw const DiagnosticLinkException(
          kind: DiagnosticFailureKind.retiredGeneration,
          message: 'ecu_studio_session_retired',
        );
      }
      return action();
    });
    _traffic = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  Future<void> _linkFailure(
    OpenPortAdapter adapter,
    DiagnosticLinkException error,
  ) async {
    final fault = adapter.fault;
    if (fault != null) {
      await _adapterFailed(fault);
    } else if (error.cause case OpenPortExchangeResult(:final transmit)) {
      if (transmit == OpenPortTransmitOutcome.unknownPossiblySent) {
        await _finish(StudioCloseCause.writeOutcomeUnknown);
      } else if (transmit == OpenPortTransmitOutcome.adapterRejected) {
        await _finish(
          StudioCloseCause.adapterError,
          adapterReason: OpenPortFailureKind.adapterRejected,
        );
      } else if (transmit == OpenPortTransmitOutcome.refusedNotWritten) {
        await _finish(
          StudioCloseCause.adapterError,
          adapterReason: OpenPortFailureKind.writeRefused,
        );
      }
    } else if (error.kind == DiagnosticFailureKind.transportFailure) {
      await _finish(StudioCloseCause.ioFailure);
    }
  }

  Future<void> readBatteryMillivolts() async {
    final adapter = _adapter;
    final stage = state.stage;
    if (adapter == null ||
        state.measuring ||
        (stage != StudioSessionStage.channelOpen &&
            stage != StudioSessionStage.adapterIdentified)) {
      return;
    }
    final epoch = _epoch;
    state = state.withAdapter(stage, measuring: true);
    try {
      final mv = await _serialize(epoch, adapter.readBatteryMillivolts);
      if (_current(epoch)) {
        state = state.withAdapter(
          stage,
          observation: Pin16Observation(mv, ref.read(ecuStudioClockProvider)()),
        );
      }
    } on OpenPortException catch (error) {
      if (_current(epoch)) await _adapterFailed(error);
    } on Object {
      if (_current(epoch)) await _finish(StudioCloseCause.ioFailure);
    }
  }

  Future<void> _revalidate() async {
    final pipe = _pipe;
    final epoch = _epoch;
    if (pipe != null && !pipe.isOpen) {
      final closure = await pipe.closed;
      if (_current(epoch)) await _finish(_pipeCause(closure.cause));
    } else if (_adapter?.fault case final fault?) {
      await _adapterFailed(fault);
    }
  }

  static StudioCloseCause _pipeCause(PipeClosureCause cause) => switch (cause) {
    PipeClosureCause.closedByOwner => StudioCloseCause.owner,
    PipeClosureCause.detached => StudioCloseCause.detached,
    PipeClosureCause.permissionRevoked => StudioCloseCause.permissionRevoked,
    PipeClosureCause.ioFailure => StudioCloseCause.ioFailure,
  };

  Future<void> _adapterFailed(OpenPortException error) =>
      _finish(switch (error.kind) {
        OpenPortFailureKind.writeOutcomeUnknown =>
          StudioCloseCause.writeOutcomeUnknown,
        OpenPortFailureKind.pipeClosed => _pipeCause(
          error.closureCause ?? PipeClosureCause.ioFailure,
        ),
        _ => StudioCloseCause.adapterError,
      }, adapterReason: error.kind);

  Future<void> _usbRefused(UsbRefusalReason reason) async {
    switch (reason) {
      case UsbRefusalReason.usbHostUnavailable:
        state = EcuStudioSessionState(
          StudioSessionStage.unavailable,
          usbReason: reason,
        );
      case UsbRefusalReason.permissionDenied:
        state = EcuStudioSessionState(
          StudioSessionStage.permissionDenied,
          usbReason: reason,
          device: state.device,
        );
      default:
        await _finish(switch (reason) {
          UsbRefusalReason.detached ||
          UsbRefusalReason.deviceNotFound => StudioCloseCause.detached,
          UsbRefusalReason.permissionRevoked =>
            StudioCloseCause.permissionRevoked,
          _ => StudioCloseCause.usbRefused,
        }, usbReason: reason);
    }
  }

  void _dropLoggerGate() {
    final link = _loggerLink;
    if (link != null) {
      _dropped = (
        active: link.active,
        withdrawal: link.gate.revokeSsmAddresses(),
      );
    }
    _loggerLink = null;
  }

  /// The route can disappear while another widget still watches this provider.
  void hubRemoved() {
    // Revoke queued reads immediately, then update providers outside dispose.
    final epoch = ++_epoch;
    _dropLoggerGate();
    scheduleMicrotask(() {
      if (_current(epoch)) unawaited(close());
    });
  }

  Future<void> close() {
    if (!_usingDevice &&
        state.stage != StudioSessionStage.listing &&
        state.stage != StudioSessionStage.candidates) {
      return _releasing;
    }
    return _finish(StudioCloseCause.owner);
  }

  Future<void> _finish(
    StudioCloseCause cause, {
    UsbRefusalReason? usbReason,
    OpenPortFailureKind? adapterReason,
  }) {
    ++_epoch;
    _dropLoggerGate();
    unawaited(_stageEvents?.cancel());
    _stageEvents = null;
    final pipe = _pipe;
    final adapter = _adapter;
    _pipe = null;
    _adapter = null;
    if (adapter != null) {
      ref.read(ecuStudioActiveLinkProvider.notifier).retire(adapter.generation);
    }
    if (pipe != null) {
      final epoch = _epoch;
      _releasing =
          () async {
            try {
              // Once a write is uncertain even cleanup commands must stay off the wire.
              if (adapter == null ||
                  cause == StudioCloseCause.writeOutcomeUnknown) {
                await pipe.close();
              }
            } finally {
              await adapter?.close();
            }
          }().catchError((Object _, StackTrace _) {
            if (_current(epoch)) {
              state = const EcuStudioSessionState(
                StudioSessionStage.closed,
                cause: StudioCloseCause.ioFailure,
              );
            }
          });
    }
    state = EcuStudioSessionState(
      StudioSessionStage.closed,
      cause: cause,
      usbReason: usbReason,
      adapterReason: adapterReason,
    );
    return _releasing;
  }
}

typedef _StudioExchange = Future<DiagnosticResponse> Function();

final class _SessionLink extends OpenPortDiagnosticLink {
  _SessionLink({
    required super.adapter,
    required super.ssmAddressGate,
    required super.now,
    required super.mayTransmit,
    required this.run,
  });
  final Future<DiagnosticResponse> Function(_StudioExchange) run;

  @override
  Future<DiagnosticResponse> send(DiagnosticRequest request) =>
      run(() => super.send(request));
}
