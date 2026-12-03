import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/diagnostics/diagnostic_link.dart';
import 'package:torque_obd/ecu_studio/ssm/logger_definition.dart';
import 'package:torque_obd/ecu_studio/ssm/ssm_csv.dart';
import 'package:torque_obd/ecu_studio/ssm/ssm_logger.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_session.dart';

import 'session_fixture.dart';

List<int> _addresses(Json parameter) {
  final base = int.parse(parameter.str('address'), radix: 16);
  return List.generate(parameter.number('width'), (i) => base + i);
}

SsmLoggerDefinition _definition(List<Json> parameters, String romId) {
  const escape = HtmlEscape(HtmlEscapeMode.attribute);
  final entries = parameters.map((p) {
    String attr(String key) => escape.convert(p.str(key));
    return '''
      <ecuparam id="${attr('id')}" name="${attr('name')}" target="1">
        <ecu id="$romId"><address length="${p.number('width')}">0x${attr('address')}</address></ecu>
        <conversions><conversion units="${attr('units')}" expr="${attr('expr')}"
          format="${attr('format')}"/></conversions>
      </ecuparam>''';
  }).join();
  final xml =
      '<logger><protocols><protocol id="SSM"><ecuparams>$entries'
      '</ecuparams></protocol></protocols></logger>';
  final result = ssmLoadLoggerDefinition(utf8.encode(xml));
  expect(result, isA<SsmDefinitionLoaded>());
  return (result as SsmDefinitionLoaded).definition;
}

Future<void> loggerJourney(
  HarnessSession rig, {
  bool closeDuringRun = false,
}) async {
  final ssm = rig.config.section('ssm');
  final parameters = (ssm['parameters'] as List<Object?>).cast<Json>();
  final expectedCsv = ssm.strings('expected_csv_values');
  final samples = <SsmSample>[];
  final stopped = Completer<SsmStopReason>();
  late final SsmLogger logger;
  logger = SsmLogger(
    link: rig.active.link,
    target: rig.target,
    ownership: rig.active.ownership,
    definition: _definition(parameters, ssm.str('rom_id')),
    selections: [for (final p in parameters) SsmSelection(p.str('id'))],
    budget: SsmLoggerBudget(
      minCycleInterval: const Duration(milliseconds: 45),
      requestTimeout: const Duration(milliseconds: 800),
      maxAddressesPerRequest: 8,
      maxConsecutiveFailures: 1,
      backoff: SsmBackoff(
        initial: const Duration(milliseconds: 20),
        max: const Duration(milliseconds: 40),
        multiplier: 2,
      ),
    ),
    clock: () => rig.clock.elapsedMicroseconds,
    scheduler: const SsmTimerScheduler(),
    statsWindow: const Duration(seconds: 2),
    onAuthorizedAddresses: (addresses) {
      if (addresses.isEmpty) {
        rig.gate.revoke(rig.active);
      } else {
        rig.gate.authorize(rig.active, rig.target, addresses);
      }
    },
    onSample: (sample) {
      samples.add(sample);
      if (!closeDuringRun && samples.length == expectedCsv.length) {
        logger.stop();
      }
    },
    onStopped: stopped.complete,
  );
  try {
    final result = await logger.start();
    expect(
      result,
      isA<SsmStarted>(),
      reason: result is SsmStartRejected ? result.reason.name : null,
    );
    final start = result as SsmStarted;
    expect(start.ecuId, ssm.str('rom_id'));
    expect(start.authorizedAddresses, {
      for (final p in parameters) ..._addresses(p),
    });
    expect(start.requestsPerCycle, 1);
    final reason = await stopped.future.timeout(const Duration(seconds: 4));
    if (closeDuringRun) {
      expect(reason, SsmStopReason.tooManyFailures);
      expect(logger.stats.errors, {SsmErrorKind.linkFailure: 1});
      expect(logger.stats.cyclesSucceeded, 1);
      expect(samples, hasLength(2));
      expect(
        samples.first.values.values.map((v) => v.status),
        everyElement(SsmValueStatus.ok),
      );
      expect(
        samples.last.values.values.map((v) => v.status),
        everyElement(SsmValueStatus.noAnswer),
      );
      expect(
        samples.last.values.values.map((v) => v.scaled),
        everyElement(isNull),
      );
      expect(rig.state.stage, StudioSessionStage.closed);
      expect(rig.state.cause, StudioCloseCause.detached);
      return;
    }
    expect(reason, SsmStopReason.requested);
    expect(logger.stats.cyclesSucceeded, expectedCsv.length);
    expect(logger.stats.errors, isEmpty);
    final ram = ssm.section('ram');
    for (var index = 0; index < samples.length; index++) {
      expect(samples[index].sequence, index);
      for (final parameter in parameters) {
        final value = samples[index].values[parameter.str('id')]!;
        expect(value.status, SsmValueStatus.ok);
        expect(value.rawBytes, [
          for (final addr in _addresses(parameter))
            ram.ints(
              addr.toRadixString(16).toUpperCase().padLeft(6, '0'),
            )[index],
        ]);
      }
    }
    final csv = ssmSamplesToCsv(
      columns: start.parameters.map(SsmCsvColumn.forParameter).toList(),
      samples: samples,
      ecuId: start.ecuId,
    );
    final lines = csv.split('\n');
    expect(lines.length, expectedCsv.length + 3);
    expect(lines.first, '# ECU ID: ${ssm.str('rom_id')}');
    expect(lines[1], ssm.str('expected_csv_header'));
    expect(lines.last, isEmpty);
    var previous = 0;
    for (var i = 0; i < expectedCsv.length; i++) {
      final row = lines[i + 2].split(',');
      final millis = int.parse(row.first);
      final elapsed =
          samples[i].timestampMicros - samples.first.timestampMicros;
      expect(millis, elapsed ~/ 1000);
      expect(millis, i == 0 ? equals(0) : greaterThan(previous));
      previous = millis;
      expect(row.skip(1).join(','), expectedCsv[i]);
    }
  } finally {
    logger.stop();
  }
}

Future<void> deniedAddressJourney(HarnessSession rig) async {
  final ssm = rig.config.section('ssm');
  final first = (ssm['parameters'] as List<Object?>).cast<Json>().first;
  final addr = first.str('address');
  final allowed = hexBytes(addr);
  final forbidden = hexBytes(ssm.str('unselected_address'));
  rig.gate.authorize(rig.active, rig.target, {int.parse(addr, radix: 16)});
  try {
    expect(await rig.answer([0xa8, 0, ...allowed]), [
      0xe8,
      ssm.section('ram').ints(addr).first,
    ]);
    final before = rig.pipe.writeAttempts;
    await expectLater(
      rig.ask([0xa8, 0, ...allowed, ...forbidden]),
      throwsA(
        isA<DiagnosticLinkException>()
            .having(
              (e) => e.kind,
              'kind',
              DiagnosticFailureKind.capabilityUnavailable,
            )
            .having(
              (e) => e.message,
              'reason',
              'openport_ssm_address_not_authorized',
            ),
      ),
    );
    expect(
      rig.pipe.writeAttempts,
      before,
      reason: 'denied read reached the byte pipe',
    );
  } finally {
    await rig.gate.revoke(rig.active);
  }
}
