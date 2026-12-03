// Property: no reply is ever credited to a request other than its own.
//
// A scripted ECU tags every reply with the request it answers, in the test's
// ground truth: the bytes carry no tag on the wire (an `E8` echoes no address,
// a `7F <sid> <nrc>` names only the service), so the test records which
// request each delivered message belongs to and checks, after every exchange,
// what the adapter credited against that record.
//
// Per seed: random timely, late, missing and response-pending replies,
// reconnects (a fresh opening on the same bus), a link that dies while a
// segmented answer is arriving, and in half the seeds a second pipe on a
// second bus sharing the process's responder history.
//
// Checked under two delivery orders: FIFO per bus (an ECU answers in request
// order, so replies it still owes arrive ahead of the new request's own
// reply) and reordered (they arrive behind it). The final answer after a
// response-pending notice comes at a random time within three seconds. In
// both, every late reply arrives less than five seconds after its exchange
// ended. Only physical requests are drawn, from one tester, to one ECU id
// per bus. Outside what this test establishes: a reply later than five
// seconds, another tester on the bus, functional requests (covered by unit
// tests), and a cable that delivers frames of an earlier opening after the
// new opening's numbered `atz`/`ata` answers.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/diagnostics/diagnostic_link.dart';
import 'package:torque_obd/ecu_studio/core/adapter_byte_pipe.dart';
import 'package:torque_obd/ecu_studio/openport/openport_adapter.dart';
import 'package:torque_obd/ecu_studio/openport/openport_request.dart';
import 'package:torque_obd/ecu_studio/openport/openport_wire.dart';

import 'support/openport_test_support.dart';

const _window = Duration(milliseconds: 100);
const _lifetime = Duration(seconds: 5);

/// One reply the ECU still owes, with the request it truly answers.
final class _Reply {
  _Reply(this.serial, this.data, this.expiresMicros);
  final int serial;
  final List<int> data;

  /// The reply crosses with the next request on its bus, unless that request
  /// comes after this instant (less than five seconds after its own
  /// exchange ended); then it reached nobody.
  final int expiresMicros;
}

/// One message delivered to a pipe, with the request it truly answers.
final class _Delivery {
  _Delivery(this.serial, this.data, this.pipe);
  final int serial;
  final List<int> data;
  final FakeAdapterBytePipe pipe;
}

final class _Bus {
  _Bus(this.name, {required this.fifo});
  final String name;
  final bool fifo;
  OpenPortRig? rig;

  /// Replies the ECU still owes, in request order.
  final List<_Reply> owed = [];
}

final class _World {
  _World(this.random, {required this.fifo, required bool twoBuses})
    : buses = [
        _Bus('A', fifo: fifo),
        if (twoBuses) _Bus('B', fifo: fifo),
      ];

  final Random random;
  final bool fifo;
  final List<_Bus> buses;
  final clock = ManualScheduler();
  final sequencer = OpenPortSequencer(first: 300);
  final deliveries = <_Delivery>[];
  int serial = 0;
  int currentSerial = -1;
  bool cutNextAnswer = false;
  final failures = <String>[];

  OpenPortAdmittedRequest _pick() {
    switch (random.nextInt(6)) {
      case 0:
        return physicalRequest();
      case 1:
        return physicalRequest(pdu: const [0x22, 0xF1, 0x91]);
      case 2:
        return physicalRequest(pdu: const [0x01, 0x0C]);
      case 3:
        return physicalRequest(pdu: const [0x01, 0x0D]);
      default:
        final address = random.nextBool() ? 8 : 14;
        return OpenPortRequestPolicy.admitPhysical(
          [0xA8, 0x00, 0x00, 0x00, address],
          requestId: 0x7E0,
          responderId: 0x7E8,
          authorizedSsmAddresses: {address},
        )!;
    }
  }

  /// The positive answer to [request], tagged with [tag].
  static List<int> _answer(List<int> request, int tag) => switch (request[0]) {
    0x22 => [0x62, request[1], request[2], tag],
    0x01 => request[1] == 0x0C ? [0x41, 0x0C, tag, 0x00] : [0x41, 0x0D, tag],
    _ => [0xE8, tag],
  };

  Future<void> connect(_Bus bus) async {
    final rig = OpenPortRig(sequencer: sequencer, clock: clock);
    await rig.bringUp();
    rig.authorizeEngine({8, 14});
    rig.cable.onTransmit = (tx) => _onTransmit(bus, rig, tx);
    bus.rig = rig;
  }

  Future<void> reconnect(_Bus bus) async {
    bus.rig?.pipe.closeWith(PipeClosureCause.detached);
    await settle();
    await connect(bus);
  }

  List<int> _onTransmit(_Bus bus, OpenPortRig rig, SeenTransmit tx) {
    final serial = currentSerial;
    final now = clock.nowMicros();
    // Replies still owed for earlier requests cross with this one: in FIFO
    // order ahead of its own answer, reordered behind it.
    final late = [
      for (final reply in bus.owed)
        if (reply.expiresMicros >= now) reply,
    ];
    bus.owed.clear();
    if (cutNextAnswer) {
      // The ECU answers with a segmented message; the link dies after its
      // START. The rest is lost with the cable session.
      cutNextAnswer = false;
      return cat([
        if (bus.fifo) ..._deliver(late, rig),
        canFrame(6, 0x80, 0, canId(0x7E8)),
      ]);
    }
    final roll = random.nextInt(100);
    final tag = serial & 0xFF;
    final request = tx.data;
    final own = <_Reply>[];
    if (roll < 45) {
      own.add(_Reply(serial, _answer(request, tag), now));
    } else if (roll < 55) {
      own.add(_Reply(serial, [0x7F, request[0], 0x31], now));
    } else if (roll < 75) {
      // Late: it crosses with the next request on this bus, if that comes
      // within 4.4 s of this exchange's end.
      bus.owed.add(
        _Reply(
          serial,
          _answer(request, tag),
          now + _lifetime.inMicroseconds - 500000,
        ),
      );
    } else if (roll < 85) {
      // Response pending, then the final answer inside the pending window.
      own.add(_Reply(serial, [0x7F, request[0], 0x78], now));
      final delay = 1000 + random.nextInt(3000000);
      final last = _Reply(serial, _answer(request, tag), now);
      clock.schedule(Duration(microseconds: delay), () {
        final current = bus.rig;
        if (identical(current, rig) && rig.pipe.isOpen) {
          rig.pipe.inject(cat(_deliver([last], rig)));
        }
      });
    }
    // Otherwise the ECU never answers.
    final ordered = bus.fifo ? [...late, ...own] : [...own, ...late];
    return cat(_deliver(ordered, rig));
  }

  /// Records [replies] as delivered to [rig]'s pipe and returns their frames.
  List<List<int>> _deliver(List<_Reply> replies, OpenPortRig rig) {
    for (final reply in replies) {
      deliveries.add(_Delivery(reply.serial, reply.data, rig.pipe));
    }
    return [for (final reply in replies) singleFrame(0x7E8, reply.data)];
  }

  Future<void> request(_Bus bus, {bool dieMidAnswer = false}) async {
    final rig = bus.rig!;
    final request = _pick();
    final serial = currentSerial = serial0();
    final before = deliveries.length;
    cutNextAnswer = dieMidAnswer;
    var done = false;
    OpenPortExchangeResult? result;
    Object? error;
    final future = rig
        .exchange(request, responseWindow: _window)
        .then<void>(
          (r) {
            result = r;
          },
          onError: (Object e) {
            error = e;
          },
        )
        .whenComplete(() => done = true);
    await settle();
    if (dieMidAnswer) {
      rig.pipe.closeWith(PipeClosureCause.detached);
      await settle();
    }
    for (var i = 0; !done && i < 400; i++) {
      clock.elapse(const Duration(milliseconds: 100));
      await settle();
    }
    if (!done) {
      failures.add('#$serial ${request.bytes} never ended');
      return;
    }
    await future;
    cutNextAnswer = false;
    if (error != null) {
      if (error is! OpenPortException && error is! DiagnosticLinkException) {
        failures.add('#$serial ended with an untyped $error');
      }
      return;
    }
    final outcome = result!;
    if (outcome.transmit == OpenPortTransmitOutcome.quarantined &&
        (outcome.retryAfter == null ||
            !{'responder_quarantined', 'reply_reserved'}.contains(
              outcome.reason,
            ))) {
      failures.add('#$serial refused without a reason');
    }
    final mine = [
      for (final d in deliveries.skip(before))
        if (identical(d.pipe, rig.pipe)) d,
    ];
    for (final message in outcome.messages) {
      final delivered = mine.where((d) => _same(d.data, message.data));
      if (delivered.isEmpty) {
        failures.add('#$serial credited ${message.data}, never delivered');
      } else if (delivered.first.serial != serial) {
        failures.add(
          '#$serial ${request.bytes} credited ${message.data} '
          'of #${delivered.first.serial}',
        );
      }
    }
    // A genuine final answer delivered while this request was listening is
    // never lost: nothing but its own answer was owed with that service.
    final own = mine.where(
      (d) =>
          d.serial == serial &&
          !(d.data[0] == 0x7F && d.data.length == 3 && d.data[2] == 0x78),
    );
    if (outcome.wasAccepted &&
        own.isNotEmpty &&
        outcome.messages.isEmpty &&
        outcome.end != OpenPortExchangeEnd.deadlineExpired) {
      failures.add('#$serial ${request.bytes}: its own answer was dropped');
    }
  }

  int serial0() => serial++;

  static bool _same(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

void main() {
  for (final fifo in [true, false]) {
    test(
      'no reply is credited to another request '
      '(${fifo ? 'FIFO' : 'reordered'} delivery)',
      () async {
        final failures = <String>[];
        for (var seed = 0; seed < 40; seed++) {
          final world = _World(Random(seed), fifo: fifo, twoBuses: seed.isOdd);
          for (final bus in world.buses) {
            await world.connect(bus);
          }
          for (var step = 0; step < 50; step++) {
            final bus = world.buses[world.random.nextInt(world.buses.length)];
            final roll = world.random.nextInt(100);
            if (roll < 70) {
              await world.request(bus);
            } else if (roll < 85) {
              world.clock.elapse(
                Duration(milliseconds: world.random.nextInt(1500)),
              );
              await settle();
            } else if (roll < 93) {
              await world.reconnect(bus);
            } else {
              await world.request(bus, dieMidAnswer: true);
              await world.connect(bus);
            }
          }
          failures.addAll([for (final f in world.failures) 'seed $seed: $f']);
        }
        expect(failures, isEmpty);
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );
  }
}
