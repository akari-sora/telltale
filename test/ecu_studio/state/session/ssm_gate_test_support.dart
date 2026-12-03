import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/diagnostics/diagnostic_link.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_active_link.dart';
import 'package:torque_obd/state/ecu_studio/logger_profile.dart';

final engineTarget = ecuStudioLoggerDefaultProfile.targets.first.target;
const secondEcu = EcuStudioLoggerTarget(requestId: 0x7E1, responseId: 0x7E9);

/// A caller of the published link, independent of the logger and its gate.
Future<DiagnosticResponse> readAddresses(
  EcuStudioActiveLink active,
  List<int> addresses, {
  PhysicalCanDiagnosticTarget? target,
  DiagnosticOwnership? ownership,
}) => active.link.send(
  DiagnosticRequest(
    id: const DiagnosticRequestId('test-ssm-read'),
    pdu: ApplicationPdu([
      0xA8,
      0,
      for (final address in addresses) ...[
        address >> 16,
        (address >> 8) & 0xFF,
        address & 0xFF,
      ],
    ]),
    target: target ?? engineTarget,
    requiredCapabilities: const {DiagnosticCapability.applicationPdu},
    ownership: ownership ?? active.ownership,
    connectionGeneration: active.connectionGeneration,
  ),
);

final addressDenied = throwsA(
  isA<DiagnosticLinkException>().having(
    (error) => error.message,
    'reason',
    'openport_ssm_address_not_authorized',
  ),
);

Matcher linkFailure(DiagnosticFailureKind kind) => throwsA(
  isA<DiagnosticLinkException>().having((error) => error.kind, 'kind', kind),
);
