library;

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/diagnostics/diagnostic_link.dart';
import 'package:torque_obd/ecu_studio/ssm/logger_definition.dart';
import 'package:torque_obd/ecu_studio/ssm/ssm_logger.dart';

import '../ssm/support/fake_time.dart';
import '../ssm/support/synthetic_logger_xml.dart';
import 'support/openport_test_support.dart';

void main() {
  test('a parsed selection grants exactly one eight-address read and stop withdraws it', () async {
    final rig = OpenPortRig();
    await rig.bringUp();
    final link = rig.link;
    final clock = FakeTime();
    final target = PhysicalCanDiagnosticTarget(
      requestIdentifier: DiagnosticCanIdentifier.standard(0x7E0),
      expectedResponderIdentifier: DiagnosticCanIdentifier.standard(0x7E8),
    );
    final definition = (ssmLoadLoggerDefinition(
      syntheticLoggerBytes(),
    ) as SsmDefinitionLoaded).definition;
    final samples = <SsmSample>[];
    final grants = <Set<int>>[];
    rig.cable.onTransmit = (tx) {
      // Both fixture replies exceed the single-frame threshold. E1 = float
      // 1.0, P8 = 400/4, P1 = 255*100/255, P2 = 60-40.
      final answer = tx.data.first == 0xAA
          ? romRaiderInitVector
          : [0xE8, 0x3F, 0x80, 0, 0, 1, 0x90, 255, 60];
      return cat(segmentedFrames(0x7E8, answer));
    };
    final logger = SsmLogger(
      link: link,
      target: target,
      ownership: OpenPortRig.owner,
      definition: definition,
      selections: const [
        SsmSelection('E1'),
        SsmSelection('P8'),
        SsmSelection('P1'),
        SsmSelection('P2'),
      ],
      budget: SsmLoggerBudget(
        minCycleInterval: const Duration(milliseconds: 10),
        requestTimeout: const Duration(milliseconds: 50),
        maxAddressesPerRequest: 64,
        maxConsecutiveFailures: 1,
        backoff: SsmBackoff(
          initial: const Duration(milliseconds: 10),
          max: const Duration(milliseconds: 10),
          multiplier: 1,
        ),
      ),
      clock: clock.clock,
      scheduler: clock,
      statsWindow: const Duration(seconds: 1),
      onSample: samples.add,
      onAuthorizedAddresses: (addresses) {
        grants.add(addresses);
        if (addresses.isEmpty) {
          rig.gate.revokeSsmAddresses();
        } else {
          rig.gate.authorizeSsmAddresses(
            addresses,
            target: target,
            ownership: OpenPortRig.owner,
            generation: link.connectionGeneration,
          );
        }
      },
    );
    expect(await logger.start(), isA<SsmStarted>());
    await clock.advance(Duration.zero);
    expect(rig.cable.transmits.map((tx) => tx.data), [
      [0xAA],
      [
        0xA8,
        0,
        0xFF,
        0x60,
        0,
        0xFF,
        0x60,
        1,
        0xFF,
        0x60,
        2,
        0xFF,
        0x60,
        3,
        0,
        0,
        0x0E,
        0,
        0,
        0x0F,
        0,
        0,
        7,
        0,
        0,
        8,
      ],
    ]);
    final values = samples.single.values;
    expect(
      [
        values['E1']!.scaled,
        values['P8']!.scaled,
        values['P1']!.scaled,
        values['P2']!.scaled,
      ],
      [1, 100, 100, 20],
    );
    logger.stop();
    expect(grants, [
      {0xFF6000, 0xFF6001, 0xFF6002, 0xFF6003, 0x0E, 0x0F, 7, 8},
      isEmpty,
    ]);
    expect(rig.gate.authorizedSsmAddressCount, 0);
    await rig.adapter.close();
  });

  test('an E8 later than the guard is never decoded as the next read', () async {
    // N5. E8 echoes no address. The first read goes unanswered; its reply
    // comes after the 250 ms guard, behind the cable's aro for the next
    // request, the logger's AA, which it does not answer. Q1: the EA proves
    // nothing about the old E8 unless the ECU answers in order, which is not
    // measured, so no A8 goes out until five seconds after the first read
    // ended; the logger waits that out as a hold back, not a failure.
    final rig = OpenPortRig();
    await rig.bringUp();
    final clock = FakeTime();
    final target = PhysicalCanDiagnosticTarget(
      requestIdentifier: DiagnosticCanIdentifier.standard(0x7E0),
      expectedResponderIdentifier: DiagnosticCanIdentifier.standard(0x7E8),
    );
    final definition = (ssmLoadLoggerDefinition(
      syntheticLoggerBytes(),
    ) as SsmDefinitionLoaded).definition;
    // E1 = 1.0, P8 = 400/4, P1 = 255*100/255, P2 = 60-40.
    const stale = [0xE8, 0x3F, 0x80, 0, 0, 1, 0x90, 255, 60];
    // E1 = 2.0, P8 = 800/4, P1 = 0, P2 = 80-40.
    const fresh = [0xE8, 0x40, 0x00, 0, 0, 3, 0x20, 0, 80];
    var reads = 0;
    var lateOwed = false;
    rig.cable.onTransmit = (tx) {
      final late = lateOwed ? segmentedFrames(0x7E8, stale) : <Uint8List>[];
      lateOwed = false;
      if (tx.data.first == 0xAA) {
        return cat([...late, ...segmentedFrames(0x7E8, romRaiderInitVector)]);
      }
      reads += 1;
      if (reads == 1) {
        lateOwed = true;
        return const <int>[];
      }
      return cat([...late, ...segmentedFrames(0x7E8, fresh)]);
    };
    final samples = <SsmSample>[];
    final logger = SsmLogger(
      link: rig.link,
      target: target,
      ownership: OpenPortRig.owner,
      definition: definition,
      selections: const [
        SsmSelection('E1'),
        SsmSelection('P8'),
        SsmSelection('P1'),
        SsmSelection('P2'),
      ],
      budget: SsmLoggerBudget(
        minCycleInterval: const Duration(milliseconds: 10),
        requestTimeout: const Duration(milliseconds: 50),
        maxAddressesPerRequest: 64,
        maxConsecutiveFailures: 3,
        backoff: SsmBackoff(
          initial: const Duration(milliseconds: 10),
          max: const Duration(milliseconds: 10),
          multiplier: 1,
        ),
      ),
      clock: clock.clock,
      scheduler: clock,
      statsWindow: const Duration(seconds: 1),
      onSample: samples.add,
      onAuthorizedAddresses: (addresses) {
        if (addresses.isEmpty) {
          rig.gate.revokeSsmAddresses();
        } else {
          rig.gate.authorizeSsmAddresses(
            addresses,
            target: target,
            ownership: OpenPortRig.owner,
            generation: rig.link.connectionGeneration,
          );
        }
      },
    );
    expect(await logger.start(), isA<SsmStarted>());
    await clock.advance(Duration.zero);
    // The first read is on the bus and nothing answers inside its window.
    rig.clock.elapse(const Duration(milliseconds: 50));
    await settle();
    expect(samples.single.values['P8']!.status, SsmValueStatus.noAnswer);
    // The guard passes; then the next cycle is due: AA, then an A8 that the
    // link holds back.
    rig.clock.elapse(const Duration(milliseconds: 250));
    await clock.advance(const Duration(milliseconds: 10));
    await settle();
    expect(samples, hasLength(2));
    for (final value in samples.last.values.values) {
      expect(value.status, SsmValueStatus.stale);
    }
    expect(logger.stats.errors.values.fold<int>(0, (a, b) => a + b), 1);
    rig.clock.elapse(const Duration(milliseconds: 4750));
    await clock.advance(const Duration(milliseconds: 4750));
    await settle();
    expect(samples, hasLength(3));
    final values = samples.last.values;
    // Taking the late reply would give 1, 100, 100, 20.
    expect(
      [
        values['E1']!.scaled,
        values['P8']!.scaled,
        values['P1']!.scaled,
        values['P2']!.scaled,
      ],
      [2, 200, 0, 40],
    );
    expect(rig.cable.transmits.map((tx) => tx.data.first), [
      0xAA,
      0xA8,
      0xAA,
      0xA8,
    ]);
    // The late reply was seen and refused as no answer to AA.
    expect(rig.adapter.counters.messagesMismatched, 1);
    logger.stop();
    await rig.adapter.close();
  });
}
