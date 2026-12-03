library;

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/diagnostics/diagnostic_link.dart';
import 'package:torque_obd/ecu_studio/core/adapter_byte_pipe.dart';
import 'package:torque_obd/ecu_studio/openport/openport_adapter.dart';
import 'package:torque_obd/ecu_studio/openport/openport_diagnostic_link.dart';

import 'support/openport_test_support.dart';

const Object _owner = 'owner-token';
const Duration _window = Duration(milliseconds: 200);

/// A link over a brought-up rig, with a gate that admits [_owner] only.
final class _LinkRig {
  final OpenPortRig rig;
  final OpenPortDiagnosticLink link;
  final OpenPortSsmAddressGate gate;
  DateTime wallClock = DateTime.utc(2026, 1, 1, 12);
  bool ownerAllowed = true;
  void Function()? onCheckOwner;
  late final int writesAfterBringUp;

  _LinkRig._(this.rig, this.link, this.gate);

  static Future<_LinkRig> create({bool bringUp = true}) async {
    final rig = OpenPortRig();
    late final _LinkRig self;
    final gate = OpenPortSsmAddressGate();
    final link = OpenPortDiagnosticLink(
      ssmAddressGate: gate,
      adapter: rig.adapter,
      mayTransmit: (ownership) {
        self.onCheckOwner?.call();
        return self.ownerAllowed && ownership.token == _owner;
      },
      now: () => self.wallClock,
    );
    self = _LinkRig._(rig, link, gate);
    if (bringUp) await rig.bringUp();
    self.writesAfterBringUp = rig.pipe.writes.length;
    return self;
  }

  /// Writes since the channel came up: what the link itself put on the wire.
  List<List<int>> get wire => rig.pipe.writes.sublist(writesAfterBringUp);

  DiagnosticRequest request(
    List<int> pdu, {
    DiagnosticTarget target = DiagnosticTarget.wholeVehicleObd,
    int? generation,
    DateTime? deadline,
    Duration? timeout = _window,
    DiagnosticCancellation cancellation = DiagnosticCancellation.none,
    DiagnosticOwnership ownership = const DiagnosticOwnership(
      mode: DiagnosticOwnershipMode.oneShot,
      token: _owner,
    ),
    Set<DiagnosticCapability> capabilities = const {
      DiagnosticCapability.applicationPdu,
    },
    bool includePending = false,
  }) => DiagnosticRequest(
    id: const DiagnosticRequestId('r1'),
    pdu: ApplicationPdu(pdu),
    target: target,
    requiredCapabilities: capabilities,
    connectionGeneration: generation ?? rig.pipe.generation,
    deadline: deadline,
    responseTimeout: timeout,
    cancellation: cancellation,
    ownership: ownership,
    includePendingObservations: includePending,
  );

  /// Sends and closes the response window.
  Future<DiagnosticResponse> sendAndWait(
    DiagnosticRequest request, {
    Duration window = _window,
  }) async {
    final future = link.send(request);
    unawaited(future.then<void>((_) {}, onError: (Object _) {}));
    await settle();
    rig.clock.elapse(window);
    return future;
  }
}

Matcher _linkFails(DiagnosticFailureKind kind, [String? message]) => throwsA(
  isA<DiagnosticLinkException>()
      .having((e) => e.kind, 'kind', kind)
      .having((e) => e.message, 'message', message ?? anything),
);

final DiagnosticTarget _engine = DiagnosticTarget.physicalCan(
  requestIdentifier: DiagnosticCanIdentifier.standard(0x7E0),
  expectedResponderIdentifier: DiagnosticCanIdentifier.standard(0x7E8),
);

void main() {
  group('request allowlist', () {
    test('admitted requests classify, by exact shape', () {
      final admitted = <List<int>, OpenPortRequestClass>{
        [0x01, 0x00]: OpenPortRequestClass.obdCurrentData,
        [0x01, 0x0C, 0x0D, 0x05, 0x0F, 0x10, 0x11]:
            OpenPortRequestClass.obdCurrentData,
        [0x02, 0x0C, 0x00]: OpenPortRequestClass.obdFreezeFrame,
        [0x02, 0x0C, 0x00, 0x0D, 0x00]: OpenPortRequestClass.obdFreezeFrame,
        [0x02, 0x0C, 0x00, 0x0D, 0x00, 0x05, 0x00]:
            OpenPortRequestClass.obdFreezeFrame,
        [0x03]: OpenPortRequestClass.obdStoredDtcs,
        [0x06, 0x01]: OpenPortRequestClass.obdMonitorResults,
        [0x07]: OpenPortRequestClass.obdPendingDtcs,
        [0x09, 0x02]: OpenPortRequestClass.obdVehicleInfo,
        [0x0A]: OpenPortRequestClass.obdPermanentDtcs,
        [0x22, 0xF1, 0x90]: OpenPortRequestClass.udsReadDataByIdentifier,
        [0x19, 0x02, 0xFF]: OpenPortRequestClass.udsReadDtcByStatusMask,
        [0x19, 0x0A]: OpenPortRequestClass.udsReadSupportedDtcs,
        [0xAA]: OpenPortRequestClass.ssmEcuInit,
        [0xA8, 0x00, 0x00, 0x00, 0x08]: OpenPortRequestClass.ssmReadAddresses,
        [0xA8, 0x00, 0x00, 0x00, 0x08, 0xFF, 0x53, 0x10]:
            OpenPortRequestClass.ssmReadAddresses,
        [0xA8, 0x00, for (var i = 0; i < 32 * 3; i++) 0x01]:
            OpenPortRequestClass.ssmReadAddresses,
      };
      admitted.forEach((pdu, expected) {
        expect(OpenPortRequestPolicy.classify(pdu), expected, reason: '$pdu');
      });
    });

    test('near misses of admitted shapes are refused', () {
      final refused = <List<int>>[
        [],
        [0x01], // no PID
        [0x01, 1, 2, 3, 4, 5, 6, 7], // seven PIDs
        [0x02, 0x0C], // PID without frame number
        [0x02, 0x0C, 0x00, 0x0D], // half a pair
        [0x02, 1, 0, 2, 0, 3, 0, 4, 0], // four pairs
        [0x03, 0x00], // extra byte
        [0x06], // no monitor id
        [0x06, 1, 2, 3, 4, 5, 6, 7],
        [0x07, 0x00],
        [0x09], // no info type
        [0x09, 1, 2, 3, 4, 5, 6, 7],
        [0x0A, 0x00],
        [0x22, 0xF1], // half a DID
        [0x22, 0xF1, 0x90, 0xF1], // DID and a half
        [0x22, 0xF1, 0x90, 0xF1, 0x91], // two DIDs
        [0x19], // no sub-function
        [0x19, 0x02], // status mask missing
        [0x19, 0x02, 0xFF, 0x00], // extra byte
        [0x19, 0x0A, 0x00], // extra byte
        [0x19, 0x01, 0xFF], // another sub-function
        [0x19, 0x06, 0x00, 0x00, 0x00, 0xFF],
        [0xAA, 0x00], // ECU init takes no argument
        [0xA8], // no padding byte, no address
        [0xA8, 0x00], // no address
        [0xA8, 0x00, 0x00, 0x00], // two thirds of an address
        [0xA8, 0x00, 0x00, 0x00, 0x08, 0xFF], // one address and a third
        [0xA8, 0x01, 0x00, 0x00, 0x08], // padding byte not zero
        [0xA8, 0x00, for (var i = 0; i < 33 * 3; i++) 0x01], // over the bound
        [0xA0, 0x00, 0x00, 0x00, 0x08, 0x10], // SSM read memory block
      ];
      for (final pdu in refused) {
        expect(OpenPortRequestPolicy.classify(pdu), isNull, reason: '$pdu');
      }
    });

    test('every service byte outside the allowlist is refused', () {
      const admittedServices = {
        0x01, 0x02, 0x03, 0x06, 0x07, 0x09, 0x0A, 0x22, 0x19, 0xAA, 0xA8, //
      };
      for (var sid = 0; sid <= 0xFF; sid++) {
        if (admittedServices.contains(sid)) continue;
        for (final tail in const [
          <int>[],
          [0x00],
          [0x00, 0x00],
          [0xF1, 0x90],
          [0x00, 0x00, 0x00, 0x08],
        ]) {
          expect(
            OpenPortRequestPolicy.classify([sid, ...tail]),
            isNull,
            reason: '0x${sid.toRadixString(16)} $tail',
          );
        }
      }
    });

    test('refused requests put zero bytes on the wire', () async {
      final t = await _LinkRig.create();
      // The services the work packet names, each in a realistic shape, on
      // both targets.
      final refused = <String, List<int>>{
        'clear DTCs': [0x04],
        'control of on-board system': [0x08, 0x01],
        'diagnostic session control (programming)': [0x10, 0x02],
        'diagnostic session control (extended)': [0x10, 0x03],
        'ECU reset': [0x11, 0x01],
        'clear diagnostic information': [0x14, 0xFF, 0xFF, 0xFF],
        'security access seed': [0x27, 0x01],
        'security access key': [0x27, 0x02, 0x00, 0x00],
        'communication control': [0x28, 0x03, 0x01],
        'write data by identifier': [0x2E, 0xF1, 0x90, 0x00],
        'input output control': [0x2F, 0x01, 0x00, 0x03],
        'routine control': [0x31, 0x01, 0xFF, 0x00],
        'request download': [0x34, 0x00, 0x44, 0, 0, 0, 0, 0, 0, 0, 1],
        'transfer data': [0x36, 0x01, 0x00],
        'request transfer exit': [0x37],
        'write memory by address': [0x3D, 0x14, 0, 0, 0, 0, 1, 0],
        'tester present': [0x3E, 0x00],
        'SSM write memory': [0xB0, 0x00, 0x00, 0x00, 0x08, 0x00],
        'SSM write address': [0xB8, 0x00, 0x00, 0x08, 0x00],
        // Near misses of admitted services.
        'two DIDs': [0x22, 0xF1, 0x90, 0xF1, 0x91],
        'read DTC without mask': [0x19, 0x02],
        'read DTC other sub-function': [0x19, 0x04, 0, 0, 0, 0],
        'SSM read with bad padding': [0xA8, 0x01, 0x00, 0x00, 0x08],
        'SSM init with argument': [0xAA, 0x01],
        'SSM read memory block': [0xA0, 0x00, 0x00, 0x00, 0x08, 0x10],
        'oxygen sensor test (mode 05)': [0x05, 0x01, 0x01],
      };
      for (final entry in refused.entries) {
        for (final target in [DiagnosticTarget.wholeVehicleObd, _engine]) {
          await expectLater(
            t.link.send(t.request(entry.value, target: target)),
            _linkFails(
              DiagnosticFailureKind.capabilityUnavailable,
              'openport_request_not_allowlisted',
            ),
            reason: entry.key,
          );
          expect(t.wire, isEmpty, reason: entry.key);
        }
      }
      // Nothing was scheduled either, and the link still works afterwards.
      expect(t.rig.clock.activeTimers, 0);
      final response = await t.sendAndWait(t.request([0x01, 0x00]));
      expect(response.status, DiagnosticResponseStatus.noData);
      expect(t.wire, hasLength(1));
    });
  });

  group('SSM address authority', () {
    const read = [0xA8, 0, 0, 0, 8, 0x12, 0x34, 0x56];
    test(
      'only the installed snapshot for this owner, ECU and generation writes',
      () async {
        final t = await _LinkRig.create();
        final request = t.request(read, target: _engine);
        Future<void> denied(DiagnosticRequest candidate) async {
          final before = t.wire.length;
          await expectLater(
            t.link.send(candidate),
            _linkFails(DiagnosticFailureKind.capabilityUnavailable),
          );
          expect(t.wire.length, before);
        }

        await denied(request);
        final set = {8, 0x123456};
        void install() => t.gate.authorizeSsmAddresses(
          set,
          target: _engine as PhysicalCanDiagnosticTarget,
          ownership: request.ownership,
          generation: 7,
        );
        install();
        set.remove(8);
        set.add(9);
        await denied(t.request([0xA8, 0, 0, 0, 9], target: _engine));
        await denied(
          t.request(
            read,
            target: DiagnosticTarget.physicalCan(
              requestIdentifier: DiagnosticCanIdentifier.standard(0x7E1),
              expectedResponderIdentifier: DiagnosticCanIdentifier.standard(
                0x7E9,
              ),
            ),
          ),
        );
        t.rig.cable.onTransmit = (_) =>
            cat(segmentedFrames(0x7E8, [0xE8, 1, 2]));
        final response = await t.sendAndWait(request);
        expect(response.messages.single.pdu.bytes, [0xE8, 1, 2]);
        expect(t.wire.length, 1);
        install();
        await denied(request);
        unawaited(t.gate.revokeSsmAddresses());
        await denied(t.request([0xA8, 0, 0, 0, 9], target: _engine));
        install();
        t.rig.pipe.generation = 8;
        await denied(t.request([0xA8, 0, 0, 0, 9], target: _engine));
        expect(t.gate.authorizedSsmAddressCount, 0);
      },
    );

    test('closing the adapter clears the grant without another send', () async {
      final t = await _LinkRig.create();
      t.gate.authorizeSsmAddresses(
        {8},
        target: _engine as PhysicalCanDiagnosticTarget,
        ownership: t.request(read).ownership,
        generation: 7,
      );
      await t.rig.adapter.close();
      expect(t.gate.authorizedSsmAddressCount, 0);
    });
  });

  test('an independent classification cannot grant wire access', () async {
    final t = await _LinkRig.create();
    final read = OpenPortRequestPolicy.admitPhysical(
      [0xA8, 0, 0, 0, 8],
      requestId: 0x7E0,
      responderId: 0x7E8,
      authorizedSsmAddresses: {8},
    )!;
    await expectLater(
      t.link.exchangeRead(
        read,
        ownership: t.request([0xAA]).ownership,
        generation: 7,
        responseWindow: _window,
      ),
      _linkFails(DiagnosticFailureKind.capabilityUnavailable),
    );
    expect(
      () => OpenPortDiagnosticLink(
        adapter: t.rig.adapter,
        mayTransmit: (_) => true,
      ),
      throwsStateError,
    );
    expect(t.wire, isEmpty);
  });

  test('mixed selectors, duplicate records and multiple data MIDs or InfoTypes write nothing', () async {
    final t = await _LinkRig.create();
    for (final bytes in [
      [1, 0, 12],
      [2, 0, 0, 12, 0],
      [6, 0, 1],
      [9, 0, 2],
      [6, 1, 2],
      [9, 2, 4],
      [1, 12, 12],
      [9, 0x20, 0x20],
    ]) {
      await expectLater(
        t.link.send(t.request(bytes)),
        _linkFails(DiagnosticFailureKind.capabilityUnavailable),
      );
      expect(t.wire, isEmpty);
    }
    for (final bytes in [
      [1, 0, 32],
      [2, 0, 0, 32, 0],
      [6, 0, 32],
      [9, 0, 32],
    ]) {
      expect(OpenPortRequestPolicy.classify(bytes), isNotNull);
    }
  });

  test('admission snapshots an overridable PDU bytes getter once', () async {
    final t = await _LinkRig.create();
    final base = t.request([1, 12], target: _engine);
    final pdu = _ChangingPdu();
    final request = DiagnosticRequest(
      id: base.id,
      pdu: pdu,
      target: base.target,
      ownership: base.ownership,
      connectionGeneration: 7,
      requiredCapabilities: const {},
    );
    await t.sendAndWait(request, window: const Duration(milliseconds: 500));
    expect(pdu.reads, 1);
    expect(t.rig.cable.transmits.single.data, [1, 12]);
  });

  group('link contract', () {
    test('capabilities, generation and provenance', () async {
      final t = await _LinkRig.create();
      expect(t.link.capabilities, {
        DiagnosticCapability.applicationPdu,
        DiagnosticCapability.wholeVehicleObd,
        DiagnosticCapability.physicalEcuAddressing,
      });
      expect(t.link.connectionGeneration, 7);
      t.rig.pipe.generation = 9;
      expect(t.link.connectionGeneration, 9);
    });

    test(
      'silence is noData, not an error and not a negative response',
      () async {
        final t = await _LinkRig.create();
        final response = await t.sendAndWait(t.request([0x01, 0x00]));
        expect(response.status, DiagnosticResponseStatus.noData);
        expect(response.isSuccess, isFalse);
        expect(response.messages, isEmpty);
        expect(response.requestId, const DiagnosticRequestId('r1'));
        expect(response.acceptedGeneration, 7);
        expect(response.provenance.backendId, 'openport2');
        expect(response.provenance.sourceAttributionAvailable, isTrue);
        expect(response.provenance.connectionGeneration, 7);
        expect(response.provenance.target, DiagnosticTarget.wholeVehicleObd);
      },
    );

    test('a functional request goes to 0x7DF, padded, exactly once', () async {
      final t = await _LinkRig.create();
      await t.sendAndWait(t.request([0x01, 0x00]));
      expect(t.wire, [
        cat([ascii('att6 6 64 1000000 267\r\n'), hex('00 00 07 df 01 00')]),
      ]);
    });

    test(
      'functional: every responder is delivered with its own source',
      () async {
        final t = await _LinkRig.create();
        t.rig.cable.onTransmit = (_) => cat([
          cat(
            segmentedFrames(0x7E8, [
              0x41,
              0x00,
              0xBE,
              0x1F,
              0xA8,
              0x13,
            ], timestamp: 1),
          ),
          cat(
            segmentedFrames(0x7E9, [
              0x41,
              0x00,
              0x80,
              0x00,
              0,
              0,
            ], timestamp: 2),
          ),
          // 0x6EB has no filter in this rig; a real cable would not even
          // deliver it. It must not appear.
          cat(segmentedFrames(0x6EB, [0x41, 0x00, 0x11, 0x11], timestamp: 3)),
        ]);
        final response = await t.sendAndWait(t.request([0x01, 0x00]));
        expect(response.status, DiagnosticResponseStatus.success);
        expect(response.messages, [
          DiagnosticMessage(
            pdu: ApplicationPdu(const [0x41, 0x00, 0xBE, 0x1F, 0xA8, 0x13]),
            sourceAddress: DiagnosticSourceAddress('7E8'),
          ),
          DiagnosticMessage(
            pdu: ApplicationPdu(const [0x41, 0x00, 0x80, 0x00, 0, 0]),
            sourceAddress: DiagnosticSourceAddress('7E9'),
          ),
        ]);
      },
    );

    test(
      'the shape of GitLab #122: 7EA and 7EC answer 0902, interleaved',
      () async {
        // Two ECUs each send a segmented Mode 09 PID 02 answer (49 02 01 and
        // 17 VIN characters) and their frames interleave on the bus. Both
        // must be delivered, each whole and each under its own source. The
        // VINs are the synthetic TELLTALE0TEST0001 and TELLTALE0TEST0002.
        final t = await _LinkRig.create();
        final fromEa = [0x49, 0x02, 0x01, ...ascii('TELLTALE0TEST0001')];
        final fromEc = [0x49, 0x02, 0x01, ...ascii('TELLTALE0TEST0002')];
        t.rig.cable.onTransmit = (_) => cat([
          canFrame(6, 0x80, 1, canId(0x7EA)),
          canFrame(6, 0x80, 2, canId(0x7EC)),
          canFrame(6, 0x40, 3, [...canId(0x7EC), ...fromEc]),
          canFrame(6, 0x40, 4, [...canId(0x7EA), ...fromEa]),
        ]);
        final response = await t.sendAndWait(t.request([0x09, 0x02]));
        expect(response.status, DiagnosticResponseStatus.success);
        expect(response.messages, hasLength(2));
        expect(
          response.messages[0].sourceAddress,
          DiagnosticSourceAddress('7EC'),
        );
        expect(response.messages[0].pdu.bytes, fromEc);
        expect(
          response.messages[1].sourceAddress,
          DiagnosticSourceAddress('7EA'),
        );
        expect(response.messages[1].pdu.bytes, fromEa);
        expect(
          t.wire.single,
          cat([ascii('att6 6 64 1000000 267\r\n'), hex('00 00 07 df 09 02')]),
        );
      },
    );

    test('#122 with chunk-level interleaving of two long answers', () async {
      final t = await _LinkRig.create();
      final a = [0x49, 0x04, 8, ...pattern(128)];
      final b = [0x49, 0x04, 16, ...pattern(256, offset: 50)];
      final fa = segmentedFrames(0x7EA, a);
      final fb = segmentedFrames(0x7EC, b);
      t.rig.cable.onTransmit = (_) =>
          cat([fa[0], fb[0], fb[1], fa[1], fb[2], fb[3], fa[2], fb[4]]);
      final response = await t.sendAndWait(t.request([0x09, 0x04]));
      expect(response.messages.map((m) => m.sourceAddress!.value), [
        '7EA',
        '7EC',
      ]);
      expect(response.messages[0].pdu.bytes, a);
      expect(response.messages[1].pdu.bytes, b);
    });

    test(
      'physical: exactly that request id, only the expected responder',
      () async {
        final t = await _LinkRig.create();
        t.rig.cable.onTransmit = (_) => cat([
          // 0x7E9 has a filter and answers something that would even be a
          // valid answer; it was not asked.
          cat(segmentedFrames(0x7E9, [0x62, 0xF1, 0x90, 0x99], timestamp: 1)),
          cat(segmentedFrames(0x7E8, [0x62, 0xF1, 0x90, 0x42], timestamp: 2)),
        ]);
        // No clock movement: the one expected answer completes the exchange.
        final response = await t.link.send(
          t.request([0x22, 0xF1, 0x90], target: _engine),
        );
        expect(response.status, DiagnosticResponseStatus.success);
        expect(response.messages, [
          DiagnosticMessage(
            pdu: ApplicationPdu(const [0x62, 0xF1, 0x90, 0x42]),
            sourceAddress: DiagnosticSourceAddress('7E8'),
          ),
        ]);
        expect(t.wire, [
          cat([
            ascii('att6 7 64 1000000 267\r\n'),
            hex('00 00 07 e0 22 f1 90'),
          ]),
        ]);
        // 0x7E9's short answer is one frame.
        expect(t.rig.adapter.counters.framesFromUnexpectedId, 1);
        expect(response.provenance.target, _engine);
      },
    );

    test('physical: only the wrong source answering is noData', () async {
      final t = await _LinkRig.create();
      t.rig.cable.onTransmit = (_) =>
          cat(segmentedFrames(0x7E9, [0x62, 0xF1, 0x90, 0x99], timestamp: 1));
      final response = await t.sendAndWait(
        t.request([0x22, 0xF1, 0x90], target: _engine),
      );
      expect(response.status, DiagnosticResponseStatus.noData);
      expect(response.messages, isEmpty);
    });

    test(
      'SSM requests go out as written and their answers come back',
      () async {
        // RomRaider SSMProtocol.java lines 45-52: A8 answers E8, AA answers EA.
        final t = await _LinkRig.create();
        t.rig.cable.onTransmit = (seen) => seen.data[0] == 0xAA
            ? cat(
                segmentedFrames(0x7E8, [
                  0xEA,
                  1,
                  2,
                  3,
                  4,
                  5,
                  6,
                  7,
                  8,
                ], timestamp: 1),
              )
            : cat(segmentedFrames(0x7E8, [0xE8, 0x5A], timestamp: 1));
        final init = await t.link.send(t.request([0xAA], target: _engine));
        expect(init.messages.single.pdu.bytes, [0xEA, 1, 2, 3, 4, 5, 6, 7, 8]);
        t.gate.authorizeSsmAddresses(
          {8},
          target: _engine as PhysicalCanDiagnosticTarget,
          ownership: t.request([0xAA]).ownership,
          generation: 7,
        );
        final read = await t.link.send(
          t.request([0xA8, 0x00, 0x00, 0x00, 0x08], target: _engine),
        );
        expect(read.messages.single.pdu.bytes, [0xE8, 0x5A]);
        expect(t.wire, [
          cat([ascii('att6 5 64 1000000 267\r\n'), hex('00 00 07 e0 aa')]),
          cat([
            ascii('att6 9 64 1000000 268\r\n'),
            hex('00 00 07 e0 a8 00 00 00 08'),
          ]),
        ]);
      },
    );
  });

  group('pre-checks, each with zero bytes written', () {
    test('cancelled before admission', () async {
      final t = await _LinkRig.create();
      final source = DiagnosticCancellationTokenSource()..cancel();
      await expectLater(
        t.link.send(t.request([0x01, 0x00], cancellation: source.token)),
        _linkFails(DiagnosticFailureKind.cancelled),
      );
      expect(t.wire, isEmpty);
    });

    test('generation mismatch', () async {
      final t = await _LinkRig.create();
      await expectLater(
        t.link.send(t.request([0x01, 0x00], generation: 6)),
        _linkFails(
          DiagnosticFailureKind.retiredGeneration,
          'openport_generation_mismatch',
        ),
      );
      expect(t.wire, isEmpty);
    });

    test('deadline already expired', () async {
      final t = await _LinkRig.create();
      await expectLater(
        t.link.send(t.request([0x01, 0x00], deadline: t.wallClock)),
        _linkFails(DiagnosticFailureKind.deadlineExpired),
      );
      await expectLater(
        t.link.send(
          t.request([
            0x01,
            0x00,
          ], deadline: t.wallClock.subtract(const Duration(seconds: 1))),
        ),
        _linkFails(DiagnosticFailureKind.deadlineExpired),
      );
      expect(t.wire, isEmpty);
    });

    test('a capability the link does not have', () async {
      final t = await _LinkRig.create();
      for (final capability in [
        DiagnosticCapability.rawCanFrame,
        DiagnosticCapability.rawIsoTpPayload,
      ]) {
        await expectLater(
          t.link.send(t.request([0x01, 0x00], capabilities: {capability})),
          _linkFails(DiagnosticFailureKind.capabilityUnavailable),
        );
      }
      expect(t.wire, isEmpty);
    });

    test('unsupported targets', () async {
      final t = await _LinkRig.create();
      // No filter pairs 0x705 with 0x70D.
      await expectLater(
        t.link.send(
          t.request(
            [0x22, 0xF1, 0x90],
            target: DiagnosticTarget.physicalCan(
              requestIdentifier: DiagnosticCanIdentifier.standard(0x705),
              expectedResponderIdentifier: DiagnosticCanIdentifier.standard(
                0x70D,
              ),
            ),
          ),
        ),
        _linkFails(
          DiagnosticFailureKind.unsupportedTarget,
          'openport_no_filter_for_physical_pair',
        ),
      );
      // The responder has a filter, but paired with another request id, so
      // flow control would go to the wrong ECU.
      await expectLater(
        t.link.send(
          t.request(
            [0x22, 0xF1, 0x90],
            target: DiagnosticTarget.physicalCan(
              requestIdentifier: DiagnosticCanIdentifier.standard(0x7E1),
              expectedResponderIdentifier: DiagnosticCanIdentifier.standard(
                0x7E8,
              ),
            ),
          ),
        ),
        _linkFails(DiagnosticFailureKind.unsupportedTarget),
      );
      // 29-bit identifiers.
      await expectLater(
        t.link.send(
          t.request(
            [0x22, 0xF1, 0x90],
            target: DiagnosticTarget.physicalCan(
              requestIdentifier: DiagnosticCanIdentifier.extended(0x18DA10F1),
              expectedResponderIdentifier: DiagnosticCanIdentifier.extended(
                0x18DAF110,
              ),
            ),
          ),
        ),
        _linkFails(
          DiagnosticFailureKind.unsupportedTarget,
          'openport_29_bit_identifier_unsupported',
        ),
      );
      await expectLater(
        t.link.send(t.request([0x01, 0x00], target: const _OtherTarget())),
        _linkFails(
          DiagnosticFailureKind.unsupportedTarget,
          'openport_target_unsupported',
        ),
      );
      expect(t.wire, isEmpty);
    });

    test('seven functional pairs and eight with swapped flow-control IDs both write zero bytes', () async {
      for (final incorrect in [false, true]) {
        final t = await _LinkRig.create(bringUp: false);
        await t.rig.bringUp(
          pairs: [
            for (var i = 0; i < (incorrect ? 8 : 7); i++)
              OpenPortFlowControlPair(
                requestId: 0x7E0 + (incorrect ? (i ^ 1) : i),
                responseId: 0x7E8 + i,
              ),
          ],
        );
        final before = t.rig.pipe.writes.length;
        await expectLater(
          t.link.send(t.request([1, 0])),
          _linkFails(
            DiagnosticFailureKind.unsupportedTarget,
            'openport_functional_needs_all_obd_responder_filters',
          ),
        );
        expect(t.rig.pipe.writes.length, before);
        await t.rig.adapter.close();
      }
    });

    test('functional without any 7E8..7EF filter is unsupported', () async {
      final rig = OpenPortRig();
      await rig.bringUp(
        pairs: [OpenPortFlowControlPair(requestId: 0x7B0, responseId: 0x7B8)],
      );
      final link = OpenPortDiagnosticLink(
        adapter: rig.adapter,
        mayTransmit: (_) => true,
      );
      final before = rig.pipe.writes.length;
      await expectLater(
        link.send(
          DiagnosticRequest(
            id: const DiagnosticRequestId('r'),
            pdu: ApplicationPdu(const [0x01, 0x00]),
            target: DiagnosticTarget.wholeVehicleObd,
            requiredCapabilities: const {},
            connectionGeneration: rig.pipe.generation,
            ownership: const DiagnosticOwnership(
              mode: DiagnosticOwnershipMode.oneShot,
            ),
          ),
        ),
        _linkFails(
          DiagnosticFailureKind.unsupportedTarget,
          'openport_functional_needs_all_obd_responder_filters',
        ),
      );
      expect(rig.pipe.writes.length, before);
    });

    test('ownership modes other than one-shot', () async {
      final t = await _LinkRig.create();
      for (final mode in [
        DiagnosticOwnershipMode.polling,
        DiagnosticOwnershipMode.exclusive,
      ]) {
        await expectLater(
          t.link.send(
            t.request([
              0x01,
              0x00,
            ], ownership: DiagnosticOwnership(mode: mode, token: _owner)),
          ),
          _linkFails(DiagnosticFailureKind.capabilityUnavailable),
        );
      }
      expect(t.wire, isEmpty);
    });

    test('the gate refuses a token it does not know', () async {
      final t = await _LinkRig.create();
      await expectLater(
        t.link.send(
          t.request(
            [0x01, 0x00],
            ownership: const DiagnosticOwnership(
              mode: DiagnosticOwnershipMode.oneShot,
              token: 'someone-else',
            ),
          ),
        ),
        _linkFails(
          DiagnosticFailureKind.retiredOperation,
          'openport_owner_not_permitted',
        ),
      );
      expect(t.wire, isEmpty);
    });

    test('a link built without a gate refuses everything', () async {
      final rig = OpenPortRig();
      await rig.bringUp();
      final link = OpenPortDiagnosticLink(adapter: rig.adapter);
      final before = rig.pipe.writes.length;
      await expectLater(
        link.send(
          DiagnosticRequest(
            id: const DiagnosticRequestId('r'),
            pdu: ApplicationPdu(const [0x01, 0x00]),
            target: DiagnosticTarget.wholeVehicleObd,
            requiredCapabilities: const {},
            connectionGeneration: rig.pipe.generation,
            ownership: const DiagnosticOwnership(
              mode: DiagnosticOwnershipMode.oneShot,
              token: _owner,
            ),
          ),
        ),
        _linkFails(DiagnosticFailureKind.retiredOperation),
      );
      expect(rig.pipe.writes.length, before);
    });

    test('a channel that is not open', () async {
      final t = await _LinkRig.create(bringUp: false);
      await t.rig.adapter.open();
      final before = t.rig.pipe.writes.length;
      // No filter exists yet, so the functional target has no responder.
      await expectLater(
        t.link.send(t.request([0x01, 0x00])),
        _linkFails(DiagnosticFailureKind.unsupportedTarget),
      );
      expect(t.rig.pipe.writes.length, before);
    });

    test('a closed pipe', () async {
      final t = await _LinkRig.create();
      t.rig.pipe.closeWith(PipeClosureCause.detached);
      await settle();
      await expectLater(
        t.link.send(t.request([0x01, 0x00])),
        throwsA(
          isA<DiagnosticLinkException>()
              .having(
                (e) => e.kind,
                'kind',
                DiagnosticFailureKind.transportFailure,
              )
              .having((e) => e.message, 'message', 'openport_pipe_closed')
              .having(
                (e) => (e.cause as OpenPortException?)?.closureCause,
                'cause',
                PipeClosureCause.detached,
              ),
        ),
      );
      expect(t.wire, isEmpty);
      expect(t.rig.pipe.writesAfterClose, 0);
    });

    test('a response timeout that is not positive', () async {
      final t = await _LinkRig.create();
      for (final timeout in [Duration.zero, const Duration(milliseconds: -1)]) {
        await expectLater(
          t.link.send(t.request([0x01, 0x00], timeout: timeout)),
          _linkFails(
            DiagnosticFailureKind.responseTimeout,
            'openport_response_timeout_not_positive',
          ),
        );
      }
      expect(t.wire, isEmpty);
    });

    test('an invalid default window is refused at construction', () {
      final rig = OpenPortRig();
      expect(
        () => OpenPortDiagnosticLink(
          adapter: rig.adapter,
          defaultResponseWindow: Duration.zero,
        ),
        throwsArgumentError,
      );
    });
  });

  group('checks repeated after the exchange', () {
    test(
      'a grant revoked during a low-level read also retires its evidence',
      () async {
        final t = await _LinkRig.create();
        final owner = t.request([0xAA]).ownership;
        t.gate.authorizeSsmAddresses(
          {8},
          target: _engine as PhysicalCanDiagnosticTarget,
          ownership: owner,
          generation: 7,
        );
        final admitted = OpenPortRequestPolicy.admitPhysical(
          [0xA8, 0, 0, 0, 8],
          requestId: 0x7E0,
          responderId: 0x7E8,
          authorizedSsmAddresses: {8},
        )!;
        final expectation = expectLater(
          t.link.exchangeRead(
            admitted,
            ownership: owner,
            generation: 7,
            responseWindow: _window,
          ),
          _linkFails(DiagnosticFailureKind.retiredOperation),
        );
        await settle();
        unawaited(t.gate.revokeSsmAddresses());
        t.rig.pipe.inject(cat(segmentedFrames(0x7E8, [0xE8, 0x11])));
        await expectation;
      },
    );

    test(
      'a deadline reached during admission leaves the wire untouched',
      () async {
        final t = await _LinkRig.create();
        final deadline = t.wallClock.add(const Duration(milliseconds: 5));
        t.onCheckOwner = () => t.wallClock = deadline;
        final expectation = expectLater(
          t.link.send(t.request([1, 12], deadline: deadline)),
          _linkFails(DiagnosticFailureKind.deadlineExpired),
        );
        await settle();
        t.rig.clock.elapse(_window);
        await expectation;
        expect(t.wire, isEmpty);
      },
    );

    test('a hung write with an early acknowledgement still reports deadline expiry', () async {
      final t = await _LinkRig.create();
      final release = Completer<void>();
      t.rig.pipe.holdWrite = release.future;
      final deadline = t.wallClock.add(const Duration(milliseconds: 7));
      final expectation = expectLater(
        t.link.send(t.request([1, 12], deadline: deadline)),
        throwsA(
          isA<DiagnosticLinkException>()
              .having(
                (e) => e.kind,
                'kind',
                DiagnosticFailureKind.deadlineExpired,
              )
              .having(
                (e) => (e.cause as OpenPortException).transmit,
                'evidence',
                OpenPortTransmitOutcome.acceptedWithIndication,
              ),
        ),
      );
      await settle();
      t.wallClock = deadline;
      t.rig.clock.elapse(const Duration(milliseconds: 7));
      await expectation;
      expect(t.wire, hasLength(1));
      release.complete();
    });

    test('a pending responder after a prior answer is unresolved in a functional read', () async {
      final t = await _LinkRig.create();
      t.rig.cable.onTransmit = (_) => cat([
        ...segmentedFrames(0x7E8, [0x62, 0xF1, 0x90, 0x42]),
        ...segmentedFrames(0x7E8, [0x7F, 0x22, 0x78]),
        ...segmentedFrames(0x7E9, [0x62, 0xF1, 0x90, 0x43]),
      ]);
      final expectation = expectLater(
        t.link.send(t.request([0x22, 0xF1, 0x90])),
        _linkFails(
          DiagnosticFailureKind.responseTimeout,
          'openport_response_pending_unresolved',
        ),
      );
      await settle();
      t.rig.clock.elapse(const Duration(seconds: 5));
      await expectation;
      expect(
        t.rig.adapter.quarantineRemaining(0x7E8),
        greaterThan(Duration.zero),
      );
    });

    test('cancelled while in flight', () async {
      final t = await _LinkRig.create();
      t.rig.cable.onTransmit = (_) => cat(
        segmentedFrames(0x7E8, [
          0x41,
          0x00,
          0xBE,
          0x1F,
          0xA8,
          0x13,
        ], timestamp: 1),
      );
      final source = DiagnosticCancellationTokenSource();
      final future = t.link.send(
        t.request([0x01, 0x00], cancellation: source.token),
      );
      final expectation = expectLater(
        future,
        _linkFails(
          DiagnosticFailureKind.cancelled,
          'openport_cancelled_in_flight',
        ),
      );
      await settle();
      source.cancel();
      t.rig.clock.elapse(_window);
      await expectation;
      // Sent once, never again.
      expect(t.wire, hasLength(1));
    });

    test('generation changed while in flight', () async {
      final t = await _LinkRig.create();
      t.rig.cable.onTransmit = (_) => cat(
        segmentedFrames(0x7E8, [
          0x41,
          0x00,
          0xBE,
          0x1F,
          0xA8,
          0x13,
        ], timestamp: 1),
      );
      final future = t.link.send(t.request([0x01, 0x00]));
      final expectation = expectLater(
        future,
        _linkFails(
          DiagnosticFailureKind.retiredGeneration,
          'openport_generation_changed_in_flight',
        ),
      );
      await settle();
      t.rig.pipe.generation = 8;
      t.rig.clock.elapse(_window);
      await expectation;
    });

    test('owner retired while in flight', () async {
      final t = await _LinkRig.create();
      t.rig.cable.onTransmit = (_) => cat(
        segmentedFrames(0x7E8, [
          0x41,
          0x00,
          0xBE,
          0x1F,
          0xA8,
          0x13,
        ], timestamp: 1),
      );
      final future = t.link.send(t.request([0x01, 0x00]));
      final expectation = expectLater(
        future,
        _linkFails(
          DiagnosticFailureKind.retiredOperation,
          'openport_owner_retired_in_flight',
        ),
      );
      await settle();
      t.ownerAllowed = false;
      t.rig.clock.elapse(_window);
      await expectation;
    });

    test('the deadline bounds the exchange', () async {
      final t = await _LinkRig.create();
      final future = t.link.send(
        t.request(
          [0x01, 0x00],
          timeout: const Duration(seconds: 10),
          deadline: t.wallClock.add(const Duration(milliseconds: 300)),
        ),
      );
      unawaited(future.then<void>((_) {}, onError: (Object _) {}));
      await settle();
      t.rig.clock.elapse(const Duration(milliseconds: 299));
      await settle();
      expect(t.rig.clock.activeTimers, 1);
      t.wallClock = t.wallClock.add(const Duration(milliseconds: 300));
      t.rig.clock.elapse(const Duration(milliseconds: 1));
      await expectLater(
        future,
        _linkFails(DiagnosticFailureKind.deadlineExpired),
      );
    });

    test(
      'no aro before the deadline is deadlineExpired, outcome unknown',
      () async {
        final t = await _LinkRig.create();
        t.rig.cable.silent.add('t');
        final deadline = t.wallClock.add(const Duration(milliseconds: 300));
        final future = t.link.send(t.request([0x01, 0x00], deadline: deadline));
        final expectation = expectLater(
          future,
          throwsA(
            isA<DiagnosticLinkException>()
                .having(
                  (e) => e.kind,
                  'kind',
                  DiagnosticFailureKind.deadlineExpired,
                )
                .having(
                  (e) => (e.cause as OpenPortExchangeResult).transmit,
                  'transmit',
                  OpenPortTransmitOutcome.unknownPossiblySent,
                ),
          ),
        );
        await settle();
        t.rig.clock.elapse(const Duration(milliseconds: 300));
        t.wallClock = deadline;
        await expectation;
        expect(t.wire, hasLength(1));
      },
    );
  });

  test(
    'a responder inside its guard is refused with nothing sent, not as a transport failure',
    () async {
      // N3. A functional read leaves the seven silent legislated ids inside
      // their 250 ms guard. The next request is refused before transmission.
      final t = await _LinkRig.create();
      t.rig.cable.onTransmit = (_) =>
          singleFrame(0x7E8, [0x41, 0x00, 0xBE, 0x1F, 0xA8, 0x13]);
      final first = t.link.send(t.request([0x01, 0x00]));
      await settle();
      t.rig.clock.elapse(_window);
      expect((await first).messages, hasLength(1));
      await expectLater(
        t.link.send(t.request([0x01, 0x00])),
        throwsA(
          isA<DiagnosticLinkException>()
              .having(
                (e) => e.kind,
                'kind',
                isNot(DiagnosticFailureKind.transportFailure),
              )
              .having(
                (e) => e.message,
                'message',
                'openport_responder_quarantined',
              )
              .having(
                (e) => (e.cause as OpenPortExchangeResult).transmit,
                'transmit',
                OpenPortTransmitOutcome.quarantined,
              )
              .having(
                (e) => (e.cause as OpenPortExchangeResult).retryAfter,
                'retryAfter',
                const Duration(milliseconds: 250),
              ),
        ),
      );
      expect(t.wire, hasLength(1));
    },
  );

  test(
    'the refusal waits on the adapter clock; then the same request goes out',
    () async {
      final t = await _LinkRig.create();
      t.rig.cable.onTransmit = (_) =>
          singleFrame(0x7E8, [0x41, 0x00, 0xBE, 0x1F, 0xA8, 0x13]);
      final first = t.link.send(t.request([0x01, 0x00]));
      await settle();
      t.rig.clock.elapse(_window);
      await first;
      OpenPortQuarantineRefusal? refusal;
      try {
        await t.link.send(t.request([0x01, 0x00]));
      } on OpenPortQuarantineRefusal catch (error) {
        refusal = error;
      }
      expect(refusal!.retryAfter, const Duration(milliseconds: 250));
      expect(refusal.kind, DiagnosticFailureKind.capabilityUnavailable);
      var waited = false;
      final wait = refusal.untilRetry().then((_) => waited = true);
      t.rig.clock.elapse(const Duration(milliseconds: 249));
      await settle();
      expect(waited, isFalse);
      t.rig.clock.elapse(const Duration(milliseconds: 1));
      await wait;
      final again = t.link.send(t.request([0x01, 0x00]));
      await settle();
      t.rig.clock.elapse(_window);
      expect((await again).messages, hasLength(1));
      expect(t.wire, hasLength(2));
    },
  );

  group('a request waiting behind a large inbound chunk (P1)', () {
    Uint8List largeChunk() =>
        cat([for (var i = 0; i < 1000; i++) ascii('aro 300\r\n')]);

    test('is admitted again after the wait; nothing is sent once it is not', () async {
      final expected = {
        'cancel': (
          DiagnosticFailureKind.cancelled,
          'openport_cancelled_before_transmission',
        ),
        'owner': (
          DiagnosticFailureKind.retiredOperation,
          'openport_owner_retired_before_transmission',
        ),
        'generation': (
          DiagnosticFailureKind.retiredGeneration,
          'openport_generation_changed_before_transmission',
        ),
        'deadline': (
          DiagnosticFailureKind.deadlineExpired,
          'openport_deadline_expired_before_transmission',
        ),
      };
      for (final MapEntry(key: change, value: (kind, message))
          in expected.entries) {
        final t = await _LinkRig.create();
        t.rig.cable.onTransmit = (_) =>
            singleFrame(0x7E8, [0x41, 0x00, 0xBE, 0x1F, 0xA8, 0x13]);
        final source = DiagnosticCancellationTokenSource();
        final deadline = t.wallClock.add(const Duration(seconds: 1));
        t.rig.pipe.inject(largeChunk());
        final future = t.link.send(
          t.request(
            [0x01, 0x00],
            target: _engine,
            cancellation: source.token,
            deadline: deadline,
          ),
        );
        switch (change) {
          case 'cancel':
            source.cancel();
          case 'owner':
            t.ownerAllowed = false;
          case 'generation':
            t.rig.pipe.generation = 8;
          case 'deadline':
            t.wallClock = deadline;
        }
        await expectLater(future, _linkFails(kind, message), reason: change);
        expect(t.wire, isEmpty, reason: change);
      }
    });

    test('a cut by the link\'s own limit is not the caller\'s deadline', () async {
      // N6: the caller's deadline is a minute away; the read's own bound,
      // 100 ms, ends the exchange.
      final t = await _LinkRig.create();
      final read = t.link.exchangeRead(
        physicalRequest(),
        ownership: const DiagnosticOwnership(
          mode: DiagnosticOwnershipMode.oneShot,
          token: _owner,
        ),
        generation: t.rig.pipe.generation,
        responseWindow: const Duration(seconds: 1),
        maxDuration: const Duration(milliseconds: 100),
        deadline: t.wallClock.add(const Duration(minutes: 1)),
      );
      await settle();
      t.rig.clock.elapse(const Duration(milliseconds: 100));
      final result = await read;
      expect(result.end, OpenPortExchangeEnd.deadlineExpired);
      expect(result.messages, isEmpty);
    });

    test('send: the 30 s exchange limit is a response timeout', () async {
      // The caller allows a minute; OpenPortLimits.maxExchangeDuration ends
      // the exchange first.
      final t = await _LinkRig.create();
      final expectation = expectLater(
        t.link.send(
          t.request(
            [0x22, 0xF1, 0x90],
            target: _engine,
            timeout: const Duration(seconds: 40),
            deadline: t.wallClock.add(const Duration(minutes: 1)),
          ),
        ),
        _linkFails(
          DiagnosticFailureKind.responseTimeout,
          'openport_exchange_time_limit',
        ),
      );
      await settle();
      t.rig.clock.elapse(const Duration(seconds: 30));
      await expectation;
    });

    test('send: a failure after the link\'s own limit is not the caller\'s deadline', () async {
      // N6 on the exception path. The caller allows a minute; the session
      // fails once this link's own 30 s limit has passed. That is a transport
      // failure, not the caller's expiry.
      final t = await _LinkRig.create();
      final expectation = expectLater(
        t.link.send(
          t.request(
            [0x22, 0xF1, 0x90],
            target: _engine,
            timeout: const Duration(seconds: 40),
            deadline: t.wallClock.add(const Duration(minutes: 1)),
          ),
        ),
        throwsA(
          isA<DiagnosticLinkException>().having(
            (e) => e.kind,
            'kind',
            DiagnosticFailureKind.transportFailure,
          ),
        ),
      );
      await settle();
      // Time passes without the exchange's timers having run yet.
      t.rig.clock.jump(const Duration(seconds: 30));
      t.rig.pipe.closeWith(PipeClosureCause.detached);
      await expectation;
    });

    test(
      'without a caller deadline, a wait past the exchange limit is a response timeout',
      () async {
        final t = await _LinkRig.create();
        t.rig.pipe.inject(largeChunk());
        final expectation = expectLater(
          t.link.send(t.request([0x01, 0x00], target: _engine)),
          _linkFails(
            DiagnosticFailureKind.responseTimeout,
            'openport_time_limit_before_transmission',
          ),
        );
        // OpenPortLimits.maxExchangeDuration.
        t.rig.clock.elapse(const Duration(seconds: 30));
        await expectation;
        expect(t.wire, isEmpty);
      },
    );
  });

  group('transmit failures are link faults, never noData', () {
    test('are 9', () async {
      final t = await _LinkRig.create();
      t.rig.cable.errors['t'] = 9;
      await expectLater(
        t.link.send(t.request([0x01, 0x00])),
        throwsA(
          isA<DiagnosticLinkException>()
              .having(
                (e) => e.kind,
                'kind',
                DiagnosticFailureKind.transportFailure,
              )
              .having((e) => e.message, 'message', 'openport_transmit_rejected')
              .having(
                (e) => (e.cause as OpenPortExchangeResult).adapterErrorCode,
                'code',
                9,
              ),
        ),
      );
      expect(t.wire, hasLength(1));
    });

    test('write refused before any byte left', () async {
      final t = await _LinkRig.create();
      t.rig.pipe.dispositionFor = (bytes, index) =>
          PipeWriteDisposition.provenNotWritten;
      await expectLater(
        t.link.send(t.request([0x01, 0x00])),
        _linkFails(
          DiagnosticFailureKind.transportFailure,
          'openport_transmit_not_written',
        ),
      );
      expect(t.wire, hasLength(1));
    });

    test('write outcome unknown is reported once and not repeated', () async {
      final t = await _LinkRig.create();
      t.rig.pipe.dispositionFor = (bytes, index) =>
          PipeWriteDisposition.partialOrUnknown;
      await expectLater(
        t.link.send(t.request([0x01, 0x00])),
        throwsA(
          isA<DiagnosticLinkException>()
              .having(
                (e) => e.kind,
                'kind',
                DiagnosticFailureKind.transportFailure,
              )
              .having(
                (e) => (e.cause as OpenPortExchangeResult).transmit,
                'transmit',
                OpenPortTransmitOutcome.unknownPossiblySent,
              ),
        ),
      );
      t.rig.clock.elapse(const Duration(seconds: 60));
      await settle();
      expect(t.wire, hasLength(1));
      // The session is over; the next request is refused without a write.
      await expectLater(
        t.link.send(t.request([0x01, 0x00])),
        _linkFails(
          DiagnosticFailureKind.transportFailure,
          'openport_write_partial_or_unknown',
        ),
      );
      expect(t.wire, hasLength(1));
    });

    test('the pipe closing mid-exchange names its cause', () async {
      final t = await _LinkRig.create();
      final future = t.link.send(t.request([0x01, 0x00]));
      final expectation = expectLater(
        future,
        throwsA(
          isA<DiagnosticLinkException>()
              .having(
                (e) => e.kind,
                'kind',
                DiagnosticFailureKind.transportFailure,
              )
              .having(
                (e) => (e.cause as OpenPortException).closureCause,
                'cause',
                PipeClosureCause.permissionRevoked,
              )
              .having(
                (e) => (e.cause as OpenPortException).possiblySent,
                'possiblySent',
                isTrue,
              ),
        ),
      );
      await settle();
      t.rig.pipe.closeWith(PipeClosureCause.permissionRevoked);
      await expectation;
    });

    test(
      'an untyped error below the link surfaces as a typed failure',
      () async {
        final rig = OpenPortRig(
          limits: const OpenPortLimits(maxMessageBytes: 1),
        );
        await rig.bringUp();
        final link = OpenPortDiagnosticLink(
          adapter: rig.adapter,
          mayTransmit: (_) => true,
        );
        final before = rig.pipe.writes.length;
        // Two request bytes exceed this adapter's one-byte message bound, which
        // the adapter reports with a RangeError.
        await expectLater(
          link.send(
            DiagnosticRequest(
              id: const DiagnosticRequestId('r'),
              pdu: ApplicationPdu(const [0x01, 0x00]),
              target: DiagnosticTarget.wholeVehicleObd,
              requiredCapabilities: const {},
              connectionGeneration: rig.pipe.generation,
              ownership: const DiagnosticOwnership(
                mode: DiagnosticOwnershipMode.oneShot,
              ),
            ),
          ),
          throwsA(
            isA<DiagnosticLinkException>()
                .having(
                  (e) => e.kind,
                  'kind',
                  DiagnosticFailureKind.transportFailure,
                )
                .having(
                  (e) => e.message,
                  'message',
                  'openport_unexpected_failure',
                )
                .having((e) => e.cause, 'cause', isA<RangeError>()),
          ),
        );
        expect(rig.pipe.writes.length, before);
      },
    );

    test(
      'a second request while one is in flight is refused, not queued',
      () async {
        final t = await _LinkRig.create();
        final first = t.link.send(t.request([0x01, 0x00]));
        unawaited(first.then<void>((_) {}, onError: (Object _) {}));
        await settle();
        await expectLater(
          t.link.send(t.request([0x01, 0x0C])),
          _linkFails(
            DiagnosticFailureKind.transportFailure,
            'openport_exchange_busy',
          ),
        );
        expect(t.wire, hasLength(1));
        t.rig.clock.elapse(_window);
        expect((await first).status, DiagnosticResponseStatus.noData);
      },
    );
  });

  group('answers are matched to their request', () {
    for (final (name, request, mismatch, answer) in [
      ('Mode 01 PID', [1, 0x0C], [0x41, 0x0D, 55], [0x41, 0x0C, 0x1A, 0xF8]),
      (
        'Mode 09 bitmap',
        [9, 0],
        [0x49, 0x20, 1, 2, 3, 4],
        [0x49, 0, 1, 2, 3, 4],
      ),
      ('SSM E8', [0xA8, 0, 0, 0, 8], [0xE8, 1, 2], [0xE8, 0x5A]),
      (
        'negative SID',
        [0x22, 0xF1, 0x90],
        [0x7F, 0x19, 0x31],
        [0x7F, 0x22, 0x31],
      ),
    ]) {
      test('bare END delivers a validated $name reply after its ACK', () async {
        final t = await _LinkRig.create();
        final read = t.request(request, target: _engine);
        if (request.first == 0xA8) {
          t.gate.authorizeSsmAddresses(
            {8},
            target: _engine as PhysicalCanDiagnosticTarget,
            ownership: read.ownership,
            generation: read.connectionGeneration,
          );
        }
        t.rig.cable.onTransmit = (_) =>
            cat([singleFrame(0x7E8, mismatch), singleFrame(0x7E8, answer)]);
        final reply = await t.sendAndWait(read);
        expect(reply.status, DiagnosticResponseStatus.success);
        expect(reply.messages.single.pdu.bytes, answer);
        expect(
          reply.messages.single.sourceAddress,
          DiagnosticSourceAddress('7E8'),
        );
        expect(t.link.mismatchedResponsesDiscarded, 1);
        expect(t.rig.adapter.counters.chunksWithoutAnnouncement, 0);
      });
    }

    test(
      'the answer to another request is discarded, not attributed',
      () async {
        // A late 41 0C lands in the window of 01 0D.
        final t = await _LinkRig.create();
        t.rig.cable.onTransmit = (_) =>
            cat(segmentedFrames(0x7E8, [0x41, 0x0C, 0x1A, 0xF8], timestamp: 1));
        await expectLater(
          t.sendAndWait(t.request([0x01, 0x0D])),
          _linkFails(
            DiagnosticFailureKind.responseTimeout,
            'openport_only_mismatched_responses',
          ),
        );
        expect(t.link.mismatchedResponsesDiscarded, 1);
      },
    );

    test('the echo rules, one by one', () {
      bool answers(List<int> request, List<int> response) =>
          OpenPortRequestPolicy.answers(request, response);
      // Positive response code is the service plus 0x40.
      expect(answers([0x01, 0x0C], [0x41, 0x0C, 0x1A, 0xF8]), isTrue);
      expect(answers([0x01, 0x0C], [0x41, 0x0D, 0x00]), isFalse);
      expect(answers([0x01, 0x0C], [0x41]), isFalse);
      expect(answers([0x01, 0x0C], [0x49, 0x0C, 0x00]), isFalse);
      // Several PIDs: the ECU answers the ones it supports.
      expect(answers([0x01, 0x0C, 0x0D], [0x41, 0x0D, 0x00]), isTrue);
      expect(answers([0x03], [0x43, 0x00]), isTrue);
      expect(answers([0x03], [0x47, 0x00]), isFalse);
      expect(
        answers([0x02, 0x0C, 0x00], [0x42, 0x0C, 0x00, 0x1A, 0xF8]),
        isTrue,
      );
      expect(
        answers([0x02, 0x0C, 0x00], [0x42, 0x0C, 0x01, 0x1A, 0xF8]),
        isFalse,
      );
      expect(answers([0x06, 0x01], [0x46, 0x01, 0x00]), isFalse);
      expect(answers([6, 1], [0x46, 1, 1, 1, 0, 0, 0, 0, 0, 0]), isTrue);
      expect(answers([0x06, 0x01], [0x46, 0x02, 0x00]), isFalse);
      expect(answers([0x09, 0x02], [0x49, 0x02, 0x01, 0x54]), isFalse);
      expect(answers([0x09, 0x02], [0x49, 0x04, 0x01, 0x54]), isFalse);
      expect(answers([0x22, 0xF1, 0x90], [0x62, 0xF1, 0x90, 0x00]), isTrue);
      expect(answers([0x22, 0xF1, 0x90], [0x62, 0xF1, 0x91, 0x00]), isFalse);
      expect(answers([0x22, 0xF1, 0x90], [0x62, 0xF1]), isFalse);
      expect(answers([0x19, 0x02, 0xFF], [0x59, 0x02, 0xFF]), isTrue);
      expect(answers([0x19, 0x02, 0xFF], [0x59, 0x0A]), isFalse);
      expect(answers([0xAA], [0xEA, 0x01]), isFalse);
      expect(answers([0xAA], [0xEA, 1, 2, 3, 4, 5, 6, 7, 8]), isTrue);
      expect(answers([0xA8, 0, 0, 0, 8], [0xE8, 0x5A]), isTrue);
      expect(answers([0xA8, 0, 0, 0, 8], [0xEA, 0x5A]), isFalse);
      // Negative responses name the service.
      expect(answers([0x22, 0xF1, 0x90], [0x7F, 0x22, 0x31]), isTrue);
      expect(answers([0x22, 0xF1, 0x90], [0x7F, 0x19, 0x31]), isFalse);
      expect(answers([0x22, 0xF1, 0x90], [0x7F, 0x22]), isFalse);
      expect(answers([0x22, 0xF1, 0x90], []), isFalse);
      expect(
        OpenPortRequestPolicy.isResponsePending(
          [0x22, 0xF1, 0x90],
          [0x7F, 0x22, 0x78],
        ),
        isTrue,
      );
      expect(
        OpenPortRequestPolicy.isResponsePending(
          [0x22, 0xF1, 0x90],
          [0x7F, 0x22, 0x31],
        ),
        isFalse,
      );
      expect(
        OpenPortRequestPolicy.isResponsePending(
          [0x22, 0xF1, 0x90],
          [0x7F, 0x19, 0x78],
        ),
        isFalse,
      );
    });

    test('a negative response is an answer, delivered as it is', () async {
      final t = await _LinkRig.create();
      t.rig.cable.onTransmit = (_) =>
          cat(segmentedFrames(0x7E8, [0x7F, 0x22, 0x31], timestamp: 1));
      final response = await t.link.send(
        t.request([0x22, 0xF1, 0x90], target: _engine),
      );
      expect(response.status, DiagnosticResponseStatus.success);
      expect(response.messages.single.pdu.bytes, [0x7F, 0x22, 0x31]);
    });

    test(
      'physical: a mismatched answer does not end the exchange early',
      () async {
        final t = await _LinkRig.create();
        t.rig.cable.onTransmit = (_) => cat([
          cat(segmentedFrames(0x7E8, [0x62, 0xF1, 0x91, 0x00], timestamp: 1)),
          cat(segmentedFrames(0x7E8, [0x62, 0xF1, 0x90, 0x42], timestamp: 2)),
        ]);
        final response = await t.link.send(
          t.request([0x22, 0xF1, 0x90], target: _engine),
        );
        expect(response.messages.single.pdu.bytes, [0x62, 0xF1, 0x90, 0x42]);
        expect(t.link.mismatchedResponsesDiscarded, 1);
      },
    );

    test(
      'response pending waits for the answer and is not the answer',
      () async {
        final t = await _LinkRig.create();
        final future = t.link.send(
          t.request([0x22, 0xF1, 0x90], target: _engine, includePending: true),
        );
        unawaited(future.then<void>((_) {}, onError: (Object _) {}));
        await settle();
        t.rig.pipe.inject(
          cat(segmentedFrames(0x7E8, [0x7F, 0x22, 0x78], timestamp: 1)),
        );
        // Well past the 200 ms window: the pending response extended it.
        t.rig.clock.elapse(const Duration(seconds: 3));
        t.rig.pipe.inject(
          cat(segmentedFrames(0x7E8, [0x62, 0xF1, 0x90, 0x42], timestamp: 2)),
        );
        final response = await future;
        expect(response.status, DiagnosticResponseStatus.success);
        expect(response.messages.map((m) => m.pdu.bytes), [
          [0x7F, 0x22, 0x78],
          [0x62, 0xF1, 0x90, 0x42],
        ]);
      },
    );

    test('pending observations are left out unless asked for', () async {
      final t = await _LinkRig.create();
      t.rig.cable.onTransmit = (_) => cat([
        cat(segmentedFrames(0x7E8, [0x7F, 0x22, 0x78], timestamp: 1)),
        cat(segmentedFrames(0x7E8, [0x62, 0xF1, 0x90, 0x42], timestamp: 2)),
      ]);
      final response = await t.link.send(
        t.request([0x22, 0xF1, 0x90], target: _engine),
      );
      expect(response.messages.map((m) => m.pdu.bytes), [
        [0x62, 0xF1, 0x90, 0x42],
      ]);
    });

    test(
      'an empty END from the addressed ECU is an incomplete reply',
      () async {
        final t = await _LinkRig.create();
        t.rig.cable.onTransmit = (_) => canFrame(6, 0x40, 12, [0, 0, 7, 0xE8]);
        await expectLater(
          t.sendAndWait(t.request([0x22, 0xF1, 0x90], target: _engine)),
          _linkFails(
            DiagnosticFailureKind.responseTimeout,
            'openport_response_incomplete',
          ),
        );
      },
    );

    test('pending with no answer in time is a timeout, not silence', () async {
      final t = await _LinkRig.create();
      t.rig.cable.onTransmit = (_) =>
          cat(segmentedFrames(0x7E8, [0x7F, 0x22, 0x78], timestamp: 1));
      final future = t.link.send(
        t.request([0x22, 0xF1, 0x90], target: _engine),
      );
      final expectation = expectLater(
        future,
        _linkFails(
          DiagnosticFailureKind.responseTimeout,
          'openport_response_pending_unresolved',
        ),
      );
      await settle();
      t.rig.clock.elapse(const Duration(seconds: 5));
      await expectation;
    });
  });
}

/// A target type the link does not know.
final class _OtherTarget extends DiagnosticTarget {
  const _OtherTarget();
}

final class _ChangingPdu extends ApplicationPdu {
  _ChangingPdu() : super([1, 12]);
  int reads = 0;
  @override
  List<int> get bytes => ++reads == 1 ? [1, 12] : [4];
}
