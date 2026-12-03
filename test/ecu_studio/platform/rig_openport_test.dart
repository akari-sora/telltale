library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart' show appFlavor;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:torque_obd/ecu_studio/core/adapter_byte_pipe.dart';
import 'package:torque_obd/ecu_studio/core/ecu_operation.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_identity_reader.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_profile_registry.dart';
import 'package:torque_obd/ecu_studio/platform/ecu_studio_usb.dart';
import 'package:torque_obd/ecu_studio/platform/openport_usb_platform.dart';
import 'package:torque_obd/ecu_studio/platform/network_openport.dart';
import 'package:torque_obd/obd/session_evidence.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_identity.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_session.dart';
import 'package:torque_obd/state/obd_session.dart';
import 'package:torque_obd/state/pid_registry.dart';

import '../state/hub/hub_fakes.dart' show HubElm;
import 'support/rig_socket_contract.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  if (!isObdTestRigBuild || appFlavor != 'rig') {
    test('this build cannot construct the network adapter', () {
      expect(createRigNetworkUsb, throwsUnsupportedError);
    });
    return;
  }
  final harnessPort = Platform.environment['OPENPORT_HARNESS_PORT'];
  if (harnessPort != null) {
    test('the independent bridge identifies the ECU on the production rig transport', () async {
      SharedPreferences.setMockInitialValues({'ecu_studio_enabled_v1': true});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          ecuStudioUsbPlatformProvider.overrideWithValue(
            createRigNetworkUsb(host: '127.0.0.1', port: int.parse(harnessPort)),
          ),
          ecuStudioHostPlatformProvider.overrideWithValue(true),
          obdSessionProvider.overrideWith(HubElm.new),
        ],
      );
      container.listen(ecuStudioSessionProvider, (_, _) {});
      container.listen(ecuStudioIdentityProvider, (_, _) {});
      final session = container.read(ecuStudioSessionProvider.notifier);
      addTearDown(() async {
        try {
          await session.close();
        } finally {
          container.dispose();
        }
      });
      await session.listCandidates();
      final device = container.read(ecuStudioSessionProvider).devices.single;
      await session.selectDevice(device);
      expect(container.read(ecuStudioSessionProvider).firmware, '1.17.4877');
      await session.readBatteryMillivolts();
      expect(container.read(ecuStudioSessionProvider).pin16?.millivolts, 12480);
      await session.openChannel();
      expect(container.read(ecuStudioSessionProvider).simulated, isTrue);
      await container.read(ecuStudioIdentityProvider.notifier).read();
      final observation = container.read(ecuStudioIdentityProvider);
      final snapshot = observation.snapshot!;
      expect(snapshot.origin, IdentityOrigin.rigNetwork);
      expect(snapshot.isComplete, isTrue, reason: snapshot.failureKind?.name);
      expect(snapshot.requestsSent, 5);
      expect(
        snapshot.responders.single.calibrationIds.value!.map(
          (id) => id.display,
        ),
        ['SIM-FIXTURE-A', 'SIM-FIXTURE-B'],
      );
      expect(observation.match, isA<ProfileUnknown>());
      expect(
        observation.eligibility(EcuStudioOperation.genericObdRead).allowed,
        isTrue,
      );
      expect(
        observation.eligibility(EcuStudioOperation.enhancedLogging).allowed,
        isTrue,
      );
      for (final operation in [
        EcuStudioOperation.romBackup,
        EcuStudioOperation.benchProgram,
        EcuStudioOperation.liveProgram,
      ]) {
        expect(observation.eligibility(operation).allowed, isFalse);
      }
    });
  }
  test('rig discovery, consent, ordered bytes, detach and reopen', () async {
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final peers = StreamIterator(server);
    addTearDown(() async {
      await peers.cancel();
      await server.close();
    });
    final platform = createRigNetworkUsb(host: '127.0.0.1', port: server.port);
    final offered = await platform.listCandidates() as UsbCandidatesListed;
    final device = offered.candidates.single;
    expect(device.deviceName, 'Simulated OpenPort (network)');
    final impostor = UsbCandidate(
      deviceName: device.deviceName,
      vendorId: 0,
      productId: 0,
      verdict: UsbCandidateVerdict.openPort,
    );
    expect(
      await platform.requestPermission(impostor),
      isA<UsbPermissionRefused>(),
    );
    await expectLater(platform.open(impostor), throwsA(isA<UsbOpenRefused>()));
    await expectLater(
      platform.open(device),
      throwsA(
        isA<UsbOpenRefused>().having(
          (e) => e.reason,
          'reason',
          UsbRefusalReason.permissionNotGranted,
        ),
      ),
    );
    Future<(AdapterBytePipe, Socket)> connect() async {
      expect(
        await platform.requestPermission(device),
        isA<UsbPermissionGranted>(),
      );
      final accepted = peers.moveNext();
      final pipe = await platform.open(device);
      expect(await accepted, isTrue);
      addTearDown(peers.current.destroy);
      return (pipe, peers.current);
    }

    final (pipe, peer) = await connect();
    expect(pipe, isA<SimulatedAdapterPipe>());
    await expectLater(
      platform.open(device),
      throwsA(
        isA<UsbOpenRefused>().having(
          (e) => e.reason,
          'reason',
          UsbRefusalReason.alreadyOpen,
        ),
      ),
    );
    await checkRigSocketContract(pipe, peer, connect);
  });
}
