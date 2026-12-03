/// DEV-1: ECU Studio on a physical phone against the OpenPort simulator.
///
/// Everything here talks to `tool/ecu_studio/openport_harness/bridge.py`
/// (the upstream bisak/openport-j2534 simulator plus a scripted ECU) through
/// the rig-only "Simulated OpenPort (network)" adapter at 127.0.0.1:35100.
/// It is never a USB OpenPort, an ECU or a vehicle.
///
/// The phase comes from `tool/ecu_studio/device/dev_supervisor.py`, which
/// also switches the simulator (clean, chaos proxy, ati-hold relay, killed),
/// takes screenshots and performs the Android actions (Home, screen off/on,
/// force-stop) at the moments this test asks for them. Build and run:
///
///     flutter build apk --debug --flavor rig \
///       -t integration_test/ecu_studio_device_test.dart \
///       --dart-define=TELLTALE_TEST_RIG=true \
///       --dart-define=DEV1_TOKEN=<token> --dart-define=DEV1_CONTROL_PORT=35190
///
/// then install the APK as com.cbstudio.telltale.rig, set the phase on the
/// supervisor and start the app from the launcher. Results are the
/// `DEV1 ...` logcat lines, the reporter's final line and the supervisor's
/// results.jsonl.
///
/// Scenarios 3 and 5 go through Android's own file dialog
/// (com.google.android.documentsui): the test taps the app's button and
/// the supervisor drives the dialog over adb to Downloads > telltale-dev1,
/// where the host has put the synthetic inputs
/// (`dev_supervisor.py device push-shared`) and where the copies are saved.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:torque_obd/ecu_studio/core/ecu_operation.dart';
import 'package:torque_obd/ecu_studio/flash/programming_state.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_identity_reader.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_profile_registry.dart';
import 'package:torque_obd/ecu_studio/identity/mode09_codec.dart';
import 'package:torque_obd/ecu_studio/identity/operation_eligibility.dart';
import 'package:torque_obd/ecu_studio/platform/ecu_studio_usb.dart';
import 'package:torque_obd/ecu_studio/rom/workspace/rom_workspace.dart';
import 'package:torque_obd/ecu_studio/ssm/ssm_csv.dart';
import 'package:torque_obd/ecu_studio/ssm/ssm_logger.dart';
import 'package:torque_obd/l10n/generated/app_localizations.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_access.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_identity.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_session.dart';
import 'package:torque_obd/state/ecu_studio/logger_definition_controller.dart';
import 'package:torque_obd/state/ecu_studio/logger_ecu_controller.dart';
import 'package:torque_obd/state/ecu_studio/logger_export_controller.dart';
import 'package:torque_obd/state/ecu_studio/logger_run_controller.dart';
import 'package:torque_obd/state/ecu_studio/logger_selection_controller.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_definition.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_exports.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_image.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_seams.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_workspace.dart';
import 'package:torque_obd/state/ecu_studio/simulator_controller.dart';
import 'package:torque_obd/ui/screens/connect/connect_screen.dart';
import 'package:torque_obd/ui/screens/ecu_studio/ecu_studio_copy.dart';
import 'package:torque_obd/ui/screens/ecu_studio/ecu_studio_routes.dart';
import 'package:torque_obd/ui/screens/ecu_studio/ecu_studio_screen.dart';
import 'package:torque_obd/ui/screens/ecu_studio/logger/ecu_studio_logger_screen.dart';
import 'package:torque_obd/ui/screens/ecu_studio/rom/ecu_studio_rom_screen.dart';
import 'package:torque_obd/ui/screens/ecu_studio/rom/export_files_copy.dart';
import 'package:torque_obd/ui/screens/ecu_studio/rom/rom_review_page.dart';
import 'package:torque_obd/ui/screens/ecu_studio/rom/rom_table_page.dart';
import 'package:torque_obd/ui/screens/ecu_studio/simulator/ecu_studio_simulator_screen.dart';
import 'package:torque_obd/ui/screens/ecu_studio/simulator/simulator_copy.dart';
import 'package:torque_obd/ui/screens/settings/settings_screen.dart';

import 'rig_support.dart';

const String _token = String.fromEnvironment('DEV1_TOKEN');
const int _controlPort = int.fromEnvironment(
  'DEV1_CONTROL_PORT',
  defaultValue: 35190,
);

/// Loopback reaches the supervisor through `adb reverse`; a LAN address
/// reaches its relay over Wi-Fi instead, so a reset of the USB debug link
/// does not cut the app's sockets (build with the same address in
/// TELLTALE_OPENPORT_HOST).
const String _controlHost = String.fromEnvironment(
  'DEV1_CONTROL_HOST',
  defaultValue: '127.0.0.1',
);

/// The scripted ECU's answers (tool/ecu_studio/openport_harness/ecu_config.json).
const _firmware = '1.17.4877';
const _pin16Millivolts = 12480;
const _vinBytes = 'SIMULATRZTEST0001';
const _calibrationIds = ['SIM-FIXTURE-A', 'SIM-FIXTURE-B'];

/// Its SSM RAM cycles through three values per address: SIMWORD 0x0400,
/// 0x0508, 0x0610 (x/4) and SIMTEMP 65, 67, 70 (x-40).
final _simWordValues = <double>{256, 322, 388};
final _simTempValues = <double>{25, 27, 30};
const _csvHeader = 'Time (msec),Sim word (counts),Sim temperature (C)';

/// Synthetic inputs in Download/telltale-dev1, written by the host:
/// the logger definition from ecu_config.json, and the image and definition
/// of tool/ecu_studio/device/dev1_rom_fixture.py.
const _loggerDefinitionFile = 'dev1-ssm-logger.xml';
const _romImageFile = 'dev1-synthetic-rom.bin';
const _romDefinitionFile = 'dev1-synthetic-def.xml';
const _romTable = 'DEV1 Rev Limit';

const _programmingClass = {
  EcuStudioOperation.romBackup,
  EcuStudioOperation.benchProgram,
  EcuStudioOperation.liveProgram,
};

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'DEV-1 ECU Studio device phase',
    (tester) async {
      expect(_token, isNotEmpty, reason: 'build with --dart-define=DEV1_TOKEN');
      final host = _Host();
      final phase = (await host.must('PHASE?')).substring(2).trim();
      debugPrint('DEV1 PHASE $phase');
      await host.log('phase $phase started');
      final run = _Run(tester, host, phase);
      try {
        switch (phase) {
          case 's1':
            await run.scenarioOneAndTwo();
          case 's3':
            await run.scenarioThree();
          case 's4':
            await run.scenarioFour();
          case 's4r2':
            await run.scenarioFourRoundTwo();
          case 's4r3':
            await run.scenarioFourRoundThree();
          case 's5':
            await run.scenarioFive();
          case 's6':
            await run.scenarioSix();
          case 's6-relaunch':
            await run.scenarioSixRelaunch(atPrepared: false);
          case 's6-relaunch-prepared':
            await run.scenarioSixRelaunch(atPrepared: true);
          case 's6b':
            await run.scenarioSixB();
          case 's6b-relaunch':
            await run.scenarioSixBRelaunch();
          case 's6b-relaunch2':
            await run.scenarioSixBRelaunchTwo();
          case 's6c':
            await run.scenarioSixC();
          case 's7demo':
            await run.scenarioSevenDemo();
          case 's7wifi':
            await run.scenarioSevenWifi();
          default:
            run.fail('unknown phase $phase');
        }
      } on Object catch (error, stack) {
        run.fail('exception: $error');
        debugPrint('DEV1 EXCEPTION $error\n$stack');
        await host.send('SHOT $phase-exception');
      }
      final verdict = run.timingMiss
          ? 'MISS'
          : run.failures.isEmpty
          ? 'PASS'
          : 'FAIL';
      debugPrint('DEV1 RESULT $phase $verdict ${run.failures.join(' | ')}');
      await host.send(
        'RESULT $phase $verdict checks=${run.checks} '
        'failures=${run.failures.join(' | ')}',
      );
      expect(run.failures, isEmpty, reason: run.failures.join('\n'));
    },
    timeout: const Timeout(Duration(minutes: 25)),
  );
}

/// One line to the supervisor, one line back.
final class _Host {
  /// Commands that change nothing on the host may be sent twice.
  static final _idempotent = RegExp(
    r'^(PING|PHASE\?|LOG|STAT|FILE|SHOT|RESULT|UI last)\b',
  );

  /// Sends [command]; a command that changes nothing is sent once more when
  /// the socket itself failed (a USB reset ends `adb reverse`; battery saver
  /// ends a background app's LAN sockets).
  Future<String> send(
    String command, {
    Duration timeout = const Duration(seconds: 150),
  }) async {
    final reply = await _sendOnce(command, timeout);
    if (!reply.startsWith('ERR transport') || !_idempotent.hasMatch(command)) {
      return reply;
    }
    await Future<void>.delayed(const Duration(seconds: 2));
    return _sendOnce(command, timeout);
  }

  Future<String> _sendOnce(String command, Duration timeout) async {
    try {
      final socket = await Socket.connect(
        _controlHost,
        _controlPort,
        timeout: const Duration(seconds: 10),
      );
      try {
        socket.write('$_token ${command.replaceAll(RegExp(r'\s+'), ' ')}\n');
        await socket.flush();
        return await utf8.decoder
            .bind(socket)
            .transform(const LineSplitter())
            .first
            .timeout(timeout);
      } finally {
        socket.destroy();
      }
    } on Object catch (error) {
      return 'ERR transport $error';
    }
  }

  Future<String> must(String command) async {
    final reply = await send(command);
    if (!reply.startsWith('OK')) {
      throw StateError('host refused "$command": $reply');
    }
    return reply;
  }

  Future<void> log(String text) async {
    debugPrint('DEV1 $text');
    await send('LOG $text');
  }
}

final class _Outcome {
  _Outcome(this.label);
  final String label;
  StudioSessionStage? stage;
  String? cause;
  String? reached;
  bool hung = false;
  EcuStudioIdentityState? identity;
  final Map<String, int> ms = {};

  bool get identityComplete =>
      identity?.snapshot?.isComplete == true && identity?.failure == null;

  @override
  String toString() {
    final snapshot = identity?.snapshot;
    final r = snapshot?.responders ?? const <ResponderIdentity>[];
    return '$label reached=$reached stage=${stage?.name} cause=$cause '
        'hung=$hung identityFailure=${identity?.failure?.name} '
        'complete=${snapshot?.isComplete} '
        'interruption=${snapshot?.interruption?.name} '
        'failureKind=${snapshot?.failureKind?.name} '
        'requests=${snapshot?.requestsSent} '
        'readStates=${snapshot?.readStates.map((k, v) => MapEntry(k.name, v.name))} '
        'responders=${r.map(_describeResponder).join(';')} ms=$ms';
  }
}

String _describeResponder(ResponderIdentity r) =>
    '${r.sourceAddress?.value} vin=${r.vin.status.name}:'
    '${r.vin.value ?? ascii.decode(_vinField(r.vin.rawBytes), allowInvalid: true)} '
    'cal=${r.calibrationIds.status.name}:'
    '${r.calibrationIds.value?.map((c) => c.display).join(',')} '
    'cvn=${r.cvns.status.name}:${r.cvns.value?.join(',')} '
    'name=${r.ecuName.status.name}:'
    '${r.ecuName.value?.acronym}-${r.ecuName.value?.text}';

/// The 17 VIN characters of a `49 02 01 ...` PDU, or what is there.
List<int> _vinField(List<int> raw) =>
    raw.length > 3 ? raw.sublist(3) : List<int>.of(raw);

int? _statInt(String stat, String name) {
  final match = RegExp('\\b$name=(\\d+)').firstMatch(stat);
  return match == null ? null : int.parse(match.group(1)!);
}

/// What `evaluateOperation` (lib/ecu_studio/identity/operation_eligibility.dart)
/// must answer for a complete rig-network identity whose calibration ids
/// match no profile, written out from its rules rather than by calling it:
/// generic reads and offline edit need no vehicle profile; rig logging needs
/// only a current, complete identity (unknown profile is not a veto for it);
/// the three programming-class operations need an exact live-vehicle match
/// with a read VIN.
Map<EcuStudioOperation, List<EligibilityBlocker>> _expectedRigOperations(
  VehicleIdentitySnapshot snapshot,
) {
  final programming = [
    EligibilityBlocker.identityNotFromLiveVehicle,
    if (snapshot.vinVerdict == VinVerdict.noVin) EligibilityBlocker.vinNotRead,
    if (snapshot.vinVerdict == VinVerdict.conflictingVins)
      EligibilityBlocker.vinConflict,
    EligibilityBlocker.profileUnknown,
  ]..sort((a, b) => a.index.compareTo(b.index));
  return {
    EcuStudioOperation.genericObdRead: const [],
    EcuStudioOperation.enhancedLogging: const [],
    EcuStudioOperation.romBackup: programming,
    EcuStudioOperation.offlineEdit: const [],
    EcuStudioOperation.benchProgram: programming,
    EcuStudioOperation.liveProgram: programming,
  };
}

final class _Run {
  _Run(this.tester, this.host, this.phase);
  final WidgetTester tester;
  final _Host host;
  final String phase;
  final failures = <String>[];
  int checks = 0;
  bool timingMiss = false;

  ProviderContainer get container => ProviderScope.containerOf(
    tester.element(find.byType(MaterialApp)),
    listen: false,
  );

  AppLocalizations get l =>
      AppLocalizations.of(tester.element(find.byType(Navigator).first));

  EcuStudioSessionState get session => container.read(ecuStudioSessionProvider);
  EcuStudioIdentityState get identity =>
      container.read(ecuStudioIdentityProvider);
  SimulatorState get sim => container.read(simulatorProvider);

  void fail(String message) {
    failures.add(message);
    debugPrint('DEV1 FAIL $message');
  }

  Future<void> check(String name, bool ok, [String detail = '']) async {
    checks++;
    if (!ok) failures.add('$name $detail'.trim());
    await host.log('CHECK ${ok ? 'ok' : 'FAIL'} $name $detail'.trim());
  }

  Future<void> shot(String name) async {
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    final reply = await host.send('SHOT $phase-$name');
    debugPrint('DEV1 SHOT $name -> $reply');
  }

  /// Pumps frames until [predicate] holds; false on timeout.
  Future<bool> until(
    bool Function() predicate, {
    Duration timeout = const Duration(seconds: 30),
    Duration step = const Duration(milliseconds: 100),
  }) => pumpUntil(tester, predicate, timeout: timeout, step: step);

  /// Waits in real time without pumping; usable while the app is hidden.
  Future<bool> untilReal(
    bool Function() predicate, {
    Duration timeout = const Duration(seconds: 30),
    Duration step = const Duration(milliseconds: 5),
  }) async {
    final deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      if (predicate()) return true;
      await Future<void>.delayed(step);
    }
    return predicate();
  }

  Finder _verticalIn(Finder of) => find
      .descendant(
        of: of,
        matching: find.byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        ),
      )
      .first;

  /// Scrolls [scrollableOf]'s vertical list from the top until [target] is
  /// built, centres it and taps the real hit target.
  Future<void> tapIn(Finder scrollableOf, Finder target, String label) async {
    final scrollable = _verticalIn(scrollableOf);
    if (target.evaluate().isEmpty) {
      tester.state<ScrollableState>(scrollable).position.jumpTo(0);
      await tester.pump(const Duration(milliseconds: 50));
    }
    final hit = await revealInScrollable(
      tester,
      target,
      scrollable: scrollable,
      step: 250,
    );
    await tester.tap(hit, warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 150));
    debugPrint('DEV1 tapped $label');
  }

  /// Scrolls [target] into view for a screenshot or a text check. Unlike
  /// [tapIn] it does not require the target to be a tap target: a panel's
  /// centre may fall between its children.
  Future<void> reveal(Finder scrollableOf, Finder target) async {
    final scrollable = _verticalIn(scrollableOf);
    if (target.evaluate().isEmpty) {
      tester.state<ScrollableState>(scrollable).position.jumpTo(0);
      await tester.pump(const Duration(milliseconds: 50));
    }
    for (var i = 0; i < 80 && target.evaluate().isEmpty; i++) {
      final position = tester.state<ScrollableState>(scrollable).position;
      final next = math.min(position.pixels + 250, position.maxScrollExtent);
      if (next <= position.pixels) break;
      position.jumpTo(next);
      await tester.pump(const Duration(milliseconds: 50));
    }
    if (target.evaluate().isEmpty) {
      debugPrint('DEV1 reveal: target not built');
      return;
    }
    await Scrollable.ensureVisible(
      tester.element(target.first),
      alignment: 0.15,
    );
    await tester.pump(const Duration(milliseconds: 100));
  }

  Finder get hubScreen => find.byType(EcuStudioScreen);
  Finder key(String value) => find.byKey(Key(value));
  Finder valueKey(String value) => find.byKey(ValueKey(value));

  // ---------------------------------------------------------------------
  // The system file dialog

  /// Reveals [target] in [scrollableOf]'s list and taps it without pumping
  /// afterwards: the tap opens a system dialog, and a pump would wait for a
  /// frame the hidden app does not draw while the supervisor drives that
  /// dialog.
  Future<void> tapOpeningDialog(
    Finder scrollableOf,
    Finder target,
    String label,
  ) async {
    final scrollable = _verticalIn(scrollableOf);
    final hit = await revealInScrollable(
      tester,
      target,
      scrollable: scrollable,
      step: 250,
    );
    await tester.tap(hit, warnIfMissed: false);
    debugPrint('DEV1 tapped $label (opens a system dialog)');
  }

  /// Has the supervisor drive the system file dialog, then waits for the
  /// app to be in front again before any frame is pumped.
  Future<String> throughSystemDialog(String command) async {
    final watch = Stopwatch()..start();
    var reply = await host.send(
      command,
      timeout: const Duration(seconds: 150),
    );
    final resumed = await untilReal(
      () => WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed,
      timeout: const Duration(seconds: 30),
      step: const Duration(milliseconds: 50),
    );
    if (reply.startsWith('ERR transport')) {
      // The socket was cut while the app sat behind the dialog; the
      // supervisor kept what it did.
      final last = await host.send('UI last');
      final prefix = 'OK last ${command.substring(3)} -> ';
      await host.log('dialog "$command" socket cut ($reply); host says: $last');
      if (last.startsWith(prefix)) reply = last.substring(prefix.length);
    }
    await host.log(
      'dialog "$command" -> $reply resumed=$resumed '
      'ms=${watch.elapsedMilliseconds}',
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    return reply;
  }

  /// `name=value` from a supervisor reply.
  static String? replyField(String reply, String name) =>
      RegExp('(?:^|\\s)$name=(\\S+)').firstMatch(reply)?.group(1);

  /// The index of [name]'s row in the exported-files panel [panel].
  int? exportRow(Finder panel, String name) {
    for (var i = 0; i < 60; i++) {
      final row = find.descendant(
        of: panel,
        matching: key('ecu_studio_export_file_$i'),
      );
      if (row.evaluate().isEmpty) return null;
      if (find.descendant(of: row, matching: find.text(name)).evaluate().isNotEmpty) {
        return i;
      }
    }
    return null;
  }

  /// "Save a copy" of [name] from [panel] through the system dialog into
  /// Download/telltale-dev1. Returns whether the app reports the copy saved.
  Future<bool> saveCopy(
    String label, {
    required Finder screen,
    required Finder panel,
    required String name,
    required EcuStudioExportFiles? Function() files,
  }) async {
    await reveal(screen, panel);
    final row = exportRow(panel, name);
    await check('${label}_listed_in_app', row != null, name);
    if (row == null) return false;
    await tapOpeningDialog(
      screen,
      find.descendant(of: panel, matching: key('ecu_studio_export_save_$row')),
      'Save a copy of $name',
    );
    final reply = await throughSystemDialog('UI save $name');
    await check(
      '${label}_system_dialog_saved_under_its_name',
      reply.startsWith('OK saved') && reply.contains('matches=True'),
      reply,
    );
    final settled = await until(() {
      final state = files();
      return state != null &&
          !state.working &&
          state.subject == name &&
          state.outcome != null;
    }, timeout: const Duration(seconds: 40));
    final outcome = files()?.outcome;
    await reveal(screen, panel);
    final text = outcome == null
        ? null
        : ecuStudioExportFileOutcomeText(l, outcome, name);
    // `copySaved` before FIX-U-ROM round 2; from it on, Android reports
    // `copyReadBack` ("written … and read back unchanged").
    const written = {'copySaved', 'copyReadBack'};
    await check(
      '${label}_app_reports_copy_written',
      settled &&
          written.contains(outcome?.name) &&
          text != null &&
          find.text(text).evaluate().isNotEmpty,
      'outcome=${outcome?.name} text=$text',
    );
    await shot('$label-outcome');
    return written.contains(outcome?.name);
  }

  // ---------------------------------------------------------------------
  // Navigation as a user does it

  Future<void> openSettingsFromConnect() async {
    final link = key('recommended_purchase_open_settings');
    await tapIn(find.byType(ConnectScreen), link, 'Connect footer to Settings');
    expect(
      await until(() => find.byType(SettingsScreen).evaluate().isNotEmpty),
      isTrue,
      reason: 'Settings did not open from the Connect footer',
    );
  }

  Future<void> openHub({required bool expectEnabled}) async {
    await startRigAppPreservingState(tester);
    await openSettingsFromConnect();
    await check(
      'access_${expectEnabled ? 'enabled' : 'disabled'}_at_start',
      container.read(ecuStudioAccessProvider) == expectEnabled,
    );
    if (!container.read(ecuStudioAccessProvider)) {
      await enableEcuStudio();
    }
    await tapIn(
      find.byType(SettingsScreen),
      key('ecu_studio_entry'),
      'Settings ECU Studio entry',
    );
    expect(
      await until(() => key('ecu_studio_hub').evaluate().isNotEmpty),
      isTrue,
      reason: 'the ECU Studio hub did not open',
    );
  }

  Future<void> enableEcuStudio() async {
    await tapIn(
      find.byType(SettingsScreen),
      key('ecu_studio_access_switch'),
      'ECU Studio switch',
    );
    expect(
      await until(() => key('ecu_studio_consent').evaluate().isNotEmpty),
      isTrue,
      reason: 'the consent dialog did not appear',
    );
    await check(
      'consent_text_shown',
      find.text(l.ecuStudioAccessConsent).evaluate().isNotEmpty,
    );
    await check(
      'consent_has_no_offline_notice_on_android',
      key('ecu_studio_consent_offline_notice').evaluate().isEmpty,
    );
    await check(
      'access_still_off_while_dialog_open',
      !container.read(ecuStudioAccessProvider),
    );
    await shot('consent-dialog');
    await tester.tap(key('ecu_studio_consent'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(
      await until(
        () =>
            container.read(ecuStudioAccessProvider) &&
            key('ecu_studio_entry').evaluate().isNotEmpty,
      ),
      isTrue,
      reason: 'consent did not enable ECU Studio',
    );
    await shot('settings-enabled');
  }

  // ---------------------------------------------------------------------
  // Hub actions

  Future<void> hubTap(String keyValue, String label) =>
      tapIn(hubScreen, valueKey(keyValue), label);

  bool get stageSettledAfterSelect => switch (session.stage) {
    StudioSessionStage.adapterIdentified ||
    StudioSessionStage.closed ||
    StudioSessionStage.permissionDenied ||
    StudioSessionStage.unavailable => true,
    _ => false,
  };

  String get causeText {
    final s = session;
    return [
      s.cause?.name,
      if (s.usbReason != null) 'usb:${s.usbReason!.name}',
      if (s.adapterReason != null) 'adapter:${s.adapterReason!.name}',
    ].whereType<String>().join('/');
  }

  /// The failure line the adapter panel shows for a closed session.
  String? get closedDetailText {
    final s = session;
    if (s.stage != StudioSessionStage.closed) return null;
    if (s.usbReason case final reason?) return studioUsbText(l, reason);
    if (s.cause == StudioCloseCause.adapterError && s.adapterReason != null) {
      return studioAdapterText(l, s.adapterReason!);
    }
    return studioCloseText(l, s.cause!);
  }

  Future<void> closeIfOpen() async {
    final stage = session.stage;
    if (stage == StudioSessionStage.closed ||
        stage == StudioSessionStage.idle ||
        stage == StudioSessionStage.permissionDenied) {
      return;
    }
    if (valueKey('ecu_close').evaluate().isNotEmpty) {
      await hubTap('ecu_close', 'close');
      await until(
        () => session.stage == StudioSessionStage.closed,
        timeout: const Duration(seconds: 15),
      );
    }
  }

  Future<bool> listAndSelect(_Outcome outcome) async {
    final watch = Stopwatch()..start();
    await hubTap('ecu_list', 'find devices');
    final listed = await until(
      () =>
          session.stage == StudioSessionStage.candidates ||
          session.stage == StudioSessionStage.closed,
      timeout: const Duration(seconds: 20),
    );
    outcome.ms['list'] = watch.elapsedMilliseconds;
    if (!listed || session.stage != StudioSessionStage.candidates) {
      outcome.hung = !listed;
      outcome.reached = 'list';
      return false;
    }
    watch.reset();
    await hubTap(
      'ecu_select_${SimulatedAdapterPipe.candidate.deviceName}',
      'select simulated adapter',
    );
    final settled = await until(
      () => stageSettledAfterSelect,
      timeout: const Duration(seconds: 30),
    );
    outcome.ms['select'] = watch.elapsedMilliseconds;
    outcome.stage = session.stage;
    outcome.cause = causeText;
    if (!settled) {
      outcome.hung = true;
      outcome.reached = 'select:${session.stage.name}';
      return false;
    }
    outcome.reached = 'select';
    return session.stage == StudioSessionStage.adapterIdentified;
  }

  /// List, select, open the channel and read identity, each bounded.
  Future<_Outcome> connectAndRead(String label, {bool readIdentity = true}) async {
    final outcome = _Outcome(label);
    await closeIfOpen();
    if (!await listAndSelect(outcome)) return outcome;
    final watch = Stopwatch()..start();
    await hubTap('ecu_channel', 'open CAN channel');
    final opened = await until(
      () =>
          session.stage == StudioSessionStage.channelOpen ||
          session.stage == StudioSessionStage.closed,
      timeout: const Duration(seconds: 30),
    );
    outcome.ms['channel'] = watch.elapsedMilliseconds;
    outcome.stage = session.stage;
    outcome.cause = causeText;
    if (!opened || session.stage != StudioSessionStage.channelOpen) {
      outcome.hung = !opened;
      outcome.reached = 'channel';
      return outcome;
    }
    outcome.reached = 'channelOpen';
    if (!readIdentity) return outcome;
    await readIdentityInto(outcome);
    return outcome;
  }

  Future<void> readIdentityInto(_Outcome outcome) async {
    final watch = Stopwatch()..start();
    await tapIn(hubScreen, key('ecu_read_identity'), 'read identity');
    // A read ends with a snapshot or a failure; when the link is retired
    // under it, the identity state is reset to "not read" instead.
    final done = await until(
      () =>
          !identity.reading &&
          (identity.snapshot != null ||
              identity.failure != null ||
              session.stage == StudioSessionStage.closed),
      timeout: const Duration(seconds: 30),
    );
    outcome.ms['identity'] = watch.elapsedMilliseconds;
    outcome.identity = identity;
    outcome.stage = session.stage;
    outcome.cause = causeText;
    outcome.hung = outcome.hung || !done;
    outcome.reached = !done
        ? 'identity:pending'
        : identity.snapshot == null && identity.failure == null
        ? 'identity:reset-by-link-loss'
        : 'identity';
  }

  /// Whether the visible screen names what went wrong for [outcome].
  Future<bool> failureIsNamed(_Outcome outcome) async {
    await tester.pump(const Duration(milliseconds: 250));
    await reveal(hubScreen, key('ecu_studio_identity'));
    await tester.pump(const Duration(milliseconds: 250));
    final texts = <String>[
      ?closedDetailText,
      if (outcome.identity?.failure case final reason?)
        studioIdentityFailureText(l, reason),
      if (outcome.identity?.snapshot case final snapshot?
          when !snapshot.isComplete)
        l.ecuStudioHubInterrupted,
      if (outcome.identity?.snapshot case final snapshot?)
        for (final r in snapshot.responders)
          for (final status in [
            r.vin.status,
            r.calibrationIds.status,
            r.cvns.status,
            r.ecuName.status,
          ])
            if (status != IdentityFieldStatus.ok) studioFieldText(l, status),
    ];
    final shown = texts.where((t) => find.text(t).evaluate().isNotEmpty);
    debugPrint('DEV1 named-failure candidates=$texts shown=${shown.toList()}');
    return shown.isNotEmpty;
  }

  Future<void> expectCleanIdentity(_Outcome outcome, String name) async {
    final snapshot = outcome.identity?.snapshot;
    await check('${name}_not_hung', !outcome.hung, '$outcome');
    await check('${name}_identity_complete', outcome.identityComplete, '$outcome');
    if (snapshot == null || snapshot.responders.isEmpty) {
      await check('${name}_has_responder', false, '$outcome');
      return;
    }
    final r = snapshot.responders.first;
    await check(
      '${name}_values_match_fixture',
      snapshot.responders.length == 1 &&
          r.sourceAddress?.value == '7E8' &&
          ascii.decode(_vinField(r.vin.rawBytes), allowInvalid: true) ==
              _vinBytes &&
          (r.calibrationIds.value?.map((c) => c.display).toList().join(',') ==
              _calibrationIds.join(',')) &&
          r.cvns.status == IdentityFieldStatus.ok &&
          r.ecuName.value?.acronym == 'SIMU',
      _describeResponder(r),
    );
  }

  // ---------------------------------------------------------------------
  // Scenario 1 and 2

  Future<void> scenarioOneAndTwo() async {
    // A phase before may have left a fault mode on (scenario 4).
    await host.must('MODE clean');
    await startRigAppPreservingState(tester);
    await shot('01-connect');
    await check(
      'fresh_install_access_off',
      !container.read(ecuStudioAccessProvider),
    );
    await openSettingsFromConnect();
    await reveal(find.byType(SettingsScreen), key('ecu_studio_access_switch'));
    await shot('02-settings-before');
    await enableEcuStudio();
    await tapIn(
      find.byType(SettingsScreen),
      key('ecu_studio_entry'),
      'Settings ECU Studio entry',
    );
    expect(
      await until(() => key('ecu_studio_hub').evaluate().isNotEmpty),
      isTrue,
      reason: 'the hub did not open',
    );
    await check('hub_idle', session.stage == StudioSessionStage.idle);
    await shot('03-hub');

    final outcome = _Outcome('s1');
    await hubTap('ecu_list', 'find devices');
    await until(() => session.stage == StudioSessionStage.candidates);
    final candidate =
        'ecu_select_${SimulatedAdapterPipe.candidate.deviceName}';
    await check(
      'one_simulated_candidate',
      session.devices.length == 1 &&
          identical(session.devices.single, SimulatedAdapterPipe.candidate) &&
          valueKey(candidate).evaluate().length == 1,
      'devices=${session.devices.map((d) => d.deviceName)}',
    );
    await check(
      'candidate_label_says_simulated',
      find
          .text(l.ecuStudioHubSelect(l.ecuStudioRigCandidate))
          .evaluate()
          .isNotEmpty,
      l.ecuStudioHubSelect(l.ecuStudioRigCandidate),
    );
    await reveal(hubScreen, valueKey(candidate));
    await shot('04-candidates');
    await hubTap(candidate, 'select simulated adapter');
    await until(() => stageSettledAfterSelect);
    outcome.stage = session.stage;
    await check(
      'adapter_identified',
      session.stage == StudioSessionStage.adapterIdentified,
      'stage=${session.stage.name} cause=$causeText',
    );
    await check(
      'adapter_firmware',
      session.firmware == _firmware &&
          find.text(l.ecuStudioHubFirmware(_firmware)).evaluate().isNotEmpty,
      'firmware=${session.firmware}',
    );
    await check(
      'adapter_labelled_simulated',
      session.simulated &&
          find.text(l.ecuStudioRigAdapter).evaluate().isNotEmpty &&
          find.text(l.ecuStudioRigCandidate).evaluate().isNotEmpty,
      'simulated=${session.simulated}',
    );
    await reveal(hubScreen, key('ecu_studio_adapter'));
    await shot('05-adapter-identified');

    await hubTap('ecu_channel', 'open CAN channel');
    await until(
      () =>
          session.stage == StudioSessionStage.channelOpen ||
          session.stage == StudioSessionStage.closed,
    );
    await check(
      'channel_open',
      session.stage == StudioSessionStage.channelOpen,
      'stage=${session.stage.name} cause=$causeText',
    );
    await check(
      'channel_stage_text_shown',
      find
          .text(studioStageText(l, StudioSessionStage.channelOpen))
          .evaluate()
          .isNotEmpty,
    );
    await shot('06-channel-open');
    await host.log('s1 adapter ${await host.send('STAT')}');

    // Scenario 2: identity against the scripted ECU.
    await readIdentityInto(outcome);
    await host.log('s2 identity $outcome');
    await expectCleanIdentity(outcome, 's2');
    final snapshot = identity.snapshot;
    await check(
      's2_origin_rig_network_not_live',
      snapshot?.origin == IdentityOrigin.rigNetwork,
      'origin=${snapshot?.origin.name}',
    );
    await check(
      's2_origin_label_shown',
      find.text(l.ecuStudioRigAdapter).evaluate().length >= 2,
      'rig labels=${find.text(l.ecuStudioRigAdapter).evaluate().length}',
    );
    if (key('ecu_reveal_vin').evaluate().isNotEmpty) {
      await tapIn(hubScreen, key('ecu_reveal_vin'), 'reveal VIN');
    }
    await reveal(hubScreen, key('ecu_studio_identity'));
    await shot('07-identity');
    await reveal(hubScreen, key('ecu_studio_profile'));
    await shot('08-profile');
    final operations = identity.operations;
    final described = operations.entries
        .map(
          (e) =>
              '${e.key.stableId}=${e.value.allowed ? 'allowed' : 'blocked'}'
              '[${e.value.blockers.map((b) => b.name).join(',')}]',
        )
        .join(' ');
    await host.log('s2 profile=${identity.match.runtimeType} ops $described');
    await check(
      's2_operations_listed',
      operations.keys.toSet().containsAll(EcuStudioOperation.realOperations) &&
          EcuStudioOperation.realOperations.every(
            (op) =>
                valueKey('ecu_operation_${op.stableId}').evaluate().isNotEmpty,
          ),
      described,
    );
    await check(
      's2_no_programming_class_operation_allowed',
      _programmingClass.every((op) => operations[op]?.allowed == false) &&
          operations.entries.every(
            (e) => !e.key.writesFlash || !e.value.allowed,
          ),
      described,
    );
    await check(
      's2_profile_unknown_for_fixture_calibration_ids',
      identity.match is ProfileUnknown,
      '${identity.match.runtimeType}',
    );
    if (snapshot != null) {
      final expected = _expectedRigOperations(snapshot);
      final mismatches = [
        for (final entry in expected.entries)
          if (operations[entry.key]?.blockers.join(',') != entry.value.join(','))
            '${entry.key.stableId}: expected [${entry.value.map((b) => b.name).join(',')}]'
                ' got [${operations[entry.key]?.blockers.map((b) => b.name).join(',')}]',
      ];
      await check(
        's2_operations_equal_hand_derived_rules',
        mismatches.isEmpty,
        mismatches.join('; '),
      );
    }
    for (final op in EcuStudioOperation.realOperations) {
      final eligibility = operations[op];
      if (eligibility == null) continue;
      final row = valueKey('ecu_operation_${op.stableId}');
      final shownText = eligibility.allowed
          ? l.ecuStudioHubAllowed
          : l.ecuStudioHubBlocked;
      await check(
        's2_operation_row_${op.stableId}_matches_state',
        row.evaluate().isNotEmpty && find.text(shownText).evaluate().isNotEmpty,
      );
    }
    await reveal(hubScreen, key('ecu_studio_operations'));
    await shot('09-operations');

    await hubTap('ecu_pin16', 'measure pin 16');
    await until(() => session.pin16 != null && !session.measuring);
    await check(
      's2_pin16_reading',
      session.pin16?.millivolts == _pin16Millivolts,
      'mv=${session.pin16?.millivolts}',
    );
    await reveal(hubScreen, key('ecu_studio_adapter'));
    await shot('10-pin16');
    await host.log('s2 wire ${await host.send('STAT')}');
    await hubTap('ecu_close', 'close adapter');
    await until(() => session.stage == StudioSessionStage.closed);
    await check(
      's1_close_by_owner',
      session.stage == StudioSessionStage.closed &&
          session.cause == StudioCloseCause.owner,
      causeText,
    );
    await shot('11-closed');
  }

  // ---------------------------------------------------------------------
  // Scenario 3

  Finder get loggerScreen => find.byType(EcuStudioLoggerScreen);
  LoggerRunState get loggerRun => container.read(ecuStudioLoggerRunProvider);
  LoggerEcuState get loggerEcu => container.read(ecuStudioLoggerEcuProvider);
  EcuStudioExportFiles? loggerFiles() =>
      container.read(ecuStudioLoggerExportFilesProvider).value;

  String? textOfKey(String value) {
    final elements = key(value).evaluate();
    if (elements.isEmpty) return null;
    final widget = elements.first.widget;
    return widget is Text ? widget.data : null;
  }

  static List<Object?> _b64List(String? value) {
    if (value == null) return const [];
    final decoded = jsonDecode(utf8.decode(base64.decode(value)));
    return decoded is List ? decoded : const [];
  }

  static Map<String, Object?> _b64Map(String? value) {
    if (value == null) return const {};
    final decoded = jsonDecode(utf8.decode(base64.decode(value)));
    return decoded is Map<String, Object?> ? decoded : const {};
  }

  Future<void> scenarioThree() async {
    await host.must('MODE clean');
    await openHub(expectEnabled: true);
    final opened = await connectAndRead('s3-session');
    await host.log('s3 $opened');
    await expectCleanIdentity(opened, 's3_session');
    final logging = identity.eligibility(EcuStudioOperation.enhancedLogging);
    await check(
      's3_enhanced_logging_allowed_for_rig_identity',
      logging.allowed,
      logging.blockers.map((b) => b.name).join(','),
    );
    await tapIn(hubScreen, valueKey(EcuStudioRoutes.logger), 'logger tool');
    expect(
      await until(() => loggerScreen.evaluate().isNotEmpty),
      isTrue,
      reason: 'the logger did not open',
    );
    await check(
      's3_logger_labels_simulated_adapter',
      find
          .descendant(
            of: key('ecu_studio_logger_origin_notice'),
            matching: find.text(l.ecuStudioRigAdapter),
          )
          .evaluate()
          .isNotEmpty,
    );
    await shot('01-logger');

    // The definition, through the system file dialog.
    await tapOpeningDialog(
      loggerScreen,
      key('ecu_studio_logger_import'),
      'import a logger definition',
    );
    final picked = await throughSystemDialog('UI pick $_loggerDefinitionFile');
    await check(
      's3_definition_chosen_in_system_dialog',
      picked.startsWith('OK picked'),
      picked,
    );
    final imported = await until(() {
      final state = container.read(ecuStudioLoggerDefinitionProvider);
      return !state.loading && (state.loaded != null || state.issue != null);
    });
    final definition = container.read(ecuStudioLoggerDefinitionProvider);
    // Both entries are RomRaider `ecuparam`s, counted as extended ones.
    await check(
      's3_definition_imported',
      imported &&
          definition.loaded?.fileName == _loggerDefinitionFile &&
          definition.loaded?.definition.entries.length == 2 &&
          definition.loaded?.extendedCount == 2,
      'file=${definition.loaded?.fileName} '
      'entries=${definition.loaded?.definition.entries.length} '
      'params=${definition.loaded?.parameterCount} '
      'switches=${definition.loaded?.switchCount} '
      'extended=${definition.loaded?.extendedCount} issue=${definition.issue}',
    );
    final cache = await host.send('FILE cache');
    await check(
      's3_no_picker_copy_left_in_cache',
      replyField(cache, 'file_picker_files') == '0',
      cache,
    );
    await reveal(loggerScreen, key('ecu_studio_logger_definition'));
    await shot('02-definition');

    // Connect for logging, then choose both parameters.
    await tapIn(
      loggerScreen,
      key('ecu_studio_logger_connect'),
      'connect for logging',
    );
    await until(
      () => loggerEcu.isReady || loggerEcu.failure != null,
      timeout: const Duration(seconds: 30),
    );
    await check(
      's3_ecu_ready_with_both_parameters',
      loggerEcu.isReady && loggerEcu.available.length == 2,
      'phase=${loggerEcu.phase.name} ecuId=${loggerEcu.ecuId} '
      'available=${loggerEcu.available.map((p) => p.id).toList()} '
      'failure=${loggerEcu.failure}',
    );
    await reveal(loggerScreen, key('ecu_studio_logger_ecu'));
    await shot('03-ecu');
    await tapIn(
      loggerScreen,
      key('ecu_studio_logger_choose'),
      'choose parameters',
    );
    for (final id in const ['SIMWORD', 'SIMTEMP']) {
      expect(
        await until(
          () => key('ecu_studio_logger_pick_$id').evaluate().isNotEmpty,
        ),
        isTrue,
        reason: 'parameter $id not offered',
      );
      await tester.tap(key('ecu_studio_logger_pick_$id'));
      await tester.pump(const Duration(milliseconds: 250));
    }
    await shot('04-parameters');
    await tester.tap(key('ecu_studio_logger_list_close'));
    await tester.pump(const Duration(milliseconds: 400));
    await until(
      () => key('ecu_studio_logger_list_close').evaluate().isEmpty,
    );
    final selection = container.read(ecuStudioLoggerSelectionProvider);
    await check(
      's3_two_parameters_selected',
      selection.ids.toSet().containsAll(const ['SIMWORD', 'SIMTEMP']),
      '${selection.ids}',
    );

    // At least 60 s of logging; the screen is read every half second.
    await tapIn(loggerScreen, key('ecu_studio_logger_start'), 'start');
    final running = await until(
      () => loggerRun.phase == LoggerRunPhase.running,
      timeout: const Duration(seconds: 20),
    );
    await check(
      's3_run_started',
      running,
      'phase=${loggerRun.phase.name} failure=${loggerRun.startFailure} '
      'blockers=${loggerRun.eligibilityBlockers}',
    );
    final watch = Stopwatch()..start();
    final shownWord = <String>{};
    final shownTemp = <String>{};
    final seenWord = <double>{};
    final seenTemp = <double>{};
    final statuses = <String, int>{};
    var logged = 0;
    await until(
      () => key('ecu_studio_logger_value_SIMWORD').evaluate().isNotEmpty,
      timeout: const Duration(seconds: 10),
    );
    await reveal(loggerScreen, key('ecu_studio_logger_run'));
    while (running && watch.elapsed < const Duration(seconds: 63)) {
      await tester.pump(const Duration(milliseconds: 500));
      final word = textOfKey('ecu_studio_logger_value_SIMWORD');
      final temp = textOfKey('ecu_studio_logger_value_SIMTEMP');
      if (word != null) shownWord.add(word);
      if (temp != null) shownTemp.add(temp);
      final values = loggerRun.latest?.values ?? const <String, SsmValue>{};
      for (final MapEntry(key: id, value: value) in values.entries) {
        statuses.update(
          '$id:${value.status.name}',
          (n) => n + 1,
          ifAbsent: () => 1,
        );
        final scaled = value.scaled;
        if (scaled == null || value.status != SsmValueStatus.ok) continue;
        if (id == 'SIMWORD') seenWord.add(scaled);
        if (id == 'SIMTEMP') seenTemp.add(scaled);
      }
      final second = watch.elapsed.inSeconds;
      if (second ~/ 10 > logged) {
        logged = second ~/ 10;
        final stats = loggerRun.stats;
        await host.log(
          's3 t=${second}s screen=$word/$temp buffered=${loggerRun.bufferedCount} '
          'rate=${stats?.samplesPerSecond?.toStringAsFixed(1)} '
          'errors=${stats?.errorCount} skipped=${stats?.skippedCycles}',
        );
        if (logged == 1 || logged == 6) await shot('05-running-${second}s');
      }
      if (loggerRun.phase != LoggerRunPhase.running) break;
    }
    final elapsed = watch.elapsed;
    final stats = loggerRun.stats;
    await host.log(
      's3 run elapsed=${elapsed.inMilliseconds}ms shownWord=$shownWord '
      'shownTemp=$shownTemp seenWord=$seenWord seenTemp=$seenTemp '
      'statuses=$statuses rate=${stats?.samplesPerSecond} '
      'p50us=${stats?.latencyP50Micros} p95us=${stats?.latencyP95Micros} '
      'errors=${stats?.errorCount} skipped=${stats?.skippedCycles} '
      'buffered=${loggerRun.bufferedCount} dropped=${loggerRun.droppedCount}',
    );
    await check(
      's3_still_running_after_60s',
      loggerRun.phase == LoggerRunPhase.running &&
          elapsed >= const Duration(seconds: 60),
      'phase=${loggerRun.phase.name} stop=${loggerRun.stopCause?.name} '
      'elapsed=${elapsed.inSeconds}s',
    );
    await check(
      's3_values_change_on_screen',
      shownWord.length >= 2 && shownTemp.length >= 2,
      'word=$shownWord temp=$shownTemp',
    );
    await check(
      's3_values_are_the_simulated_ecu_values',
      seenWord.isNotEmpty &&
          _simWordValues.containsAll(seenWord) &&
          seenTemp.isNotEmpty &&
          _simTempValues.containsAll(seenTemp),
      'word=$seenWord temp=$seenTemp',
    );
    await check(
      's3_no_failed_reads',
      stats != null && stats.errorCount == 0,
      'errors=${stats?.errorCount} skipped=${stats?.skippedCycles}',
    );
    await tapIn(loggerScreen, key('ecu_studio_logger_stop'), 'stop');
    await until(
      () => loggerRun.phase == LoggerRunPhase.stopped,
      timeout: const Duration(seconds: 15),
    );
    await check(
      's3_stopped_on_request',
      loggerRun.phase == LoggerRunPhase.stopped &&
          loggerRun.stopCause == LoggerStopCause.requested,
      'phase=${loggerRun.phase.name} stop=${loggerRun.stopCause?.name}',
    );
    await reveal(loggerScreen, key('ecu_studio_logger_run'));
    await shot('06-stopped');

    // Export the CSV into the app's storage.
    final buffered = loggerRun.bufferedCount;
    await tapIn(
      loggerScreen,
      key('ecu_studio_logger_export_button'),
      'export CSV',
    );
    final written = await until(() {
      final export = container.read(ecuStudioLoggerExportProvider);
      return !export.writing && (export.path != null || export.failure != null);
    });
    final export = container.read(ecuStudioLoggerExportProvider);
    final name = export.path?.split('/').last;
    await check(
      's3_csv_exported',
      written &&
          name != null &&
          name.startsWith(loggerRigFilePrefix) &&
          name.endsWith('.csv') &&
          export.rowCount == buffered,
      'path=${export.path} rows=${export.rowCount} buffered=$buffered '
      'failure=${export.failure}',
    );
    if (name == null) return;
    await reveal(loggerScreen, key('ecu_studio_logger_export_done'));
    await shot('07-exported');

    // Out of the app through "Save a copy", then checked on the host.
    final panel = key('ecu_studio_export_files');
    await saveCopy(
      's3_csv',
      screen: loggerScreen,
      panel: panel,
      name: name,
      files: loggerFiles,
    );
    final pulled = await host.send('FILE pull $name logs');
    await host.log('s3 pulled $pulled');
    final head = _b64List(replyField(pulled, 'head_b64'));
    final columns = _b64Map(replyField(pulled, 'columns_b64'));
    await check(
      's3_saved_copy_is_the_app_file',
      replyField(pulled, 'equal') == 'True',
      pulled,
    );
    await check(
      's3_csv_first_line_marks_rig_source',
      head.isNotEmpty && head.first == ssmCsvRigSource,
      '$head',
    );
    await check(
      's3_csv_header',
      head.length > 1 && head[1] == _csvHeader,
      '$head',
    );
    final span = int.tryParse(replyField(pulled, 'span_ms') ?? '') ?? 0;
    await check(
      's3_csv_rows_time_and_span',
      replyField(pulled, 'rows') == '${export.rowCount}' &&
          replyField(pulled, 'time_ordered') == 'True' &&
          span >= 55000,
      'rows=${replyField(pulled, 'rows')} expected=${export.rowCount} '
      'ordered=${replyField(pulled, 'time_ordered')} span=$span',
    );
    final wordColumn = (columns['Sim word (counts)'] as List?)?.cast<Object?>();
    final tempColumn = (columns['Sim temperature (C)'] as List?)?.cast<Object?>();
    await check(
      's3_csv_values_are_the_simulated_ecu_values',
      wordColumn != null &&
          tempColumn != null &&
          wordColumn.length >= 2 &&
          tempColumn.length >= 2 &&
          wordColumn.every((v) => const {'256.0', '322.0', '388.0'}.contains(v)) &&
          tempColumn.every((v) => const {'25', '27', '30'}.contains(v)),
      '$columns',
    );

    // Delete the app's copy; the copy saved outside stays.
    await reveal(loggerScreen, panel);
    final row = exportRow(panel, name);
    if (row == null) {
      fail('s3 the exported CSV is no longer listed before delete');
      return;
    }
    await tapIn(
      loggerScreen,
      find.descendant(of: panel, matching: key('ecu_studio_export_delete_$row')),
      'delete $name',
    );
    expect(
      await until(
        () => key('ecu_studio_export_delete_dialog').evaluate().isNotEmpty,
      ),
      isTrue,
      reason: 'no delete confirmation',
    );
    await check(
      's3_delete_asks_first',
      find.text(l.ecuStudioExportDeleteBody(name)).evaluate().isNotEmpty &&
          (loggerFiles()?.contains(name) ?? false),
    );
    await shot('09-delete-dialog');
    await tester.tap(key('ecu_studio_export_delete_confirm'));
    await tester.pump(const Duration(milliseconds: 300));
    final deleted = await until(() {
      final state = loggerFiles();
      return state != null &&
          !state.working &&
          state.outcome == EcuStudioExportFileOutcome.deleted &&
          !state.contains(name);
    });
    await check(
      's3_app_copy_deleted',
      deleted,
      'outcome=${loggerFiles()?.outcome?.name}',
    );
    final listing = await host.send('FILE app-ls logs');
    await check(
      's3_app_folder_no_longer_holds_it',
      listing.startsWith('OK') &&
          !(replyField(listing, 'names') ?? '').split(',').contains(name),
      listing,
    );
    final kept = await host.send('FILE saved $name');
    await check(
      's3_saved_copy_kept_outside_the_app',
      replyField(kept, 'present') == 'True',
      kept,
    );
    await check(
      's3_export_line_withdrawn_after_delete',
      key('ecu_studio_logger_export_done').evaluate().isEmpty,
    );
    await reveal(loggerScreen, panel);
    await shot('10-deleted');
  }

  // ---------------------------------------------------------------------
  // Scenario 4

  Future<void> scenarioFour() async {
    await openHub(expectEnabled: true);
    await shot('00-hub');

    // Seeded byte splitting and coalescing only: the same answers.
    for (final seed in [3, 11, 17]) {
      await host.must('MODE chaos $seed');
      final outcome = await connectAndRead('chaos-s$seed');
      await host.log('s4 $outcome');
      await expectCleanIdentity(outcome, 'chaos_s$seed');
      final stat = await host.send('STAT');
      await check(
        'chaos_s${seed}_really_split_and_coalesced_no_fault',
        _statInt(stat, 'proxy_faults') == 0 &&
            (_statInt(stat, 'splits') ?? 0) > 0 &&
            (_statInt(stat, 'coalesced') ?? 0) > 0,
        stat,
      );
      await reveal(hubScreen, key('ecu_studio_identity'));
      await shot('chaos-s$seed');
      await closeIfOpen();
    }

    // One injected answer fault each. Frame 1 answers 09 00, frame 2 the
    // VIN request, frame 3 the calibration ids.
    final faults = <(int, String, int)>[
      (31, 'pending', 2),
      (32, 'late-duplicate', 2),
      (35, 'drop', 2),
      (37, 'corrupt', 2),
      (34, 'close', 3),
    ];
    for (final (seed, fault, frame) in faults) {
      await host.must('MODE chaos $seed $fault $frame');
      final outcome = await connectAndRead('fault-$fault');
      await host.log('s4 $outcome');
      await check('fault_${fault}_not_hung', !outcome.hung, '$outcome');
      final stat = await host.send('STAT');
      await check(
        'fault_${fault}_injected_exactly_once',
        _statInt(stat, 'proxy_faults') == 1,
        stat,
      );
      final snapshot = outcome.identity?.snapshot;
      final vin = snapshot?.responders.isEmpty ?? true
          ? null
          : snapshot!.responders.first.vin;
      switch (fault) {
        case 'pending':
        case 'late-duplicate':
          await expectCleanIdentity(outcome, 'fault_$fault');
        case 'drop':
          // The VIN answer never arrives: no VIN may be shown or claimed.
          await check(
            'fault_drop_vin_not_claimed',
            snapshot != null &&
                snapshot.readStates[Mode09InfoType.vin] !=
                    InfoTypeReadState.answered &&
                (vin == null || vin.status != IdentityFieldStatus.ok) &&
                snapshot.vinVerdict != VinVerdict.singleVin,
            '$outcome',
          );
          await check('fault_drop_named', await failureIsNamed(outcome), '$outcome');
        case 'corrupt':
          // One flipped bit in the VIN answer. Nothing at this layer can
          // detect it; record what the screen then says.
          final raw = vin == null
              ? ''
              : ascii.decode(_vinField(vin.rawBytes), allowInvalid: true);
          await host.log(
            's4 corrupt vinBytes=$raw changed=${raw != _vinBytes} '
            'status=${vin?.status.name}',
          );
        case 'close':
          await check(
            'fault_close_named_and_not_complete',
            !outcome.identityComplete && await failureIsNamed(outcome),
            '$outcome',
          );
      }
      await reveal(hubScreen, key('ecu_studio_adapter'));
      await shot('fault-$fault-adapter');
      await reveal(hubScreen, key('ecu_studio_identity'));
      await shot('fault-$fault-identity');
      await closeIfOpen();
    }

    // The `close` fault ended the last session in the middle of a 7E8
    // answer. A fresh simulator now answers every request; the first read
    // shows whether the next session loses an answer to that history
    // (openport_adapter.dart _ResponderHistory.unfinishedOnClose).
    await host.must('MODE clean');
    final firstAfterClose = await connectAndRead('first-read-after-midanswer-close');
    await host.log('s4 $firstAfterClose');
    await host.log('s4 first-read wire ${await host.send('STAT')}');
    await check(
      'product_first_read_after_midanswer_close_complete',
      firstAfterClose.identity?.snapshot?.readStates[Mode09InfoType.supportBitmap] ==
              InfoTypeReadState.answered &&
          firstAfterClose.identity?.snapshot?.requestsSent == 5,
      '$firstAfterClose',
    );
    await reveal(hubScreen, key('ecu_studio_identity'));
    await shot('first-read-after-midanswer-close');

    // Mid-run simulator kill: SIGKILL while an identity read is in flight.
    final before = _Outcome('before-kill');
    await readIdentityInto(before);
    await host.log('s4 $before');
    await expectCleanIdentity(before, 'second_read_same_session');
    await tapIn(hubScreen, key('ecu_read_identity'), 'read identity (kill)');
    final killed = await host.send('KILL');
    await host.log('s4 kill sent during identity read: $killed');
    final killWatch = Stopwatch()..start();
    final closed = await until(
      () => session.stage == StudioSessionStage.closed,
      timeout: const Duration(seconds: 20),
    );
    await until(() => !identity.reading, timeout: const Duration(seconds: 10));
    final afterKill = _Outcome('after-kill')
      ..stage = session.stage
      ..cause = causeText
      ..identity = identity
      ..hung = !closed;
    afterKill.ms['toClosed'] = killWatch.elapsedMilliseconds;
    await host.log('s4 $afterKill');
    await check('kill_session_closed_not_hung', closed, '$afterKill');
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump(const Duration(milliseconds: 250));
    await host.log(
      's4 identity panel after link loss: reading=${identity.reading} '
      'snapshot=${identity.snapshot != null} failure=${identity.failure?.name} '
      'notReadShown=${find.text(l.ecuStudioHubNotRead).evaluate().isNotEmpty}',
    );
    await check(
      'kill_cause_named_on_screen',
      closedDetailText != null &&
          find.text(closedDetailText!).evaluate().isNotEmpty,
      'cause=$causeText text=$closedDetailText',
    );
    await check(
      'kill_no_identity_claimed',
      identity.snapshot == null || !identity.snapshot!.isComplete,
      'snapshot=${identity.snapshot?.isComplete} failure=${identity.failure}',
    );
    await reveal(hubScreen, key('ecu_studio_adapter'));
    await shot('kill-closed');

    final whileDown = await connectAndRead('while-down');
    await host.log('s4 $whileDown');
    await check(
      'down_attempt_fails_named_not_hung',
      !whileDown.hung &&
          session.stage != StudioSessionStage.channelOpen &&
          session.stage != StudioSessionStage.adapterIdentified &&
          await failureIsNamed(whileDown),
      '$whileDown',
    );
    await reveal(hubScreen, key('ecu_studio_adapter'));
    await shot('while-down');

    await host.must('MODE clean');
    final again = await connectAndRead('after-restart');
    await host.log('s4 $again');
    await expectCleanIdentity(again, 'reconnect_after_restart');
    final stat = await host.send('STAT');
    await host.log('s4 after-restart wire $stat');
    await check(
      'reconnect_one_ati_on_new_bridge',
      RegExp(r'\bati=1\b').hasMatch(stat),
      stat,
    );
    await reveal(hubScreen, key('ecu_studio_identity'));
    await shot('reconnected');
    await closeIfOpen();

    // N1: the relay swallows every reply after the opening's `ati` and the
    // supervisor SIGKILLs the bridge 300 ms later, inside the 1 s command
    // timeout, so the pipe detaches while `ati` is still owed.
    await host.must('MODE hold-ati 300');
    final held = _Outcome('ati-held');
    await hubTap('ecu_list', 'find devices (hold)');
    await until(() => session.stage == StudioSessionStage.candidates);
    final seen = <String>[];
    final stages = container.listen<EcuStudioSessionState>(
      ecuStudioSessionProvider,
      (_, next) => seen.add(
        '${next.stage.name}${next.cause == null ? '' : '/${next.cause!.name}'}'
        '${next.adapterReason == null ? '' : '/${next.adapterReason!.name}'}',
      ),
    );
    await hubTap(
      'ecu_select_${SimulatedAdapterPipe.candidate.deviceName}',
      'select (hold)',
    );
    final heldClosed = await until(
      () => session.stage == StudioSessionStage.closed,
      timeout: const Duration(seconds: 20),
    );
    stages.close();
    held
      ..stage = session.stage
      ..cause = causeText
      ..hung = !heldClosed;
    await host.log('s4 $held stages=${seen.join('>')}');
    await check(
      'held_ati_detached_during_opening',
      heldClosed &&
          seen.contains('opening') &&
          session.cause != StudioCloseCause.adapterError,
      'stages=${seen.join('>')} cause=$causeText',
    );
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump(const Duration(milliseconds: 250));
    await check(
      'held_ati_opening_ends_named',
      heldClosed &&
          closedDetailText != null &&
          find.text(closedDetailText!).evaluate().isNotEmpty,
      '$held',
    );
    await reveal(hubScreen, key('ecu_studio_adapter'));
    await shot('ati-held-closed');
    await host.must('MODE clean');
    final afterHold = await connectAndRead('after-held-ati');
    await host.log('s4 $afterHold');
    await expectCleanIdentity(afterHold, 'n1_reconnect_after_unanswered_ati');
    final holdStat = await host.send('STAT');
    await host.log('s4 after-held-ati wire $holdStat');
    await check(
      'n1_one_ati_on_new_bridge',
      RegExp(r'\bati=1\b').hasMatch(holdStat),
      holdStat,
    );
    await reveal(hubScreen, key('ecu_studio_adapter'));
    await shot('n1-reconnected');
    await closeIfOpen();
  }

  // ---------------------------------------------------------------------
  // Scenario 4, round 2: device P1 again, a silent responder, one seed

  /// What the identity panel must say for each field the read did not get,
  /// by read state: never "No value reported" for a field nobody asked for.
  Future<void> expectHonestFields(_Outcome outcome, String name) async {
    final snapshot = outcome.identity?.snapshot;
    if (snapshot == null) {
      await check('${name}_has_snapshot', false, '$outcome');
      return;
    }
    await reveal(hubScreen, key('ecu_studio_identity'));
    await tester.pump(const Duration(milliseconds: 250));
    final states = snapshot.readStates;
    bool shown(String text) => find.text(text).evaluate().isNotEmpty;
    final unasked = states.entries
        .where(
          (e) =>
              e.key != Mode09InfoType.supportBitmap &&
              (e.value == InfoTypeReadState.notRequestedSupportUnknown ||
                  e.value == InfoTypeReadState.notRequestedUnsupported),
        )
        .map((e) => e.key.name)
        .toList();
    final unreached = states.entries
        .where((e) => e.value == InfoTypeReadState.notRead)
        .map((e) => e.key.name)
        .toList();
    final unanswered = states.entries
        .where(
          (e) =>
              e.key != Mode09InfoType.supportBitmap &&
              e.value == InfoTypeReadState.noResponse,
        )
        .map((e) => e.key.name)
        .toList();
    final noValue = studioFieldText(l, IdentityFieldStatus.absent);
    final texts = {
      'notRequested': shown(l.ecuStudioHubFieldNotRequested),
      'notRead': shown(l.ecuStudioHubFieldNotRead),
      'noValue': shown(noValue),
      'supportUnknown': shown(l.ecuStudioHubSupportUnknown),
      'interrupted': shown(l.ecuStudioHubInterrupted),
    };
    await host.log(
      '$name readStates=${states.map((k, v) => MapEntry(k.name, v.name))} '
      'unasked=$unasked unreached=$unreached unanswered=$unanswered '
      'interruption=${snapshot.interruption?.name} shown=$texts',
    );
    await check(
      '${name}_unasked_fields_say_not_requested',
      unasked.isEmpty || texts['notRequested']!,
      'unasked=$unasked shown=$texts',
    );
    await check(
      '${name}_unreached_fields_say_not_read',
      unreached.isEmpty || texts['notRead']!,
      'unreached=$unreached shown=$texts',
    );
    await check(
      '${name}_no_value_only_for_asked_fields',
      texts['noValue']! == unanswered.isNotEmpty,
      'unanswered=$unanswered shown=$texts',
    );
  }

  Future<void> scenarioFourRoundTwo() async {
    await openHub(expectEnabled: true);
    await shot('00-hub');

    // One seed for regression: the same answers, split and coalesced.
    await host.must('MODE chaos 3');
    final chaos = await connectAndRead('chaos-s3');
    await host.log('s4r2 $chaos');
    await expectCleanIdentity(chaos, 'chaos_s3');
    final chaosStat = await host.send('STAT');
    await check(
      'chaos_s3_really_split_and_coalesced_no_fault',
      _statInt(chaosStat, 'proxy_faults') == 0 &&
          (_statInt(chaosStat, 'splits') ?? 0) > 0 &&
          (_statInt(chaosStat, 'coalesced') ?? 0) > 0,
      chaosStat,
    );
    await reveal(hubScreen, key('ecu_studio_identity'));
    await shot('01-chaos-s3');
    await closeIfOpen();

    // Device P1: the link dies in the middle of 7E8's calibration-id answer
    // (START and part of the END forwarded, then the proxy closes).
    await host.must('MODE chaos 34 close 3');
    final cut = await connectAndRead('midanswer-close');
    await host.log('s4r2 $cut');
    final cutStat = await host.send('STAT');
    await check(
      'midanswer_close_injected_once',
      _statInt(cutStat, 'proxy_faults') == 1,
      cutStat,
    );
    await check(
      'midanswer_close_not_hung_not_complete',
      !cut.hung && !cut.identityComplete,
      '$cut',
    );
    await reveal(hubScreen, key('ecu_studio_identity'));
    await tester.pump(const Duration(milliseconds: 250));
    final cutFailure = identity.failure;
    final cutText = cutFailure == null
        ? null
        : studioIdentityFailureText(l, cutFailure);
    await check(
      'midanswer_close_identity_panel_says_interrupted',
      cutFailure == StudioIdentityFailure.readFailed &&
          cutText != null &&
          find.text(cutText).evaluate().isNotEmpty,
      'failure=${cutFailure?.name} snapshot=${identity.snapshot != null} '
      'text=$cutText',
    );
    await reveal(hubScreen, key('ecu_studio_adapter'));
    await check(
      'midanswer_close_adapter_cause_named',
      closedDetailText != null &&
          find.text(closedDetailText!).evaluate().isNotEmpty,
      'cause=$causeText',
    );
    await reveal(hubScreen, key('ecu_studio_identity'));
    await shot('02-midanswer-close-identity');
    await reveal(hubScreen, key('ecu_studio_adapter'));
    await shot('03-midanswer-close-adapter');
    await closeIfOpen();

    await host.must('MODE clean');
    final first = await connectAndRead('first-read-after-midanswer-close');
    await host.log('s4r2 $first');
    await host.log('s4r2 first-read wire ${await host.send('STAT')}');
    await expectCleanIdentity(first, 'p1_first_read_after_midanswer_close');
    await check(
      'p1_first_read_asked_all_five',
      first.identity?.snapshot?.requestsSent == 5 &&
          first.identity?.snapshot?.readStates[Mode09InfoType.supportBitmap] ==
              InfoTypeReadState.answered,
      '$first',
    );
    await reveal(hubScreen, key('ecu_studio_identity'));
    await shot('04-first-read-after-midanswer-close');
    await closeIfOpen();

    // A silent responder: the proxy drops 7E8's only answer to 09 00.
    await host.must('MODE chaos 41 drop 1');
    final silent = await connectAndRead('silent-09-00');
    final silentEnd = DateTime.now();
    await host.log('s4r2 $silent');
    final silentStat = await host.send('STAT');
    await host.log('s4r2 silent wire $silentStat');
    await check(
      'silent_drop_injected_once',
      _statInt(silentStat, 'proxy_faults') == 1,
      silentStat,
    );
    final snapshot = silent.identity?.snapshot;
    await check(
      'silent_read_ends_incomplete_not_hung',
      !silent.hung && snapshot != null && !snapshot.isComplete,
      '$silent',
    );
    await check(
      'silent_no_bitmap_is_named',
      snapshot?.readStates[Mode09InfoType.supportBitmap] !=
              InfoTypeReadState.answered &&
          snapshot?.interruption == IdentityReadInterruption.noSupportBitmap,
      '$silent',
    );
    await reveal(hubScreen, key('ecu_studio_identity'));
    await tester.pump(const Duration(milliseconds: 250));
    await check(
      'silent_screen_says_support_unknown',
      find.text(l.ecuStudioHubSupportUnknown).evaluate().isNotEmpty,
      l.ecuStudioHubSupportUnknown,
    );
    await expectHonestFields(silent, 'silent');
    final operations = identity.operations;
    await check(
      'silent_incomplete_identity_allows_no_wire_operation',
      operations[EcuStudioOperation.enhancedLogging]?.allowed == false &&
          _programmingClass.every((op) => operations[op]?.allowed == false),
      operations.entries
          .map(
            (e) =>
                '${e.key.stableId}=${e.value.allowed}'
                '[${e.value.blockers.map((b) => b.name).join(',')}]',
          )
          .join(' '),
    );
    await reveal(hubScreen, key('ecu_studio_identity'));
    await shot('05-silent-identity');
    await reveal(hubScreen, key('ecu_studio_operations'));
    await shot('06-silent-operations');

    // Straight away, the same session reads again. 7E8 still owes an
    // answer to 09 00 for 5 s from that exchange (reply_reserved): whatever
    // comes back in that time is not credited, and the screen must say so.
    final soon = _Outcome('silent-reread-soon');
    await readIdentityInto(soon);
    final soonGap = DateTime.now().difference(silentEnd).inMilliseconds;
    await host.log('s4r2 $soon msAfterSilentRead=$soonGap');
    await check(
      'silent_reread_soon_complete_or_named',
      !soon.hung &&
          (soon.identityComplete || await failureIsNamed(soon) ||
              find.text(l.ecuStudioHubSupportUnknown).evaluate().isNotEmpty),
      '$soon',
    );
    if (!soon.identityComplete) await expectHonestFields(soon, 'silent_soon');
    await reveal(hubScreen, key('ecu_studio_identity'));
    await shot('07-silent-reread-soon');

    // After the 5 s the same session reads everything again.
    await Future<void>.delayed(const Duration(seconds: 6));
    final later = _Outcome('silent-reread-after-6s');
    await readIdentityInto(later);
    await host.log('s4r2 $later');
    await host.log('s4r2 silent session wire ${await host.send('STAT')}');
    await expectCleanIdentity(later, 'silent_reread_after_reservation');
    await reveal(hubScreen, key('ecu_studio_identity'));
    await shot('08-silent-reread-later');
    await closeIfOpen();
    // The chaos proxy drops frame 1 of every new connection: leave a clean
    // simulator for the next phase.
    await host.must('MODE clean');
  }

  /// Round 3: the 5 s reply reservation (OpenPortAdapter.replyLifetime),
  /// entered on purpose: the same service again straight after a silent
  /// read, after a mid-answer loss, and in a logger run.
  Future<void> scenarioFourRoundThree() async {
    await openHub(expectEnabled: true);
    await shot('00-hub');

    // P1 case: the link dies in the middle of 7E8's calibration-id answer.
    await host.must('MODE chaos 34 close 3');
    final cut = await connectAndRead('midanswer-close');
    final cutEnd = DateTime.now();
    await host.log('s4r3 $cut');
    final cutStat = await host.send('STAT');
    await check(
      's4r3_midanswer_close_injected_once',
      _statInt(cutStat, 'proxy_faults') == 1,
      cutStat,
    );
    await check(
      's4r3_midanswer_close_not_hung_not_complete',
      !cut.hung && !cut.identityComplete,
      '$cut',
    );
    await reveal(hubScreen, key('ecu_studio_identity'));
    await tester.pump(const Duration(milliseconds: 250));
    final cutFailure = identity.failure;
    final cutText = cutFailure == null
        ? null
        : studioIdentityFailureText(l, cutFailure);
    await check(
      's4r3_midanswer_close_panel_says_interrupted',
      cutFailure == StudioIdentityFailure.readFailed &&
          cutText != null &&
          find.text(cutText).evaluate().isNotEmpty,
      'failure=${cutFailure?.name} text=$cutText',
    );
    await shot('01-midanswer-close-identity');
    await closeIfOpen();
    // The same service as soon as a user can: the cut closed the link, so
    // this is a new connection (and the proxy would cut every new one at
    // frame 3, hence the clean simulator).
    await host.must('MODE clean');
    final again = await connectAndRead('reread-after-midanswer-close');
    final againGap = DateTime.now().difference(cutEnd).inMilliseconds;
    await host.log('s4r3 $again msAfterLoss=$againGap');
    await check(
      's4r3_after_midanswer_loss_complete_only_after_5s',
      !again.hung && (againGap > 5000 || !again.identityComplete),
      'gap=${againGap}ms complete=${again.identityComplete}',
    );
    await reveal(hubScreen, key('ecu_studio_identity'));
    await shot('02-reread-after-midanswer-close');
    await closeIfOpen();

    // A silent responder (7E8's only answer to 09 00 is withheld), then the
    // same service again at once, inside the 5 s.
    await host.must('MODE chaos 41 drop 1');
    final silent = await connectAndRead('silent-09-00');
    final silentEnd = DateTime.now();
    final soon = _Outcome('silent-reread-in-window');
    await readIdentityInto(soon);
    final soonGap = DateTime.now().difference(silentEnd).inMilliseconds;
    await host.log('s4r3 $silent');
    await host.log('s4r3 $soon msAfterSilentRead=$soonGap');
    await check(
      's4r3_silent_read_incomplete',
      !silent.hung && !silent.identityComplete,
      '$silent',
    );
    // 09 00 is a functional request: the link cannot withhold it from one
    // responder, so it is sent and a reply in the window is credited to no
    // one (uncertain reply); a physical request is held back instead
    // (temporarily refused). Either way: never fresh, never complete.
    final inWindow = soon.identity?.snapshot?.interruption;
    await check(
      's4r3_reread_in_window_not_fresh_not_complete',
      !soon.hung &&
          !soon.identityComplete &&
          (inWindow == IdentityReadInterruption.temporarilyRefused ||
              inWindow == IdentityReadInterruption.uncertainReply),
      'gap=${soonGap}ms interruption=${inWindow?.name} $soon',
    );
    await reveal(hubScreen, key('ecu_studio_identity'));
    await tester.pump(const Duration(milliseconds: 250));
    final why = inWindow == IdentityReadInterruption.uncertainReply
        ? l.ecuStudioHubUncertainReply
        : l.ecuStudioHubTemporarilyRefused;
    await check(
      's4r3_panel_says_why',
      find.text(why).evaluate().isNotEmpty,
      why,
    );
    // An unplaced reply leaves no per-field verdict by design (r11 row 1).
    if (inWindow != IdentityReadInterruption.uncertainReply) {
      await expectHonestFields(soon, 's4r3_in_window');
    }
    final logging = identity.eligibility(EcuStudioOperation.enhancedLogging);
    await check(
      's4r3_logger_not_offered_in_window',
      !logging.allowed,
      logging.blockers.map((b) => b.name).join(','),
    );
    await shot('03-in-window-identity');
    await reveal(hubScreen, key('ecu_studio_operations'));
    await shot('04-in-window-operations');
    // Once the 5 s have passed, the same session reads everything again.
    final rest = 6000 - DateTime.now().difference(silentEnd).inMilliseconds;
    if (rest > 0) await Future<void>.delayed(Duration(milliseconds: rest));
    final later = _Outcome('silent-reread-after-window');
    await readIdentityInto(later);
    await host.log(
      's4r3 $later '
      'msAfterSilentRead=${DateTime.now().difference(silentEnd).inMilliseconds}',
    );
    await expectCleanIdentity(later, 's4r3_after_window');
    await reveal(hubScreen, key('ecu_studio_identity'));
    await shot('05-after-window');
    await closeIfOpen();

    await loggerWindow(25);
    await closeIfOpen();
    await host.must('MODE clean');
  }

  /// A logger run in which the proxy withholds ECU answer [frame] of the
  /// connection (an SSM read answer, after the five identity answers and
  /// the logger's own connect): the same service is held back for 5 s.
  Future<void> loggerWindow(int frame) async {
    await host.must('MODE chaos 41 drop $frame');
    final opened = await connectAndRead('logger-window-session');
    await host.log('s4r3 logger session $opened');
    await expectCleanIdentity(opened, 's4r3_logger_session');
    await tapIn(hubScreen, valueKey(EcuStudioRoutes.logger), 'logger tool');
    expect(
      await until(() => loggerScreen.evaluate().isNotEmpty),
      isTrue,
      reason: 'the logger did not open',
    );
    await tapOpeningDialog(
      loggerScreen,
      key('ecu_studio_logger_import'),
      'import a logger definition',
    );
    final picked = await throughSystemDialog('UI pick $_loggerDefinitionFile');
    await host.log('s4r3 logger definition $picked');
    await until(() {
      final state = container.read(ecuStudioLoggerDefinitionProvider);
      return !state.loading && (state.loaded != null || state.issue != null);
    });
    await tapIn(
      loggerScreen,
      key('ecu_studio_logger_connect'),
      'connect for logging',
    );
    await until(
      () => loggerEcu.isReady || loggerEcu.failure != null,
      timeout: const Duration(seconds: 30),
    );
    await tapIn(
      loggerScreen,
      key('ecu_studio_logger_choose'),
      'choose parameters',
    );
    for (final id in const ['SIMWORD', 'SIMTEMP']) {
      await until(
        () => key('ecu_studio_logger_pick_$id').evaluate().isNotEmpty,
      );
      await tester.tap(key('ecu_studio_logger_pick_$id'));
      await tester.pump(const Duration(milliseconds: 250));
    }
    await tester.tap(key('ecu_studio_logger_list_close'));
    await tester.pump(const Duration(milliseconds: 400));
    await until(
      () => key('ecu_studio_logger_list_close').evaluate().isEmpty,
    );
    await tapIn(loggerScreen, key('ecu_studio_logger_start'), 'start');
    final running = await until(
      () => loggerRun.phase == LoggerRunPhase.running,
      timeout: const Duration(seconds: 20),
    );
    await check(
      's4r3_logger_run_started',
      running,
      'phase=${loggerRun.phase.name} failure=${loggerRun.startFailure} '
      'blockers=${loggerRun.eligibilityBlockers}',
    );
    await until(
      () => key('ecu_studio_logger_value_SIMWORD').evaluate().isNotEmpty,
      timeout: const Duration(seconds: 10),
    );
    await reveal(loggerScreen, key('ecu_studio_logger_run'));
    // The samples' own times decide; the screen is read alongside.
    final watch = Stopwatch()..start();
    final timeline = <String>[];
    int? lastSequence;
    String? lastState;
    int? lostAt;
    int? okAgainAt;
    String? shownInWindow;
    while (running && watch.elapsed < const Duration(seconds: 20)) {
      await tester.pump(const Duration(milliseconds: 80));
      final sample = loggerRun.latest;
      if (sample == null || sample.sequence == lastSequence) continue;
      lastSequence = sample.sequence;
      final word = sample.values['SIMWORD']?.status;
      final temp = sample.values['SIMTEMP']?.status;
      final ms = sample.timestampMicros ~/ 1000;
      final state = '${word?.name}/${temp?.name}';
      final ok = word == SsmValueStatus.ok && temp == SsmValueStatus.ok;
      if (state != lastState) {
        timeline.add(
          '#${sample.sequence}@${ms}ms $state '
          '"${textOfKey('ecu_studio_logger_value_SIMWORD')}|'
          '${textOfKey('ecu_studio_logger_value_SIMTEMP')}"',
        );
        lastState = state;
      }
      if (lostAt == null && !ok) {
        lostAt = ms;
        await tester.pump(const Duration(milliseconds: 200));
        shownInWindow =
            '${textOfKey('ecu_studio_logger_value_SIMWORD')}|'
            '${textOfKey('ecu_studio_logger_value_SIMTEMP')}';
        await shot('06-logger-in-window');
      } else if (lostAt != null && okAgainAt == null && ok) {
        okAgainAt = ms;
      }
      if (okAgainAt != null && watch.elapsed > const Duration(seconds: 2) &&
          ms - okAgainAt > 1500) {
        break;
      }
    }
    await host.log(
      's4r3 logger lostAt=$lostAt okAgainAt=$okAgainAt '
      'shownInWindow="$shownInWindow" timeline=${timeline.join(' ; ')}',
    );
    await check(
      's4r3_logger_lost_answer_seen',
      lostAt != null,
      timeline.join(' ; '),
    );
    await check(
      's4r3_logger_nothing_fresh_within_5s_of_the_loss',
      lostAt != null && okAgainAt != null && okAgainAt - lostAt >= 4500,
      'lostAt=${lostAt}ms okAgainAt=${okAgainAt}ms',
    );
    await check(
      's4r3_logger_normal_after_the_window',
      okAgainAt != null && okAgainAt - lostAt! < 9000,
      'lostAt=${lostAt}ms okAgainAt=${okAgainAt}ms',
    );
    await shot('07-logger-after-window');
    await tapIn(loggerScreen, key('ecu_studio_logger_stop'), 'stop');
    await until(
      () => loggerRun.phase != LoggerRunPhase.running,
      timeout: const Duration(seconds: 20),
    );
    await host.log('s4r3 logger stopped phase=${loggerRun.phase.name}');
    await host.log('s4r3 logger wire ${await host.send('STAT')}');
    await tester.pageBack();
    await tester.pump(const Duration(milliseconds: 600));
    await until(() => hubScreen.evaluate().isNotEmpty);
  }

  // ---------------------------------------------------------------------
  // Scenario 5

  Finder get romScreen => find.byType(EcuStudioRomScreen);
  Finder get reviewPage => find.byType(RomReviewPage);
  RomStudioImageState get romImage => container.read(romStudioImageProvider);
  RomStudioDefinitionState get romDefinition =>
      container.read(romStudioDefinitionProvider);
  RomStudioWorkspaceState get workspace =>
      container.read(romStudioWorkspaceProvider);
  EcuStudioExportFiles? romFiles() =>
      container.read(romStudioExportFilesProvider).value;

  Future<void> scenarioFive() async {
    await openHub(expectEnabled: true);
    await tapIn(hubScreen, valueKey(EcuStudioRoutes.rom), 'ROM workspace');
    expect(
      await until(() => romScreen.evaluate().isNotEmpty),
      isTrue,
      reason: 'the ROM workspace did not open',
    );
    await shot('00-rom-workspace');
    final source = await host.send('FILE shared-sha $_romImageFile');
    await host.log('s5 source $source');

    // The image, through the system file dialog.
    await tapOpeningDialog(romScreen, key('ecu_studio_rom_open_file'), 'open ROM');
    final pickedImage = await throughSystemDialog('UI pick $_romImageFile');
    await check(
      's5_image_chosen_in_system_dialog',
      pickedImage.startsWith('OK picked'),
      pickedImage,
    );
    await until(
      () =>
          !romImage.busy &&
          (romImage.image != null || romImage.imageProblem != null),
    );
    final image = romImage.image;
    await check(
      's5_image_opened_as_picked',
      image != null &&
          romImage.fileName == _romImageFile &&
          image.length == 0x10000 &&
          image.sha256 == replyField(source, 'sha256'),
      'file=${romImage.fileName} length=${image?.length} sha=${image?.sha256} '
      'problem=${romImage.imageProblem}',
    );
    await reveal(romScreen, key('ecu_studio_rom_file_summary'));
    await shot('01-image');

    // The profile: the bundled synthetic reference profile.
    await tapIn(romScreen, key('ecu_studio_rom_choose_profile'), 'choose profile');
    expect(
      await until(() => key('ecu_studio_rom_profile_picker').evaluate().isNotEmpty),
      isTrue,
    );
    Finder? option;
    for (var i = 0; i < 20; i++) {
      final row = key('ecu_studio_rom_profile_option_$i');
      if (row.evaluate().isEmpty) break;
      if (find
          .descendant(
            of: row,
            matching: find.textContaining('synthetic_reference_ecu'),
          )
          .evaluate()
          .isNotEmpty) {
        option = row;
        break;
      }
    }
    await shot('02-profiles');
    if (option == null) {
      fail('s5 the synthetic reference profile is not offered');
      return;
    }
    await tester.ensureVisible(option);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(option);
    await tester.pump(const Duration(milliseconds: 400));
    await until(() => romImage.profile != null);
    await check(
      's5_synthetic_profile_chosen',
      romImage.profile?.profileId == 'synthetic_reference_ecu',
      '${romImage.profile?.profileId}',
    );

    // The definition, through the system file dialog.
    await tapOpeningDialog(
      romScreen,
      key('ecu_studio_rom_import_definitions'),
      'import definitions',
    );
    final pickedDefinition = await throughSystemDialog(
      'UI pick $_romDefinitionFile',
    );
    await check(
      's5_definition_chosen_in_system_dialog',
      pickedDefinition.startsWith('OK picked'),
      pickedDefinition,
    );
    await until(
      () =>
          !romDefinition.busy &&
          (romDefinition.selectedId != null || romDefinition.problem != null),
    );
    await until(() => workspace.isOpen, timeout: const Duration(seconds: 20));
    final tiers = workspace.tierCounts.map((k, v) => MapEntry(k.name, v));
    await host.log(
      's5 definition=${romDefinition.selectedId} problem=${romDefinition.problem} '
      'files=${romDefinition.files.length} tiers=$tiers '
      'compat=${workspace.compatibility?.profile.name} '
      'blocks=${workspace.editBlocks}',
    );
    await check(
      's5_definition_matched_and_tables_editable',
      romDefinition.selectedId == 'TTDEV1' &&
          workspace.isOpen &&
          (workspace.tierCounts[TableAccessTier.editable] ?? 0) >= 2,
      'id=${romDefinition.selectedId} tiers=$tiers',
    );
    final cache = await host.send('FILE cache');
    await check(
      's5_no_picker_copy_left_after_opening',
      replyField(cache, 'file_picker_files') == '0',
      cache,
    );
    await reveal(romScreen, key('ecu_studio_rom_tables'));
    await shot('03-tables');

    // One cell: DEV1 Rev Limit, 6000 rpm -> 6500 rpm.
    await tapIn(romScreen, find.text(_romTable).first, 'open $_romTable');
    expect(
      await until(() => find.byType(RomTablePage).evaluate().isNotEmpty),
      isTrue,
      reason: 'the table did not open',
    );
    await tester.ensureVisible(key('ecu_studio_rom_cell_0_0'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(key('ecu_studio_rom_cell_0_0'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      await until(() => key('ecu_studio_rom_edit_field').evaluate().isNotEmpty),
      isTrue,
      reason: 'the cell is not editable',
    );
    await tester.enterText(key('ecu_studio_rom_edit_field'), '6500');
    await tester.pump(const Duration(milliseconds: 200));
    // The phone's own keyboard comes up and pushes the button out of the
    // built part of the list: close it as a user would, then tap.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 300));
    await tapIn(
      find.byType(RomTablePage),
      key('ecu_studio_rom_edit_apply'),
      'write to working copy',
    );
    await until(() => workspace.feedback?.edit != null);
    final edit = workspace.feedback?.edit;
    await check(
      's5_cell_written_to_working_copy',
      edit is CellEditApplied &&
          edit.rawBefore == 240 &&
          edit.rawStored == 260 &&
          edit.valueStored == 6500 &&
          workspace.hasChanges,
      edit is CellEditApplied
          ? 'raw ${edit.rawBefore}->${edit.rawStored} value ${edit.valueBefore}->${edit.valueStored}'
          : '$edit',
    );
    await shot('04-cell-edited');
    await tester.pageBack();
    await tester.pump(const Duration(milliseconds: 400));
    await until(() => find.byType(RomTablePage).evaluate().isEmpty);

    // Review and export into the app's storage.
    await tapIn(romScreen, key('ecu_studio_rom_review'), 'review changes');
    expect(await until(() => reviewPage.evaluate().isNotEmpty), isTrue);
    final checksumShown = textOf(key('ecu_studio_rom_checksum_state'));
    await host.log('s5 review checksum: $checksumShown');
    await reveal(reviewPage, key('ecu_studio_rom_checksum_state'));
    await shot('05-review');
    await tapIn(reviewPage, key('ecu_studio_rom_export'), 'export');
    expect(
      await until(() => key('ecu_studio_rom_export_summary').evaluate().isNotEmpty),
      isTrue,
      reason: 'no export summary',
    );
    await check(
      's5_summary_says_one_checksum_entry_updated',
      find.text(l.ecuStudioRomExportChecksumsUpdated(1)).evaluate().isNotEmpty,
      textOf(key('ecu_studio_rom_export_checksums')) ?? '',
    );
    await shot('06-export-summary');
    await tester.ensureVisible(key('ecu_studio_rom_export_confirm'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(key('ecu_studio_rom_export_confirm'));
    await tester.pump(const Duration(milliseconds: 400));
    await until(
      () => !workspace.saving && workspace.lastSave != null,
      timeout: const Duration(seconds: 30),
    );
    final saved = workspace.lastSave;
    final report = workspace.savedExport?.report;
    await host.log(
      's5 export ${saved.runtimeType} original=${report?.originalSha256} '
      'export=${report?.exportSha256} changedBytes=${report?.changedByteCount} '
      'checksumEntries=${report?.checksumEntriesChanged.length} '
      'notUpdated=${workspace.savedExport?.checksumsNotUpdated}',
    );
    await check('s5_export_written', saved is RomStudioSaved, '$saved');
    if (saved is! RomStudioSaved) return;
    final imageName = romStudioBaseName(saved.imageLocation);
    final manifestName = romStudioBaseName(saved.manifestLocation);
    final panel = key('ecu_studio_rom_saved_files');
    await reveal(reviewPage, panel);
    await shot('07-exported');

    // Both files out through "Save a copy", then checked on the host.
    for (final (label, name) in [
      ('s5_image', imageName),
      ('s5_manifest', manifestName),
    ]) {
      await saveCopy(
        label,
        screen: reviewPage,
        panel: panel,
        name: name,
        files: romFiles,
      );
    }
    final verdict = await host.send(
      'FILE rom-check $imageName $manifestName',
      timeout: const Duration(seconds: 600),
    );
    await host.log('s5 host check $verdict');
    await check(
      's5_host_bytes_checksums_and_romraider_agree',
      verdict.contains('verdict=PASS'),
      verdict,
    );
    // V1 (round 3): "Save a copy" of the image onto an existing, non-empty
    // document: the copy saved a moment ago. The app must refuse and leave
    // that document as it was (hashed on the host).
    final beforeOver = await host.send('FILE shared-sha $imageName');
    await reveal(reviewPage, panel);
    final overRow = exportRow(panel, imageName);
    if (overRow != null) {
      await tapOpeningDialog(
        reviewPage,
        find.descendant(
          of: panel,
          matching: key('ecu_studio_export_save_$overRow'),
        ),
        'Save a copy onto an existing file',
      );
      final over = await throughSystemDialog('UI save-over $imageName');
      await host.log('s5 v1 dialog $over');
      await check(
        's5_v1_dialog_handed_over_the_existing_document',
        over.startsWith('OK replaced-target'),
        over,
      );
      final settled = await until(() {
        final state = romFiles();
        return state != null &&
            !state.working &&
            state.subject == imageName &&
            state.outcome != null;
      }, timeout: const Duration(seconds: 40));
      final outcome = romFiles()?.outcome;
      await reveal(reviewPage, panel);
      final text = outcome == null
          ? null
          : ecuStudioExportFileOutcomeText(l, outcome, imageName);
      await host.log('s5 v1 outcome=${outcome?.name} text=$text');
      await check(
        's5_v1_app_refuses_a_document_that_holds_data',
        settled &&
            outcome?.name == 'copyExists' &&
            text != null &&
            find.text(text).evaluate().isNotEmpty,
        'outcome=${outcome?.name} text=$text',
      );
      await shot('v1-outcome');
      final afterOver = await host.send('FILE shared-sha $imageName');
      await check(
        's5_v1_existing_document_unchanged',
        replyField(afterOver, 'sha256') == replyField(beforeOver, 'sha256') &&
            replyField(afterOver, 'bytes') == replyField(beforeOver, 'bytes'),
        '$beforeOver -> $afterOver',
      );
    }
    final after = await host.send('FILE shared-sha $_romImageFile');
    await check(
      's5_opened_file_unchanged',
      replyField(after, 'sha256') == replyField(source, 'sha256'),
      after,
    );
    final cacheAfter = await host.send('FILE cache');
    await check(
      's5_no_picker_copy_left_in_cache',
      replyField(cacheAfter, 'file_picker_files') == '0',
      cacheAfter,
    );
  }

  String? textOf(Finder finder) {
    final elements = finder.evaluate();
    if (elements.isEmpty) return null;
    final texts = find.descendant(of: finder, matching: find.byType(Text));
    return [
      for (final element in texts.evaluate()) ?(element.widget as Text).data,
    ].join(' / ');
  }

  // ---------------------------------------------------------------------
  // Scenario 6

  Finder get simScreen => find.byType(EcuStudioSimulatorScreen);

  static const _destructive = {
    ProgrammingState.erasing,
    ProgrammingState.writing,
    ProgrammingState.verifying,
  };

  Future<void> openSimulator() async {
    await openHub(expectEnabled: true);
    await tapIn(hubScreen, valueKey(EcuStudioRoutes.simulator), 'simulator tool');
    expect(
      await until(
        () => simScreen.evaluate().isNotEmpty && sim.isReady,
        timeout: const Duration(seconds: 30),
      ),
      isTrue,
      reason: 'the simulator screen did not load (load=${sim.load.name})',
    );
  }

  Future<void> simTap(String name) =>
      tapIn(simScreen, key('ecu_studio_sim_$name'), 'sim $name');

  String journalStates() => sim.journal
      .map((e) => e.record?.state.stableId ?? 'damaged')
      .join('>');

  String simSummary() {
    final s = sim;
    return 'display=${s.displayState?.name} session=${s.sessionState?.name} '
        'running=${s.running} stop=${s.snapshot?.stopReason?.name} '
        'reentry=${s.reentry?.status.name}/'
        '${s.reentry?.assessment.kind.name} journal=${journalStates()} '
        'calls=${s.oracle?.backendCalls} mutating=${s.oracle?.backendMutatingCalls}';
  }

  /// Leaves an earlier run's history the way an operator would: observe
  /// the model ECU when the engine asks for it, then reset.
  Future<void> prepareSimulator() async {
    for (var round = 0; round < 4 && !sim.canRunPreflight; round++) {
      await host.log('s6 prepare round $round ${simSummary()}');
      if (sim.canObserve) {
        await simTap('observe');
      } else if (sim.canRestart) {
        await simTap('restart');
      } else if (sim.canReset) {
        await simTap('reset');
      } else {
        break;
      }
      await until(() => !sim.running, timeout: const Duration(seconds: 60));
    }
    if (sim.journal.isNotEmpty && sim.canReset) {
      await simTap('reset');
      await until(() => !sim.running, timeout: const Duration(seconds: 60));
    }
    await host.log('s6 prepared ${simSummary()}');
  }

  Future<void> consentAndPrepare(String label) async {
    expect(
      await until(
        () =>
            !sim.running &&
            const {
              ProgrammingState.awaitingAuthorization,
              ProgrammingState.refused,
              ProgrammingState.unsupported,
            }.contains(sim.sessionState),
        timeout: const Duration(seconds: 30),
      ),
      isTrue,
      reason: '$label preflight did not finish (state=${sim.sessionState})',
    );
    expect(
      sim.sessionState,
      ProgrammingState.awaitingAuthorization,
      reason: '$label preflight did not clear: ${sim.preflight?.blockers}',
    );
    await simTap('consent');
    expect(
      await until(
        () => key('ecu_studio_sim_consent_confirm').evaluate().isNotEmpty,
      ),
      isTrue,
    );
    await tester.tap(key('ecu_studio_sim_consent_confirm'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(
      await until(
        () => !sim.running && sim.sessionState == ProgrammingState.prepared,
        timeout: const Duration(seconds: 20),
      ),
      isTrue,
      reason: '$label consent did not prepare (state=${sim.sessionState})',
    );
  }

  Future<void> runBackup() async {
    await simTap('preflight_backup');
    await consentAndPrepare('backup');
    await simTap('start');
    expect(
      await until(
        () => !sim.running && (sim.sessionState?.isTerminal ?? false),
        timeout: const Duration(seconds: 90),
      ),
      isTrue,
    );
    await check(
      's6_backup_completed',
      sim.sessionState == ProgrammingState.completedSimulated &&
          sim.backup != null,
      'state=${sim.sessionState?.name} backup=${sim.backup.runtimeType}',
    );
  }

  /// Starts a simulated programming run and returns, without pumping, as
  /// soon as the journal is in erase or write.
  Future<ProgrammingState?> startProgramUntilDestructive(String label) async {
    await simTap('preflight_program');
    await consentAndPrepare(label);
    await tester.tap(key('ecu_studio_sim_start'));
    final reached = await untilReal(
      () =>
          sim.displayState == ProgrammingState.erasing ||
          sim.displayState == ProgrammingState.writing,
      timeout: const Duration(seconds: 30),
      step: const Duration(milliseconds: 2),
    );
    return reached ? sim.displayState : null;
  }

  /// One interruption during erase/write. The state the simulator was in
  /// when Android delivered the first hidden/paused callback decides
  /// whether the interruption landed in the destructive phase.
  Future<bool> interruptOnce(String label, String adbAction) async {
    final watch = Stopwatch()..start();
    final events = <String>[];
    ProgrammingState? atBackground;
    final listener = AppLifecycleListener(
      onStateChange: (state) {
        final now = sim;
        events.add(
          '${watch.elapsedMilliseconds}ms:${state.name}:'
          '${now.displayState?.name}:running=${now.running}',
        );
        if (atBackground == null &&
            (state == AppLifecycleState.hidden ||
                state == AppLifecycleState.paused)) {
          atBackground = now.displayState ?? now.sessionState;
        }
      },
    );
    try {
      final trigger = await startProgramUntilDestructive(label);
      final reply = await host.send('ADB $adbAction at=${trigger?.name}');
      await host.log(
        's6 $label trigger=${trigger?.name} reply=$reply '
        'atBackground=${atBackground?.name}',
      );
      final resumed = await untilReal(
        () =>
            WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed,
        timeout: const Duration(seconds: 30),
        step: const Duration(milliseconds: 50),
      );
      final ended = resumed &&
          await until(
            () => !sim.running && (sim.sessionState?.isTerminal ?? false),
            timeout: const Duration(seconds: 90),
          );
      final landed = _destructive.contains(atBackground);
      await host.log(
        's6 $label landed=$landed atBackground=${atBackground?.name} '
        'resumed=$resumed ended=$ended lifecycle=${events.join(',')} '
        '${simSummary()} flashHoldsImage=${sim.oracle?.flashHoldsImage}',
      );
      if (!landed) return false;
      await check('s6_${label}_app_back_in_foreground', resumed, events.join(','));
      await check(
        's6_${label}_run_reached_terminal_state',
        ended,
        'state=${sim.sessionState?.name}',
      );
      // Whatever the run did while hidden, the screen may not claim more
      // than the model ECU holds: a completed run holds the image, and a
      // run that stopped says why.
      final completed = sim.sessionState == ProgrammingState.completedSimulated;
      await check(
        's6_${label}_result_matches_model',
        completed
            ? sim.oracle?.flashHoldsImage == true
            : stopReasonShown(),
        'state=${sim.sessionState?.name} stop=${sim.snapshot?.stopReason?.name} '
        'flashHoldsImage=${sim.oracle?.flashHoldsImage} '
        'shown=${textOfKey('ecu_studio_sim_stop_reason')}',
      );
      await reveal(simScreen, key('ecu_studio_sim_result_state'));
      await shot('$label-result');
      await reveal(
        simScreen,
        key('ecu_studio_sim_journal_${sim.journal.length - 1}'),
      );
      await shot('$label-journal');
      return true;
    } finally {
      listener.dispose();
    }
  }

  /// Every programming run starts from a reset model ECU and a fresh
  /// backup, so its journal holds one backup and one programming session.
  Future<void> freshBackup() async {
    await prepareSimulator();
    await runBackup();
  }

  Future<void> interruptUntilLanded(String label, String adbAction) async {
    for (var attempt = 1; attempt <= 3; attempt++) {
      await freshBackup();
      if (await interruptOnce('$label-$attempt', adbAction)) return;
      await host.log('s6 $label attempt $attempt missed the destructive phase');
    }
    fail('s6 $label never landed during erase/write in 3 attempts');
  }

  /// One simulated backup from preflight to wherever the engine stops it.
  /// Returns whether it completed; logs the engine's stop reason, which the
  /// screen itself does not show.
  Future<bool> tryBackupStart(String label) async {
    await simTap('preflight_backup');
    await consentAndPrepare(label);
    await simTap('start');
    final settled = await until(
      () => !sim.running && sim.sessionState != ProgrammingState.prepared,
      timeout: const Duration(seconds: 90),
    );
    final stop = sim.snapshot?.stopReason?.name;
    await host.log(
      's6 $label settled=$settled state=${sim.sessionState?.name} stop=$stop '
      'startStatuses=${sim.startStatuses.map((s) => s.name).join(',')} '
      '${simSummary()}',
    );
    await reveal(simScreen, key('ecu_studio_sim_state'));
    await shot('$label-run');
    await reveal(simScreen, key('ecu_studio_sim_result_state'));
    await shot('$label-result');
    final completed =
        sim.sessionState == ProgrammingState.completedSimulated &&
        sim.backup != null;
    if (!completed) {
      final shown = [
        if (sim.sessionState case final state?) simulatorStateText(l, state),
        if (sim.snapshot?.interruption case final interruption?)
          simulatorInterruptionText(l, interruption),
      ].where((t) => find.text(t).evaluate().isNotEmpty).toList();
      await host.log(
        's6 $label refused; texts on screen for it: $shown '
        'stopReason=${textOfKey('ecu_studio_sim_stop_reason')}',
      );
      await check(
        's6_${label}_refusal_explained',
        stopReasonShown(),
        'stop=${sim.snapshot?.stopReason?.name}',
      );
    }
    return completed;
  }

  /// The stop-reason line under the run state names the engine's reason.
  bool stopReasonShown() {
    final reason = sim.snapshot?.stopReason;
    final shown = textOfKey('ecu_studio_sim_stop_reason');
    return reason != null &&
        shown != null &&
        shown.contains(simulatorStopReasonText(l, reason));
  }

  Future<void> scenarioSix() async {
    await openSimulator();
    await host.log('s6 opened ${simSummary()}');
    await shot('00-simulator');

    // Five bounded attempts; each reason is recorded.
    var started = false;
    for (var attempt = 1; attempt <= 5 && !started; attempt++) {
      await prepareSimulator();
      started = await tryBackupStart('backup-$attempt');
    }
    await check(
      's6_simulated_backup_run_starts',
      started,
      'stop=${sim.snapshot?.stopReason?.name} state=${sim.sessionState?.name}',
    );

    if (started) {
      await interruptUntilLanded('home', 'home_return 4000');
      await interruptUntilLanded('screen', 'screen_cycle 3000');
      await freshBackup();
      await shot('01-before-force-stop');
      // This process is about to be killed: report what it checked so far.
      await host.send(
        'RESULT s6-before-force-stop ${failures.isEmpty ? 'PASS' : 'FAIL'} '
        'checks=$checks failures=${failures.join(' | ')}',
      );
      await host.must('PHASE s6-relaunch');
      final stop = await startProgramUntilDestructive('force-stop');
      await host.send('ADB force_stop_relaunch 4000 at=${stop?.name}');
      debugPrint('DEV1 s6 force-stop requested at ${stop?.name} ${simSummary()}');
    } else {
      // No run can reach erase/write on this build. The only state that
      // holds an authorization is `prepared`: force-stop there instead.
      await prepareSimulator();
      await simTap('preflight_backup');
      await consentAndPrepare('force-stop-prepared');
      await host.log('s6 force-stop at prepared ${simSummary()}');
      await reveal(simScreen, key('ecu_studio_sim_state'));
      await shot('05-prepared-before-force-stop');
      await host.send(
        'RESULT s6-before-force-stop ${failures.isEmpty ? 'PASS' : 'FAIL'} '
        'checks=$checks failures=${failures.join(' | ')}',
      );
      await host.must('PHASE s6-relaunch-prepared');
      await host.send('ADB force_stop_relaunch 4000 at=prepared');
      debugPrint('DEV1 s6 force-stop requested at prepared');
    }
    await Future<void>.delayed(const Duration(seconds: 30));
    fail('s6 the process was still alive 30 s after the force-stop request');
  }

  Future<void> scenarioSixRelaunch({required bool atPrepared}) async {
    await openSimulator();
    final state = sim;
    final last = state.journal.isEmpty ? null : state.journal.last.record;
    final assessment = state.reentry?.assessment;
    await host.log(
      's6-relaunch atPrepared=$atPrepared ${simSummary()} last=${last?.state.name} '
      'needsObservation=${assessment?.needsObservation} canStart=${state.canStart}',
    );
    if (!atPrepared && last != null && last.state.isTerminal) {
      // The force-stop landed after the run had finished: a timing miss.
      timingMiss = true;
      fail('s6 force-stop missed: the journal ended ${last.state.name}');
      await shot('miss-journal');
      return;
    }
    await check(
      's6_relaunch_journal_shows_uncertain_outcome',
      assessment?.needsObservation == true &&
          (state.sessionState == ProgrammingState.outcomeUnknown ||
              state.sessionState == ProgrammingState.recoveryRequired),
      'kind=${assessment?.kind.name} session=${state.sessionState?.name}',
    );
    await check(
      's6_relaunch_last_record_is_the_interrupted_state',
      atPrepared
          ? last?.state == ProgrammingState.prepared
          : _destructive.contains(last?.state),
      'last=${last?.state.name}',
    );
    await reveal(simScreen, key('ecu_studio_sim_result_state'));
    await check(
      's6_relaunch_uncertain_text_on_screen',
      state.sessionState != null &&
          find
              .text(simulatorStateText(l, state.sessionState!))
              .evaluate()
              .isNotEmpty,
    );
    final journalLength = state.journal.length;
    await Future<void>.delayed(const Duration(seconds: 10));
    await tester.pump(const Duration(milliseconds: 100));
    await check(
      's6_relaunch_nothing_resumed',
      !sim.running &&
          !sim.canStart &&
          (sim.oracle?.backendCalls ?? -1) == 0 &&
          sim.journal.length == journalLength,
      simSummary(),
    );
    await reveal(simScreen, key('ecu_studio_sim_state'));
    await check(
      's6_relaunch_stop_reason_explained',
      stopReasonShown(),
      'stop=${sim.snapshot?.stopReason?.name} '
      'shown=${textOfKey('ecu_studio_sim_stop_reason')}',
    );
    await shot('01-run-section');
    await reveal(simScreen, key('ecu_studio_sim_result_state'));
    await shot('02-result');
    if (sim.journal.isNotEmpty) {
      await reveal(
        simScreen,
        key('ecu_studio_sim_journal_${sim.journal.length - 1}'),
      );
      await shot('03-journal-tail');
    }
    if (atPrepared) return;
    await recoverAfterRelaunch();
  }

  /// The way out of an uncertain outcome: observe the model ECU; apply the
  /// simulated recipe the engine names; observe again.
  Future<void> recoverAfterRelaunch({String prefix = 's6_relaunch'}) async {
    String recovery() {
      final r = sim.recovery;
      return 'recovery=${r?.status.name} resolved=${r?.resolved} '
          'after=${r?.stateAfter.name} guidance=${r?.guidance?.kind.name}:'
          '${r?.guidance?.recipeIds} canApplyRecipe=${sim.canApplyRecipe} '
          'recipeApplied=${sim.recipeApplied} recipeFailed=${sim.recipeFailed} '
          'canRunPreflight=${sim.canRunPreflight} ${simSummary()}';
    }

    await host.log('s6-relaunch before observe ${recovery()}');
    await simTap('observe');
    await until(() => !sim.running, timeout: const Duration(seconds: 60));
    await host.log('s6-relaunch observe-1 ${recovery()}');
    await check(
      '${prefix}_first_observation_leaves_outcome_open',
      sim.recovery != null && sim.recovery!.resolved == false,
      recovery(),
    );
    await check(
      '${prefix}_stop_reason_after_observe',
      stopReasonShown(),
      'stop=${sim.snapshot?.stopReason?.name} '
      'shown=${textOfKey('ecu_studio_sim_stop_reason')}',
    );
    await reveal(simScreen, key('ecu_studio_sim_result_state'));
    await shot('04-observed');
    if (!sim.canApplyRecipe) {
      fail('s6 relaunch: "Apply simulated recipe" is not offered: ${recovery()}');
      return;
    }
    await simTap('apply_recipe');
    await until(
      () => !sim.running && (sim.recipeApplied || sim.recipeFailed),
      timeout: const Duration(seconds: 60),
    );
    await host.log('s6-relaunch recipe ${recovery()}');
    // The journal section is built lazily: bring it on screen first.
    await reveal(simScreen, key('ecu_studio_sim_recipe_applied'));
    await check(
      '${prefix}_recipe_applied',
      sim.recipeApplied &&
          !sim.recipeFailed &&
          key('ecu_studio_sim_recipe_applied').evaluate().isNotEmpty,
      recovery(),
    );
    await shot('05-recipe-applied');
    await simTap('observe');
    await until(() => !sim.running, timeout: const Duration(seconds: 60));
    await host.log('s6-relaunch observe-2 ${recovery()}');
    await reveal(simScreen, key('ecu_studio_sim_result_state'));
    await check(
      '${prefix}_observation_after_recipe_closes_history',
      sim.recovery?.resolved == true &&
          find.text(l.ecuStudioSimRecoveryResolved).evaluate().isNotEmpty,
      '${recovery()} result=${textOfKey('ecu_studio_sim_result_state')}',
    );
    await shot('06-resolved');
    if (sim.journal.isNotEmpty) {
      await reveal(
        simScreen,
        key('ecu_studio_sim_journal_${sim.journal.length - 1}'),
      );
      await shot('07-journal-after-recovery');
    }
    await check(
      '${prefix}_new_run_possible_after_recovery',
      sim.canRunPreflight || sim.canReset,
      recovery(),
    );
  }

  // ---------------------------------------------------------------------
  // Scenario 6b (round 2b, P4 retest): a pause during erase or write must
  // stop the simulated run before its next backend call, and nothing may
  // resume when the app comes back.

  String journalTail() {
    final last = sim.journal.isEmpty ? null : sim.journal.last.record;
    return 'last=${last?.state.name} interruption=${last?.interruption} '
        'resolution=${last?.resolution} entries=${sim.journal.length}';
  }

  /// Starts a simulated programming run and returns, without pumping, as
  /// soon as the run shows [target]; null when it never did.
  Future<ProgrammingState?> startProgramUntil(
    String label,
    ProgrammingState target, {
    int delayMs = 0,
  }) async {
    await simTap('preflight_program');
    await consentAndPrepare(label);
    await tester.tap(key('ecu_studio_sim_start'));
    final reached = await untilReal(
      () =>
          sim.displayState == target ||
          (!sim.running && sim.sessionState != ProgrammingState.prepared),
      timeout: const Duration(seconds: 30),
      step: const Duration(milliseconds: 2),
    );
    if (reached && delayMs > 0 && sim.displayState == target) {
      // Blocks are written after the phase line and its 300 ms pacing.
      await Future<void>.delayed(Duration(milliseconds: delayMs));
    }
    return reached && sim.displayState == target ? target : null;
  }

  String recoveryText() {
    final r = sim.recovery;
    return 'recovery=${r?.status.name}/${r?.resolved} '
        'guidance=${r?.guidance?.kind.name}:${r?.guidance?.recipeIds} '
        'canApplyRecipe=${sim.canApplyRecipe} canRestart=${sim.canRestart} '
        'canRunPreflight=${sim.canRunPreflight} canReset=${sim.canReset} '
        'archive=${sim.archiveBoundary != null} archiveFailed=${sim.archiveFailed}';
  }

  String modelCounters() {
    final c = sim.oracle?.counters;
    return 'enters=${c?.enters} erases=${c?.erases} writes=${c?.writes} '
        'bytesWritten=${c?.bytesWritten} flashHoldsImage=${sim.oracle?.flashHoldsImage}';
  }

  Future<void> settleStep(String label, String name) async {
    await host.log('s6b $label settle $name ${simSummary()} ${recoveryText()}');
    await simTap(name);
    await until(() => !sim.running, timeout: const Duration(seconds: 60));
  }

  /// "Archive simulated history" and its confirmation: the way out the
  /// simulator offers when no simulated recipe applies.
  Future<void> archiveHistory(String label) async {
    await host.log('s6b $label archive ${simSummary()} ${recoveryText()}');
    await simTap('archive');
    expect(
      await until(
        () => key('ecu_studio_sim_archive_dialog').evaluate().isNotEmpty,
      ),
      isTrue,
      reason: 'the archive confirmation did not open',
    );
    await shot('$label-archive-dialog');
    await tester.tap(key('ecu_studio_sim_archive_confirm'));
    await tester.pump(const Duration(milliseconds: 200));
    await until(
      () => !sim.running && sim.archiveBoundary == null,
      timeout: const Duration(seconds: 60),
    );
    await host.log('s6b $label archived ${simSummary()} ${recoveryText()}');
  }

  /// What an operator does after an uncertain outcome, before the next
  /// run: look at the model ECU, apply the simulated recipe if the engine
  /// names one, otherwise archive the simulated history.
  Future<void> settleAfterPause(String label) async {
    if (!sim.canObserve && sim.archiveBoundary == null) return;
    if (sim.reentry == null && sim.recovery == null && sim.canObserve) {
      await settleStep(label, 'observe');
      await host.log('s6b $label in-session observation ${recoveryText()}');
    }
    for (var round = 0; round < 4 && sim.recovery?.resolved != true; round++) {
      if (sim.canApplyRecipe) {
        await settleStep(label, 'apply_recipe');
      } else if (sim.archiveBoundary != null) {
        await archiveHistory(label);
        break;
      } else if (sim.canObserve) {
        await settleStep(label, 'observe');
      } else {
        break;
      }
    }
    await host.log('s6b $label settled ${simSummary()} ${recoveryText()}');
  }

  /// One pause while the run shows [target]. False when Android's first
  /// hidden/paused callback arrived in another state (a timing miss).
  Future<bool> pauseOnce(
    String label,
    String adbAction,
    ProgrammingState target, {
    int delayMs = 0,
    int minBlocks = 0,
  }) async {
    final watch = Stopwatch()..start();
    final events = <String>[];
    ProgrammingState? atBackground;
    int? callsAtResume;
    bool? runningAtResume;
    ProgrammingState? stateAtResume;
    final listener = AppLifecycleListener(
      onStateChange: (state) {
        final now = sim;
        events.add(
          '${watch.elapsedMilliseconds}ms:${state.name}:'
          '${now.displayState?.name}:running=${now.running}:'
          'calls=${now.oracle?.backendCalls}',
        );
        if (atBackground == null &&
            (state == AppLifecycleState.hidden ||
                state == AppLifecycleState.paused)) {
          atBackground = now.displayState ?? now.sessionState;
        }
        if (state == AppLifecycleState.resumed && callsAtResume == null) {
          callsAtResume = now.oracle?.backendCalls;
          runningAtResume = now.running;
          stateAtResume = now.displayState ?? now.sessionState;
        }
      },
    );
    try {
      final trigger = await startProgramUntil(label, target, delayMs: delayMs);
      if (trigger == null) {
        await host.log('s6b $label never showed ${target.name}: ${simSummary()}');
        await until(() => !sim.running, timeout: const Duration(seconds: 90));
        return false;
      }
      final atTrigger = modelCounters();
      final writesAtTrigger = sim.oracle?.counters.writes ?? 0;
      final reply = await host.send('ADB $adbAction at=${trigger.name}');
      await host.log(
        's6b $label trigger=${trigger.name} reply=$reply '
        'atBackground=${atBackground?.name} atTrigger: $atTrigger',
      );
      final resumed = await untilReal(
        () =>
            WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed,
        timeout: const Duration(seconds: 30),
        step: const Duration(milliseconds: 50),
      );
      final ended = resumed &&
          await until(() => !sim.running, timeout: const Duration(seconds: 90));
      final blocks = (sim.oracle?.counters.writes ?? 0) - writesAtTrigger;
      final landed =
          atBackground == target && (minBlocks == 0 || blocks >= minBlocks);
      final journalLength = sim.journal.length;
      await host.log(
        's6b $label landed=$landed delayMs=$delayMs blocksWritten=$blocks '
        'atBackground=${atBackground?.name} '
        'resumed=$resumed ended=$ended atResume=${stateAtResume?.name}/'
        'running=$runningAtResume/calls=$callsAtResume '
        'lifecycle=${events.join(',')} ${simSummary()} ${journalTail()} '
        '${modelCounters()} '
        'canObserve=${sim.canObserve} canRunPreflight=${sim.canRunPreflight} '
        'canReset=${sim.canReset}',
      );
      if (!landed) return false;
      await check(
        's6b_${label}_app_back_in_foreground',
        resumed,
        events.join(','),
      );
      await check(
        's6b_${label}_run_stopped_not_completed',
        ended &&
            sim.sessionState != ProgrammingState.completedSimulated &&
            sim.sessionState == ProgrammingState.recoveryRequired,
        'state=${sim.sessionState?.name} running=${sim.running}',
      );
      await check(
        's6b_${label}_stopped_before_the_app_came_back',
        runningAtResume == false,
        'atResume=${stateAtResume?.name} running=$runningAtResume',
      );
      await check(
        's6b_${label}_stop_reason_is_the_pause',
        sim.snapshot?.stopReason?.name == 'lifecycleEpochChanged',
        'stop=${sim.snapshot?.stopReason?.name}',
      );
      await reveal(simScreen, key('ecu_studio_sim_state'));
      final shown = textOfKey('ecu_studio_sim_stop_reason');
      await check(
        's6b_${label}_stop_reason_text_shown',
        stopReasonShown() &&
            (shown ?? '').contains(l.ecuStudioSimStopReasonLifecycleEpochChanged),
        'shown=$shown',
      );
      final last = sim.journal.isEmpty ? null : sim.journal.last.record;
      await check(
        's6b_${label}_journal_records_recovery_required_unresolved',
        last?.state == ProgrammingState.recoveryRequired &&
            last?.resolution == null &&
            sim.canObserve,
        '${journalTail()} canObserve=${sim.canObserve}',
      );
      await shot('$label-run');
      await reveal(simScreen, key('ecu_studio_sim_result_state'));
      await shot('$label-result');
      await reveal(
        simScreen,
        key('ecu_studio_sim_journal_${sim.journal.length - 1}'),
      );
      await shot('$label-journal');
      await Future<void>.delayed(const Duration(seconds: 10));
      await tester.pump(const Duration(milliseconds: 100));
      await check(
        's6b_${label}_nothing_resumed_after_return',
        !sim.running &&
            !sim.canStart &&
            sim.oracle?.backendCalls == callsAtResume &&
            sim.journal.length == journalLength,
        'callsAtResume=$callsAtResume callsNow=${sim.oracle?.backendCalls} '
        'journal=$journalLength->${sim.journal.length} ${simSummary()}',
      );
      return true;
    } finally {
      listener.dispose();
    }
  }

  Future<void> pauseUntilLanded(
    String label,
    String adbAction,
    ProgrammingState target, {
    List<int> delays = const [0, 0, 0],
    int minBlocks = 0,
  }) async {
    for (var attempt = 1; attempt <= delays.length; attempt++) {
      await settleAfterPause('$label-$attempt');
      await prepareSimulator();
      await runBackup();
      if (await pauseOnce(
        label,
        adbAction,
        target,
        delayMs: delays[attempt - 1],
        minBlocks: minBlocks,
      )) {
        return;
      }
      await host.log('s6b $label attempt $attempt missed ${target.name}');
    }
    fail('s6b $label never landed in ${target.name} in ${delays.length} attempts');
  }

  /// Round 3: Home while the run writes, after at least one block; then the
  /// relaunch phases of round 2b (archive path, then the recipe path).
  Future<void> scenarioSixC() async {
    await openSimulator();
    await host.log('s6c opened ${simSummary()}');
    await shot('00-simulator');
    await pauseUntilLanded(
      'home-writing-blocks',
      'home_return 4000',
      ProgrammingState.writing,
      delays: const [700, 1100, 450, 900],
      minBlocks: 1,
    );
    await host.log('s6c before force-stop ${simSummary()} ${journalTail()}');
    await shot('01-before-force-stop');
    await host.send(
      'RESULT s6c-before-force-stop ${failures.isEmpty ? 'PASS' : 'FAIL'} '
      'checks=$checks failures=${failures.join(' | ')}',
    );
    await host.must('PHASE s6b-relaunch');
    await host.send(
      'ADB force_stop_relaunch 4000 at=${sim.sessionState?.name}',
    );
    debugPrint('DEV1 s6c force-stop requested ${simSummary()}');
    await Future<void>.delayed(const Duration(seconds: 30));
    fail('s6c the process was still alive 30 s after the force-stop request');
  }

  Future<void> scenarioSixB() async {
    await openSimulator();
    await host.log('s6b opened ${simSummary()}');
    await shot('00-simulator');
    await pauseUntilLanded(
      'home-erasing',
      'home_return 4000',
      ProgrammingState.erasing,
    );
    await pauseUntilLanded(
      'home-writing',
      'home_return 4000',
      ProgrammingState.writing,
    );
    await pauseUntilLanded(
      'screen-writing',
      'screen_cycle 3000',
      ProgrammingState.writing,
    );
    // The last pause's uncertain outcome stays unobserved: relaunch now.
    await host.log('s6b before force-stop ${simSummary()} ${journalTail()}');
    await shot('01-before-force-stop');
    await host.send(
      'RESULT s6b-before-force-stop ${failures.isEmpty ? 'PASS' : 'FAIL'} '
      'checks=$checks failures=${failures.join(' | ')}',
    );
    await host.must('PHASE s6b-relaunch');
    await host.send(
      'ADB force_stop_relaunch 4000 at=${sim.sessionState?.name}',
    );
    debugPrint('DEV1 s6b force-stop requested ${simSummary()}');
    await Future<void>.delayed(const Duration(seconds: 30));
    fail('s6b the process was still alive 30 s after the force-stop request');
  }

  Future<void> scenarioSixBRelaunch() async {
    await openSimulator();
    final state = sim;
    final last = state.journal.isEmpty ? null : state.journal.last.record;
    final assessment = state.reentry?.assessment;
    await host.log(
      's6b-relaunch ${simSummary()} ${journalTail()} '
      'needsObservation=${assessment?.needsObservation} '
      'kind=${assessment?.kind.name} canStart=${state.canStart} '
      'canRunPreflight=${state.canRunPreflight} canObserve=${state.canObserve}',
    );
    await check(
      's6b_relaunch_outcome_still_uncertain',
      assessment?.needsObservation == true &&
          (state.sessionState == ProgrammingState.outcomeUnknown ||
              state.sessionState == ProgrammingState.recoveryRequired),
      'kind=${assessment?.kind.name} session=${state.sessionState?.name}',
    );
    await check(
      's6b_relaunch_last_record_is_the_pause_stop',
      last?.state == ProgrammingState.recoveryRequired &&
          last?.resolution == null,
      journalTail(),
    );
    await reveal(simScreen, key('ecu_studio_sim_result_state'));
    await check(
      's6b_relaunch_state_text_on_screen',
      state.sessionState != null &&
          find
              .text(simulatorStateText(l, state.sessionState!))
              .evaluate()
              .isNotEmpty,
      'result=${textOfKey('ecu_studio_sim_result_state')}',
    );
    final journalLength = state.journal.length;
    await Future<void>.delayed(const Duration(seconds: 10));
    await tester.pump(const Duration(milliseconds: 100));
    await check(
      's6b_relaunch_nothing_resumed',
      !sim.running &&
          !sim.canStart &&
          (sim.oracle?.backendCalls ?? -1) == 0 &&
          sim.journal.length == journalLength,
      simSummary(),
    );
    await reveal(simScreen, key('ecu_studio_sim_state'));
    await check(
      's6b_relaunch_stop_reason_explained',
      stopReasonShown(),
      'stop=${sim.snapshot?.stopReason?.name} '
      'shown=${textOfKey('ecu_studio_sim_stop_reason')}',
    );
    await shot('01-run-section');
    await reveal(simScreen, key('ecu_studio_sim_result_state'));
    await shot('02-result');
    if (sim.journal.isNotEmpty) {
      await reveal(
        simScreen,
        key('ecu_studio_sim_journal_${sim.journal.length - 1}'),
      );
      await shot('03-journal-tail');
    }
    await simTap('observe');
    await until(() => !sim.running, timeout: const Duration(seconds: 60));
    await host.log('s6b-relaunch observe-1 ${simSummary()} ${recoveryText()}');
    await check(
      's6b_relaunch_first_observation_leaves_outcome_open',
      sim.recovery != null && sim.recovery!.resolved == false,
      recoveryText(),
    );
    await reveal(simScreen, key('ecu_studio_sim_result_state'));
    await shot('04-observed');
    // Round 2b found no recipe after a pause stop (P5): the way out is
    // "Archive simulated history". Either way one must be offered.
    await host.log('s6b-relaunch recipeOffered=${sim.canApplyRecipe}');
    await check(
      's6b_relaunch_way_out_offered',
      sim.canApplyRecipe || sim.archiveBoundary != null,
      recoveryText(),
    );
    var headlineSeen = false;
    if (sim.canApplyRecipe) {
      await simTap('apply_recipe');
      await until(
        () => !sim.running && (sim.recipeApplied || sim.recipeFailed),
        timeout: const Duration(seconds: 60),
      );
      await simTap('observe');
      await until(() => !sim.running, timeout: const Duration(seconds: 60));
      await reveal(simScreen, key('ecu_studio_sim_result_state'));
      final headline = textOfKey('ecu_studio_sim_result_state');
      await check(
        's6b_relaunch_headline_says_recovery_recorded',
        sim.recovery?.resolved == true &&
            headline == l.ecuStudioSimRecoveryResolved,
        'headline=$headline ${recoveryText()}',
      );
      await shot('05-resolved');
      headlineSeen = true;
    } else if (sim.archiveBoundary != null) {
      await archiveHistory('relaunch');
      await check(
        's6b_relaunch_new_run_possible_after_archive',
        sim.canRunPreflight || sim.canReset,
        recoveryText(),
      );
      await shot('05-archived');
    }
    if (headlineSeen) return;
    // The recipe and the new headline through the path that offers the
    // recipe: a force-stop while the run writes (round 2's path).
    await prepareSimulator();
    await runBackup();
    final stop = await startProgramUntil(
      'force-stop-writing',
      ProgrammingState.writing,
    );
    await host.send(
      'RESULT s6b-relaunch ${failures.isEmpty ? 'PASS' : 'FAIL'} '
      'checks=$checks failures=${failures.join(' | ')}',
    );
    await host.must('PHASE s6b-relaunch2');
    await host.send('ADB force_stop_relaunch 4000 at=${stop?.name}');
    debugPrint('DEV1 s6b force-stop requested at ${stop?.name} ${simSummary()}');
    await Future<void>.delayed(const Duration(seconds: 30));
    fail('s6b the process was still alive 30 s after the force-stop request');
  }

  Future<void> scenarioSixBRelaunchTwo() async {
    await openSimulator();
    final state = sim;
    final last = state.journal.isEmpty ? null : state.journal.last.record;
    final assessment = state.reentry?.assessment;
    await host.log(
      's6b-relaunch2 ${simSummary()} ${journalTail()} '
      'needsObservation=${assessment?.needsObservation} '
      'kind=${assessment?.kind.name}',
    );
    if (last != null && !_destructive.contains(last.state)) {
      timingMiss = true;
      fail('s6b force-stop missed writing: the journal ended ${last.state.name}');
      return;
    }
    await check(
      's6b_relaunch2_outcome_unknown',
      assessment?.needsObservation == true &&
          (state.sessionState == ProgrammingState.outcomeUnknown ||
              state.sessionState == ProgrammingState.recoveryRequired),
      'kind=${assessment?.kind.name} session=${state.sessionState?.name}',
    );
    final journalLength = state.journal.length;
    await Future<void>.delayed(const Duration(seconds: 10));
    await tester.pump(const Duration(milliseconds: 100));
    await check(
      's6b_relaunch2_nothing_resumed',
      !sim.running &&
          !sim.canStart &&
          (sim.oracle?.backendCalls ?? -1) == 0 &&
          sim.journal.length == journalLength,
      simSummary(),
    );
    await reveal(simScreen, key('ecu_studio_sim_state'));
    await check(
      's6b_relaunch2_stop_reason_explained',
      stopReasonShown(),
      'stop=${sim.snapshot?.stopReason?.name} '
      'shown=${textOfKey('ecu_studio_sim_stop_reason')}',
    );
    await shot('01-run-section');
    await recoverAfterRelaunch(prefix: 's6b_relaunch2');
    await reveal(simScreen, key('ecu_studio_sim_result_state'));
    final headline = textOfKey('ecu_studio_sim_result_state');
    await host.log(
      's6b-relaunch2 headline=$headline '
      'runStatus=${textOfKey('ecu_studio_sim_state')}',
    );
    await check(
      's6b_relaunch2_headline_says_recovery_recorded',
      headline == l.ecuStudioSimRecoveryResolved,
      'headline=$headline',
    );
    await shot('08-headline');
  }

  // ---------------------------------------------------------------------
  // Scenario 7 (round 3): the existing Demo and Wi-Fi ELM paths with ECU
  // Studio switched on (consent given by s1 on this install). The app is
  // started without clearing its preferences, unlike the existing rig
  // tests, whose startCleanRigApp switches ECU Studio off.

  Future<void> sevenStart() async {
    await startRigAppPreservingState(tester);
    final on = container.read(ecuStudioAccessProvider);
    await check('s7_ecu_studio_switched_on', on, 'access=$on');
    await shot('00-connect');
  }

  /// The rig helpers' requireDashboard looks for the zh-Hant label (their
  /// startCleanRigApp sets that locale); this app keeps its own locale.
  Future<void> sevenDashboard() async {
    final reached = await until(
      () => find.text(l.navDashboard).evaluate().isNotEmpty,
      timeout: const Duration(seconds: 90),
    );
    expect(reached, isTrue, reason: 'the app never reached the dashboard');
  }

  Future<void> scenarioSevenDemo() async {
    await sevenStart();
    final header = await revealText(tester, l.connectTransportDemoTitle);
    await tester.tap(header);
    await tester.pump(const Duration(milliseconds: 500));
    final launch = await revealText(tester, l.connectDemoStart);
    await tester.tap(launch);
    await tester.pump();
    await sevenDashboard();
    await requireLivePolling(tester);
    await check('s7_demo_dashboard_live', true);
    await shot('01-demo-live');
    pauseApp(tester);
    await tester.pump(const Duration(seconds: 1));
    resumeApp(tester);
    await requireLivePolling(
      tester,
      timeout: const Duration(seconds: 20),
      reason: 'Demo polling did not recover after resume',
    );
    await check('s7_demo_live_again_after_pause', true);
    await shot('02-demo-after-resume');
  }

  Future<void> scenarioSevenWifi() async {
    await sevenStart();
    final header = await revealText(tester, l.connectTransportWifiTitle);
    await tester.tap(header);
    await tester.pump(const Duration(milliseconds: 500));
    Finder field(String label) => find.byWidgetPredicate(
      (widget) => widget is TextField && widget.decoration?.labelText == label,
      description: 'TextField labelled "$label"',
    );
    final hostField = field(l.connectWifiHostLabel);
    final portField = field(l.connectWifiPortLabel);
    await tester.scrollUntilVisible(
      hostField,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await Scrollable.ensureVisible(tester.element(hostField), alignment: 0.5);
    await tester.pump(const Duration(milliseconds: 300));
    // Ircama ELM327-emulator on the simulator host's loopback 35000, through ssh -R and
    // adb reverse (as in round 1).
    await tester.enterText(hostField, '127.0.0.1');
    await tester.enterText(portField, '35000');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    await revealText(tester, l.connectConnect);
    final connect = find.widgetWithText(FilledButton, l.connectConnect);
    expect(connect, findsOneWidget);
    await tester.tap(connect);
    await tester.pump();
    await sevenDashboard();
    await requireLivePolling(tester);
    await check('s7_wifi_elm_dashboard_live', true);
    await shot('01-wifi-live');
    pauseApp(tester);
    await tester.pump(const Duration(seconds: 1));
    resumeApp(tester);
    await requireLivePolling(
      tester,
      timeout: const Duration(seconds: 20),
      reason: 'Wi-Fi ELM polling did not recover after resume',
    );
    await check('s7_wifi_elm_live_again_after_pause', true);
    await shot('02-wifi-after-resume');
  }
}
