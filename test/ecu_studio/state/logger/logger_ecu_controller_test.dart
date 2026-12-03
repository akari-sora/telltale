import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/diagnostics/diagnostic_link.dart';
import 'package:torque_obd/ecu_studio/ssm/logger_definition.dart';
import 'package:torque_obd/ecu_studio/ssm/ssm_logger.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_identity.dart';
import 'package:torque_obd/state/ecu_studio/logger_ecu_controller.dart';

import 'support/logger_harness.dart';

void main() {
  late LoggerHarness h;

  setUp(() async {
    h = LoggerHarness();
    h.publishLink();
    await h.container.read(ecuStudioIdentityProvider.notifier).read();
    await h.importDefinition();
  });

  tearDown(() {
    expect(h.link.unscripted, 0);
    h.dispose();
  });

  Future<void> connectWith(LinkStep step) async {
    h.link.script.add(step);
    final done = h.container
        .read(ecuStudioLoggerEcuProvider.notifier)
        .connect();
    await h.time.flush();
    await h.time.advance(const Duration(seconds: 2));
    await done;
  }

  test('init sends one AA to 7E0 and reads no address', () async {
    await h.connect();
    // Time passes: a probe must not leave a polling cycle behind.
    await h.time.advance(const Duration(seconds: 3));
    expect(h.link.sentBytes, [
      [0xAA],
    ]);
    final request = h.link.requests.single;
    final target = request.target as PhysicalCanDiagnosticTarget;
    expect(target.requestIdentifier.value, '7E0');
    expect(target.expectedResponderIdentifier.value, '7E8');
    expect(h.time.pendingCount, 0);
  });

  test('init reports the ECU id and what the definition offers it', () async {
    await h.connect();
    expect(h.ecu.phase, LoggerEcuPhase.ready);
    expect(h.ecu.ecuId, '5B125A4007');
    expect(h.ecu.failure, isNull);
    expect(
      [for (final p in h.ecu.available) p.id],
      [
        'P1',
        'P2',
        'P8',
        'P_S16',
        'P_LE',
        'P_F32',
        'P_S8',
        'P_U32',
        // Gate byte 9 is 0xFA, so bit 3 is set.
        'P_BIT',
        'S1',
        'E1',
      ],
    );
  });

  test('every unavailable entry carries its reason', () async {
    await h.connect();
    final reasons = h.ecu.unavailable;
    expect(reasons['P_OFF'], SsmUnavailableReason.capabilityBitClear);
    expect(reasons['S_OFF'], SsmUnavailableReason.capabilityBitClear);
    expect(reasons['P_NOGATE'], SsmUnavailableReason.noCapabilityGate);
    expect(reasons['P_FAR'], SsmUnavailableReason.capabilityUnknown);
    expect(reasons['P_DERIVED'], SsmUnavailableReason.unsupportedDerived);
    expect(reasons['P_BADEXPR'], SsmUnavailableReason.conversionUnsupported);
    expect(reasons['P_WIDTH'], SsmUnavailableReason.storageWidthMismatch);
    expect(reasons['P_NOCONV'], SsmUnavailableReason.noConversion);
    expect(reasons['P_LEN3'], SsmUnavailableReason.definitionDefect);
    expect(reasons['E2'], SsmUnavailableReason.ecuIdNotListed);
    expect(reasons['E3'], SsmUnavailableReason.ecuIdAmbiguousOrDefective);
    // Available and unavailable together cover the whole file.
    expect(
      h.ecu.available.length + reasons.length,
      h.definition.loaded!.definition.entries.length,
    );
    expect(h.ecu.unavailableByReason[SsmUnavailableReason.capabilityBitClear], [
      'P_OFF',
      'S_OFF',
    ]);
  });

  test('no answer is reported as such and nothing is retried', () async {
    await connectWith(LinkStep.status(DiagnosticResponseStatus.noData));
    expect(h.ecu.phase, LoggerEcuPhase.failed);
    expect(h.ecu.failure, SsmStartFailure.initNoAnswer);
    expect(h.ecu.ecuId, isNull);
    expect(h.link.requests, hasLength(1));
  });

  test('a link that never answers times out as no answer', () async {
    await connectWith(LinkStep.hold(HeldRequest()));
    expect(h.ecu.failure, SsmStartFailure.initNoAnswer);
  });

  test('a negative response is reported as such', () async {
    await connectWith(LinkStep.reply([0x7F, 0xAA, 0x22]));
    expect(h.ecu.phase, LoggerEcuPhase.failed);
    expect(h.ecu.failure, SsmStartFailure.initNegative);
  });

  test('a truncated answer is reported as malformed', () async {
    await connectWith(LinkStep.reply([0xEA, 0x01, 0x02]));
    expect(h.ecu.failure, SsmStartFailure.initMalformed);
  });

  test('an answer from another source is no answer', () async {
    await connectWith(LinkStep.reply(romRaiderInitVector, source: '7E9'));
    expect(h.ecu.failure, SsmStartFailure.initNoAnswer);
  });

  test('a link failure is reported as such', () async {
    await connectWith(LinkStep.fail(DiagnosticFailureKind.transportFailure));
    expect(h.ecu.failure, SsmStartFailure.linkFailure);
  });

  test('an ECU that supports nothing is ready with an unknown id', () async {
    // Same layout as the reference vector with every capability bit clear
    // and an ECU id no entry lists.
    await h.connect([
      0xEA, 0xA2, 0x10, 0x11, 0x00, 0x00, 0x00, 0x00, 0x09, //
      0x00, 0x00, 0x00,
    ]);
    expect(h.ecu.phase, LoggerEcuPhase.ready);
    expect(h.ecu.ecuId, isNull);
    expect(h.ecu.available, isEmpty);
    expect(h.ecu.unavailable['P1'], SsmUnavailableReason.capabilityBitClear);
    expect(h.ecu.unavailable['E1'], SsmUnavailableReason.ecuIdNotListed);
  });

  test('retiring the link forgets the ECU answer', () async {
    await h.connect();
    h.retireLink();
    expect(h.ecu.phase, LoggerEcuPhase.idle);
    expect(h.ecu.ecuId, isNull);
    expect(h.ecu.available, isEmpty);
  });

  test('a queued probe loses its authority when the registry changes', () async {
    await h.connect();
    h.select(['P1']);
    await h.start();
    final held = HeldRequest();
    h.link.script.add(LinkStep.hold(held));
    await h.time.advance(Duration.zero);
    h.runController.stop();
    final sent = h.link.requests.length;
    h.link.script.add(LinkStep.reply(romRaiderInitVector));
    final pending = h.container.read(ecuStudioLoggerEcuProvider.notifier).connect();
    await h.time.flush();
    expect(h.ecu.phase, LoggerEcuPhase.connecting);
    h.container.invalidate(ecuStudioProfilesProvider);
    h.container.read(ecuStudioProfilesProvider);
    held.answer([0xE8, 0x80]);
    await h.time.flush();
    await pending;
    expect(h.link.requests, hasLength(sent));
    expect(h.ecu.phase, LoggerEcuPhase.idle);
    expect(h.ecu.ecuId, isNull);
  });

  test('a link retired during init leaves no answer behind', () async {
    final held = HeldRequest();
    h.link.script.add(LinkStep.hold(held));
    final done = h.container
        .read(ecuStudioLoggerEcuProvider.notifier)
        .connect();
    await h.time.flush();
    expect(h.ecu.phase, LoggerEcuPhase.connecting);
    h.retireLink();
    held.answer(romRaiderInitVector);
    await h.time.flush();
    await done;
    expect(h.ecu.phase, LoggerEcuPhase.idle);
    expect(h.ecu.ecuId, isNull);
  });

  test('importing another definition forgets the ECU answer', () async {
    await h.connect();
    await h.importDefinition();
    expect(h.ecu.phase, LoggerEcuPhase.idle);
  });

  test('without a link connect does nothing', () async {
    h.retireLink();
    await h.container.read(ecuStudioLoggerEcuProvider.notifier).connect();
    expect(h.ecu.phase, LoggerEcuPhase.idle);
    expect(h.link.requests, isEmpty);
  });
}
