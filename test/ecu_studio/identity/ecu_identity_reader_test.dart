library;

import 'dart:convert';

import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/diagnostics/diagnostic_link.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_identity_reader.dart';
import 'package:torque_obd/ecu_studio/identity/mode09_codec.dart';

import 'support/identity_fixtures.dart';
import 'support/scripted_diagnostic_link.dart';

const _ownership = DiagnosticOwnership(
  mode: DiagnosticOwnershipMode.oneShot,
  token: 'identity-test-owner',
);
const _timeout = Duration(milliseconds: 750);

EcuIdentityReader _reader(
  ScriptedDiagnosticLink link, {
  Duration Function()? clock,
}) =>
    EcuIdentityReader(
      link: link,
      ownership: _ownership,
      monotonicClock: clock ?? () => const Duration(seconds: 42),
      requestTimeout: _timeout,
    );

/// The GitLab #122 situation: an engine controller on 7EA carrying every
/// identity field, and a battery controller on 7EC that answers the VIN
/// request with its own name.
ScriptedDiagnosticLink _twoResponderVehicle() => ScriptedDiagnosticLink()
  ..reply('0900', [from('7EA', supportAllPdu), from('7EC', supportVinOnlyPdu)])
  // 7EC first, as in the capture: order on the bus must not matter.
  ..reply('0902', [from('7EC', bmsNotAVinPdu), from('7EA', vin1Pdu)])
  ..reply('0904', [from('7EA', calibrationPaddedPdu)])
  ..reply('0906', [from('7EA', cvnPdu)])
  ..reply('090A', [from('7EA', ecuNamePdu)]);

ResponderIdentity _responder(VehicleIdentitySnapshot snapshot, String address) =>
    snapshot.responders.singleWhere((r) => r.sourceAddress?.value == address);

/// Every window of [length] characters in [text].
Iterable<String> _windows(String text, int length) sync* {
  for (var i = 0; i + length <= text.length; i++) {
    yield text.substring(i, i + length);
  }
}

String _hexOfAscii(String text) => text.codeUnits
    .map((c) => c.toRadixString(16).padLeft(2, '0').toUpperCase())
    .join();

/// Asserts that [publicJson] carries no trace of [vin]: not the text, not a
/// 4-character piece of it, not its hex spelling, not a common digest.
void _expectNoTraceOf(String vin, String publicJson) {
  final upper = publicJson.toUpperCase();
  for (final window in _windows(vin, 4)) {
    expect(upper.contains(window), isFalse, reason: 'VIN piece "$window"');
  }
  // Four bytes of the VIN spelled as hex.
  for (final window in _windows(_hexOfAscii(vin), 8)) {
    expect(upper.contains(window), isFalse, reason: 'VIN hex "$window"');
  }
  final bytes = utf8.encode(vin);
  for (final digest in [
    crypto.md5.convert(bytes).toString(),
    crypto.sha1.convert(bytes).toString(),
    crypto.sha256.convert(bytes).toString(),
    crypto.sha512.convert(bytes).toString(),
  ]) {
    expect(upper.contains(digest.toUpperCase()), isFalse, reason: 'digest');
  }
  expect(publicJson.contains(base64.encode(bytes)), isFalse);
}

void main() {
  test('rejects a timeout that is not positive', () {
    for (final timeout in [Duration.zero, const Duration(seconds: -1)]) {
      expect(
        () => EcuIdentityReader(
          link: ScriptedDiagnosticLink(),
          ownership: _ownership,
          monotonicClock: () => Duration.zero,
          requestTimeout: timeout,
        ),
        throwsArgumentError,
      );
    }
  });

  group('multi-responder read', () {
    test('attributes every field to the responder that sent it', () async {
      final link = _twoResponderVehicle();
      final snapshot =
          await _reader(link).read(origin: IdentityOrigin.liveVehicle);

      expect(snapshot.isComplete, isTrue);
      expect(snapshot.fieldsNotRead, isEmpty);
      expect(snapshot.supportKnown, isTrue);
      expect(snapshot.responders, hasLength(2));

      final engine = _responder(snapshot, '7EA');
      expect(engine.vin.status, IdentityFieldStatus.ok);
      expect(engine.vin.value, 'TELLTALE0TEST0001');
      expect(engine.calibrationIds.value!.single.display, 'SYNTH-AB-9XZ7');
      expect(engine.cvns.value, ['1A2B3C4D']);
      expect(engine.ecuName.value!.display, 'ECM -SynthEngine');
      expect(engine.support.value!.supportedInfoTypes, {2, 4, 6, 8, 10});

      final battery = _responder(snapshot, '7EC');
      expect(battery.vin.status, IdentityFieldStatus.malformed);
      expect(
        battery.vin.malformedReason,
        Mode09MalformedReason.invalidCharacters,
      );
      expect(battery.vin.rawBytes, bmsNotAVinPdu);
      // 7EC's own bitmap lists info type 02 only.
      expect(battery.calibrationIds.status, IdentityFieldStatus.unsupported);
      expect(battery.cvns.status, IdentityFieldStatus.unsupported);
      expect(battery.ecuName.status, IdentityFieldStatus.unsupported);

      // The BMS text is not a VIN, so it is no rival to the engine's.
      expect(snapshot.vinVerdict, VinVerdict.singleVin);
      expect(snapshot.vin, 'TELLTALE0TEST0001');
    });

    test('sends each request once, functionally, with the given ownership',
        () async {
      final link = _twoResponderVehicle()..generation = 7;
      final reader = _reader(link);
      final snapshot = await reader.read(origin: IdentityOrigin.liveVehicle);

      expect(link.sentHex, ['0900', '0902', '0904', '0906', '090A']);
      expect(snapshot.requestsSent, 5);
      expect(reader.requestsSent, 5);
      expect(EcuIdentityReader.maxRequestsPerRead, 5);
      for (final request in link.requests) {
        expect(request.target, DiagnosticTarget.wholeVehicleObd);
        expect(request.ownership, _ownership);
        expect(request.responseTimeout, _timeout);
        expect(request.connectionGeneration, 7);
        expect(request.deadline, isNull);
        expect(request.requiredCapabilities, {
          DiagnosticCapability.applicationPdu,
          DiagnosticCapability.wholeVehicleObd,
        });
      }
      expect(
        {for (final request in link.requests) request.id.value},
        hasLength(5),
      );
    });

    test('records backend, generation, origin and the injected clock',
        () async {
      final link = _twoResponderVehicle()..generation = 7;
      final snapshot = await _reader(
        link,
        clock: () => const Duration(milliseconds: 123456),
      ).read(origin: IdentityOrigin.replay);

      expect(snapshot.backendId, 'scripted');
      expect(snapshot.connectionGeneration, 7);
      expect(snapshot.capturedAt, const Duration(milliseconds: 123456));
      // The origin is whatever the caller said, even on a healthy link.
      expect(snapshot.origin, IdentityOrigin.replay);
      expect(snapshot.readStates.values.toSet(), {InfoTypeReadState.answered});
    });

    test('two different valid VINs are a conflict, not a choice', () async {
      final link = ScriptedDiagnosticLink()
        ..reply('0900', [from('7E8', supportVinOnlyPdu)])
        ..reply('0902', [from('7E8', vin1Pdu), from('7E9', vin2Pdu)]);
      final snapshot =
          await _reader(link).read(origin: IdentityOrigin.liveVehicle);

      expect(snapshot.vinVerdict, VinVerdict.conflictingVins);
      expect(snapshot.vin, isNull);
      // Both stay attributed.
      expect(_responder(snapshot, '7E8').vin.value, 'TELLTALE0TEST0001');
      expect(_responder(snapshot, '7E9').vin.value, 'TELLTALE0TEST0002');
    });

    test('the same VIN from two responders is one VIN', () async {
      final link = ScriptedDiagnosticLink()
        ..reply('0900', [from('7E8', supportVinOnlyPdu)])
        ..reply('0902', [from('7E8', vin1Pdu), from('7E9', vin1Pdu)]);
      final snapshot =
          await _reader(link).read(origin: IdentityOrigin.liveVehicle);
      expect(snapshot.vinVerdict, VinVerdict.singleVin);
      expect(snapshot.vin, 'TELLTALE0TEST0001');
    });

    test('no valid VIN is no VIN', () async {
      final link = ScriptedDiagnosticLink()
        ..reply('0900', [from('7EC', supportVinOnlyPdu)])
        ..reply('0902', [from('7EC', bmsNotAVinPdu)]);
      final snapshot =
          await _reader(link).read(origin: IdentityOrigin.liveVehicle);
      expect(snapshot.vinVerdict, VinVerdict.noVin);
      expect(snapshot.vin, isNull);
    });

    test('one responder answering twice has neither reply chosen', () async {
      final link = ScriptedDiagnosticLink()
        ..reply('0900', [from('7E8', supportVinOnlyPdu)])
        ..reply('0902', [from('7E8', vin1Pdu), from('7E8', vin2Pdu)]);
      final snapshot =
          await _reader(link).read(origin: IdentityOrigin.liveVehicle);
      final vin = snapshot.responders.single.vin;
      expect(vin.status, IdentityFieldStatus.malformed);
      expect(vin.malformedReason, Mode09MalformedReason.duplicateResponse);
      expect(vin.rawBytes, isEmpty);
      expect(snapshot.vinVerdict, VinVerdict.noVin);
    });

    test('unattributed messages are never merged into one responder',
        () async {
      // A link that cannot name the sender: two bitmaps, then two VINs.
      final link = ScriptedDiagnosticLink()
        ..reply('0900', [from(null, supportVinOnlyPdu)])
        ..reply('0902', [from(null, vin1Pdu), from(null, vin2Pdu)]);
      final snapshot =
          await _reader(link).read(origin: IdentityOrigin.liveVehicle);

      expect(snapshot.responders, hasLength(3));
      expect(snapshot.responders.every((r) => r.sourceAddress == null), isTrue);
      // The bitmap message holds only the bitmap; each VIN message holds only
      // its VIN.
      expect(snapshot.responders[0].support.isOk, isTrue);
      expect(snapshot.responders[0].vin.status, IdentityFieldStatus.absent);
      expect(snapshot.responders[1].vin.value, 'TELLTALE0TEST0001');
      expect(snapshot.responders[1].support.status, IdentityFieldStatus.absent);
      expect(snapshot.responders[2].vin.value, 'TELLTALE0TEST0002');
      expect(snapshot.vinVerdict, VinVerdict.conflictingVins);
    });

    test('a reply echoing the wrong info type is malformed for that request',
        () async {
      final link = ScriptedDiagnosticLink()
        ..reply('0900', [from('7E8', supportAllPdu)])
        ..reply('0902', [from('7E8', vin1Pdu)])
        // A stale VIN reply arriving in answer to the calibration id request.
        ..reply('0904', [from('7E8', vin2Pdu)]);
      final snapshot =
          await _reader(link).read(origin: IdentityOrigin.liveVehicle);
      final responder = snapshot.responders.single;
      expect(responder.calibrationIds.status, IdentityFieldStatus.malformed);
      expect(
        responder.calibrationIds.malformedReason,
        Mode09MalformedReason.wrongInfoTypeEcho,
      );
      // It did not become a second VIN either.
      expect(snapshot.vinVerdict, VinVerdict.singleVin);
      expect(snapshot.vin, 'TELLTALE0TEST0001');
    });
  });

  group('support handling', () {
    test('requests only the info types a responder lists', () async {
      final link = ScriptedDiagnosticLink()
        ..reply('0900', [from('7E8', supportVinOnlyPdu)])
        ..reply('0902', [from('7E8', vin1Pdu)])
        // Scripted but never to be asked for.
        ..reply('0904', [from('7E8', calibrationSynthPdu)]);
      final snapshot =
          await _reader(link).read(origin: IdentityOrigin.liveVehicle);

      expect(link.sentHex, ['0900', '0902']);
      expect(
        snapshot.readStates[Mode09InfoType.calibrationIds],
        InfoTypeReadState.notRequestedUnsupported,
      );
      expect(
        snapshot.readStates[Mode09InfoType.cvns],
        InfoTypeReadState.notRequestedUnsupported,
      );
      expect(
        snapshot.readStates[Mode09InfoType.ecuName],
        InfoTypeReadState.notRequestedUnsupported,
      );
      expect(
        snapshot.responders.single.calibrationIds.status,
        IdentityFieldStatus.unsupported,
      );
      expect(snapshot.isComplete, isTrue);
      expect(snapshot.fieldsNotRead, isEmpty);
    });

    test('silence on 09 00 (bisak PROTOCOL.md section 11: an unsupported '
        'request gets no reply) tries 09 02 once and marks support unknown',
        () async {
      final link = ScriptedDiagnosticLink()
        ..reply('0902', [from('7E8', vin1Pdu)]);
      final snapshot =
          await _reader(link).read(origin: IdentityOrigin.liveVehicle);

      expect(link.sentHex, ['0900', '0902']);
      expect(snapshot.supportKnown, isFalse);
      expect(snapshot.vin, 'TELLTALE0TEST0001');
      expect(
        snapshot.readStates[Mode09InfoType.supportBitmap],
        InfoTypeReadState.noResponse,
      );
      for (final type in [
        Mode09InfoType.calibrationIds,
        Mode09InfoType.cvns,
        Mode09InfoType.ecuName,
      ]) {
        expect(
          snapshot.readStates[type],
          InfoTypeReadState.notRequestedSupportUnknown,
        );
      }
      // Without a bitmap, a missing field is absent, not "unsupported".
      expect(
        snapshot.responders.single.calibrationIds.status,
        IdentityFieldStatus.absent,
      );
      expect(snapshot.isComplete, isTrue);
    });

    test('a timeout on 09 00 is silence too, and total silence ends the read',
        () async {
      final link = ScriptedDiagnosticLink()
        ..fail('0900', DiagnosticFailureKind.responseTimeout);
      final snapshot =
          await _reader(link).read(origin: IdentityOrigin.liveVehicle);

      expect(link.sentHex, ['0900', '0902']);
      expect(snapshot.responders, isEmpty);
      expect(snapshot.vinVerdict, VinVerdict.noVin);
      expect(
        snapshot.readStates[Mode09InfoType.vin],
        InfoTypeReadState.noResponse,
      );
      expect(snapshot.isComplete, isTrue);
      expect(snapshot.supportKnown, isFalse);
      // The empty reply to 09 02 still names the backend.
      expect(snapshot.backendId, 'scripted');
    });

    test('09 00 answered only by a refusal sends nothing further', () async {
      // 7F 09 11: serviceNotSupported.
      final link = ScriptedDiagnosticLink()
        ..reply('0900', [
          from('7E8', [0x7F, 0x09, 0x11]),
        ])
        ..reply('0902', [from('7E8', vin1Pdu)]);
      final snapshot =
          await _reader(link).read(origin: IdentityOrigin.liveVehicle);

      expect(link.sentHex, ['0900']);
      expect(snapshot.supportKnown, isFalse);
      expect(
        snapshot.responders.single.support.status,
        IdentityFieldStatus.negative,
      );
      expect(snapshot.responders.single.support.negativeResponseCode, 0x11);
      expect(
        snapshot.readStates[Mode09InfoType.vin],
        InfoTypeReadState.notRequestedSupportUnknown,
      );
      expect(snapshot.vinVerdict, VinVerdict.noVin);
    });

    test('09 00 answered only by a malformed bitmap sends nothing further',
        () async {
      final link = ScriptedDiagnosticLink()
        ..reply('0900', [
          from('7E8', [0x49, 0x00, 0x55]),
        ]);
      final snapshot =
          await _reader(link).read(origin: IdentityOrigin.liveVehicle);
      expect(link.sentHex, ['0900']);
      expect(snapshot.supportKnown, isFalse);
      expect(
        snapshot.responders.single.support.status,
        IdentityFieldStatus.malformed,
      );
    });
  });

  group('bounded, no retry', () {
    test('GitLab #124: a negative response is recorded and never re-asked',
        () async {
      // 7F 09 12: subFunctionNotSupported, the NRC of the #124 hot loop.
      final link = ScriptedDiagnosticLink()
        ..reply('0900', [from('7E8', supportAllPdu)])
        ..reply('0902', [
          from('7E8', [0x7F, 0x09, 0x12]),
        ])
        ..reply('0904', [
          from('7E8', [0x7F, 0x09, 0x12]),
        ])
        ..reply('0906', [
          from('7E8', [0x7F, 0x09, 0x12]),
        ])
        ..reply('090A', [
          from('7E8', [0x7F, 0x09, 0x12]),
        ]);
      final snapshot =
          await _reader(link).read(origin: IdentityOrigin.liveVehicle);

      expect(link.sentHex, ['0900', '0902', '0904', '0906', '090A']);
      for (final hex in ['0900', '0902', '0904', '0906', '090A']) {
        expect(link.countOf(hex), 1, reason: hex);
      }
      final responder = snapshot.responders.single;
      expect(responder.vin.status, IdentityFieldStatus.negative);
      expect(responder.vin.negativeResponseCode, 0x12);
      expect(responder.calibrationIds.status, IdentityFieldStatus.negative);
      expect(responder.cvns.status, IdentityFieldStatus.negative);
      expect(responder.ecuName.status, IdentityFieldStatus.negative);
      expect(snapshot.requestsSent, 5);
    });

    test('a malformed reply is not re-asked', () async {
      final link = ScriptedDiagnosticLink()
        ..reply('0900', [from('7E8', supportVinOnlyPdu)])
        ..reply('0902', [from('7E8', vin1Pdu.take(19).toList())]);
      final snapshot =
          await _reader(link).read(origin: IdentityOrigin.liveVehicle);
      expect(link.countOf('0902'), 1);
      expect(snapshot.responders.single.vin.status,
          IdentityFieldStatus.malformed);
    });

    test('a timeout is not re-asked and later info types are still read',
        () async {
      final link = ScriptedDiagnosticLink()
        ..reply('0900', [from('7E8', supportAllPdu)])
        ..reply('0902', [from('7E8', vin1Pdu)])
        ..fail('0904', DiagnosticFailureKind.responseTimeout)
        ..reply('0906', [from('7E8', cvnPdu)])
        ..reply('090A', [from('7E8', ecuNamePdu)]);
      final snapshot =
          await _reader(link).read(origin: IdentityOrigin.liveVehicle);

      expect(link.sentHex, ['0900', '0902', '0904', '0906', '090A']);
      expect(link.countOf('0904'), 1);
      expect(
        snapshot.readStates[Mode09InfoType.calibrationIds],
        InfoTypeReadState.noResponse,
      );
      final responder = snapshot.responders.single;
      // Supported by its bitmap, asked, silent: absent.
      expect(responder.calibrationIds.status, IdentityFieldStatus.absent);
      expect(responder.cvns.value, ['1A2B3C4D']);
      expect(snapshot.isComplete, isTrue);
      expect(snapshot.fieldsNotRead, isEmpty);
    });

    test('a supported info type that draws no data is absent', () async {
      final link = ScriptedDiagnosticLink()
        ..reply('0900', [from('7E8', supportAllPdu)])
        ..reply('0902', [from('7E8', vin1Pdu)]);
      final snapshot =
          await _reader(link).read(origin: IdentityOrigin.liveVehicle);
      expect(link.sentHex, ['0900', '0902', '0904', '0906', '090A']);
      expect(
        snapshot.readStates[Mode09InfoType.cvns],
        InfoTypeReadState.noResponse,
      );
      expect(snapshot.responders.single.cvns.status, IdentityFieldStatus.absent);
    });

    test('two reads send two bounded sets and count them', () async {
      final link = _twoResponderVehicle();
      final reader = _reader(link);
      final first = await reader.read(origin: IdentityOrigin.liveVehicle);
      final second = await reader.read(origin: IdentityOrigin.liveVehicle);
      expect(first.requestsSent, 5);
      expect(second.requestsSent, 5);
      expect(reader.requestsSent, 10);
      expect(link.requests, hasLength(10));
      expect(
        {for (final request in link.requests) request.id.value},
        hasLength(10),
      );
    });
  });

  group('partial reads', () {
    test('a generation change drops the reply in flight and stops', () async {
      final link = _twoResponderVehicle();
      // The adapter reconnects while the VIN reply is on its way back.
      link.after('0902', () => link.generation = 2);
      final snapshot =
          await _reader(link).read(origin: IdentityOrigin.liveVehicle);

      expect(link.sentHex, ['0900', '0902']);
      expect(snapshot.interruption, IdentityReadInterruption.generationChanged);
      expect(snapshot.isComplete, isFalse);
      expect(snapshot.connectionGeneration, 1);
      expect(snapshot.fieldsNotRead, [
        Mode09InfoType.vin,
        Mode09InfoType.calibrationIds,
        Mode09InfoType.cvns,
        Mode09InfoType.ecuName,
      ]);
      // The bitmaps read under generation 1 stay attributed.
      expect(_responder(snapshot, '7EA').support.isOk, isTrue);
      expect(_responder(snapshot, '7EC').support.isOk, isTrue);
      // The VIN reply belongs to no generation this snapshot can vouch for.
      expect(_responder(snapshot, '7EA').vin.status, IdentityFieldStatus.absent);
      expect(snapshot.vinVerdict, VinVerdict.noVin);
    });

    test('a reply stamped with another generation is dropped', () async {
      final link = _twoResponderVehicle();
      link.before('0902', () => link.acceptedGenerationOverride = 9);
      final snapshot =
          await _reader(link).read(origin: IdentityOrigin.liveVehicle);
      expect(link.sentHex, ['0900', '0902']);
      expect(snapshot.interruption, IdentityReadInterruption.generationChanged);
      expect(snapshot.vinVerdict, VinVerdict.noVin);
    });

    test('a reply whose provenance names another generation is dropped',
        () async {
      final link = _twoResponderVehicle();
      link.before('0902', () => link.provenanceGenerationOverride = 9);
      final snapshot =
          await _reader(link).read(origin: IdentityOrigin.liveVehicle);
      expect(link.sentHex, ['0900', '0902']);
      expect(snapshot.interruption, IdentityReadInterruption.generationChanged);
      expect(snapshot.vinVerdict, VinVerdict.noVin);
    });

    test('a generation change between requests stops before the next send',
        () async {
      final link = _twoResponderVehicle();
      // The reader polls this once before every send. The third poll comes
      // after the VIN reply was accepted and before 09 04 would go out; the
      // generation moves there, with no cancellation.
      final cancellation = DiagnosticCancellation(() {
        if (link.requests.length == 2) link.generation = 2;
        return false;
      });
      final snapshot = await _reader(link).read(
        origin: IdentityOrigin.liveVehicle,
        cancellation: cancellation,
      );
      expect(link.sentHex, ['0900', '0902']);
      expect(snapshot.interruption, IdentityReadInterruption.generationChanged);
      expect(_responder(snapshot, '7EA').vin.value, 'TELLTALE0TEST0001');
      expect(snapshot.fieldsNotRead, [
        Mode09InfoType.calibrationIds,
        Mode09InfoType.cvns,
        Mode09InfoType.ecuName,
      ]);
    });

    test('the link reporting a retired generation stops the read', () async {
      final link = _twoResponderVehicle()
        ..fail('0904', DiagnosticFailureKind.retiredGeneration);
      final snapshot =
          await _reader(link).read(origin: IdentityOrigin.liveVehicle);
      expect(link.sentHex, ['0900', '0902', '0904']);
      expect(snapshot.interruption, IdentityReadInterruption.generationChanged);
      expect(snapshot.failureKind, isNull);
      expect(snapshot.vin, 'TELLTALE0TEST0001');
      expect(snapshot.fieldsNotRead, [
        Mode09InfoType.calibrationIds,
        Mode09InfoType.cvns,
        Mode09InfoType.ecuName,
      ]);
    });

    test('cancellation before the read sends nothing', () async {
      final link = _twoResponderVehicle();
      final source = DiagnosticCancellationTokenSource()..cancel();
      final snapshot = await _reader(link).read(
        origin: IdentityOrigin.liveVehicle,
        cancellation: source.token,
      );
      expect(link.requests, isEmpty);
      expect(snapshot.requestsSent, 0);
      expect(snapshot.interruption, IdentityReadInterruption.cancelled);
      expect(snapshot.fieldsNotRead, Mode09InfoType.values);
      expect(snapshot.responders, isEmpty);
      expect(snapshot.backendId, isNull);
    });

    test('cancellation mid-read keeps what was read and stops', () async {
      final link = _twoResponderVehicle();
      final source = DiagnosticCancellationTokenSource();
      link.after('0902', source.cancel);
      final snapshot = await _reader(link).read(
        origin: IdentityOrigin.liveVehicle,
        cancellation: source.token,
      );
      expect(link.sentHex, ['0900', '0902']);
      expect(snapshot.interruption, IdentityReadInterruption.cancelled);
      expect(snapshot.vin, 'TELLTALE0TEST0001');
      expect(snapshot.fieldsNotRead, [
        Mode09InfoType.calibrationIds,
        Mode09InfoType.cvns,
        Mode09InfoType.ecuName,
      ]);
      // The caller's token is the one handed to the link.
      for (final request in link.requests) {
        expect(request.cancellation.isCancelled, isTrue);
      }
    });

    test('the link reporting cancellation stops the read', () async {
      final link = _twoResponderVehicle()
        ..fail('0902', DiagnosticFailureKind.cancelled);
      final snapshot =
          await _reader(link).read(origin: IdentityOrigin.liveVehicle);
      expect(link.sentHex, ['0900', '0902']);
      expect(snapshot.interruption, IdentityReadInterruption.cancelled);
      expect(snapshot.fieldsNotRead.first, Mode09InfoType.vin);
    });

    test('a link failure mid-read is partial, typed, and not retried',
        () async {
      for (final kind in [
        DiagnosticFailureKind.transportFailure,
        DiagnosticFailureKind.retiredOperation,
        DiagnosticFailureKind.deadlineExpired,
        DiagnosticFailureKind.capabilityUnavailable,
        DiagnosticFailureKind.unsupportedTarget,
      ]) {
        final link = _twoResponderVehicle()..fail('0904', kind);
        final snapshot =
            await _reader(link).read(origin: IdentityOrigin.liveVehicle);
        expect(link.sentHex, ['0900', '0902', '0904'], reason: kind.name);
        expect(snapshot.interruption, IdentityReadInterruption.linkFailure);
        expect(snapshot.failureKind, kind);
        expect(snapshot.requestsSent, 3);
        expect(snapshot.vin, 'TELLTALE0TEST0001');
        expect(snapshot.fieldsNotRead, [
          Mode09InfoType.calibrationIds,
          Mode09InfoType.cvns,
          Mode09InfoType.ecuName,
        ]);
        expect(
          _responder(snapshot, '7EA').calibrationIds.status,
          IdentityFieldStatus.absent,
        );
      }
    });

    test('an adapter error on 09 00 is not silence: no 09 02 probe', () async {
      final link = _twoResponderVehicle()..replyAdapterError('0900');
      final snapshot =
          await _reader(link).read(origin: IdentityOrigin.liveVehicle);
      expect(link.sentHex, ['0900']);
      expect(snapshot.interruption, IdentityReadInterruption.adapterError);
      expect(snapshot.isComplete, isFalse);
      expect(snapshot.fieldsNotRead, Mode09InfoType.values);
      expect(snapshot.responders, isEmpty);
      expect(snapshot.toPublicJson()['interruption'], 'adapter_error');
    });

    test('messages that arrive with an adapter error are not used', () async {
      // A complete-looking VIN reply delivered together with an error status.
      final link = _twoResponderVehicle()
        ..replyAdapterError('0902', [from('7EA', vin1Pdu)]);
      final snapshot =
          await _reader(link).read(origin: IdentityOrigin.liveVehicle);
      expect(link.sentHex, ['0900', '0902']);
      expect(link.countOf('0902'), 1);
      expect(snapshot.interruption, IdentityReadInterruption.adapterError);
      expect(snapshot.vinVerdict, VinVerdict.noVin);
      expect(_responder(snapshot, '7EA').vin.status, IdentityFieldStatus.absent);
      expect(snapshot.fieldsNotRead, [
        Mode09InfoType.vin,
        Mode09InfoType.calibrationIds,
        Mode09InfoType.cvns,
        Mode09InfoType.ecuName,
      ]);
    });

    test('a link failure on the first request leaves everything unread',
        () async {
      final link = ScriptedDiagnosticLink()
        ..fail('0900', DiagnosticFailureKind.transportFailure);
      final snapshot =
          await _reader(link).read(origin: IdentityOrigin.liveVehicle);
      expect(link.sentHex, ['0900']);
      expect(snapshot.fieldsNotRead, Mode09InfoType.values);
      expect(snapshot.backendId, isNull);
    });
  });

  group('privacy', () {
    test('the public form holds no VIN, piece, hex spelling or digest of it',
        () async {
      final snapshot = await _reader(_twoResponderVehicle())
          .read(origin: IdentityOrigin.liveVehicle);
      final public = jsonEncode(snapshot.toPublicJson());
      _expectNoTraceOf(syntheticVin1, public);

      // What it does hold.
      final json = snapshot.toPublicJson();
      expect(json['vin_verdict'], 'single_vin');
      expect(json.containsKey('vin'), isFalse);
      final responders = json['responders']! as List<Object?>;
      final engine = responders
          .cast<Map<String, Object?>>()
          .singleWhere((r) => r['source_address'] == '7EA');
      expect(engine['vin'], {'status': 'ok'});
      expect(engine['ecu_name'], {'status': 'ok'});
      expect(engine['calibration_ids'], {
        'status': 'ok',
        'values': [
          {
            'display': 'SYNTH-AB-9XZ7',
            // S Y N T H - A B - 9 X Z 7 then three 0x00.
            'raw_hex': '53594E54482D41422D39585A37000000',
          },
        ],
      });
      expect(engine['cvns'], {
        'status': 'ok',
        'values': ['1A2B3C4D'],
      });
      final battery = responders
          .cast<Map<String, Object?>>()
          .singleWhere((r) => r['source_address'] == '7EC');
      expect(battery['vin'], {
        'status': 'malformed',
        'malformed_reason': 'invalidCharacters',
      });
    });

    test('a conflict leaks neither VIN', () async {
      final link = ScriptedDiagnosticLink()
        ..reply('0900', [from('7E8', supportVinOnlyPdu)])
        ..reply('0902', [from('7E8', vin1Pdu), from('7E9', vin2Pdu)]);
      final snapshot =
          await _reader(link).read(origin: IdentityOrigin.liveVehicle);
      final public = jsonEncode(snapshot.toPublicJson());
      _expectNoTraceOf(syntheticVin1, public);
      _expectNoTraceOf(syntheticVin2, public);
    });

    test('a VIN that failed validation by one character does not leak',
        () async {
      // The synthetic VIN with its last character replaced by I (0x49): 16 of
      // 17 characters are still the VIN.
      final nearVin = [...vin1Pdu.take(19), 0x49];
      final link = ScriptedDiagnosticLink()
        ..reply('0900', [from('7E8', supportVinOnlyPdu)])
        ..reply('0902', [from('7E8', nearVin)]);
      final snapshot =
          await _reader(link).read(origin: IdentityOrigin.liveVehicle);
      expect(snapshot.responders.single.vin.status,
          IdentityFieldStatus.malformed);
      _expectNoTraceOf('TELLTALE0TEST000', jsonEncode(snapshot.toPublicJson()));
    });

    test('a calibration id or CVN repeating VIN bytes is withheld', () async {
      // Calibration id "CALTEST0001" + five 0x00: holds the VIN's last eight
      // characters. C=43 A=41 L=4C T=54 E=45 S=53 T=54 0=30 0=30 0=30 1=31.
      const leakyCalibration = [
        0x49, 0x04, 0x02, //
        0x43, 0x41, 0x4C, 0x54, 0x45, 0x53, 0x54, 0x30,
        0x30, 0x30, 0x31, 0x00, 0x00, 0x00, 0x00, 0x00,
        // A second, unrelated id: "SYNTH-AB-9XZ7".
        0x53, 0x59, 0x4E, 0x54, 0x48, 0x2D, 0x41, 0x42,
        0x2D, 0x39, 0x58, 0x5A, 0x37, 0x00, 0x00, 0x00,
      ];
      // CVN bytes 54 45 53 54 are the ASCII of "TEST" inside the VIN.
      const leakyCvn = [
        0x49, 0x06, 0x02, 0x54, 0x45, 0x53, 0x54, 0x1A, 0x2B, 0x3C, 0x4D, //
      ];
      final link = ScriptedDiagnosticLink()
        ..reply('0900', [from('7E8', supportAllPdu)])
        ..reply('0902', [from('7E8', vin1Pdu)])
        ..reply('0904', [from('7E8', leakyCalibration)])
        ..reply('0906', [from('7E8', leakyCvn)]);
      final snapshot =
          await _reader(link).read(origin: IdentityOrigin.liveVehicle);

      final publicJson = snapshot.toPublicJson();
      _expectNoTraceOf(syntheticVin1, jsonEncode(publicJson));
      final responder =
          (publicJson['responders']! as List<Object?>).single! as Map;
      expect((responder['calibration_ids'] as Map)['values'], [
        {'withheld': true},
        {
          'display': 'SYNTH-AB-9XZ7',
          'raw_hex': '53594E54482D41422D39585A37000000',
        },
      ]);
      expect((responder['cvns'] as Map)['values'], [null, '1A2B3C4D']);

      // The private form keeps both.
      final privateResponder =
          (snapshot.toPrivateJson()['responders']! as List<Object?>).single!
              as Map;
      expect(
        ((privateResponder['calibration_ids'] as Map)['values'] as List).first,
        {
          'display': 'CALTEST0001',
          'raw_hex': '43414C544553543030303100000000' '00',
        },
      );
      expect(
        (privateResponder['cvns'] as Map)['values'],
        ['54455354', '1A2B3C4D'],
      );
    });

    test('the private form holds the VIN, raw bytes and the ECU name',
        () async {
      final snapshot = await _reader(_twoResponderVehicle())
          .read(origin: IdentityOrigin.liveVehicle);
      final json = snapshot.toPrivateJson();
      expect(json['vin'], 'TELLTALE0TEST0001');
      final engine = (json['responders']! as List<Object?>)
          .cast<Map<String, Object?>>()
          .singleWhere((r) => r['source_address'] == '7EA');
      expect(engine['vin'], {
        'status': 'ok',
        // 49 02 01 then the ASCII of the synthetic VIN.
        'raw_hex': '49020154454C4C54414C453054455354' '30303031',
        'value': 'TELLTALE0TEST0001',
      });
      expect((engine['ecu_name']! as Map)['value'], 'ECM -SynthEngine');
    });

    test('public form of a partial read names what was not read', () async {
      final link = _twoResponderVehicle()
        ..fail('0904', DiagnosticFailureKind.transportFailure);
      final json = (await _reader(link).read(origin: IdentityOrigin.demo))
          .toPublicJson();
      expect(json['origin'], 'demo');
      expect(json['complete'], isFalse);
      expect(json['interruption'], 'link_failure');
      expect(json['failure_kind'], 'transportFailure');
      expect(json['requests_sent'], 3);
      expect(json['fields_not_read'], ['calibration_ids', 'cvns', 'ecu_name']);
      expect(json['read_states'], {
        'support_bitmap': 'answered',
        'vin': 'answered',
        'calibration_ids': 'not_read',
        'cvns': 'not_read',
        'ecu_name': 'not_read',
      });
      expect(json['backend_id'], 'scripted');
      expect(json['connection_generation'], 1);
      expect(json['captured_at_us'], 42000000);
    });
  });
}
