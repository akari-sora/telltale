library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/openport/openport_adapter.dart';

import 'package:torque_obd/diagnostics/diagnostic_link.dart';
import 'package:torque_obd/ecu_studio/openport/openport_diagnostic_link.dart';
import 'package:torque_obd/ecu_studio/openport/openport_wire.dart';

import 'socket_byte_pipe.dart';

// Opt-in oracle run. NOT part of the default `flutter test` run: the file
// name does not end in _test.dart and it needs a live peer.
//
// The peer is bisak/openport-j2534 tests/sim/openport_sim.py, an independent
// simulator of the cable whose answers were measured against a real OpenPort
// 2.0. tool/ecu_studio/openport_oracle/run_oracle.py starts it from an
// upstream checkout given on the command line, bridges its pty to a loopback
// socket and runs this file with OPENPORT_ORACLE_PORT and
// OPENPORT_ORACLE_SCENARIO set. Because it talks to a real process in real
// time it uses the system scheduler; it proves nothing about timing.
//
// Expected values below come from the simulator's own constants and from the
// runner's --respond arguments, not from this repository's code:
//   FW_VERSION = "1.17.4877"            (openport_sim.py line 45)
//   READABLE_PINS[16] = 12480           (openport_sim.py line 75)
//   _gen(n) = (i * 7 + 3) & 0xFF        (openport_sim.py lines 1111-1113)

List<int> _simGen(int n) => [for (var i = 0; i < n; i++) (i * 7 + 3) & 0xFF];

void main() {
  final port = int.tryParse(Platform.environment['OPENPORT_ORACLE_PORT'] ?? '');
  final scenario = Platform.environment['OPENPORT_ORACLE_SCENARIO'] ?? '';

  test('oracle scenario "$scenario" against openport_sim.py', () async {
    if (port == null) {
      fail('OPENPORT_ORACLE_PORT is not set; start this through run_oracle.py');
    }
    final parser = OpenPortWireParser();
    final bitmapFrames = <OpenPortMessageFrame>[];
    final pipe = await SocketAdapterBytePipe.connect(
      port,
      observe: (chunk) {
        if (scenario != 'single_frame') return;
        parser.addTo(chunk, (event) {
          if (event is OpenPortMessageFrame && event.channel == 6) {
            bitmapFrames.add(event);
          }
        });
      },
    );
    final adapter = OpenPortAdapter(
      pipe: pipe,
      scheduler: SystemOpenPortScheduler(),
    );
    addTearDown(adapter.close);

    await adapter.open();
    expect(adapter.stage, OpenPortStage.adapterIdentified);
    expect(adapter.firmwareVersion, '1.17.4877');
    expect(await adapter.readBatteryMillivolts(), 12480);

    await adapter.openIso15765Channel(
      pairs: OpenPortFlowControlPair.legislatedObd(),
    );
    expect(adapter.stage, OpenPortStage.channelOpen);

    const owner = DiagnosticOwnership(
      mode: DiagnosticOwnershipMode.oneShot,
      token: Object(),
    );
    final link = OpenPortDiagnosticLink(
      adapter: adapter,
      mayTransmit: (claim) => identical(claim.token, owner.token),
    );
    Future<OpenPortExchangeResult> ask(int requestId, List<int> data) {
      final read = requestId == 0x7DF
          ? OpenPortRequestPolicy.admitFunctional(data)
          : OpenPortRequestPolicy.admitPhysical(
              data,
              requestId: requestId,
              responderId: requestId + 8,
            );
      return link.exchangeRead(
        read!,
        ownership: owner,
        generation: pipe.generation,
        responseWindow: const Duration(milliseconds: 400),
      );
    }

    switch (scenario) {
      case 'answers':
        // Segmented answer in one chunk (20 bytes):
        // --respond 0902=49020154454c4c54414c45305445535430303031
        final vin = await ask(0x7DF, const [0x09, 0x02]);
        expect(vin.messages, hasLength(1));
        expect(vin.messages.single.data, [
          0x49,
          0x02,
          0x01,
          ...'TELLTALE0TEST0001'.codeUnits,
        ]);

        // Segmented answer in several 70-byte chunks (303 bytes):
        // --respond 22f190=62f190+gen300
        final long = await ask(0x7E0, const [0x22, 0xF1, 0x90]);
        expect(long.messages, hasLength(1));
        expect(long.messages.single.data, [0x62, 0xF1, 0x90, ..._simGen(300)]);

        // The largest ISO-TP message: --respond 22f191=62f191+gen4092
        final largest = await ask(0x7E0, const [0x22, 0xF1, 0x91]);
        expect(largest.messages, hasLength(1));
        expect(largest.messages.single.data.length, 4095);
        expect(largest.messages.single.data, [
          0x62,
          0xF1,
          0x91,
          ..._simGen(4092),
        ]);

        expect(adapter.stage, OpenPortStage.ecuAnswered);
        expect(adapter.counters.repliesWrongSequence, 0);
        expect(adapter.counters.repliesWithoutWaiter, 0);
        expect(adapter.counters.junkBytes, 0);
        expect(adapter.counters.framesMalformed, 0);
        expect(adapter.counters.chunksWithoutAnnouncement, 0);
        expect(adapter.counters.incompleteMessages, 0);
      case 'single_frame':
        const data = [0x41, 0x00, 0xBE, 0x1F, 0xA8, 0x13];
        final bitmap = await ask(0x7E0, const [0x01, 0x00]);
        expect(bitmapFrames.map((frame) => frame.status.value), [0x10, 0x40]);
        expect(bitmapFrames.last.payload, [0, 0, 7, 0xE8, ...data]);
        expect(bitmap.transmit, OpenPortTransmitOutcome.acceptedWithIndication);
        expect(bitmap.end, OpenPortExchangeEnd.answered);
        expect(bitmap.messages.single.sourceId, 0x7E8);
        expect(bitmap.messages.single.data, data);
        expect(bitmap.incompleteMessages, 0);
        expect(adapter.counters.chunksWithoutAnnouncement, 0);

        // An ECU with no configured answer can still be genuinely silent.
        final silent = await ask(0x7E1, const [0x01, 0x0D]);
        expect(silent.transmit, OpenPortTransmitOutcome.acceptedWithIndication);
        expect(silent.wasSilent, isTrue);
      case 'no_ack':
        // The simulator started with --no-ack answers "are 9 <number>" after
        // 1.2 s, as a cable does with nothing acknowledging on the bus
        // (PROTOCOL.md lines 230-232). The transmit was rejected, by number.
        final rejected = await ask(0x7DF, const [0x01, 0x00]);
        expect(rejected.transmit, OpenPortTransmitOutcome.adapterRejected);
        expect(rejected.reason, 'transmit_rejected');
        expect(rejected.adapterErrorCode, 9);
        expect(rejected.adapterError, OpenPortAdapterError.timeout);
        expect(rejected.messages, isEmpty);
      default:
        fail('unknown OPENPORT_ORACLE_SCENARIO "$scenario"');
    }

    expect(await adapter.close(), OpenPortCloseOutcome.clean);
  });
}
