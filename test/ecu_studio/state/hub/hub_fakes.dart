import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:torque_obd/ecu_studio/core/adapter_byte_pipe.dart';
import 'package:torque_obd/ecu_studio/openport/openport_adapter.dart';
import 'package:torque_obd/ecu_studio/openport/openport_wire.dart';
import 'package:torque_obd/ecu_studio/platform/openport_usb_platform.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_session.dart';
import 'package:torque_obd/state/obd_session.dart';
import 'package:torque_obd/state/pid_registry.dart';

import '../../openport/support/openport_test_support.dart';

class HubElm extends ObdSession {
  @override
  ObdConnectionState build() => const ObdConnectionState();
  void connected(bool yes) => state = ObdConnectionState(
    phase: yes ? ConnectionPhase.connected : ConnectionPhase.disconnected,
  );
}

const deviceOne = UsbCandidate(
  deviceName: 'usb/one',
  vendorId: 0x0403,
  productId: 0xcc4d,
  verdict: UsbCandidateVerdict.openPort,
);
const deviceTwo = UsbCandidate(
  deviceName: 'usb/two',
  vendorId: 0x0403,
  productId: 0xcc4d,
  verdict: UsbCandidateVerdict.openPort,
);

class HubUsb {
  UsbCandidateList listed = const UsbCandidatesListed([deviceOne, deviceTwo]);
  UsbPermissionResult permission = const UsbPermissionGranted();
  UsbRefusalReason? openRefusal;
  Completer<UsbCandidateList>? listing;
  Completer<UsbPermissionResult>? granting;
  Completer<AdapterBytePipe>? opening;
  final grantedRequests = <UsbCandidate>[];
  final opens = <UsbCandidate>[];
  final pipes = <FakeAdapterBytePipe>[];
  final cables = <ScriptedCable>[];
  void Function(ScriptedCable)? setupCable;

  EcuStudioUsb get api => (
    listCandidates: () async =>
        listing == null ? listed : await listing!.future,
    requestPermission: (device) async {
      grantedRequests.add(device);
      return granting == null ? permission : await granting!.future;
    },
    open: (device) async {
      opens.add(device);
      if (openRefusal case final reason?) throw UsbOpenRefused(reason);
      if (opening != null) return opening!.future;
      final pipe = FakeAdapterBytePipe(generation: 100 + pipes.length);
      final cable = ScriptedCable(pipe);
      pipes.add(pipe);
      cables.add(cable);
      setupCable?.call(cable);
      return pipe;
    },
  );
}

class HubRig {
  HubRig(this.usb, this.clock, this.elm, this.container);
  final HubUsb usb;
  final ManualScheduler clock;
  final HubElm elm;
  final ProviderContainer container;
  static final now = DateTime.utc(2026, 10, 15);

  static Future<HubRig> create({bool host = true, bool enabled = true}) async {
    SharedPreferences.setMockInitialValues({'ecu_studio_enabled_v1': enabled});
    final prefs = await SharedPreferences.getInstance();
    final usb = HubUsb();
    final clock = ManualScheduler();
    // Reconnects on this rig share unanswered commands and responder guards.
    // A different rig represents an independent process and cable.
    final sequencer = OpenPortSequencer();
    final elm = HubElm();
    final c = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        ecuStudioUsbPlatformProvider.overrideWithValue(usb.api),
        ecuStudioHostPlatformProvider.overrideWithValue(host),
        ecuStudioAdapterFactoryProvider.overrideWithValue(
          (pipe) => OpenPortAdapter.forTesting(
            pipe: pipe,
            scheduler: clock,
            sequencer: sequencer,
          ),
        ),
        ecuStudioClockProvider.overrideWithValue(() => now),
        obdSessionProvider.overrideWith(() => elm),
      ],
    );
    return HubRig(usb, clock, elm, c);
  }

  EcuStudioSession get session =>
      container.read(ecuStudioSessionProvider.notifier);
  EcuStudioSessionState get state => container.read(ecuStudioSessionProvider);
  final stages = <StudioSessionStage>[];
  ProviderSubscription<EcuStudioSessionState> listen() => container.listen(
    ecuStudioSessionProvider,
    (_, next) => stages.add(next.stage),
    fireImmediately: true,
  );

  Future<void> identify() async {
    await session.listCandidates();
    await session.selectDevice(deviceTwo);
  }

  Future<void> connect() async {
    await identify();
    await session.openChannel();
  }
}
