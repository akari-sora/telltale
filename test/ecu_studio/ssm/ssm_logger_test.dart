library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/diagnostics/diagnostic_link.dart';
import 'package:torque_obd/ecu_studio/ssm/logger_definition.dart';
import 'package:torque_obd/ecu_studio/ssm/ssm_logger.dart';

import 'support/fake_time.dart';
import 'support/scripted_diagnostic_link.dart';
import 'support/synthetic_logger_xml.dart';

const _ms = Duration(milliseconds: 1);

/// A scripted link that, like the OpenPort link, may hand a read an E8 that
/// was sent for an earlier one.
class _BarrierLink extends ScriptedDiagnosticLink
    implements SsmLateAnswerBarrier {
  _BarrierLink(super.time);
}

/// Budget used unless a test overrides it: 100 ms cycle, 50 ms timeout,
/// backoff 200 ms doubling to at most 500 ms, stop after 5 failures.
class _Harness {
  _Harness({
    List<SsmSelection> selections = const [
      SsmSelection('P8'),
      SsmSelection('P1'),
    ],
    int maxAddressesPerRequest = 8,
    int maxConsecutiveFailures = 5,
    SsmSampleSink? onSample,
    bool lateAnswerBarrier = false,
  }) {
    link = lateAnswerBarrier
        ? _BarrierLink(time)
        : ScriptedDiagnosticLink(time);
    logger = SsmLogger(
      link: link,
      target: target,
      ownership: ownership,
      definition: (ssmLoadLoggerDefinition(
        syntheticLoggerBytes(),
      ) as SsmDefinitionLoaded).definition,
      selections: selections,
      budget: SsmLoggerBudget(
        minCycleInterval: _ms * 100,
        requestTimeout: _ms * 50,
        maxAddressesPerRequest: maxAddressesPerRequest,
        maxConsecutiveFailures: maxConsecutiveFailures,
        backoff: SsmBackoff(initial: _ms * 200, max: _ms * 500, multiplier: 2),
      ),
      clock: time.clock,
      scheduler: time,
      onSample: onSample ?? samples.add,
      statsWindow: const Duration(seconds: 1),
      onStopped: stops.add,
      onAuthorizedAddresses: (addresses) {
        authorizations.add(addresses);
        requestsAtAuthorization.add(link.requests.length);
      },
    );
    addTearDown(() => expect(link.unscripted, 0));
  }

  static final target = DiagnosticTarget.physicalCan(
    requestIdentifier: DiagnosticCanIdentifier.standard(0x7E0),
    expectedResponderIdentifier: DiagnosticCanIdentifier.standard(0x7E8),
  ) as PhysicalCanDiagnosticTarget;
  static const ownership = DiagnosticOwnership(
    mode: DiagnosticOwnershipMode.polling,
    token: 'ssm-test-owner',
  );

  final FakeTime time = FakeTime();
  late final ScriptedDiagnosticLink link;
  late final SsmLogger logger;
  final List<SsmSample> samples = [];
  final List<SsmStopReason> stops = [];

  /// Every set announced for the link's gate, and how many requests had been
  /// sent when each was announced.
  final List<Set<int>> authorizations = [];
  final List<int> requestsAtAuthorization = [];

  /// Starts with the RomRaider init vector and returns the start result. The
  /// first cycle is scheduled but has not run.
  Future<SsmStartResult> start({LinkStep? init}) async {
    link.script.addFirst(init ?? LinkStep.reply(romRaiderInitVector));
    final pending = logger.start();
    await time.flush();
    return pending;
  }

  /// A good answer for the default selection: P8 = [hi, lo], P1 = [load].
  LinkStep good([int hi = 0x0B, int lo = 0xB8, int load = 0x80]) =>
      LinkStep.reply([0xE8, hi, lo, load]);

  List<int> get sendTimesMs => [for (final t in link.sendTimes) t ~/ 1000];
}

void main() {
  group('start', () {
    test('sends ECU init once, then reads the resolved addresses', () async {
      final h = _Harness();
      h.link.script.add(h.good());
      final result = await h.start() as SsmStarted;
      expect(result.ecuId, '5B125A4007');
      expect(result.parameters.map((p) => p.id), ['P8', 'P1']);
      expect(result.unavailable, isEmpty);
      expect(result.requestsPerCycle, 1);
      expect(h.logger.state, SsmLoggerState.running);

      final init = h.link.requests.single;
      expect(init.pdu.bytes, [0xAA]);
      expect(init.target, _Harness.target);
      expect(init.ownership, _Harness.ownership);
      expect(init.connectionGeneration, 7);
      expect(init.responseTimeout, _ms * 50);
      expect(init.deadline, isNull);
      expect(init.requiredCapabilities, {
        DiagnosticCapability.applicationPdu,
        DiagnosticCapability.physicalEcuAddressing,
      });

      await h.time.advance(Duration.zero);
      // P8 is 0x00000E..0x00000F, P1 is 0x000007.
      expect(h.link.sentBytes[1], [
        0xA8, 0x00, 0x00, 0x00, 0x0E, 0x00, 0x00, 0x0F, 0x00, 0x00, 0x07, //
      ]);
      final sample = h.samples.single;
      expect(sample.sequence, 0);
      expect(sample.values.keys, ['P8', 'P1']);
      expect(sample.values['P8']!.status, SsmValueStatus.ok);
      expect(sample.values['P8']!.rawBytes, [0x0B, 0xB8]);
      // 0x0BB8 = 3000; 3000 / 4 = 750.
      expect(sample.values['P8']!.scaled, 750.0);
      expect(sample.values['P1']!.rawBytes, [0x80]);
      expect(sample.values['P1']!.scaled, closeTo(50.196078, 1e-6));
      // The next cycle is waiting on the scheduler; stop removes it.
      expect(h.time.pendingCount, 1);
      h.logger.stop();
      expect(h.time.pendingCount, 0);
    });

    test('does nothing without the physical addressing capability', () async {
      final h = _Harness();
      h.link.capabilities = {DiagnosticCapability.applicationPdu};
      final result = await h.logger.start() as SsmStartRejected;
      expect(result.reason, SsmStartFailure.capabilityMissing);
      expect(h.link.requests, isEmpty);
      expect(h.logger.state, SsmLoggerState.idle);
    });

    test('an empty selection is rejected before any request', () async {
      final h = _Harness(selections: const []);
      final result = await h.logger.start() as SsmStartRejected;
      expect(result.reason, SsmStartFailure.noSelection);
      expect(h.link.requests, isEmpty);
    });

    test('a failed init is reported and not repeated', () async {
      Future<SsmStartFailure> failureFor(LinkStep init) async {
        final h = _Harness();
        final result = await h.start(init: init) as SsmStartRejected;
        await h.time.advance(const Duration(seconds: 10));
        expect(h.link.requests.length, 1);
        expect(h.samples, isEmpty);
        expect(h.logger.state, SsmLoggerState.idle);
        return result.reason;
      }

      expect(
        await failureFor(LinkStep.reply([0x7F, 0xAA, 0x13])),
        SsmStartFailure.initNegative,
      );
      expect(
        await failureFor(LinkStep.reply(romRaiderInitVector.sublist(0, 8))),
        SsmStartFailure.initMalformed,
      );
      expect(
        await failureFor(LinkStep.reply([0xE8, 0x00])),
        SsmStartFailure.initMalformed,
      );
      expect(
        await failureFor(LinkStep.status(DiagnosticResponseStatus.noData)),
        SsmStartFailure.initNoAnswer,
      );
      expect(
        await failureFor(LinkStep.reply(romRaiderInitVector, source: '7E9')),
        SsmStartFailure.initNoAnswer,
      );
      expect(
        await failureFor(LinkStep.fail(DiagnosticFailureKind.transportFailure)),
        SsmStartFailure.linkFailure,
      );
      expect(
        await failureFor(
          LinkStep.fail(DiagnosticFailureKind.retiredGeneration),
        ),
        SsmStartFailure.retired,
      );
    });

    test('init that never answers times out on the injected clock', () async {
      final h = _Harness();
      h.link.script.add(LinkStep.hold(HeldRequest()));
      final pending = h.logger.start();
      await h.time.advance(_ms * 49);
      expect(h.logger.state, SsmLoggerState.starting);
      await h.time.advance(_ms * 1);
      expect(
        (await pending as SsmStartRejected).reason,
        SsmStartFailure.initNoAnswer,
      );
      expect(h.link.requests.single.cancellation.isCancelled, isTrue);
    });

    test('unavailable selections are reported and never requested', () async {
      final h = _Harness(
        selections: const [
          SsmSelection('P_OFF'),
          SsmSelection('P1'),
          SsmSelection('E2'),
          SsmSelection('P_NOGATE'),
        ],
      );
      h.link.script.add(LinkStep.reply([0xE8, 0x80]));
      final result = await h.start() as SsmStarted;
      expect(result.parameters.map((p) => p.id), ['P1']);
      expect(result.unavailable, {
        'P_OFF': SsmUnavailableReason.capabilityBitClear,
        'E2': SsmUnavailableReason.ecuIdNotListed,
        'P_NOGATE': SsmUnavailableReason.noCapabilityGate,
      });
      await h.time.advance(Duration.zero);
      // Only P1's address 0x000007 is on the wire.
      expect(h.link.sentBytes[1], [0xA8, 0x00, 0x00, 0x00, 0x07]);
      expect(h.samples.single.values.keys, ['P1']);
      h.logger.stop();
    });

    test('nothing available means no read request at all', () async {
      final h = _Harness(
        selections: const [SsmSelection('P_OFF'), SsmSelection('NOPE')],
      );
      final result = await h.start() as SsmStartRejected;
      expect(result.reason, SsmStartFailure.nothingAvailable);
      expect(result.unavailable, {
        'P_OFF': SsmUnavailableReason.capabilityBitClear,
        'NOPE': SsmUnavailableReason.unknownId,
      });
      await h.time.advance(const Duration(seconds: 1));
      expect(h.link.requests.length, 1);
    });

    test('a second start while running is refused', () async {
      final h = _Harness();
      h.link.script.add(h.good());
      await h.start();
      final again = await h.logger.start() as SsmStartRejected;
      expect(again.reason, SsmStartFailure.alreadyActive);
      await h.time.advance(Duration.zero);
      expect(h.link.requests.length, 2);
      h.logger.stop();
    });
  });

  group('authorized addresses', () {
    test(
      'announced after init and before the first read, cleared on stop',
      () async {
        final h = _Harness(
          selections: const [
            SsmSelection('P8'),
            SsmSelection('P1'),
            SsmSelection('P_OFF'),
          ],
        );
        h.link.script.add(h.good());
        final result = await h.start() as SsmStarted;
        // P8 is 0x00000E..0x00000F, P1 is 0x000007; P_OFF (0x000020) is not
        // available on this ECU and must not be authorized.
        expect(result.authorizedAddresses, {0x00000E, 0x00000F, 0x000007});
        expect(h.authorizations, [
          {0x00000E, 0x00000F, 0x000007},
        ]);
        // Only the init request had gone out when the set was announced.
        expect(h.requestsAtAuthorization, [1]);
        expect(() => h.authorizations.single.add(1), throwsUnsupportedError);
        await h.time.advance(Duration.zero);
        h.logger.stop();
        h.logger.stop();
        expect(h.authorizations, [
          {0x00000E, 0x00000F, 0x000007},
          <int>{},
        ]);
      },
    );

    test('every address on the wire is in the announced set', () async {
      final h = _Harness(
        selections: const [
          SsmSelection('P8'),
          SsmSelection('P_F32'),
          SsmSelection('P_LE'),
          SsmSelection('S1'),
        ],
        maxAddressesPerRequest: 4,
      );
      h.link.script.addAll([
        LinkStep.reply([0xE8, 0x41, 0x20, 0x00, 0x00]),
        LinkStep.reply([0xE8, 0x0B, 0xB8, 0x34, 0x12]),
        LinkStep.reply([0xE8, 0x08]),
      ]);
      await h.start();
      await h.time.advance(Duration.zero);
      final onWire = <int>{};
      for (final bytes in h.link.sentBytes.skip(1)) {
        expect(bytes.sublist(0, 2), [0xA8, 0x00]);
        for (var i = 2; i < bytes.length; i += 3) {
          onWire.add((bytes[i] << 16) | (bytes[i + 1] << 8) | bytes[i + 2]);
        }
      }
      // Hand-listed from the synthetic definition: P8 0x0E-0x0F, P_F32
      // 0x40-0x43, P_LE 0x32-0x33, S1 0x62.
      expect(onWire, {0x0E, 0x0F, 0x40, 0x41, 0x42, 0x43, 0x32, 0x33, 0x62});
      expect(h.authorizations.first, onWire);
      h.logger.stop();
    });

    test('nothing is announced when the start is rejected', () async {
      final rejected = _Harness(selections: const [SsmSelection('P_OFF')]);
      await rejected.start();
      expect(rejected.authorizations, isEmpty);
      final negative = _Harness();
      await negative.start(init: LinkStep.reply([0x7F, 0xAA, 0x13]));
      expect(negative.authorizations, isEmpty);
      final tooWide = _Harness(maxAddressesPerRequest: 1);
      await tooWide.start();
      expect(tooWide.authorizations, isEmpty);
    });

    test('a self-stop and a retired run both clear the set', () async {
      final failing = _Harness(maxConsecutiveFailures: 1);
      failing.link.script.add(LinkStep.reply([0x7F, 0xA8, 0x22]));
      await failing.start();
      await failing.time.advance(Duration.zero);
      expect(failing.authorizations.last, isEmpty);
      expect(failing.authorizations.length, 2);

      final retired = _Harness();
      retired.link.script.add(retired.good());
      await retired.start();
      await retired.time.advance(Duration.zero);
      retired.link.connectionGeneration = 8;
      await retired.time.advance(_ms * 100);
      expect(retired.authorizations.last, isEmpty);
      expect(retired.authorizations.length, 2);
    });

    test(
      'a reconfigure clears the old set before announcing the new one',
      () async {
        final h = _Harness();
        h.link.script.add(h.good());
        await h.start();
        await h.time.advance(Duration.zero);
        h.link.script.addAll([
          LinkStep.reply(romRaiderInitVector),
          LinkStep.reply([0xE8, 0x5A]),
        ]);
        final pending = h.logger.reconfigure(const [SsmSelection('P2')]);
        await h.time.flush();
        await pending;
        expect(h.authorizations, [
          {0x00000E, 0x00000F, 0x000007},
          <int>{},
          {0x000008},
        ]);
        h.logger.stop();
      },
    );
  });

  group('packing', () {
    test(
      'uses the fewest requests and keeps multi-byte values together',
      () async {
        // Sizes in selection order: P8 = 2, P_F32 = 4, P_LE = 2, cap 4.
        // Filling in selection order would need three requests (2 | 4 | 2);
        // two are enough (4 | 2 + 2).
        final h = _Harness(
          selections: const [
            SsmSelection('P8'),
            SsmSelection('P_F32'),
            SsmSelection('P_LE'),
          ],
          maxAddressesPerRequest: 4,
        );
        h.link.script.addAll([
          // P_F32 at 0x000040..43: 0x41200000 = 10.0, times 2 = 20.
          LinkStep.reply([0xE8, 0x41, 0x20, 0x00, 0x00]),
          // P8 = 0x0BB8 -> 750; P_LE = 34 12 little-endian -> 4660.
          LinkStep.reply([0xE8, 0x0B, 0xB8, 0x34, 0x12]),
        ]);
        final result = await h.start() as SsmStarted;
        expect(result.requestsPerCycle, 2);
        await h.time.advance(Duration.zero);
        expect(h.link.sentBytes.sublist(1), [
          [
            0xA8, 0x00, 0x00, 0x00, 0x40, 0x00, 0x00, 0x41, 0x00, 0x00, 0x42, //
            0x00, 0x00, 0x43,
          ],
          [
            0xA8, 0x00, 0x00, 0x00, 0x0E, 0x00, 0x00, 0x0F, 0x00, 0x00, 0x32, //
            0x00, 0x00, 0x33,
          ],
        ]);
        final values = h.samples.single.values;
        // The sample keeps selection order whatever the request order was.
        expect(values.keys, ['P8', 'P_F32', 'P_LE']);
        expect(values['P8']!.scaled, 750.0);
        expect(values['P_F32']!.scaled, 20.0);
        expect(values['P_LE']!.scaled, 4660.0);
        h.logger.stop();
      },
    );

    test('one address per request when the budget says so', () async {
      final h = _Harness(
        selections: const [SsmSelection('P1'), SsmSelection('P2')],
        maxAddressesPerRequest: 1,
      );
      h.link.script.addAll([
        LinkStep.reply([0xE8, 0x80]),
        LinkStep.reply([0xE8, 0x5A]),
      ]);
      await h.start();
      await h.time.advance(Duration.zero);
      expect(h.link.sentBytes.sublist(1), [
        [0xA8, 0x00, 0x00, 0x00, 0x07],
        [0xA8, 0x00, 0x00, 0x00, 0x08],
      ]);
      expect(h.samples.single.values['P2']!.scaled, 50.0);
      h.logger.stop();
    });

    test('a parameter wider than the cap is refused, never split', () async {
      final h = _Harness(maxAddressesPerRequest: 1);
      final result = await h.start() as SsmStartRejected;
      expect(result.reason, SsmStartFailure.parameterExceedsRequestCap);
      await h.time.advance(const Duration(seconds: 1));
      expect(h.link.requests.length, 1);
    });
  });

  group('cycle failures', () {
    Future<SsmSample> failedSample(LinkStep step) async {
      final h = _Harness();
      h.link.script.addAll([h.good(), step]);
      await h.start();
      await h.time.advance(Duration.zero);
      await h.time.advance(_ms * 100);
      expect(h.samples.length, 2);
      h.logger.stop();
      return h.samples[1];
    }

    void expectAll(SsmSample sample, SsmValueStatus status) {
      expect(sample.values.keys, ['P8', 'P1']);
      for (final value in sample.values.values) {
        expect(value.status, status);
        // The previous cycle read 0B B8 / 80. None of it may reappear.
        expect(value.rawBytes, isEmpty);
        expect(value.scaled, isNull);
      }
    }

    test('short and long answers are malformed', () async {
      expectAll(
        await failedSample(LinkStep.reply([0xE8, 0x0B, 0xB8])),
        SsmValueStatus.malformed,
      );
      expectAll(
        await failedSample(LinkStep.reply([0xE8, 0x0B, 0xB8, 0x80, 0x00])),
        SsmValueStatus.malformed,
      );
      expectAll(
        await failedSample(LinkStep.reply([0xEA, 0x0B, 0xB8, 0x80])),
        SsmValueStatus.malformed,
      );
    });

    test('negative response', () async {
      expectAll(
        await failedSample(LinkStep.reply([0x7F, 0xA8, 0x22])),
        SsmValueStatus.negative,
      );
    });

    test('a message from another source address is no answer', () async {
      expectAll(
        await failedSample(
          LinkStep.reply([0xE8, 0x0B, 0xB8, 0x80], source: '7E9'),
        ),
        SsmValueStatus.noAnswer,
      );
      // Without a source address the origin is unknown.
      expectAll(
        await failedSample(
          LinkStep.reply([0xE8, 0x0B, 0xB8, 0x80], source: null),
        ),
        SsmValueStatus.noAnswer,
      );
      expectAll(
        await failedSample(
          LinkStep.messages([
            ([0xE8, 0x0B, 0xB8, 0x80], '7E8'),
          ], attributed: false),
        ),
        SsmValueStatus.noAnswer,
      );
    });

    test('the right answer is picked out from other sources', () async {
      final h = _Harness();
      h.link.script.add(
        LinkStep.messages([
          ([0xE8, 0x00, 0x00, 0x00], '7E9'),
          ([0xE8, 0x0B, 0xB8, 0x80], '7E8'),
        ]),
      );
      await h.start();
      await h.time.advance(Duration.zero);
      expect(h.samples.single.values['P8']!.scaled, 750.0);
      h.logger.stop();
    });

    test('two answers from the ECU are ambiguous', () async {
      expectAll(
        await failedSample(
          LinkStep.messages([
            ([0xE8, 0x0B, 0xB8, 0x80], '7E8'),
            ([0xE8, 0x0B, 0xB8, 0x81], '7E8'),
          ]),
        ),
        SsmValueStatus.malformed,
      );
    });

    test('a response for another request id is no answer', () async {
      expectAll(
        await failedSample(
          LinkStep.messages([
            ([0xE8, 0x0B, 0xB8, 0x80], '7E8'),
          ], requestIdOverride: 'someone-else'),
        ),
        SsmValueStatus.noAnswer,
      );
    });

    test('no data, link error and link exception are no answer', () async {
      expectAll(
        await failedSample(LinkStep.status(DiagnosticResponseStatus.noData)),
        SsmValueStatus.noAnswer,
      );
      expectAll(
        await failedSample(LinkStep.status(DiagnosticResponseStatus.error)),
        SsmValueStatus.noAnswer,
      );
      expectAll(
        await failedSample(
          LinkStep.fail(DiagnosticFailureKind.responseTimeout),
        ),
        SsmValueStatus.noAnswer,
      );
      expectAll(
        await failedSample(
          LinkStep.fail(DiagnosticFailureKind.transportFailure),
        ),
        SsmValueStatus.noAnswer,
      );
    });

    test(
      'a value that cannot be scaled is malformed but the cycle counts',
      () async {
        final h = _Harness(
          selections: const [SsmSelection('P_F32'), SsmSelection('P1')],
        );
        // 0x7FC00000 is a NaN.
        h.link.script.add(LinkStep.reply([0xE8, 0x7F, 0xC0, 0x00, 0x00, 0x80]));
        await h.start();
        await h.time.advance(Duration.zero);
        final values = h.samples.single.values;
        expect(values['P_F32']!.status, SsmValueStatus.malformed);
        expect(values['P_F32']!.rawBytes, [0x7F, 0xC0, 0x00, 0x00]);
        expect(values['P_F32']!.scaled, isNull);
        expect(values['P1']!.status, SsmValueStatus.ok);
        expect(h.logger.stats.cyclesSucceeded, 1);
        expect(h.logger.stats.decodeFailures, 1);
        h.logger.stop();
      },
    );

    test(
      'a cycle in which nothing could be scaled is a failed cycle',
      () async {
        // P_F32 alone, answered with NaN (0x7FC00000) every time. The wire is
        // fine, but no value is usable, so the run must back off and stop
        // instead of polling at full rate for ever.
        final h = _Harness(
          selections: const [SsmSelection('P_F32')],
          maxConsecutiveFailures: 3,
        );
        h.link.script.addAll([
          for (var i = 0; i < 3; i++)
            LinkStep.reply([0xE8, 0x7F, 0xC0, 0x00, 0x00]),
        ]);
        await h.start();
        await h.time.advance(Duration.zero);
        expect(
          h.samples.single.values['P_F32']!.status,
          SsmValueStatus.malformed,
        );
        expect(h.logger.stats.cyclesSucceeded, 0);
        // Next attempt only after the 200 ms backoff, not the 100 ms interval.
        await h.time.advance(_ms * 199);
        expect(h.sendTimesMs, [0, 0]);
        await h.time.advance(_ms * 1);
        expect(h.sendTimesMs, [0, 0, 200]);
        await h.time.advance(_ms * 400);
        expect(h.sendTimesMs, [0, 0, 200, 600]);
        expect(h.stops, [SsmStopReason.tooManyFailures]);
        expect(h.logger.stats.cyclesAttempted, 3);
        expect(h.logger.stats.cyclesSucceeded, 0);
        expect(h.logger.stats.decodeFailures, 3);
        expect(h.logger.stats.samplesPerSecond, 0);
      },
    );

    test(
      'later requests of a failed cycle are not sent and read stale',
      () async {
        final h = _Harness(
          selections: const [SsmSelection('P1'), SsmSelection('P2')],
          maxAddressesPerRequest: 1,
        );
        h.link.script.addAll([
          // Cycle 1: both fine.
          LinkStep.reply([0xE8, 0x80]),
          LinkStep.reply([0xE8, 0x5A]),
          // Cycle 2: first request negative; the second must not be sent.
          LinkStep.reply([0x7F, 0xA8, 0x22]),
        ]);
        await h.start();
        await h.time.advance(Duration.zero);
        await h.time.advance(_ms * 100);
        expect(h.link.requests.length, 4);
        final failed = h.samples[1].values;
        expect(failed['P1']!.status, SsmValueStatus.negative);
        expect(failed['P2']!.status, SsmValueStatus.stale);
        // Cycle 1 read 0x5A for P2; a stale value carries nothing.
        expect(failed['P2']!.rawBytes, isEmpty);
        expect(failed['P2']!.scaled, isNull);
        h.logger.stop();
      },
    );

    test(
      'an earlier request of the cycle that succeeded stays fresh',
      () async {
        final h = _Harness(
          selections: const [SsmSelection('P1'), SsmSelection('P2')],
          maxAddressesPerRequest: 1,
        );
        h.link.script.addAll([
          LinkStep.reply([0xE8, 0x81]),
          LinkStep.reply([0xE8, 0x5A, 0x00]),
        ]);
        await h.start();
        await h.time.advance(Duration.zero);
        final values = h.samples.single.values;
        expect(values['P1']!.status, SsmValueStatus.ok);
        expect(values['P1']!.rawBytes, [0x81]);
        expect(values['P2']!.status, SsmValueStatus.malformed);
        expect(h.logger.stats.cyclesSucceeded, 0);
        h.logger.stop();
      },
    );

    test('a failed cycle leaves a visible gap in time and sequence', () async {
      final h = _Harness();
      h.link.script.addAll([
        h.good(),
        LinkStep.reply([0x7F, 0xA8, 0x22]),
        h.good(0x0F, 0xA0, 0x10),
      ]);
      await h.start();
      h.time.nowMicros = 1000000;
      await h.time.advance(Duration.zero);
      await h.time.advance(_ms * 100);
      await h.time.advance(_ms * 200);
      expect(h.samples.map((s) => s.sequence), [0, 1, 2]);
      expect(h.samples.map((s) => s.timestampMicros), [
        1000000,
        1100000,
        1300000,
      ]);
      expect(h.samples[1].values['P8']!.status, SsmValueStatus.negative);
      // 0x0FA0 = 4000; 4000 / 4 = 1000.
      expect(h.samples[2].values['P8']!.scaled, 1000.0);
      h.logger.stop();
    });
  });

  group('a request the link holds back (P5)', () {
    // The link refused before sending anything and named when the request
    // may be made. That is no ECU failure.
    test('is waited out once and handed over again', () async {
      final h = _Harness();
      h.link.script.addAll([LinkStep.heldBack(_ms * 20), h.good()]);
      await h.start();
      await h.time.advance(Duration.zero);
      expect(h.sendTimesMs, [0, 0]);
      await h.time.advance(_ms * 20);
      expect(h.sendTimesMs, [0, 0, 20]);
      expect(h.samples.single.values['P8']!.scaled, 750.0);
      expect(h.logger.stats.errors, isEmpty);
      h.logger.stop();
    });

    test('held back twice, the cycle reads nothing and counts no failure', () async {
      final h = _Harness(maxConsecutiveFailures: 1);
      h.link.script.addAll([
        LinkStep.heldBack(_ms * 20),
        LinkStep.heldBack(_ms * 30),
        h.good(),
      ]);
      await h.start();
      await h.time.advance(Duration.zero);
      await h.time.advance(_ms * 20);
      for (final value in h.samples.single.values.values) {
        expect(value.status, SsmValueStatus.stale);
        expect(value.rawBytes, isEmpty);
      }
      expect(h.logger.state, SsmLoggerState.running);
      expect(h.logger.stats.errors, isEmpty);
      // The next cycle runs on the interval, with no backoff.
      await h.time.advance(_ms * 80);
      expect(h.sendTimesMs, [0, 0, 20, 100]);
      expect(h.samples[1].values['P8']!.scaled, 750.0);
      h.logger.stop();
    });

    test('a hold longer than the request timeout is not waited for', () async {
      final h = _Harness();
      // The harness request timeout is 50 ms.
      h.link.script.addAll([LinkStep.heldBack(_ms * 50), h.good()]);
      await h.start();
      await h.time.advance(Duration.zero);
      expect(h.samples.single.values['P8']!.status, SsmValueStatus.stale);
      await h.time.advance(_ms * 100);
      expect(h.sendTimesMs, [0, 0, 100]);
      expect(h.samples[1].values['P8']!.scaled, 750.0);
      h.logger.stop();
    });

    test('the next cycle waits as long as the link asked', () async {
      final h = _Harness();
      h.link.script.addAll([LinkStep.heldBack(_ms * 300), h.good()]);
      await h.start();
      await h.time.advance(Duration.zero);
      await h.time.advance(_ms * 299);
      expect(h.sendTimesMs, [0, 0]);
      await h.time.advance(_ms * 1);
      expect(h.sendTimesMs, [0, 0, 300]);
      h.logger.stop();
    });

    test('an init held back twice is refused as a busy link', () async {
      final h = _Harness();
      h.link.script.addAll([
        LinkStep.heldBack(_ms * 10),
        LinkStep.heldBack(_ms * 10),
      ]);
      final pending = h.logger.start();
      await h.time.advance(_ms * 10);
      final result = await pending as SsmStartRejected;
      expect(result.reason, SsmStartFailure.linkBusy);
      expect(h.sendTimesMs, [0, 10]);
    });
  });

  group('late-answer barrier', () {
    // N5. E8 echoes no address. On a link that may hand a read the E8 of an
    // earlier one, an unanswered read is followed by AA, and only an EA lets
    // the next A8 out.
    List<int> sentKinds(_Harness h) => [for (final b in h.link.sentBytes) b.first];

    test('an unanswered read is followed by AA and EA before the next A8', () async {
      final h = _Harness(lateAnswerBarrier: true);
      h.link.script.addAll([
        LinkStep.status(DiagnosticResponseStatus.noData),
        LinkStep.reply(romRaiderInitVector),
        h.good(0x0F, 0xA0, 0x10),
      ]);
      await h.start();
      await h.time.advance(Duration.zero);
      expect(h.samples.single.values['P8']!.status, SsmValueStatus.noAnswer);
      await h.time.advance(_ms * 200);
      expect(sentKinds(h), [0xAA, 0xA8, 0xAA, 0xA8]);
      // 0x0FA0 = 4000; 4000 / 4 = 1000.
      expect(h.samples[1].values['P8']!.scaled, 1000.0);
      expect(h.logger.stats.cyclesSucceeded, 1);
      h.logger.stop();
    });

    test('without EA no A8 is sent, and the barrier is owed again', () async {
      final h = _Harness(lateAnswerBarrier: true);
      h.link.script.addAll([
        LinkStep.status(DiagnosticResponseStatus.noData),
        // The AA is answered by the late E8 alone: that is no EA.
        LinkStep.reply([0xE8, 0x0B, 0xB8, 0x80]),
        LinkStep.reply(romRaiderInitVector),
        h.good(),
      ]);
      await h.start();
      await h.time.advance(Duration.zero);
      await h.time.advance(_ms * 200);
      expect(sentKinds(h), [0xAA, 0xA8, 0xAA]);
      for (final value in h.samples[1].values.values) {
        expect(value.status, SsmValueStatus.noAnswer);
        expect(value.rawBytes, isEmpty);
        expect(value.scaled, isNull);
      }
      // Second failure in a row: 400 ms.
      await h.time.advance(_ms * 400);
      expect(sentKinds(h), [0xAA, 0xA8, 0xAA, 0xAA, 0xA8]);
      expect(h.samples[2].values['P8']!.scaled, 750.0);
      h.logger.stop();
    });

    test('an answered read, a negative one too, owes no barrier', () async {
      final h = _Harness(lateAnswerBarrier: true);
      h.link.script.addAll([LinkStep.reply([0x7F, 0xA8, 0x22]), h.good()]);
      await h.start();
      await h.time.advance(Duration.zero);
      await h.time.advance(_ms * 200);
      expect(sentKinds(h), [0xAA, 0xA8, 0xA8]);
      expect(h.samples[1].values['P8']!.scaled, 750.0);
      h.logger.stop();
    });

    // P4. The recovery EA must still describe the ECU the run resolved its
    // addresses for: the same id, and the same capability bits for the
    // selection (P1 is gated by data byte 8 bit 7, P8 by bit 0).
    for (final (name, edit) in [
      ('another ECU id', (List<int> ea) => ea[8] = 0x08),
      ('a capability bit of the selection cleared', (List<int> ea) => ea[9] = 0x73),
    ]) {
      test('a recovery EA with $name stops the run and closes the gate', () async {
        final h = _Harness(lateAnswerBarrier: true);
        final changed = List<int>.of(romRaiderInitVector);
        edit(changed);
        h.link.script.addAll([
          LinkStep.status(DiagnosticResponseStatus.noData),
          LinkStep.reply(changed),
        ]);
        await h.start();
        await h.time.advance(Duration.zero);
        await h.time.advance(_ms * 200);
        expect(sentKinds(h), [0xAA, 0xA8, 0xAA]);
        expect(h.stops.map((reason) => reason.name), ['ecuChanged']);
        expect(h.logger.state, SsmLoggerState.stopped);
        expect(h.authorizations.last, isEmpty);
        expect(h.samples, hasLength(1));
        await h.time.advance(const Duration(seconds: 1));
        expect(h.link.requests, hasLength(3));
      });
    }

    test('a capability change outside the selection does not stop the run', () async {
      final h = _Harness(lateAnswerBarrier: true);
      // Bit 3 of data byte 8 gates P_OFF only.
      final changed = List<int>.of(romRaiderInitVector)..[9] = 0xFB;
      h.link.script.addAll([
        LinkStep.status(DiagnosticResponseStatus.noData),
        LinkStep.reply(changed),
        h.good(),
      ]);
      await h.start();
      await h.time.advance(Duration.zero);
      await h.time.advance(_ms * 200);
      expect(sentKinds(h), [0xAA, 0xA8, 0xAA, 0xA8]);
      expect(h.samples[1].values['P8']!.scaled, 750.0);
      expect(h.logger.state, SsmLoggerState.running);
      h.logger.stop();
    });

    test('a link that delivers no late answer gets no barrier', () async {
      final h = _Harness();
      h.link.script.addAll([
        LinkStep.status(DiagnosticResponseStatus.noData),
        h.good(),
      ]);
      await h.start();
      await h.time.advance(Duration.zero);
      await h.time.advance(_ms * 200);
      expect(sentKinds(h), [0xAA, 0xA8, 0xA8]);
      h.logger.stop();
    });
  });

  group('backoff', () {
    test('delays follow initial * 2^(n-1), capped, step by step', () {
      final backoff = SsmBackoff(
        initial: _ms * 200,
        max: _ms * 500,
        multiplier: 2,
      );
      expect(backoff.delayAfter(1), _ms * 200);
      expect(backoff.delayAfter(2), _ms * 400);
      expect(backoff.delayAfter(3), _ms * 500);
      expect(backoff.delayAfter(4), _ms * 500);
      expect(backoff.delayAfter(60), _ms * 500);
      expect(() => backoff.delayAfter(0), throwsArgumentError);
      final flat = SsmBackoff(initial: _ms * 30, max: _ms * 90, multiplier: 1);
      expect(flat.delayAfter(9), _ms * 30);
      // A factor of 1 never grows, so the answer does not depend on walking
      // the count: this returns at once even for an absurd count.
      expect(flat.delayAfter(0x3FFFFFFFFFFFFFFF), _ms * 30);
      // 3 ms * 3 = 9 ms is exactly the cap; one more step would be 27 ms.
      final exact = SsmBackoff(initial: _ms * 3, max: _ms * 9, multiplier: 3);
      expect(exact.delayAfter(2), _ms * 9);
      expect(exact.delayAfter(3), _ms * 9);
      // A factor near 2^62 would wrap a 64-bit product; the delay must stay
      // at the cap instead of going small or negative.
      final huge = SsmBackoff(
        initial: _ms * 200,
        max: const Duration(hours: 1),
        multiplier: 0x3FFFFFFFFFFFFFFF,
      );
      expect(huge.delayAfter(1), _ms * 200);
      for (final n in [2, 3, 4, 50]) {
        expect(huge.delayAfter(n), const Duration(hours: 1), reason: '$n');
      }
    });

    test(
      'negative responses are spaced by the backoff, then it stops',
      () async {
        final h = _Harness();
        h.link.script.addAll([
          for (var i = 0; i < 5; i++) LinkStep.reply([0x7F, 0xA8, 0x22]),
        ]);
        await h.start();
        // Init at 0 ms, first read at 0 ms.
        await h.time.advance(Duration.zero);
        expect(h.sendTimesMs, [0, 0]);
        // 1st failure -> 200 ms. Nothing is sent before that.
        await h.time.advance(_ms * 199);
        expect(h.sendTimesMs, [0, 0]);
        await h.time.advance(_ms * 1);
        expect(h.sendTimesMs, [0, 0, 200]);
        // 2nd failure -> 400 ms later, at 600.
        await h.time.advance(_ms * 399);
        expect(h.sendTimesMs, [0, 0, 200]);
        await h.time.advance(_ms * 1);
        expect(h.sendTimesMs, [0, 0, 200, 600]);
        // 3rd failure -> capped at 500 ms, at 1100.
        await h.time.advance(_ms * 499);
        expect(h.sendTimesMs, [0, 0, 200, 600]);
        await h.time.advance(_ms * 1);
        expect(h.sendTimesMs, [0, 0, 200, 600, 1100]);
        expect(h.logger.state, SsmLoggerState.running);
        expect(h.stops, isEmpty);
        // 4th failure -> 500 ms, at 1600: the 5th failure in a row stops it.
        await h.time.advance(_ms * 500);
        expect(h.sendTimesMs, [0, 0, 200, 600, 1100, 1600]);
        expect(h.logger.state, SsmLoggerState.stopped);
        expect(h.logger.stopReason, SsmStopReason.tooManyFailures);
        expect(h.stops, [SsmStopReason.tooManyFailures]);
        expect(h.samples.length, 5);
        expect(h.logger.stats.errors, {SsmErrorKind.negative: 5});
        // Nothing more is ever sent.
        await h.time.advance(const Duration(seconds: 30));
        expect(h.link.requests.length, 6);
        expect(h.time.pendingCount, 0);
      },
    );

    test('a success resets the failure count and the delay', () async {
      final h = _Harness(maxConsecutiveFailures: 2);
      h.link.script.addAll([
        LinkStep.reply([0x7F, 0xA8, 0x22]),
        h.good(),
        LinkStep.reply([0x7F, 0xA8, 0x22]),
        h.good(),
      ]);
      await h.start();
      await h.time.advance(Duration.zero);
      await h.time.advance(_ms * 200);
      await h.time.advance(_ms * 100);
      // The second failure again waits the initial 200 ms, not 400.
      await h.time.advance(_ms * 200);
      expect(h.sendTimesMs, [0, 0, 200, 300, 500]);
      expect(h.logger.state, SsmLoggerState.running);
      expect(h.logger.stats.cyclesAttempted, 4);
      expect(h.logger.stats.cyclesSucceeded, 2);
      h.logger.stop();
    });

    test('successful cycles are spaced by the minimum interval', () async {
      final h = _Harness();
      h.link.script.addAll([
        h.good(),
        // Answered 30 ms after it was sent.
        LinkStep.reply([0xE8, 0x0B, 0xB8, 0x80], delay: _ms * 30),
        h.good(),
      ]);
      await h.start();
      await h.time.advance(Duration.zero);
      await h.time.advance(_ms * 99);
      expect(h.sendTimesMs, [0, 0]);
      await h.time.advance(_ms * 1);
      expect(h.sendTimesMs, [0, 0, 100]);
      // The slow cycle started at 100; the next starts at 200, not 230.
      await h.time.advance(_ms * 100);
      expect(h.sendTimesMs, [0, 0, 100, 200]);
      expect(h.samples.map((s) => s.timestampMicros), [0, 130000, 200000]);
      h.logger.stop();
    });
  });

  group('timeout', () {
    test('a silent link is a no-answer sample at the timeout', () async {
      final h = _Harness();
      final held = HeldRequest();
      h.link.script.add(LinkStep.hold(held));
      await h.start();
      await h.time.advance(_ms * 49);
      expect(h.samples, isEmpty);
      await h.time.advance(_ms * 1);
      expect(h.samples.single.values['P8']!.status, SsmValueStatus.noAnswer);
      expect(h.samples.single.timestampMicros, 50000);
      expect(held.request!.cancellation.isCancelled, isTrue);
      expect(h.logger.stats.errors, {SsmErrorKind.timeout: 1});

      // The link still holds the request. The next attempt (backoff 200 ms
      // after the failure at 50 ms) must not stack a second one on it.
      await h.time.advance(_ms * 200);
      expect(h.link.requests.length, 2);
      expect(h.samples.length, 2);
      expect(h.samples[1].values['P8']!.status, SsmValueStatus.noAnswer);

      // The late answer is dropped: no sample carries its bytes.
      held.answer([0xE8, 0x0B, 0xB8, 0x80]);
      await h.time.flush();
      expect(h.samples.length, 2);
      // With the link free again the next attempt goes out (400 ms after the
      // second failure at 250 ms).
      h.link.script.add(h.good());
      await h.time.advance(_ms * 400);
      expect(h.sendTimesMs, [0, 0, 650]);
      expect(h.samples[2].values['P8']!.scaled, 750.0);
      h.logger.stop();
    });
  });

  group('stop', () {
    test(
      'mid-request stop cancels, is idempotent and drops the answer',
      () async {
        final h = _Harness();
        final held = HeldRequest();
        h.link.script.add(LinkStep.hold(held));
        await h.start();
        await h.time.advance(Duration.zero);
        expect(held.request!.cancellation.isCancelled, isFalse);

        h.logger.stop();
        h.logger.stop();
        expect(held.request!.cancellation.isCancelled, isTrue);
        expect(h.logger.state, SsmLoggerState.stopped);
        expect(h.logger.stopReason, SsmStopReason.requested);
        expect(h.stops, [SsmStopReason.requested]);

        held.answer([0xE8, 0x0B, 0xB8, 0x80]);
        await h.time.advance(const Duration(seconds: 5));
        expect(h.samples, isEmpty);
        expect(h.link.requests.length, 2);
        expect(h.time.pendingCount, 0);
      },
    );

    test('stop before start and after self-stop is harmless', () async {
      final h = _Harness(maxConsecutiveFailures: 1);
      h.logger.stop();
      expect(h.logger.state, SsmLoggerState.idle);
      expect(h.stops, isEmpty);
      h.link.script.add(LinkStep.reply([0x7F, 0xA8, 0x22]));
      await h.start();
      await h.time.advance(Duration.zero);
      expect(h.stops, [SsmStopReason.tooManyFailures]);
      h.logger.stop();
      expect(h.stops, [SsmStopReason.tooManyFailures]);
      expect(h.logger.stopReason, SsmStopReason.tooManyFailures);
    });

    test(
      'stop during init makes start report it and send nothing more',
      () async {
        final h = _Harness();
        final held = HeldRequest();
        h.link.script.add(LinkStep.hold(held));
        final pending = h.logger.start();
        await h.time.flush();
        h.logger.stop();
        held.answer(romRaiderInitVector);
        final result = await pending as SsmStartRejected;
        expect(result.reason, SsmStartFailure.stoppedDuringStart);
        await h.time.advance(const Duration(seconds: 1));
        expect(h.link.requests.length, 1);
      },
    );

    test('stop from inside the sample callback ends the run', () async {
      late final _Harness h;
      h = _Harness(
        onSample: (sample) {
          h.samples.add(sample);
          h.logger.stop();
        },
      );
      h.link.script.add(h.good());
      await h.start();
      await h.time.advance(const Duration(seconds: 1));
      expect(h.samples.length, 1);
      expect(h.link.requests.length, 2);
    });
  });

  group('generation', () {
    test('a generation change stops with retired before any request', () async {
      final h = _Harness();
      h.link.script.add(h.good());
      await h.start();
      await h.time.advance(Duration.zero);
      h.link.connectionGeneration = 8;
      await h.time.advance(_ms * 100);
      expect(h.logger.stopReason, SsmStopReason.retired);
      expect(h.stops, [SsmStopReason.retired]);
      expect(h.link.requests.length, 2);
      expect(h.samples.length, 1);
    });

    test(
      'the link reporting a retired generation stops without a sample',
      () async {
        final h = _Harness();
        h.link.script.add(
          LinkStep.fail(DiagnosticFailureKind.retiredGeneration),
        );
        await h.start();
        await h.time.advance(Duration.zero);
        expect(h.logger.stopReason, SsmStopReason.retired);
        expect(h.samples, isEmpty);
      },
    );

    test('a response accepted under another generation is not used', () async {
      // Only the accepted-generation stamp differs; the provenance stamp
      // still names the logger's generation.
      final h = _Harness();
      h.link.script.add(
        LinkStep.messages([
          ([0xE8, 0x0B, 0xB8, 0x80], '7E8'),
        ], acceptedGenerationOverride: 6),
      );
      await h.start();
      await h.time.advance(Duration.zero);
      expect(h.logger.stopReason, SsmStopReason.retired);
      expect(h.samples, isEmpty);
    });

    test(
      'a response whose provenance names another generation is not used',
      () async {
        // Only the provenance stamp differs.
        final h = _Harness();
        h.link.script.add(
          LinkStep.messages([
            ([0xE8, 0x0B, 0xB8, 0x80], '7E8'),
          ], provenanceGenerationOverride: 6),
        );
        await h.start();
        await h.time.advance(Duration.zero);
        expect(h.logger.stopReason, SsmStopReason.retired);
        expect(h.samples, isEmpty);
      },
    );

    test(
      'a read answered after the connection changed is never emitted',
      () async {
        final h = _Harness();
        final held = HeldRequest();
        h.link.script.add(LinkStep.hold(held));
        await h.start();
        await h.time.advance(Duration.zero);
        // The connection is replaced while the read is in flight. The answer
        // that then arrives is stamped with the generation it was requested
        // under (7), which is what the logger captured, so only the live
        // generation (now 8) shows that it is old.
        h.link.connectionGeneration = 8;
        held.answer([0xE8, 0x0B, 0xB8, 0x80]);
        await h.time.flush();
        expect(h.samples, isEmpty);
        expect(h.logger.stopReason, SsmStopReason.retired);
        expect(h.stops, [SsmStopReason.retired]);
        await h.time.advance(const Duration(seconds: 2));
        expect(h.link.requests.length, 2);
      },
    );

    test(
      'a failure reported after the connection changed is not a sample either',
      () async {
        final h = _Harness();
        final held = HeldRequest();
        h.link.script.add(LinkStep.hold(held));
        await h.start();
        await h.time.advance(Duration.zero);
        h.link.connectionGeneration = 8;
        held.fail(DiagnosticFailureKind.transportFailure);
        await h.time.flush();
        expect(h.samples, isEmpty);
        expect(h.logger.stopReason, SsmStopReason.retired);
      },
    );

    test(
      'a second request of a cycle is not sent after the connection changed',
      () async {
        final h = _Harness(
          selections: const [SsmSelection('P1'), SsmSelection('P2')],
          maxAddressesPerRequest: 1,
        );
        final held = HeldRequest();
        h.link.script.add(LinkStep.hold(held));
        await h.start();
        await h.time.advance(Duration.zero);
        h.link.connectionGeneration = 8;
        held.answer([0xE8, 0x80]);
        await h.time.flush();
        // Init plus the first read only.
        expect(h.link.requests.length, 2);
        expect(h.samples, isEmpty);
        expect(h.logger.stopReason, SsmStopReason.retired);
      },
    );

    test(
      'an init answered after the connection changed starts nothing',
      () async {
        final h = _Harness();
        final held = HeldRequest();
        h.link.script.add(LinkStep.hold(held));
        final pending = h.logger.start();
        await h.time.flush();
        h.link.connectionGeneration = 8;
        held.answer(romRaiderInitVector);
        await h.time.flush();
        expect(
          (await pending as SsmStartRejected).reason,
          SsmStartFailure.retired,
        );
        await h.time.advance(const Duration(seconds: 1));
        expect(h.link.requests.length, 1);
        expect(h.logger.state, SsmLoggerState.idle);
      },
    );
  });

  test(
    'planning respects the advertised link cap as well as the budget',
    () async {
      final h = _Harness(maxAddressesPerRequest: 32);
      h.link.maxSsmAddressesPerRequest = 2;
      final started = await h.start() as SsmStarted;
      expect(started.requestsPerCycle, 2);
      h.link.script.addAll([
        LinkStep.reply([0xE8, 0x10, 0]),
        LinkStep.reply([0xE8, 0x58]),
      ]);
      await h.time.advance(Duration.zero);
      expect(h.link.sentBytes, [
        [0xAA],
        [0xA8, 0, 0, 0, 14, 0, 0, 15],
        [0xA8, 0, 0, 0, 7],
      ]);
      h.logger.stop();
    },
  );

  group('reconfigure', () {
    test(
      'generation change while draining cannot initialize another ECU',
      () async {
        final h = _Harness();
        final held = HeldRequest();
        h.link.script.add(LinkStep.hold(held));
        await h.start();
        await h.time.advance(Duration.zero);
        final next = h.logger.reconfigure(const [SsmSelection('P2')]);
        h.link.connectionGeneration = 8;
        h.link.script.add(LinkStep.reply(romRaiderInitVector));
        held.answer([0xE8, 0, 0, 0]);
        await h.time.flush();
        expect(
          (await next as SsmStartRejected).reason,
          SsmStartFailure.retired,
        );
        expect(h.link.sentBytes, hasLength(2));
        expect(h.samples, isEmpty);
      },
    );

    test('stop while draining cancels the pending reconfiguration', () async {
      final h = _Harness();
      final held = HeldRequest();
      h.link.script.add(LinkStep.hold(held));
      await h.start();
      await h.time.advance(Duration.zero);
      final next = h.logger.reconfigure(const [SsmSelection('P2')]);
      h.logger.stop();
      h.link.script.add(LinkStep.reply(romRaiderInitVector));
      held.answer([0xE8, 0, 0, 0]);
      await h.time.flush();
      expect(
        (await next as SsmStartRejected).reason,
        SsmStartFailure.stoppedDuringStart,
      );
      expect(h.link.requests, hasLength(2));
    });
    test('is stop plus start with a fresh init and a new plan', () async {
      final h = _Harness();
      h.link.script.add(h.good());
      await h.start();
      await h.time.advance(Duration.zero);
      expect(h.samples.single.values.keys, ['P8', 'P1']);

      h.link.script.addAll([
        LinkStep.reply(romRaiderInitVector),
        LinkStep.reply([0xE8, 0x5A]),
      ]);
      final pending = h.logger.reconfigure(const [SsmSelection('P2')]);
      await h.time.flush();
      final result = await pending as SsmStarted;
      expect(h.stops, [SsmStopReason.requested]);
      expect(result.parameters.map((p) => p.id), ['P2']);
      await h.time.advance(Duration.zero);
      expect(h.link.sentBytes.sublist(2), [
        [0xAA],
        [0xA8, 0x00, 0x00, 0x00, 0x08],
      ]);
      // A new run numbers its samples from zero and has fresh counters.
      expect(h.samples[1].sequence, 0);
      expect(h.samples[1].values.keys, ['P2']);
      expect(h.logger.stats.cyclesAttempted, 1);
      // The old plan's cycle (due at 100 ms) never fires.
      h.link.script.add(LinkStep.reply([0xE8, 0x5B]));
      await h.time.advance(_ms * 100);
      expect(h.link.sentBytes.last, [0xA8, 0x00, 0x00, 0x00, 0x08]);
      h.logger.stop();
    });

    test('waits for an in-flight request to be released first', () async {
      final h = _Harness();
      final held = HeldRequest();
      h.link.script.add(LinkStep.hold(held));
      await h.start();
      await h.time.advance(Duration.zero);

      h.link.script.addAll([
        LinkStep.reply(romRaiderInitVector),
        LinkStep.reply([0xE8, 0x5A]),
      ]);
      final pending = h.logger.reconfigure(const [SsmSelection('P2')]);
      await h.time.flush();
      // The old request is still out: no new init yet.
      expect(h.link.requests.length, 2);
      held.fail(DiagnosticFailureKind.cancelled);
      await h.time.flush();
      expect(await pending, isA<SsmStarted>());
      expect(h.link.sentBytes[2], [0xAA]);
      await h.time.advance(Duration.zero);
      // Only the new run's sample exists; the cancelled read produced none.
      expect(h.samples.single.values.keys, ['P2']);
      h.logger.stop();
    });

    test('gives up with linkBusy when the link never releases it', () async {
      final h = _Harness();
      h.link.script.add(LinkStep.hold(HeldRequest()));
      await h.start();
      await h.time.advance(Duration.zero);
      final pending = h.logger.reconfigure(const [SsmSelection('P2')]);
      await h.time.advance(_ms * 50);
      expect(
        (await pending as SsmStartRejected).reason,
        SsmStartFailure.linkBusy,
      );
      expect(h.link.requests.length, 2);
    });

    test('changing the caller list after construction has no effect', () async {
      final selections = [const SsmSelection('P1')];
      final h = _Harness(selections: selections);
      selections.add(const SsmSelection('P2'));
      h.link.script.add(LinkStep.reply([0xE8, 0x80]));
      final result = await h.start() as SsmStarted;
      expect(result.parameters.map((p) => p.id), ['P1']);
      await h.time.advance(Duration.zero);
      h.logger.stop();
    });
  });

  group('backpressure', () {
    test('a slow consumer makes cycles skip, not queue', () async {
      final gate = Completer<void>();
      late final _Harness h;
      h = _Harness(
        onSample: (sample) {
          h.samples.add(sample);
          return h.samples.length == 1 ? gate.future : null;
        },
      );
      h.link.script.add(h.good());
      await h.start();
      await h.time.advance(Duration.zero);
      expect(h.samples.length, 1);

      // Cycles due at 100, 200 and 300 ms find the consumer busy.
      await h.time.advance(_ms * 300);
      expect(h.link.requests.length, 2);
      expect(h.samples.length, 1);
      expect(h.logger.stats.skippedCycles, 3);
      expect(h.logger.stats.cyclesAttempted, 1);
      // Exactly one cycle check is pending: nothing accumulates.
      expect(h.time.pendingCount, 1);

      gate.complete();
      h.link.script.add(h.good(0x0F, 0xA0, 0x10));
      await h.time.advance(_ms * 100);
      expect(h.sendTimesMs, [0, 0, 400]);
      expect(h.samples.length, 2);
      // Skipped cycles took no sequence number.
      expect(h.samples[1].sequence, 1);
      expect(h.samples[1].values['P8']!.scaled, 1000.0);
      expect(h.logger.stats.skippedCycles, 3);
      h.logger.stop();
    });

    test(
      'a restart does not deliver while the old consumer call is pending',
      () async {
        final oldGate = Completer<void>();
        var inFlight = 0;
        var mostInFlight = 0;
        late final _Harness h;
        h = _Harness(
          onSample: (sample) async {
            h.samples.add(sample);
            inFlight++;
            if (inFlight > mostInFlight) mostInFlight = inFlight;
            if (h.samples.length == 1) await oldGate.future;
            inFlight--;
          },
        );
        h.link.script.add(h.good());
        await h.start();
        await h.time.advance(Duration.zero);
        expect(h.samples.length, 1);

        // Restart while the first run's consumer call has not returned.
        h.link.script.add(LinkStep.reply(romRaiderInitVector));
        final pending = h.logger.reconfigure(const [SsmSelection('P2')]);
        await h.time.flush();
        expect(await pending, isA<SsmStarted>());
        // The new run's cycles find the consumer busy: no read is sent and
        // nothing is delivered on top of the pending call.
        await h.time.advance(_ms * 250);
        expect(h.link.sentBytes.length, 3);
        expect(h.samples.length, 1);
        expect(h.logger.stats.skippedCycles, 3);
        expect(mostInFlight, 1);

        oldGate.complete();
        h.link.script.add(LinkStep.reply([0xE8, 0x5A]));
        await h.time.advance(_ms * 100);
        expect(h.samples.length, 2);
        expect(h.samples[1].values.keys, ['P2']);
        expect(mostInFlight, 1);
        h.logger.stop();
      },
    );

    test('an old consumer failure releases backpressure without stopping a new run', () async {
      final oldGate = Completer<void>();
      late final _Harness h;
      h = _Harness(
        onSample: (sample) {
          h.samples.add(sample);
          return h.samples.length == 1 ? oldGate.future : null;
        },
      );
      h.link.script.add(h.good());
      await h.start();
      await h.time.advance(Duration.zero);
      h.link.script.add(LinkStep.reply(romRaiderInitVector));
      final pending = h.logger.reconfigure(const [SsmSelection('P2')]);
      await h.time.flush();
      await pending;
      oldGate.completeError(StateError('consumer'));
      h.link.script.add(LinkStep.reply([0xE8, 0x5A]));
      await h.time.advance(Duration.zero);
      expect(h.stops, [SsmStopReason.requested]);
      expect(h.link.sentBytes.length, 4);
      expect(h.samples.length, 2);
      h.logger.stop();
    });

    test('a consumer that throws stops the run', () async {
      final h = _Harness(onSample: (_) => throw StateError('consumer'));
      h.link.script.add(h.good());
      await h.start();
      await h.time.advance(const Duration(seconds: 1));
      expect(h.stops, [SsmStopReason.consumerFailed]);
      expect(h.link.requests.length, 2);
    });

    test('a consumer whose future fails stops the run', () async {
      final h = _Harness(
        onSample: (_) => Future<void>.error(StateError('consumer')),
      );
      h.link.script.add(h.good());
      await h.start();
      await h.time.advance(const Duration(seconds: 1));
      expect(h.stops, [SsmStopReason.consumerFailed]);
      expect(h.link.requests.length, 2);
    });
  });

  group('stats', () {
    test('latency percentiles and sample rate from the fake clock', () async {
      final h = _Harness();
      // Answered requests take 5 ms (init), then 10, 20, 30 and 40 ms.
      h.link.script.addAll([
        for (final delay in [10, 20, 30, 40])
          LinkStep.reply([0xE8, 0x0B, 0xB8, 0x80], delay: _ms * delay),
      ]);
      h.link.script.addFirst(
        LinkStep.reply(romRaiderInitVector, delay: _ms * 5),
      );
      final pending = h.logger.start();
      await h.time.advance(_ms * 5);
      await pending;
      expect(h.logger.stats.latencyP50Micros, 5000);
      expect(h.logger.stats.samplesPerSecond, 0);
      // Cycles start at 5, 105, 205 and 305 ms and finish at 15, 125, 235
      // and 345 ms.
      await h.time.advance(_ms * 395);
      expect(h.time.nowMicros, 400000);
      expect(h.samples.map((s) => s.timestampMicros), [
        15000,
        125000,
        235000,
        345000,
      ]);
      h.logger.stop();
      final stats = h.logger.stats;
      expect(stats.cyclesAttempted, 4);
      expect(stats.cyclesSucceeded, 4);
      expect(stats.skippedCycles, 0);
      expect(stats.errors, isEmpty);
      // Sorted latencies in ms: 5, 10, 20, 30, 40. Nearest rank:
      // p50 -> ceil(0.50 * 5) = 3rd = 20 ms; p95 -> ceil(4.75) = 5th = 40 ms.
      expect(stats.latencyP50Micros, 20000);
      expect(stats.latencyP95Micros, 40000);
      // Four samples inside the last second.
      expect(stats.samplesPerSecond, 4.0);

      // 800 ms later the window is (200 ms, 1200 ms]: only the samples at
      // 235 and 345 ms remain, 2 per second.
      await h.time.advance(_ms * 800);
      expect(h.logger.stats.samplesPerSecond, 2.0);
      await h.time.advance(_ms * 200);
      expect(h.logger.stats.samplesPerSecond, 0.0);
    });

    test('no latency before the first answer', () {
      final h = _Harness();
      expect(h.logger.stats.latencyP50Micros, isNull);
      expect(h.logger.stats.latencyP95Micros, isNull);
      expect(h.logger.stats.cyclesAttempted, 0);
    });
  });

  group('configuration', () {
    test('budget and backoff reject impossible values', () {
      SsmBackoff backoff() =>
          SsmBackoff(initial: _ms * 10, max: _ms * 20, multiplier: 2);
      SsmLoggerBudget budget({
        Duration interval = const Duration(milliseconds: 10),
        Duration timeout = const Duration(milliseconds: 10),
        int addresses = 1,
        int failures = 1,
      }) => SsmLoggerBudget(
        minCycleInterval: interval,
        requestTimeout: timeout,
        maxAddressesPerRequest: addresses,
        maxConsecutiveFailures: failures,
        backoff: backoff(),
      );

      expect(budget().maxAddressesPerRequest, 1);
      expect(budget(addresses: 1364).maxAddressesPerRequest, 1364);
      expect(() => budget(interval: Duration.zero), throwsArgumentError);
      expect(() => budget(timeout: Duration.zero), throwsArgumentError);
      // The VM timer keeps whole milliseconds only, so 999 microseconds
      // would become a zero delay. One millisecond is the smallest accepted.
      const justUnder = Duration(microseconds: 999);
      const oneMs = Duration(milliseconds: 1);
      expect(() => budget(interval: justUnder), throwsArgumentError);
      expect(() => budget(timeout: justUnder), throwsArgumentError);
      expect(budget(interval: oneMs).minCycleInterval, oneMs);
      expect(budget(timeout: oneMs).requestTimeout, oneMs);
      expect(
        () => SsmBackoff(initial: justUnder, max: oneMs, multiplier: 2),
        throwsArgumentError,
      );
      expect(
        SsmBackoff(initial: oneMs, max: oneMs, multiplier: 2).initial,
        oneMs,
      );
      expect(() => budget(addresses: 0), throwsArgumentError);
      expect(() => budget(addresses: 1365), throwsArgumentError);
      expect(() => budget(failures: 0), throwsArgumentError);
      expect(
        () => SsmBackoff(initial: Duration.zero, max: _ms, multiplier: 2),
        throwsArgumentError,
      );
      expect(
        () => SsmBackoff(initial: _ms * 2, max: _ms, multiplier: 2),
        throwsArgumentError,
      );
      expect(
        () => SsmBackoff(initial: _ms, max: _ms, multiplier: 0),
        throwsArgumentError,
      );
    });

    test('the timer scheduler never shortens a positive delay', () {
      Duration micros(int n) => Duration(microseconds: n);
      // Hand-worked: anything in (0, 1000] microseconds is one millisecond,
      // 1001 is two; whole milliseconds are unchanged.
      expect(SsmTimerScheduler.effectiveDelay(micros(1)), micros(1000));
      expect(SsmTimerScheduler.effectiveDelay(micros(999)), micros(1000));
      expect(SsmTimerScheduler.effectiveDelay(micros(1000)), micros(1000));
      expect(SsmTimerScheduler.effectiveDelay(micros(1001)), micros(2000));
      expect(SsmTimerScheduler.effectiveDelay(micros(100000)), micros(100000));
      expect(SsmTimerScheduler.effectiveDelay(Duration.zero), Duration.zero);
      expect(SsmTimerScheduler.effectiveDelay(micros(-5)), Duration.zero);
    });

    test('the timer scheduler hands back a cancellable call', () {
      var fired = false;
      const SsmTimerScheduler()
          .schedule(const Duration(hours: 1), () => fired = true)
          .cancel();
      expect(fired, isFalse);
    });
  });
}
