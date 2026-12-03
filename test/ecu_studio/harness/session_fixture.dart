import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:torque_obd/diagnostics/diagnostic_link.dart';
import 'package:torque_obd/ecu_studio/platform/openport_usb_platform.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_active_link.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_session.dart';
import 'package:torque_obd/state/obd_session.dart';
import 'package:torque_obd/state/pid_registry.dart';

import '../openport/support/socket_byte_pipe.dart';
import '../state/hub/hub_fakes.dart' show HubElm, deviceOne;

typedef Json = Map<String, dynamic>;

extension FixtureFields on Json {
  Json section(String key) => this[key] as Json;
  String str(String key) => this[key] as String;
  int number(String key) => this[key] as int;
  List<String> strings(String key) =>
      (this[key] as List<Object?>).cast<String>();
  List<int> ints(String key) => (this[key] as List<Object?>).cast<int>();
}

List<int> hexBytes(String hex) => [
  for (var i = 0; i < hex.length; i += 2)
    int.parse(hex.substring(i, i + 2), radix: 16),
];

class HarnessSession {
  final Json config;
  final Stopwatch clock = Stopwatch()..start();
  late final SocketAdapterBytePipe pipe;
  late final ProviderContainer container;
  late final EcuStudioActiveLink active;
  late final PhysicalCanDiagnosticTarget target;
  final observedBytes = <int>[];
  int _request = 0;

  HarnessSession(this.config);
  EcuStudioSessionState get state => container.read(ecuStudioSessionProvider);
  EcuStudioLoggerAddressGate get gate =>
      container.read(ecuStudioLoggerAddressGateProvider);

  Future<void> open(int port) async {
    SharedPreferences.setMockInitialValues({'ecu_studio_enabled_v1': true});
    final prefs = await SharedPreferences.getInstance();
    final usbCalls = <String>[];
    final EcuStudioUsb usb = (
      listCandidates: () async {
        usbCalls.add('list');
        return const UsbCandidatesListed([deviceOne]);
      },
      requestPermission: (device) async {
        expect(device, deviceOne);
        usbCalls.add('permission');
        return const UsbPermissionGranted();
      },
      open: (device) async {
        expect(device, deviceOne);
        usbCalls.add('open');
        pipe = await SocketAdapterBytePipe.connect(
          port,
          observe: (chunk) {
            observedBytes.addAll(chunk.take(1024 - observedBytes.length));
          },
        );
        return pipe;
      },
    );
    container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        ecuStudioUsbPlatformProvider.overrideWithValue(usb),
        ecuStudioHostPlatformProvider.overrideWithValue(true),
        obdSessionProvider.overrideWith(HubElm.new),
      ],
    );
    final sub = container.listen(ecuStudioSessionProvider, (_, _) {});
    final session = container.read(ecuStudioSessionProvider.notifier);
    addTearDown(() async {
      try {
        await session.close();
        expect(container.read(ecuStudioActiveLinkProvider), isNull);
      } finally {
        sub.close();
        container.dispose();
      }
    });
    await session.listCandidates();
    expect(state.stage, StudioSessionStage.candidates);
    await session.selectDevice(state.devices.single);
    expect(usbCalls, ['list', 'permission', 'open']);
    expect(
      state.stage,
      StudioSessionStage.adapterIdentified,
      reason: state.adapterReason?.name,
    );
    expect(state.firmware, config.section('adapter').str('firmware'));
    await session.readBatteryMillivolts();
    expect(
      state.pin16?.millivolts,
      config.section('adapter').number('pin16_mv'),
    );
    await session.openChannel();
    expect(
      state.stage,
      StudioSessionStage.channelOpen,
      reason: state.adapterReason?.name,
    );
    active = container.read(ecuStudioActiveLinkProvider)!;
    final can = config.section('can');
    target = PhysicalCanDiagnosticTarget(
      requestIdentifier: DiagnosticCanIdentifier.parse(can.str('request')),
      expectedResponderIdentifier: DiagnosticCanIdentifier.parse(
        can.str('response'),
      ),
    );
  }

  Future<DiagnosticResponse> ask(
    List<int> data, {
    Duration window = const Duration(milliseconds: 600),
    Duration? deadlineIn,
    bool showPending = false,
  }) => active.link.send(
    DiagnosticRequest(
      id: DiagnosticRequestId('harness-${++_request}'),
      pdu: ApplicationPdu(data),
      target: target,
      requiredCapabilities: const {
        DiagnosticCapability.applicationPdu,
        DiagnosticCapability.physicalEcuAddressing,
      },
      connectionGeneration: active.connectionGeneration,
      ownership: active.ownership,
      responseTimeout: window,
      deadline: deadlineIn == null ? null : DateTime.now().add(deadlineIn),
      includePendingObservations: showPending,
    ),
  );

  Future<List<int>> answer(List<int> data, {Duration? deadlineIn}) async {
    final response = await ask(data, deadlineIn: deadlineIn);
    expect(response.status, DiagnosticResponseStatus.success);
    final message = response.messages.single;
    expect(message.sourceAddress?.value, config.section('can').str('response'));
    return message.pdu.bytes;
  }
}

Json readConfig() => jsonDecode(
  File(Platform.environment['OPENPORT_HARNESS_CONFIG']!).readAsStringSync(),
) as Json;
