library;

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:torque_obd/diagnostics/diagnostic_link.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_identity_reader.dart'
    show IdentityOrigin;
import 'package:torque_obd/ecu_studio/identity/ecu_profile_registry.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_identity.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_active_link.dart';
import 'package:torque_obd/state/ecu_studio/logger_definition_controller.dart';
import 'package:torque_obd/state/ecu_studio/logger_ecu_controller.dart';
import 'package:torque_obd/state/ecu_studio/logger_export_controller.dart';
import 'package:torque_obd/state/ecu_studio/logger_profile.dart';
import 'package:torque_obd/state/ecu_studio/logger_run_controller.dart';
import 'package:torque_obd/state/ecu_studio/logger_selection_controller.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_seams.dart';

import '../../../ssm/support/fake_time.dart';
import '../../../identity/support/identity_fixtures.dart'
    show calibrationSynthPdu;
import '../../../identity/support/scripted_diagnostic_link.dart' as mode09;
import '../../../ssm/support/scripted_diagnostic_link.dart';
import '../../../ssm/support/synthetic_logger_xml.dart';

export '../../../ssm/support/fake_time.dart';
export '../../../ssm/support/scripted_diagnostic_link.dart';
export '../../../ssm/support/synthetic_logger_xml.dart';

/// One call the logger made on the read gate.
typedef GateCall = ({
  String kind,
  EcuStudioActiveLink active,
  int? requestId,
  Set<int> addresses,
  int requestsSentBefore,
});

/// Records every gate call together with how many requests the link had
/// carried at that moment, so the order against the first read is visible.
class RecordingGate implements EcuStudioLoggerAddressGate {
  RecordingGate(this.link);

  final ScriptedDiagnosticLink link;
  final List<GateCall> calls = [];
  bool refuse = false;

  @override
  void authorize(
    EcuStudioActiveLink active,
    PhysicalCanDiagnosticTarget target,
    Set<int> addresses,
  ) {
    calls.add((
      kind: 'authorize',
      active: active,
      requestId: target.requestIdentifier.id,
      addresses: Set.of(addresses),
      requestsSentBefore: link.requests.length,
    ));
    if (refuse) throw StateError('ssm_gate_inactive_target_or_owner');
  }

  /// What [revoke] hands back: what the link still has to withdraw.
  Future<void>? revokeResult;

  @override
  Future<void>? revoke(EcuStudioActiveLink active) {
    calls.add((
      kind: 'revoke',
      active: active,
      requestId: null,
      addresses: const {},
      requestsSentBefore: link.requests.length,
    ));
    return revokeResult;
  }
}

/// Records what the run controller asked of the display lock.
class FakeWake implements EcuStudioLoggerWake {
  final List<String> calls = [];

  @override
  Future<void> hold() async => calls.add('hold');

  @override
  Future<void> release() async => calls.add('release');
}

EcuStudioLoggerProfile testProfile({
  EcuStudioLoggerTarget target = const EcuStudioLoggerTarget(
    requestId: 0x7E0,
    responseId: 0x7E8,
  ),
  int maxAddressesPerRequest = 32,
  int maxConsecutiveFailures = 5,
  int maxSelectedParameters = 24,
  int sampleBufferCap = 5000,
}) => EcuStudioLoggerProfile(
  targets: [target],
  minCycleInterval: const Duration(milliseconds: 100),
  requestTimeout: const Duration(seconds: 1),
  maxAddressesPerRequest: maxAddressesPerRequest,
  maxConsecutiveFailures: maxConsecutiveFailures,
  backoffInitial: const Duration(milliseconds: 100),
  backoffMax: const Duration(milliseconds: 100),
  backoffMultiplier: 1,
  statsWindow: const Duration(seconds: 5),
  maxSelectedParameters: maxSelectedParameters,
  sampleBufferCap: sampleBufferCap,
  tickInterval: const Duration(seconds: 1),
);

/// The logger providers wired to fake time, a scripted link and fakes for
/// every platform seam.
class _LoggerLink extends ScriptedDiagnosticLink {
  _LoggerLink(super.time);
  final identity = mode09.ScriptedDiagnosticLink()
    ..reply('0900', [
      mode09.from('7EA', [0x49, 0, 0x10, 0, 0, 0]),
    ])
    ..reply('0904', [mode09.from('7EA', calibrationSynthPdu)]);
  @override
  Future<DiagnosticResponse> send(DiagnosticRequest request) {
    if (request.pdu.bytes.first != 9) return super.send(request);
    identity.generation = connectionGeneration;
    return identity.send(request);
  }
}

// The saver otherwise follows the operating system that runs the tests
// (`Platform`), and on a Linux or Windows runner it refuses Save a copy by
// design. These suites exercise the file_picker path, as on macOS.
EcuStudioHostOs _saverOs() => EcuStudioHostOs.macOS;

class LoggerHarness {
  LoggerHarness({
    EcuStudioLoggerProfile? profile,
    LoggerDefinitionPicker? picker,
    Directory? exportDirectory,
    DateTime? wallClock,
    bool useSessionGate = false,
    EcuProfileRegistry? registry,
  }) {
    link = _LoggerLink(time);
    gate = RecordingGate(link);
    this.registry = registry ?? EcuProfileRegistry.fromJsonStrings(const []);
    container = ProviderContainer(
      overrides: [
        ecuStudioProfilesProvider.overrideWith((_) {
          final current = this.registry;
          return () async => current;
        }),
        ecuStudioLoggerProfileProvider.overrideWithValue(
          profile ?? testProfile(),
        ),
        ecuStudioLoggerClockProvider.overrideWithValue(time.clock),
        ecuStudioLoggerSchedulerProvider.overrideWithValue(time),
        ecuStudioLoggerWakeProvider.overrideWithValue(wake),
        ecuStudioLoggerDefinitionPickerProvider.overrideWithValue(
          picker ??
              (_) async => LoggerPickedFile(
                name: 'logger.xml',
                bytes: Uint8List.fromList(syntheticLoggerBytes()),
              ),
        ),
        ecuStudioLoggerExportDirectoryProvider.overrideWithValue(
          () async => exportDirectory ?? (throw StateError('no directory')),
        ),
        ecuStudioLoggerWallClockProvider.overrideWithValue(
          () => wallClock ?? DateTime.utc(2026, 12, 2, 10, 15, 30),
        ),
        if (!useSessionGate)
          ecuStudioLoggerAddressGateProvider.overrideWithValue(gate),
        ecuStudioFileSaverProvider.overrideWithValue(
          const SystemEcuStudioFileSaver(os: _saverOs),
        ),
      ],
    );
    // Keep every notifier alive so its link and definition listeners run,
    // as they do under the screen.
    container
      ..listen(ecuStudioLoggerDefinitionProvider, (_, _) {})
      ..listen(ecuStudioLoggerEcuProvider, (_, _) {})
      ..listen(ecuStudioLoggerSelectionProvider, (_, _) {})
      ..listen(ecuStudioLoggerRunProvider, (_, _) {})
      ..listen(ecuStudioLoggerExportProvider, (_, _) {});
  }

  final FakeTime time = FakeTime();
  final FakeWake wake = FakeWake();
  late final ScriptedDiagnosticLink link;
  late EcuProfileRegistry registry;
  late final RecordingGate gate;
  late final ProviderContainer container;

  LoggerEcuState get ecu => container.read(ecuStudioLoggerEcuProvider);
  LoggerRunState get run => container.read(ecuStudioLoggerRunProvider);
  LoggerSelectionState get selection =>
      container.read(ecuStudioLoggerSelectionProvider);
  LoggerExportState get export => container.read(ecuStudioLoggerExportProvider);
  LoggerDefinitionState get definition =>
      container.read(ecuStudioLoggerDefinitionProvider);

  LoggerRunController get runController =>
      container.read(ecuStudioLoggerRunProvider.notifier);

  void publishLink([IdentityOrigin origin = IdentityOrigin.liveVehicle]) {
    container
        .read(ecuStudioActiveLinkProvider.notifier)
        .publish(
          EcuStudioActiveLink(
            link: link,
            connectionGeneration: link.connectionGeneration,
            ownership: const DiagnosticOwnership(
              mode: DiagnosticOwnershipMode.oneShot,
              token: 'test-session',
            ),
            origin: origin,
          ),
        );
  }

  void retireLink() {
    container
        .read(ecuStudioActiveLinkProvider.notifier)
        .retire(link.connectionGeneration);
  }

  Future<void> importDefinition() async {
    await container
        .read(ecuStudioLoggerDefinitionProvider.notifier)
        .import('pick');
  }

  /// Runs the ECU init against [answer].
  Future<void> connect([List<int> answer = romRaiderInitVector]) async {
    link.script.add(LinkStep.reply(answer));
    final done = container.read(ecuStudioLoggerEcuProvider.notifier).connect();
    await time.flush();
    await done;
  }

  /// Link published, definition imported, ECU init answered.
  Future<void> ready({IdentityOrigin origin = IdentityOrigin.liveVehicle}) async {
    publishLink(origin);
    await container.read(ecuStudioIdentityProvider.notifier).read();
    await importDefinition();
    await connect();
  }

  void select(List<String> ids) {
    final controller = container.read(
      ecuStudioLoggerSelectionProvider.notifier,
    );
    for (final id in ids) {
      controller.toggle(id);
    }
  }

  /// Starts a run; the ECU init of the start is answered with [answer].
  Future<void> start([List<int> answer = romRaiderInitVector]) async {
    link.script.add(LinkStep.reply(answer));
    final done = runController.start();
    await time.flush();
    await done;
  }

  void dispose() => container.dispose();
}
