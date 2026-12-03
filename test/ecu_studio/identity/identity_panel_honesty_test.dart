// The identity panel says only what the read established. Every sentence is
// typed by hand, so a field mapped to the wrong text fails by name.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/diagnostics/diagnostic_link.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_identity_reader.dart';
import 'package:torque_obd/ecu_studio/identity/mode09_codec.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_identity.dart';
import 'package:torque_obd/ui/screens/ecu_studio/ecu_studio_identity_panel.dart';

import '../../support/localized_app.dart';
import 'support/identity_fixtures.dart';

const _absent = 'No value reported';
const _notRequested = 'Not requested';
const _notRead = 'Not read: the read stopped before this field';
const _supportUnknown =
    'The vehicle did not report which identity fields it supports, so this '
    'identity is incomplete.';
const _interrupted =
    'The identity read was interrupted. Check the adapter connection.';
const _uncertain =
    'Some replies during the identity read could not be matched to the '
    'request that drew them, so this identity is incomplete and no VIN is '
    'confirmed. Wait a few seconds before reading again.';

VehicleIdentitySnapshot _snapshot({
  required Map<Mode09InfoType, InfoTypeReadState> readStates,
  required bool supportKnown,
  IdentityReadInterruption? interruption,
}) => VehicleIdentitySnapshot(
  origin: IdentityOrigin.liveVehicle,
  backendId: 'scripted',
  connectionGeneration: 1,
  capturedAt: const Duration(seconds: 3),
  responders: [
    ResponderIdentity(
      sourceAddress: DiagnosticSourceAddress('7E8'),
      vin: Mode09Codec.decodeVin(ApplicationPdu(vin1Pdu)),
    ),
  ],
  readStates: readStates,
  supportKnown: supportKnown,
  requestsSent: 2,
  interruption: interruption,
);

Future<void> _pump(WidgetTester tester, VehicleIdentitySnapshot snapshot) {
  return tester.pumpWidget(
    ProviderScope(
      child: localizedMaterialApp(
        locale: const Locale('en'),
        home: Scaffold(
          body: SingleChildScrollView(
            child: EcuStudioIdentityPanel(
              identity: EcuStudioIdentityState(snapshot: snapshot),
              channelOpen: true,
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets(
    'without a support bitmap: incomplete, and unrequested fields say so',
    (tester) async {
      // 09 00 drew no reply, so only 09 02 was sent (DEV-1 P1, Q6). The
      // reader marks such a read as not complete.
      await _pump(
        tester,
        _snapshot(
          supportKnown: false,
          interruption: IdentityReadInterruption.noSupportBitmap,
          readStates: const {
            Mode09InfoType.supportBitmap: InfoTypeReadState.noResponse,
            Mode09InfoType.vin: InfoTypeReadState.answered,
            Mode09InfoType.calibrationIds:
                InfoTypeReadState.notRequestedSupportUnknown,
            Mode09InfoType.cvns: InfoTypeReadState.notRequestedSupportUnknown,
            Mode09InfoType.ecuName:
                InfoTypeReadState.notRequestedSupportUnknown,
          },
        ),
      );
      expect(find.text(_supportUnknown), findsOneWidget);
      expect(find.text(_interrupted), findsNothing);
      // Calibration ids, CVNs and the ECU name were never asked for.
      expect(find.text(_notRequested), findsNWidgets(3));
      expect(find.text(_absent), findsNothing);
    },
  );

  testWidgets('an interrupted read marks the fields it never reached', (
    tester,
  ) async {
    await _pump(
      tester,
      _snapshot(
        supportKnown: true,
        interruption: IdentityReadInterruption.linkFailure,
        readStates: const {
          Mode09InfoType.supportBitmap: InfoTypeReadState.answered,
          Mode09InfoType.vin: InfoTypeReadState.answered,
        },
      ),
    );
    expect(find.text(_interrupted), findsOneWidget);
    expect(find.text(_notRead), findsNWidgets(3));
    expect(find.text(_absent), findsNothing);
  });

  testWidgets('a reply that could not be attributed confirms no VIN', (
    tester,
  ) async {
    // r11 row 1: a VIN recorded earlier in the read is not offered as the
    // vehicle's VIN once a reply of the same read could not be attributed.
    await _pump(
      tester,
      _snapshot(
        supportKnown: true,
        interruption: IdentityReadInterruption.values.byName('uncertainReply'),
        readStates: const {
          Mode09InfoType.supportBitmap: InfoTypeReadState.answered,
          Mode09InfoType.vin: InfoTypeReadState.answered,
        },
      ),
    );
    expect(find.text(_uncertain), findsOneWidget);
    expect(find.text(_interrupted), findsNothing);
    expect(find.text('One distinct VIN reported'), findsNothing);
    expect(
      find.text('No identified responder reported a valid VIN'),
      findsNothing,
    );
  });

  testWidgets('a field that was asked for and not answered is absent', (
    tester,
  ) async {
    await _pump(
      tester,
      _snapshot(
        supportKnown: true,
        readStates: const {
          Mode09InfoType.supportBitmap: InfoTypeReadState.answered,
          Mode09InfoType.vin: InfoTypeReadState.answered,
          Mode09InfoType.calibrationIds: InfoTypeReadState.noResponse,
          Mode09InfoType.cvns: InfoTypeReadState.noResponse,
          Mode09InfoType.ecuName: InfoTypeReadState.noResponse,
        },
      ),
    );
    expect(find.text(_absent), findsNWidgets(3));
    expect(find.text(_notRequested), findsNothing);
  });
}
