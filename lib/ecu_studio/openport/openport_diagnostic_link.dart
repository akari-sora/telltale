library;

import 'dart:async';

import '../../diagnostics/diagnostic_link.dart';
import 'openport_adapter.dart';

// DiagnosticLink over an OpenPort 2.0 ISO 15765 channel.
//
// The pre-checks and failure kinds mirror
// lib/diagnostics/elm327_diagnostic_link.dart. Unlike that link this one is
// not a pass-through: it admits only the read-only requests listed in
// [OpenPortRequestClass] and refuses everything else before a byte is
// written. The Subaru SSM request and response codes (A8 -> E8, AA -> EA,
// three-byte addresses) are facts from RomRaider/RomRaider@9ee89f86
// `src/main/java/com/romraider/io/protocol/ssm/iso15765/SSMProtocol.java`
// lines 45-54.

/// The read-only requests this link admits. Anything that does not classify
/// is refused.
enum OpenPortRequestClass {
  /// `01 <pid>...`, one to six PIDs.
  obdCurrentData,

  /// `02 <pid> <frame>...`, one to three pairs.
  obdFreezeFrame,

  /// `03`
  obdStoredDtcs,

  /// `06 <mid>...`, one to six monitor ids.
  obdMonitorResults,

  /// `07`
  obdPendingDtcs,

  /// `09 <infotype>...`, one to six info types.
  obdVehicleInfo,

  /// `0A`
  obdPermanentDtcs,

  /// `22 <did hi> <did lo>`
  udsReadDataByIdentifier,

  /// `19 02 <status mask>`
  udsReadDtcByStatusMask,

  /// `19 0A`
  udsReadSupportedDtcs,

  /// `AA`
  ssmEcuInit,

  /// `A8 00 <address x 3>...`
  ssmReadAddresses,
}

/// The request allowlist. A pure function of the PDU bytes.
abstract final class OpenPortRequestPolicy {
  /// Most three-byte addresses one SSM read may name. A bound chosen here,
  /// not a measured ECU limit.
  static const int maxSsmAddresses = 32;

  /// Returns the class of an admitted request, or null when the request must
  /// be refused. The match is on the whole PDU: a known service byte with an
  /// unexpected length is refused, because the extra bytes would select a
  /// sub-function this link has not vetted.
  static OpenPortRequestClass? classify(List<int> pdu) {
    if (pdu.isEmpty) return null;
    final length = pdu.length;
    switch (pdu[0]) {
      case 0x01:
        return length >= 2 && length <= 7
            ? OpenPortRequestClass.obdCurrentData
            : null;
      case 0x02:
        return length == 3 || length == 5 || length == 7
            ? OpenPortRequestClass.obdFreezeFrame
            : null;
      case 0x03:
        return length == 1 ? OpenPortRequestClass.obdStoredDtcs : null;
      case 0x06:
        return length >= 2 && length <= 7
            ? OpenPortRequestClass.obdMonitorResults
            : null;
      case 0x07:
        return length == 1 ? OpenPortRequestClass.obdPendingDtcs : null;
      case 0x09:
        return length >= 2 && length <= 7
            ? OpenPortRequestClass.obdVehicleInfo
            : null;
      case 0x0A:
        return length == 1 ? OpenPortRequestClass.obdPermanentDtcs : null;
      case 0x22:
        return length == 3
            ? OpenPortRequestClass.udsReadDataByIdentifier
            : null;
      case 0x19:
        if (length == 3 && pdu[1] == 0x02) {
          return OpenPortRequestClass.udsReadDtcByStatusMask;
        }
        if (length == 2 && pdu[1] == 0x0A) {
          return OpenPortRequestClass.udsReadSupportedDtcs;
        }
        return null;
      case 0xAA:
        return length == 1 ? OpenPortRequestClass.ssmEcuInit : null;
      case 0xA8:
        if (length < 5 || pdu[1] != 0x00) return null;
        final addressBytes = length - 2;
        if (addressBytes % 3 != 0) return null;
        if (addressBytes ~/ 3 > maxSsmAddresses) return null;
        return OpenPortRequestClass.ssmReadAddresses;
      default:
        return null;
    }
  }

  /// Whether [response] can be an answer to [request]: the positive response
  /// code with the echoed identifier where the service echoes one, or the
  /// negative response naming the request's service.
  ///
  /// The wire carries nothing that ties a frame to a request, so a late
  /// answer to an earlier request can land in this one's window. This check
  /// is what keeps it from being reported as this request's data.
  static bool answers(List<int> request, List<int> response) {
    if (request.isEmpty || response.isEmpty) return false;
    final sid = request[0];
    if (response[0] == 0x7F) {
      return response.length == 3 && response[1] == sid;
    }
    if (response[0] != sid + 0x40) return false;
    switch (sid) {
      case 0x22:
        return response.length >= 3 &&
            response[1] == request[1] &&
            response[2] == request[2];
      case 0x19:
        return response.length >= 2 && response[1] == request[1];
      case 0x01:
      case 0x06:
      case 0x09:
        // With several ids requested an ECU answers the ones it supports,
        // so only a single-id request pins the echo.
        if (request.length != 2) return true;
        return response.length >= 2 && response[1] == request[1];
      case 0x02:
        if (request.length != 3) return true;
        return response.length >= 3 &&
            response[1] == request[1] &&
            response[2] == request[2];
      default:
        return true;
    }
  }

  /// `7F <sid> 78`: the ECU needs more time. Not an answer.
  static bool isResponsePending(List<int> request, List<int> response) =>
      response.length == 3 &&
      response[0] == 0x7F &&
      response[1] == request[0] &&
      response[2] == 0x78;
}

/// [DiagnosticLink] backed by an [OpenPortAdapter] whose ISO 15765 channel is
/// open.
class OpenPortDiagnosticLink implements DiagnosticLink {
  static const String backendId = 'openport2';

  /// SAE J1979 functional request id and the ids legislated ECUs answer from.
  static const int functionalRequestId = 0x7DF;
  static const int firstFunctionalResponderId = 0x7E8;
  static const int lastFunctionalResponderId = 0x7EF;

  final OpenPortAdapter _adapter;
  final bool Function(DiagnosticOwnership ownership)? _mayTransmit;
  final DateTime Function() _now;

  /// Used when a request names no response timeout.
  final Duration defaultResponseWindow;

  int _mismatchedResponsesDiscarded = 0;

  /// [mayTransmit] decides whether the holder of an ownership token may put
  /// a request on the bus. Without one every request is refused: a link
  /// built without a gate must not be able to transmit by default.
  OpenPortDiagnosticLink({
    required this._adapter,
    this._mayTransmit,
    DateTime Function()? now,
    this.defaultResponseWindow = const Duration(milliseconds: 500),
  }) : _now = now ?? DateTime.now {
    if (defaultResponseWindow <= Duration.zero) {
      throw ArgumentError.value(defaultResponseWindow, 'defaultResponseWindow');
    }
  }

  /// Complete messages from an expected ECU that were not an answer to the
  /// request in whose window they arrived.
  int get mismatchedResponsesDiscarded => _mismatchedResponsesDiscarded;

  @override
  Set<DiagnosticCapability> get capabilities => const {
        DiagnosticCapability.applicationPdu,
        DiagnosticCapability.wholeVehicleObd,
        DiagnosticCapability.physicalEcuAddressing,
      };

  @override
  int get connectionGeneration => _adapter.generation;

  bool _allowed(DiagnosticOwnership ownership) {
    final gate = _mayTransmit;
    return gate != null && gate(ownership);
  }

  @override
  Future<DiagnosticResponse> send(DiagnosticRequest request) async {
    if (request.cancellation.isCancelled) {
      throw const DiagnosticLinkException(
        kind: DiagnosticFailureKind.cancelled,
        message: 'openport_cancelled_before_admission',
      );
    }
    final admissionGeneration = _adapter.generation;
    if (request.connectionGeneration != admissionGeneration) {
      throw const DiagnosticLinkException(
        kind: DiagnosticFailureKind.retiredGeneration,
        message: 'openport_generation_mismatch',
      );
    }
    final deadline = request.deadline;
    Duration? untilDeadline;
    if (deadline != null) {
      untilDeadline = deadline.difference(_now());
      if (untilDeadline <= Duration.zero) {
        throw const DiagnosticLinkException(
          kind: DiagnosticFailureKind.deadlineExpired,
          message: 'openport_deadline_expired_before_transmission',
        );
      }
    }
    for (final capability in request.requiredCapabilities) {
      if (!capabilities.contains(capability)) {
        throw DiagnosticLinkException(
          kind: DiagnosticFailureKind.capabilityUnavailable,
          message: 'openport_capability_unavailable_${capability.name}',
        );
      }
    }

    final responseWindow = request.responseTimeout ?? defaultResponseWindow;
    if (responseWindow <= Duration.zero) {
      throw const DiagnosticLinkException(
        kind: DiagnosticFailureKind.responseTimeout,
        message: 'openport_response_timeout_not_positive',
      );
    }

    final requestBytes = request.pdu.bytes;
    if (OpenPortRequestPolicy.classify(requestBytes) == null) {
      throw const DiagnosticLinkException(
        kind: DiagnosticFailureKind.capabilityUnavailable,
        message: 'openport_request_not_allowlisted',
      );
    }

    final int requestId;
    final Set<int> responders;
    final bool physical;
    final target = request.target;
    if (target == DiagnosticTarget.wholeVehicleObd) {
      requestId = functionalRequestId;
      responders = {
        for (final id in _adapter.responderIds)
          if (id >= firstFunctionalResponderId &&
              id <= lastFunctionalResponderId)
            id,
      };
      physical = false;
      if (responders.isEmpty) {
        throw const DiagnosticLinkException(
          kind: DiagnosticFailureKind.unsupportedTarget,
          message: 'openport_no_functional_responder_filter',
        );
      }
    } else if (target is PhysicalCanDiagnosticTarget) {
      final request11 = target.requestIdentifier;
      final responder11 = target.expectedResponderIdentifier;
      if (request11.isExtended || responder11.isExtended) {
        throw const DiagnosticLinkException(
          kind: DiagnosticFailureKind.unsupportedTarget,
          message: 'openport_29_bit_identifier_unsupported',
        );
      }
      if (!_adapter.hasFlowControlPair(request11.id, responder11.id)) {
        // Without the pair's filter the cable delivers nothing from this
        // ECU; the silence would be reported as an ECU that did not answer.
        throw const DiagnosticLinkException(
          kind: DiagnosticFailureKind.unsupportedTarget,
          message: 'openport_no_filter_for_physical_pair',
        );
      }
      requestId = request11.id;
      responders = {responder11.id};
      physical = true;
    } else {
      throw const DiagnosticLinkException(
        kind: DiagnosticFailureKind.unsupportedTarget,
        message: 'openport_target_unsupported',
      );
    }

    if (request.ownership.mode != DiagnosticOwnershipMode.oneShot) {
      throw DiagnosticLinkException(
        kind: DiagnosticFailureKind.capabilityUnavailable,
        message:
            'openport_ownership_mode_unsupported_${request.ownership.mode.name}',
      );
    }
    if (!_allowed(request.ownership)) {
      throw const DiagnosticLinkException(
        kind: DiagnosticFailureKind.retiredOperation,
        message: 'openport_owner_not_permitted',
      );
    }
    if (!_adapter.isChannelOpen) {
      throw DiagnosticLinkException(
        kind: DiagnosticFailureKind.transportFailure,
        message: 'openport_channel_not_open',
        cause: _adapter.fault,
      );
    }

    OpenPortMessageVerdict onMessage(OpenPortMessage message) {
      if (!OpenPortRequestPolicy.answers(requestBytes, message.data)) {
        return OpenPortMessageVerdict.keepWaiting;
      }
      if (OpenPortRequestPolicy.isResponsePending(requestBytes, message.data)) {
        return OpenPortMessageVerdict.extendWindow;
      }
      // One ECU was asked, and it has answered. A functional request keeps
      // listening: nothing says how many ECUs will answer.
      return physical
          ? OpenPortMessageVerdict.complete
          : OpenPortMessageVerdict.keepWaiting;
    }

    final OpenPortExchangeResult result;
    try {
      result = await _adapter.exchange(
        requestId: requestId,
        data: requestBytes,
        responderIds: responders,
        responseWindow: responseWindow,
        maxDuration: untilDeadline,
        onMessage: onMessage,
      );
    } on OpenPortException catch (e, stackTrace) {
      throw DiagnosticLinkException(
        kind: DiagnosticFailureKind.transportFailure,
        message: 'openport_${e.reason}',
        cause: e,
        stackTrace: stackTrace,
      );
    } on Object catch (e, stackTrace) {
      // Nothing below this link may surface as an untyped error.
      throw DiagnosticLinkException(
        kind: DiagnosticFailureKind.transportFailure,
        message: 'openport_unexpected_failure',
        cause: e,
        stackTrace: stackTrace,
      );
    }

    switch (result.transmit) {
      case OpenPortTransmitOutcome.refusedNotWritten:
      case OpenPortTransmitOutcome.adapterRejected:
        // The request never reached a bus that acknowledged it. That is a
        // link fault, not an ECU that stayed silent.
        throw DiagnosticLinkException(
          kind: DiagnosticFailureKind.transportFailure,
          message: 'openport_${result.reason}',
          cause: result,
        );
      case OpenPortTransmitOutcome.unknownPossiblySent:
        final expired = deadline != null && !deadline.isAfter(_now());
        throw DiagnosticLinkException(
          kind: expired
              ? DiagnosticFailureKind.deadlineExpired
              : DiagnosticFailureKind.transportFailure,
          message: 'openport_${result.reason}',
          cause: result,
        );
      case OpenPortTransmitOutcome.acceptedWithIndication:
      case OpenPortTransmitOutcome.acceptedWithoutIndication:
        break;
    }

    if (request.cancellation.isCancelled) {
      throw const DiagnosticLinkException(
        kind: DiagnosticFailureKind.cancelled,
        message: 'openport_cancelled_in_flight',
      );
    }
    if (_adapter.generation != admissionGeneration ||
        request.connectionGeneration != _adapter.generation) {
      throw const DiagnosticLinkException(
        kind: DiagnosticFailureKind.retiredGeneration,
        message: 'openport_generation_changed_in_flight',
      );
    }
    if (!_allowed(request.ownership)) {
      throw const DiagnosticLinkException(
        kind: DiagnosticFailureKind.retiredOperation,
        message: 'openport_owner_retired_in_flight',
      );
    }

    final pending = <DiagnosticMessage>[];
    final answers = <DiagnosticMessage>[];
    for (final message in result.messages) {
      if (!OpenPortRequestPolicy.answers(requestBytes, message.data)) {
        _mismatchedResponsesDiscarded += 1;
        continue;
      }
      final diagnostic = DiagnosticMessage(
        pdu: ApplicationPdu(message.data),
        sourceAddress: DiagnosticSourceAddress(
          message.sourceId.toRadixString(16).padLeft(3, '0'),
        ),
      );
      if (OpenPortRequestPolicy.isResponsePending(requestBytes, message.data)) {
        pending.add(diagnostic);
      } else {
        answers.add(diagnostic);
      }
    }

    if (answers.isEmpty && pending.isNotEmpty) {
      // An ECU said it was working on the answer and the window closed
      // first. Reporting that as silence would be false.
      throw DiagnosticLinkException(
        kind: DiagnosticFailureKind.responseTimeout,
        message: 'openport_response_pending_unresolved',
        cause: result,
      );
    }

    return DiagnosticResponse(
      requestId: request.id,
      acceptedGeneration: admissionGeneration,
      messages: List.unmodifiable([
        if (request.includePendingObservations) ...pending,
        ...answers,
      ]),
      status: answers.isEmpty
          ? DiagnosticResponseStatus.noData
          : DiagnosticResponseStatus.success,
      provenance: DiagnosticResponseProvenance(
        backendId: backendId,
        connectionGeneration: admissionGeneration,
        target: request.target,
        sourceAttributionAvailable: true,
      ),
    );
  }
}
