library;

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/diagnostics/diagnostic_link.dart';
import 'package:torque_obd/ecu_studio/ssm/logger_definition.dart';
import 'package:torque_obd/ecu_studio/ssm/ssm_csv.dart';
import 'package:torque_obd/ecu_studio/ssm/ssm_logger.dart';

import 'support/fake_time.dart';
import 'support/scripted_diagnostic_link.dart';
import 'support/synthetic_logger_xml.dart';

void main() {
  group('ssmFormatFixed', () {
    test('pads and rounds to the requested digits', () {
      expect(ssmFormatFixed(750, 0), '750');
      expect(ssmFormatFixed(750, 2), '750.00');
      expect(ssmFormatFixed(-20, 1), '-20.0');
      expect(ssmFormatFixed(0.05, 3), '0.050');
      expect(ssmFormatFixed(1234.5678, 2), '1234.57');
      expect(ssmFormatFixed(0, 6), '0.000000');
      // 12800 / 255 = 50.19607843...
      expect(ssmFormatFixed(12800 / 255, 2), '50.20');
      expect(ssmFormatFixed(4294967294, 0), '4294967294');
    });

    test('exact binary ties round to the even neighbour', () {
      // 0.5, 1.5, 2.5 and 0.125 are exactly representable, so these are true
      // ties: half-even gives 0, 2, 2 and 0.12 (half-up would give 1, 2, 3
      // and 0.13).
      expect(ssmFormatFixed(0.5, 0), '0');
      expect(ssmFormatFixed(1.5, 0), '2');
      expect(ssmFormatFixed(2.5, 0), '2');
      expect(ssmFormatFixed(-2.5, 0), '-2');
      expect(ssmFormatFixed(0.125, 2), '0.12');
      expect(ssmFormatFixed(0.375, 2), '0.38');
    });

    test('non-ties round to nearest on the exact binary value', () {
      // The double nearest 2.675 is slightly below it, so it rounds down;
      // 2.676 rounds up.
      expect(ssmFormatFixed(2.675, 2), '2.67');
      expect(ssmFormatFixed(2.676, 2), '2.68');
      expect(ssmFormatFixed(0.51, 0), '1');
      expect(ssmFormatFixed(0.49, 0), '0');
    });

    test('a value that rounds to zero carries no minus sign', () {
      expect(ssmFormatFixed(-0.004, 2), '0.00');
      expect(ssmFormatFixed(-0.0, 0), '0');
      expect(ssmFormatFixed(-0.006, 2), '-0.01');
    });

    test('very small and very large magnitudes', () {
      // Smallest subnormal double.
      expect(ssmFormatFixed(5e-324, 6), '0.000000');
      // 2^53 exactly.
      expect(ssmFormatFixed(9007199254740992, 1), '9007199254740992.0');
    });

    test('refuses non-finite values and out-of-range digit counts', () {
      expect(() => ssmFormatFixed(double.nan, 0), throwsArgumentError);
      expect(() => ssmFormatFixed(double.infinity, 0), throwsArgumentError);
      expect(() => ssmFormatFixed(1, -1), throwsArgumentError);
      expect(() => ssmFormatFixed(1, 7), throwsArgumentError);
    });
  });

  group('export', () {
    late FakeTime time;
    late ScriptedDiagnosticLink link;
    late List<SsmSample> samples;
    late SsmStarted started;

    /// Produces real samples by running the logger against a script: cycle 1
    /// succeeds, cycle 2 gets a negative response, cycle 3 succeeds.
    setUp(() async {
      time = FakeTime();
      link = ScriptedDiagnosticLink(time);
      samples = [];
      final definition = (ssmLoadLoggerDefinition(
        syntheticLoggerBytes(),
      ) as SsmDefinitionLoaded).definition;
      final logger = SsmLogger(
        link: link,
        target: DiagnosticTarget.physicalCan(
          requestIdentifier: DiagnosticCanIdentifier.standard(0x7E0),
          expectedResponderIdentifier: DiagnosticCanIdentifier.standard(0x7E8),
        ) as PhysicalCanDiagnosticTarget,
        ownership: const DiagnosticOwnership(
          mode: DiagnosticOwnershipMode.polling,
        ),
        definition: definition,
        selections: const [
          SsmSelection('P8'),
          SsmSelection('P1'),
          SsmSelection('S1'),
        ],
        budget: SsmLoggerBudget(
          minCycleInterval: const Duration(milliseconds: 100),
          requestTimeout: const Duration(milliseconds: 50),
          maxAddressesPerRequest: 8,
          maxConsecutiveFailures: 3,
          backoff: SsmBackoff(
            initial: const Duration(milliseconds: 250),
            max: const Duration(seconds: 1),
            multiplier: 2,
          ),
        ),
        clock: time.clock,
        scheduler: time,
        onSample: samples.add,
        statsWindow: const Duration(seconds: 1),
      );
      link.script.addAll([
        LinkStep.reply(romRaiderInitVector),
        // P8 = 0x0BB8 (750 rpm), P1 = 0x80 (50.20 %), S1 = 0x08 (bit 3 set).
        LinkStep.reply([0xE8, 0x0B, 0xB8, 0x80, 0x08]),
        LinkStep.reply([0x7F, 0xA8, 0x22]),
        // P8 = 0x0FA2 (4002 / 4 = 1000.5 rpm, a tie that rounds to even),
        // P1 = 0xFF (100.00 %), S1 = 0x00.
        LinkStep.reply([0xE8, 0x0F, 0xA2, 0xFF, 0x00]),
      ]);
      final pending = logger.start();
      await time.flush();
      started = await pending as SsmStarted;
      time.nowMicros = 5000000;
      await time.advance(Duration.zero);
      await time.advance(const Duration(milliseconds: 100));
      await time.advance(const Duration(milliseconds: 250));
      logger.stop();
      expect(link.unscripted, 0);
      expect(samples.map((s) => s.sequence), [0, 1, 2]);
    });

    List<SsmCsvColumn> columns() => [
      for (final parameter in started.parameters)
        SsmCsvColumn.forParameter(parameter),
    ];

    test('golden output', () {
      // Hand-typed. Rows are at 5.0 s, 5.1 s and 5.35 s of fake time, so
      // 0, 100 and 350 ms after the first. The failed cycle is a row of
      // empty fields.
      const expected =
          'Time (msec),Test Speed (rpm),Test Load (%),Test Switch (On/Off)\n'
          '0,750,50.20,1\n'
          '100,,,\n'
          '350,1000,100.00,0\n';
      expect(ssmSamplesToCsv(columns: columns(), samples: samples), expected);
    });

    test('the ECU id appears only when asked for', () {
      final plain = ssmSamplesToCsv(columns: columns(), samples: samples);
      expect(plain.contains('5B125A4007'), isFalse);
      final withId = ssmSamplesToCsv(
        columns: columns(),
        samples: samples,
        ecuId: started.ecuId,
      );
      expect(withId.startsWith('# ECU ID: 5B125A4007\nTime (msec),'), isTrue);
      expect(withId.substring('# ECU ID: 5B125A4007\n'.length), plain);
      expect(
        () => ssmSamplesToCsv(
          columns: columns(),
          samples: samples,
          ecuId: 'TELLTALE0TEST0001',
        ),
        throwsArgumentError,
      );
    });

    test('names with commas, quotes and line breaks are quoted', () {
      final text = ssmSamplesToCsv(
        columns: [
          SsmCsvColumn(
            id: 'P8',
            name: 'Speed, engine',
            units: 'rpm',
            decimals: 0,
          ),
          SsmCsvColumn(id: 'P1', name: 'Load "calc"', units: '%', decimals: 1),
          SsmCsvColumn(id: 'S1', name: 'Two\nlines', units: 'u', decimals: 0),
        ],
        samples: [samples.first],
      );
      expect(
        text,
        'Time (msec),"Speed, engine (rpm)","Load ""calc"" (%)","Two\nlines (u)"\n'
        '0,750,50.2,1\n',
      );
    });

    test('a name that would start a spreadsheet formula is made inert', () {
      final text = ssmSamplesToCsv(
        columns: [
          SsmCsvColumn(
            id: 'P8',
            name: '=HYPERLINK(1)',
            units: 'u',
            decimals: 0,
          ),
          SsmCsvColumn(id: 'P1', name: '@cmd', units: 'u', decimals: 0),
        ],
        samples: const [],
      );
      expect(text, "Time (msec),'=HYPERLINK(1) (u),'@cmd (u)\n");
    });

    test('a column the sample does not contain is an empty field', () {
      final text = ssmSamplesToCsv(
        columns: [
          SsmCsvColumn(id: 'ABSENT', name: 'Gone', units: 'u', decimals: 0),
          SsmCsvColumn(id: 'P8', name: 'Speed', units: 'rpm', decimals: 1),
        ],
        samples: [samples.first],
      );
      expect(text, 'Time (msec),Gone (u),Speed (rpm)\n0,,750.0\n');
    });

    test('no samples gives the header only', () {
      expect(
        ssmSamplesToCsv(columns: columns(), samples: const []),
        'Time (msec),Test Speed (rpm),Test Load (%),Test Switch (On/Off)\n',
      );
    });

    test('decreasing timestamps are refused', () {
      expect(
        () => ssmSamplesToCsv(
          columns: columns(),
          samples: [samples[1], samples[0]],
        ),
        throwsArgumentError,
      );
    });

    test('column digit count is bounded', () {
      expect(
        () => SsmCsvColumn(id: 'a', name: 'a', units: 'a', decimals: 7),
        throwsArgumentError,
      );
    });
  });
}
