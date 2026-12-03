import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:torque_obd/diagnostics/diagnostic_link.dart';
import 'package:torque_obd/ecu_studio/openport/openport_adapter.dart';
import 'package:torque_obd/ecu_studio/openport/openport_wire.dart'
    show OpenPortSequencer;
import 'package:torque_obd/state/ecu_studio/ecu_studio_access.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_identity.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_active_link.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_session.dart';
import 'package:torque_obd/state/ecu_studio/logger_definition_controller.dart';
import 'package:torque_obd/state/ecu_studio/logger_ecu_controller.dart';
import 'package:torque_obd/state/ecu_studio/logger_profile.dart';
import 'package:torque_obd/state/ecu_studio/logger_run_controller.dart';
import 'package:torque_obd/state/ecu_studio/logger_selection_controller.dart';
import 'package:torque_obd/state/obd_session.dart';
import 'package:torque_obd/state/pid_registry.dart';

import '../../openport/support/openport_test_support.dart';
import '../hub/hub_fakes.dart';
import '../session/ssm_gate_test_support.dart';
import 'support/logger_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ProviderContainer container;
  late EcuStudioActiveLink active;
  late ScriptedCable cable;
  late FakeTime time;
  late Completer<bool> save;
  late EcuStudioLoggerTarget target;
  late List<int> initReply;
  const parameters = ['E1', 'P8', 'P1', 'P2'];

  Future<void> probeAndSelect() async {
    await container.read(ecuStudioLoggerEcuProvider.notifier).connect();
    final selection = container.read(ecuStudioLoggerSelectionProvider.notifier);
    for (final id in parameters) {
      expect(selection.toggle(id), LoggerSelectionChange.added);
    }
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({'ecu_studio_enabled_v1': true});
    final prefs = await SharedPreferences.getInstance();
    final usb = HubUsb();
    final clock = ManualScheduler();
    final sequencer = OpenPortSequencer();
    final elm = HubElm();
    time = FakeTime();
    save = Completer<bool>();
    target = ecuStudioLoggerDefaultProfile.targets.first;
    initReply = List.of(romRaiderInitVector);
    container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        ecuStudioAccessPersistenceProvider.overrideWithValue(
          (_) => save.future,
        ),
        ecuStudioUsbPlatformProvider.overrideWithValue(usb.api),
        ecuStudioHostPlatformProvider.overrideWithValue(true),
        ecuStudioSchedulerProvider.overrideWithValue(clock),
        ecuStudioAdapterFactoryProvider.overrideWithValue(
          (pipe) => OpenPortAdapter.forTesting(
            pipe: pipe,
            scheduler: clock,
            sequencer: sequencer,
          ),
        ),
        obdSessionProvider.overrideWith(() => elm),
        ecuStudioLoggerClockProvider.overrideWithValue(time.clock),
        ecuStudioLoggerSchedulerProvider.overrideWithValue(time),
        ecuStudioLoggerWakeProvider.overrideWithValue(FakeWake()),
        ecuStudioLoggerProfileProvider.overrideWith(
          (_) => testProfile(target: target),
        ),
        ecuStudioLoggerDefinitionPickerProvider.overrideWithValue(
          (_) async => LoggerPickedFile(
            name: 'logger.xml',
            bytes: Uint8List.fromList(syntheticLoggerBytes()),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    final rig = HubRig(usb, clock, elm, container)..listen();
    await rig.connect();
    active = container.read(ecuStudioActiveLinkProvider)!;
    cable = usb.cables.single;
    container.listen(ecuStudioLoggerRunProvider, (_, _) {});
    cable.onTransmit = (_) => singleFrame(0x7E8, [0x49, 0, 0, 0, 0, 0]);
    final observation = container
        .read(ecuStudioIdentityProvider.notifier)
        .read();
    await settle();
    clock.elapse(const Duration(milliseconds: 500));
    await observation;
    expect(cable.transmits.map((tx) => tx.data), [
      [9, 0],
    ]);
    // The second SSM target was silent during the functional identity read.
    // Its adapter guard elapses on the wire clock, independently of the logger clock.
    clock.elapse(const OpenPortLimits().staleAnswerGuard);
    cable.transmits.clear();
    cable.onTransmit = (tx) => cat(
      segmentedFrames(
        tx.canId + 8,
        tx.data.first == 0xAA
            ? initReply
            : [0xE8, 0x3F, 0x80, 0, 0, 1, 0x90, 255, 60],
      ),
    );
    await container
        .read(ecuStudioLoggerDefinitionProvider.notifier)
        .import('pick');
    await probeAndSelect();
  });

  Future<void> start() async {
    await container.read(ecuStudioLoggerRunProvider.notifier).start();
    expect(
      container.read(ecuStudioLoggerRunProvider).phase,
      LoggerRunPhase.running,
    );
  }

  test(
    'only the selected addresses, ECU and owner reach the wire during a run',
    () async {
      await expectLater(readAddresses(active, [7]), addressDenied);
      await start();
      await expectLater(readAddresses(active, [7, 0x30]), addressDenied);
      await expectLater(
        readAddresses(active, [7], target: secondEcu.target),
        addressDenied,
      );
      await expectLater(
        readAddresses(
          active,
          [7],
          ownership: const DiagnosticOwnership(
            mode: DiagnosticOwnershipMode.oneShot,
            token: 'different owner',
          ),
        ),
        linkFailure(DiagnosticFailureKind.retiredOperation),
      );
      await time.advance(Duration.zero);
      expect(cable.transmits.map((tx) => tx.canId), [0x7E0, 0x7E0, 0x7E0]);
      expect(cable.transmits.map((tx) => tx.data), [
        [0xAA],
        [0xAA],
        hex(
          'A8 00  FF 60 00  FF 60 01  FF 60 02  FF 60 03 '
          '00 00 0E  00 00 0F  00 00 07  00 00 08',
        ),
      ]);
      final values = container.read(ecuStudioLoggerRunProvider).latest!.values;
      expect(
        [for (final id in parameters) values[id]!.scaled],
        [1, 100, 100, 20],
      );
      final queued = readAddresses(active, [7]);
      container.read(ecuStudioLoggerRunProvider.notifier).stop();
      await expectLater(queued, addressDenied);
      await expectLater(readAddresses(active, [7]), addressDenied);
      expect(cable.transmits, hasLength(3));
    },
  );

  test(
    'Settings disables an active run before the preference write completes',
    () async {
      await start();
      await time.advance(Duration.zero);
      expect(container.read(ecuStudioLoggerRunProvider).bufferedCount, 1);
      final queued = readAddresses(active, [7]);
      final disabled = container
          .read(ecuStudioAccessProvider.notifier)
          .setEnabled(false);
      expect(container.read(ecuStudioActiveLinkProvider), isNull);
      expect(
        container.read(ecuStudioLoggerRunProvider).stopCause,
        LoggerStopCause.adapterClosed,
      );
      expect(
        () => container.read(ecuStudioLoggerAddressGateProvider).authorize(
          active,
          engineTarget,
          {7},
        ),
        throwsStateError,
      );
      await expectLater(
        queued,
        linkFailure(DiagnosticFailureKind.retiredGeneration),
      );
      await time.advance(const Duration(seconds: 1));
      expect(cable.transmits, hasLength(3));
      save.complete(true);
      await disabled;
    },
  );

  test(
    'a changed ECU at start closes the gate before the first poll',
    () async {
      initReply[8] ^= 1;
      await container.read(ecuStudioLoggerRunProvider.notifier).start();
      expect(
        container.read(ecuStudioLoggerRunProvider).stopCause,
        LoggerStopCause.ecuChanged,
      );
      await expectLater(readAddresses(active, [7]), addressDenied);
      await time.advance(Duration.zero);
      expect(cable.transmits.map((tx) => tx.data), [
        [0xAA],
        [0xAA],
      ]);
    },
  );

  for (final changeTarget in [false, true]) {
    test(
      '${changeTarget ? 'changing target' : 'forgetting the ECU'} revokes a running selection',
      () async {
        await start();
        await time.advance(Duration.zero);
        if (changeTarget) {
          target = secondEcu;
          container.invalidate(ecuStudioLoggerProfileProvider);
          await container.pump();
        } else {
          container.read(ecuStudioLoggerEcuProvider.notifier).invalidate();
        }
        expect(
          container.read(ecuStudioLoggerRunProvider).stopCause,
          LoggerStopCause.ecuNeedsProbe,
        );
        expect(container.read(ecuStudioLoggerRunProvider).bufferedCount, 1);
        expect(container.read(ecuStudioLoggerEcuProvider).isReady, isFalse);
        await expectLater(readAddresses(active, [7]), addressDenied);
        await expectLater(
          readAddresses(active, [7], target: secondEcu.target),
          addressDenied,
        );
        await time.advance(const Duration(seconds: 1));
        expect(cable.transmits, hasLength(3));
        if (changeTarget) {
          await probeAndSelect();
          await start();
          await expectLater(
            readAddresses(active, [7], target: engineTarget),
            addressDenied,
          );
          await time.advance(Duration.zero);
          final replacement = cable.transmits.skip(3);
          expect(replacement.map((tx) => tx.data.first), [0xAA, 0xAA, 0xA8]);
          expect(
            replacement.map((tx) => tx.canId),
            everyElement(secondEcu.requestId),
          );
          expect(container.read(ecuStudioLoggerRunProvider).bufferedCount, 1);
        }
      },
    );
  }
}
