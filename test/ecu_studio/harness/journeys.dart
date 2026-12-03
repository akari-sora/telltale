// Opt-in Flutter entry point. run_harness.py starts a fresh simulator per case.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/diagnostics/diagnostic_link.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_identity_reader.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_profile_registry.dart';
import 'package:torque_obd/ecu_studio/identity/mode09_codec.dart';
import 'package:torque_obd/ecu_studio/openport/openport_adapter.dart';
import 'package:torque_obd/ecu_studio/openport/openport_diagnostic_link.dart';
import 'package:torque_obd/ecu_studio/openport/openport_wire.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_identity.dart';

import 'logger_journey.dart';
import 'session_fixture.dart';

Future<void> _physicalReads(HarnessSession rig) async {
  final live = rig.config.section('mode01');
  final bitmaps = live.section('bitmaps');
  for (final key in bitmaps.keys) {
    final sel = int.parse(key, radix: 16);
    expect(await rig.answer([1, sel]), [
      0x41,
      sel,
      ...hexBytes(bitmaps.str(key)),
    ]);
  }
  final samples = live.section('samples');
  final pids = [for (final key in samples.keys) int.parse(key, radix: 16)];
  for (var i = 0; i < samples.strings(samples.keys.first).length; i++) {
    expect(await rig.answer([1, ...pids]), [
      0x41,
      for (final key in samples.keys) ...[
        int.parse(key, radix: 16),
        ...hexBytes(samples.strings(key)[i]),
      ],
    ]);
  }
  expect(
    await rig.answer([1, int.parse(live.str('unsupported_pid'), radix: 16)]),
    [0x7f, 1, live.number('negative_code')],
  );

  final info = rig.config.section('mode09');
  Future<ApplicationPdu> field(int selector) async =>
      ApplicationPdu(await rig.answer([9, selector]));
  final support = Mode09Codec.decodeSupport(await field(0));
  expect(support.value?.supportedInfoTypes, info.ints('supported').toSet());
  final vin = await field(2);
  expect(vin.bytes, [0x49, 2, 1, ...info.str('vin').codeUnits]);
  expect(
    Mode09Codec.decodeVin(vin).malformedReason,
    Mode09MalformedReason.invalidCharacters,
  );
  final ids = Mode09Codec.decodeCalibrationIds(await field(4));
  expect(ids.value?.map((id) => id.display), info.strings('calibration_ids'));
  expect(Mode09Codec.decodeCvns(await field(6)).value, info.strings('cvns'));
  expect(
    Mode09Codec.decodeEcuName(await field(10)).value?.display,
    '${info.str('acronym')}-${info.str('name')}',
  );
  final ssm = rig.config.section('ssm');
  expect(await rig.answer([0xaa]), [
    0xea,
    ...hexBytes(ssm.str('ecu_tag')),
    ...hexBytes(ssm.str('rom_id')),
    ...hexBytes(ssm.str('capabilities')),
  ]);
}

Future<void> _identity(HarnessSession rig) async {
  final subscription = rig.container.listen(
    ecuStudioIdentityProvider,
    (_, _) {},
  );
  addTearDown(subscription.close);
  await rig.container.read(ecuStudioIdentityProvider.notifier).read();
  final observation = rig.container.read(ecuStudioIdentityProvider);
  expect(observation.failure, isNull);
  final snapshot = observation.snapshot!;
  final info = rig.config.section('mode09');
  expect(
    snapshot.isComplete,
    isTrue,
    reason:
        '${snapshot.interruption?.name} / ${snapshot.failureKind?.name} after '
        '${snapshot.requestsSent} requests, support=${snapshot.supportKnown}',
  );
  expect(snapshot.requestsSent, info.ints('supported').length + 1);
  expect(snapshot.readStates.values, everyElement(InfoTypeReadState.answered));
  expect(
    observation.match,
    isA<ProfileUnknown>().having(
      (match) => match.reasons,
      'reasons',
      contains(ProfileUnknownReason.calibrationIdNotListed),
    ),
  );
  final ecu = snapshot.responders.single;
  expect(ecu.sourceAddress?.value, rig.config.section('can').str('response'));
  expect(ecu.support.value?.supportedInfoTypes, info.ints('supported').toSet());
  expect(ecu.vin.rawBytes, [0x49, 2, 1, ...info.str('vin').codeUnits]);
  expect(ecu.vin.malformedReason, Mode09MalformedReason.invalidCharacters);
  expect(snapshot.vinVerdict, VinVerdict.noVin);
  expect(
    ecu.calibrationIds.value?.map((id) => id.display),
    info.strings('calibration_ids'),
  );
  expect(ecu.cvns.value, info.strings('cvns'));
  expect(
    ecu.ecuName.value?.display,
    '${info.str('acronym')}-${info.str('name')}',
  );
}

Future<void> _run(String scenario, HarnessSession rig) async {
  final samples = rig.config.section('mode01').section('samples');
  List<int> pidAnswer(String key) => [
    0x41,
    int.parse(key, radix: 16),
    ...hexBytes(samples.strings(key).first),
  ];
  const deadline = Duration(milliseconds: 300);
  switch (scenario) {
    case 'clean':
    case 'chaos':
      await _physicalReads(rig);
      await loggerJourney(rig);
    case 'identity':
      await _identity(rig);
    case 'no-ack':
      // `are 9 <number>` answers the numbered transmit (PROTOCOL.md section
      // 4): rejected by the cable, not possibly sent.
      await expectLater(
        rig.ask([1, 5]),
        throwsA(
          isA<DiagnosticLinkException>()
              .having(
                (e) => e.kind,
                'kind',
                DiagnosticFailureKind.transportFailure,
              )
              .having((e) => e.message, 'message', 'openport_transmit_rejected')
              .having(
                (e) => e.cause,
                'adapter evidence',
                isA<OpenPortExchangeResult>()
                    .having((r) => r.adapterErrorCode, 'code', 9)
                    .having(
                      (r) => r.transmit,
                      'TX outcome',
                      OpenPortTransmitOutcome.adapterRejected,
                    )
                    .having((r) => r.reason, 'reason', 'transmit_rejected')
                    .having((r) => r.messages, 'messages', isEmpty),
              ),
        ),
      );
    case 'startup-backlog':
      final startup = String.fromCharCodes(rig.observedBytes);
      expect(
        RegExp(r'aro\r\n').allMatches(startup).length,
        7,
        reason: 'raw startup bytes ${rig.observedBytes.take(48).toList()}',
      );
      expect(await rig.answer([1, 5]), pidAnswer('05'));
    case 'reply-near':
    case 'slow-ecu':
      final elapsed = Stopwatch()..start();
      expect(await rig.answer([1, 5], deadlineIn: deadline), pidAnswer('05'));
      expect(elapsed.elapsedMilliseconds, greaterThanOrEqualTo(200));
    case 'reply-past':
      await expectLater(
        rig.ask([1, 5], deadlineIn: deadline),
        throwsA(
          isA<DiagnosticLinkException>().having(
            (e) => e.kind,
            'kind',
            DiagnosticFailureKind.deadlineExpired,
          ),
        ),
      );
    case 'response-pending':
      final elapsed = Stopwatch()..start();
      final response = await rig.ask(
        [1, 5],
        window: const Duration(milliseconds: 120),
        showPending: true,
      );
      expect(elapsed.elapsedMilliseconds, greaterThan(120));
      expect(response.status, DiagnosticResponseStatus.success);
      expect(response.messages.map((m) => m.pdu.bytes), [
        [0x7f, 1, 0x78],
        pidAnswer('05'),
      ]);
      expect(
        response.messages.map((m) => m.sourceAddress?.value),
        everyElement(rig.config.section('can').str('response')),
      );
    case 'late-duplicate':
      expect(await rig.answer([1, 5]), pidAnswer('05'));
      expect(await rig.answer([1, 13]), pidAnswer('0D'));
      expect(
        (rig.active.link as OpenPortDiagnosticLink)
            .mismatchedResponsesDiscarded,
        1,
      );
    case 'wrong-responder':
    case 'frame-drop':
    case 'drop-every-2':
      if (scenario == 'drop-every-2') {
        expect(await rig.answer([1, 5]), pidAnswer('05'));
      }
      final response = await rig.ask([
        1,
        13,
      ], window: const Duration(milliseconds: 180));
      expect(response.status, DiagnosticResponseStatus.noData);
      expect(response.messages, isEmpty);
      if (scenario == 'wrong-responder') {
        final captured = OpenPortWireParser().add(
          Uint8List.fromList(rig.observedBytes),
        );
        final end = captured.whereType<OpenPortMessageFrame>().singleWhere(
          (frame) => frame.channel == 6 && frame.status.isEnd,
        );
        final other = rig.config.section('can').str('other_response');
        expect(end.payload, [
          ...hexBytes(other.padLeft(8, '0')),
          ...pidAnswer('0D'),
        ]);
      }
    case 'frame-duplicate':
      expect(await rig.answer([1, 5]), pidAnswer('05'));
      expect(await rig.answer([1, 13]), pidAnswer('0D'));
    case 'frame-corrupt':
      final changed = pidAnswer('05');
      changed[changed.length - 1] ^= 1;
      expect(await rig.answer([1, 5]), changed);
    case 'logger-close':
      await loggerJourney(rig, closeDuringRun: true);
    case 'address-denied':
      await deniedAddressJourney(rig);
    default:
      fail('Unknown harness scenario $scenario');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final env = Platform.environment;
  final scenario = env['OPENPORT_HARNESS_SCENARIO']!;
  test('OpenPort $scenario', () async {
    final rig = HarnessSession(readConfig());
    await rig.open(int.parse(env['OPENPORT_HARNESS_PORT']!));
    await _run(scenario, rig);
  }, timeout: const Timeout(Duration(seconds: 24)));
}
