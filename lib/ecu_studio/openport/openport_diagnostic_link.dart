library;

import 'dart:async';

import '../../diagnostics/diagnostic_link.dart';
import '../identity/ecu_identity_reader.dart'
    show DiagnosticNotTransmitted, DiagnosticRetryLater, DiagnosticUncertainReply;
import '../ssm/ssm_codec.dart' show SsmReadCapacity;
import '../ssm/ssm_logger.dart' show SsmLateAnswerBarrier;
import 'openport_adapter.dart';
import 'openport_request.dart';

export 'openport_request.dart';

// DiagnosticLink over an OpenPort 2.0 ISO 15765 channel.
//
// The pre-checks and failure kinds mirror
// lib/diagnostics/elm327_diagnostic_link.dart. Unlike that link this one is
// not a pass-through: it admits only the read-only requests of
// OpenPortRequestPolicy (openport_request.dart, re-exported here) and refuses
// everything else before a byte is written. It reads the request's bytes
// once, at admission, and hands the adapter the admitted, frozen request;
// the adapter cannot transmit anything else.

/// The session owner retains this capability and gives only the link to readers.
/// Each grant is for one physical ECU, opening and one-shot owner.
final class OpenPortSsmAddressGate {
  OpenPortAdapter? _adapter;
  int? _generation;
  int? _requestId;
  int? _responderId;
  Object? _token;
  int _revision = 0;
  Set<int> _addresses = const {};

  void _attach(OpenPortAdapter adapter) {
    if (_adapter != null) throw StateError('ssm_gate_already_attached');
    _adapter = adapter;
    adapter.ended.then((_) => revokeSsmAddresses());
  }

  void authorizeSsmAddresses(
    Set<int> addresses, {
    required PhysicalCanDiagnosticTarget target,
    required DiagnosticOwnership ownership,
    required int generation,
  }) {
    revokeSsmAddresses();
    final adapter = _adapter;
    if (adapter == null ||
        !adapter.isChannelOpen ||
        adapter.generation != generation ||
        ownership.mode != DiagnosticOwnershipMode.oneShot ||
        ownership.token == null ||
        target.requestIdentifier.isExtended ||
        target.expectedResponderIdentifier.isExtended ||
        !adapter.hasFlowControlPair(
          target.requestIdentifier.id,
          target.expectedResponderIdentifier.id,
        )) {
      throw StateError('ssm_gate_inactive_target_or_owner');
    }
    final copy = Set<int>.unmodifiable(addresses);
    if (copy.any((a) => a < 0 || a > 0xFFFFFF)) {
      throw ArgumentError.value(addresses.length, 'addresses');
    }
    _addresses = copy;
    _requestId = target.requestIdentifier.id;
    _responderId = target.expectedResponderIdentifier.id;
    _token = ownership.token;
    _generation = generation;
  }

  /// Withdraws the grant. A read admitted under it and not yet written is
  /// refused at the link; whatever read is still queued in a pipe that
  /// queues writes is withdrawn there before its first transfer (Q4, r11
  /// row 6). The returned future completes once the pipe has confirmed that
  /// no such write can begin any more, or has released the cable; null when
  /// nothing was waiting to be written.
  Future<void>? revokeSsmAddresses() {
    _revision++;
    _addresses = const {};
    _generation = null;
    _token = null;
    _requestId = null;
    _responderId = null;
    return _adapter?.withdrawTransmit();
  }

  void _expire() {
    if (_generation != null &&
        (_adapter?.generation != _generation ||
            _adapter?.isChannelOpen != true)) {
      revokeSsmAddresses();
    }
  }

  int get authorizedSsmAddressCount {
    _expire();
    return _addresses.length;
  }

  bool _allows(OpenPortAdmittedRequest request, DiagnosticOwnership owner) {
    _expire();
    return identical(_token, owner.token) &&
        _requestId == request.requestId &&
        request.responderIds.length == 1 &&
        _responderId == request.responderIds.single &&
        _addresses.containsAll(
          OpenPortRequestPolicy.ssmAddresses(request.bytes),
        );
  }
}

/// Refused before transmission: a responder the request addresses is inside
/// the guard time after a request it did not answer
/// (OpenPortLimits.staleAnswerGuard, or the pending window after a response
/// pending), or it still holds a reply this request would accept for an
/// earlier request it did not answer (reason `reply_reserved`, for
/// OpenPortAdapter.replyLifetime). Nothing was sent, so this is not a
/// transport failure. The same request may be made once [retryAfter] has
/// passed; [untilRetry] waits that long on the adapter's clock. [cause] is
/// the adapter's result.
final class OpenPortQuarantineRefusal extends DiagnosticLinkException
    implements DiagnosticRetryLater {
  OpenPortQuarantineRefusal._(OpenPortExchangeResult result, this._adapter)
    : retryAfter = result.retryAfter!,
      super(
        kind: DiagnosticFailureKind.capabilityUnavailable,
        message: 'openport_${result.reason}',
        cause: result,
      );

  final OpenPortAdapter _adapter;

  @override
  final Duration retryAfter;

  @override
  Future<void> untilRetry() => _adapter.delay(retryAfter);
}

/// Refused before transmission because the read's time bound ran out first:
/// waiting for inbound slices, or with less left at the write than a write
/// needs (OpenPortAdapter.minimumWriteTimeout). Nothing reached the vehicle,
/// so this is not a response timeout from an ECU ([DiagnosticNotTransmitted]),
/// and not a transport failure.
final class OpenPortNotTransmitted extends DiagnosticLinkException
    implements DiagnosticNotTransmitted {
  const OpenPortNotTransmitted._({required super.kind, required super.message});
}

/// After transmission, something from an addressed ECU arrived that this
/// link does not take as the answer: held back as possibly an earlier
/// request's late reply, cut short, over a limit, left pending, cut off by
/// the link's own limit, or, for a request to every ECU, not an answer to
/// this request ([DiagnosticUncertainReply]). Its kind stays a response
/// timeout for callers that only count failures; it is never silence.
final class OpenPortUncertainReply extends DiagnosticLinkException
    implements DiagnosticUncertainReply {
  const OpenPortUncertainReply._({
    required super.message,
    required OpenPortExchangeResult super.cause,
  }) : super(kind: DiagnosticFailureKind.responseTimeout);
}

/// Only an owning link can issue this value, and it never returns it to callers.
final class OpenPortSessionRead {
  final OpenPortAdapter adapter;
  final OpenPortAdmittedRequest request;
  final DiagnosticOwnership owner;
  const OpenPortSessionRead._(this.adapter, this.request, this.owner);
}

/// [DiagnosticLink] backed by an [OpenPortAdapter] whose ISO 15765 channel is
/// open.
///
/// A late answer that passes the request's own checks is still taken once
/// the stale-answer guard has passed (openport_adapter.dart), so the link
/// asks the SSM logger for an `AA`/`EA` barrier after an unanswered read.
class OpenPortDiagnosticLink
    implements DiagnosticLink, SsmReadCapacity, SsmLateAnswerBarrier {
  @override
  int get maxSsmAddressesPerRequest => OpenPortRequestPolicy.maxSsmAddresses;
  static const String backendId = 'openport2';

  /// SAE J1979 functional request id and the ids legislated ECUs answer from.
  static const int functionalRequestId =
      OpenPortRequestPolicy.functionalRequestId;
  static const int firstFunctionalResponderId =
      OpenPortRequestPolicy.firstFunctionalResponderId;
  static const int lastFunctionalResponderId =
      OpenPortRequestPolicy.lastFunctionalResponderId;

  static const int _counterCeiling = 0x7FFFFFFF;

  final OpenPortAdapter _adapter;
  final bool Function(DiagnosticOwnership ownership)? _mayTransmit;
  final DateTime Function() _now;

  /// Used when a request names no response timeout.
  final Duration defaultResponseWindow;

  int _mismatchedResponsesDiscarded = 0;

  static final _attached = Expando<bool>();
  final OpenPortSsmAddressGate? _ssmAddressGate;

  /// [mayTransmit] decides whether the holder of an ownership token may put
  /// a request on the bus. Without one every request is refused: a link
  /// built without a gate must not be able to transmit by default.
  OpenPortDiagnosticLink({
    required this._adapter,
    this._mayTransmit,
    this._ssmAddressGate,
    DateTime Function()? now,
    this.defaultResponseWindow = const Duration(milliseconds: 500),
  }) : _now = now ?? DateTime.now {
    if (defaultResponseWindow <= Duration.zero) {
      throw ArgumentError.value(defaultResponseWindow, 'defaultResponseWindow');
    }
    if (_attached[_adapter] == true) {
      throw StateError('openport_link_already_attached');
    }
    _ssmAddressGate?._attach(_adapter);
    _attached[_adapter] = true;
  }

  /// Complete messages from an expected ECU that were not an answer to the
  /// request in whose window they arrived. Saturates.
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
    // Before anything that depends on the session's state: a dead pipe must
    // be reported as what it is, with its cause, not as a target that
    // happens to have no filter any more.
    final fault = _adapter.fault;
    if (fault != null) {
      // The session is over; an authorisation given for it does not carry
      // over to whatever is connected next.
      unawaited(_ssmAddressGate?.revokeSsmAddresses());
      throw DiagnosticLinkException(
        kind: DiagnosticFailureKind.transportFailure,
        message: 'openport_${fault.reason}',
        cause: fault,
      );
    }
    final deadline = request.deadline;
    if (deadline != null && !deadline.isAfter(_now())) {
      throw const DiagnosticLinkException(
        kind: DiagnosticFailureKind.deadlineExpired,
        message: 'openport_deadline_expired_before_transmission',
      );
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

    // The PDU's bytes are read here, once. Everything below, the allowlist
    // and the transmit alike, sees only this copy.
    final List<int> snapshot;
    try {
      final bytes = request.pdu.bytes;
      snapshot = bytes.length <= 2 + 3 * OpenPortRequestPolicy.maxSsmAddresses
          ? List<int>.generate(bytes.length, (i) => bytes[i], growable: false)
          : const [];
    } on Object {
      throw const DiagnosticLinkException(
        kind: DiagnosticFailureKind.capabilityUnavailable,
        message: 'openport_request_unreadable',
      );
    }
    if (OpenPortRequestPolicy.classify(snapshot) == null) {
      throw const DiagnosticLinkException(
        kind: DiagnosticFailureKind.capabilityUnavailable,
        message: 'openport_request_not_allowlisted',
      );
    }

    final OpenPortAdmittedRequest? admitted;
    final target = request.target;
    if (target == DiagnosticTarget.wholeVehicleObd) {
      // The response type has no field for "these ECUs were not listened
      // to", so a functional request is only made when every id a
      // legislated ECU may answer from has its filter. With fewer, an
      // answer the cable never delivered would be reported as silence.
      if (!OpenPortRequestPolicy.functionalResponderIds().every(
        (id) => _adapter.hasFlowControlPair(id - 8, id),
      )) {
        throw const DiagnosticLinkException(
          kind: DiagnosticFailureKind.unsupportedTarget,
          message: 'openport_functional_needs_all_obd_responder_filters',
        );
      }
      admitted = OpenPortRequestPolicy.admitFunctional(snapshot);
      if (admitted == null) {
        throw const DiagnosticLinkException(
          kind: DiagnosticFailureKind.capabilityUnavailable,
          message: 'openport_request_not_allowlisted_for_functional_target',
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
      if (!OpenPortRequestPolicy.isPhysicalId(request11.id) ||
          !OpenPortRequestPolicy.isPhysicalId(responder11.id)) {
        throw const DiagnosticLinkException(
          kind: DiagnosticFailureKind.unsupportedTarget,
          message: 'openport_functional_id_as_physical_target',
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
      admitted = OpenPortRequestPolicy.admitPhysical(
        snapshot,
        requestId: request11.id,
        responderId: responder11.id,
        authorizedSsmAddresses: _ssmAddressGate?._addresses ?? const {},
      );
      if (admitted == null) {
        // Ids and shape were checked above, so what is left is an SSM read
        // naming an address nobody authorised.
        throw const DiagnosticLinkException(
          kind: DiagnosticFailureKind.capabilityUnavailable,
          message: 'openport_ssm_address_not_authorized',
        );
      }
    } else {
      throw const DiagnosticLinkException(
        kind: DiagnosticFailureKind.unsupportedTarget,
        message: 'openport_target_unsupported',
      );
    }

    final ownership = request.ownership;
    final revision = _ssmAddressGate?._revision;
    final OpenPortExchangeResult result;
    try {
      result = await exchangeRead(
        admitted,
        ownership: ownership,
        generation: admissionGeneration,
        responseWindow: responseWindow,
        deadline: deadline,
        cancellation: request.cancellation,
      );
    } on DiagnosticLinkException {
      rethrow;
    } on OpenPortException catch (e, stackTrace) {
      final expired =
          deadline != null && (!deadline.isAfter(_now()) || e.deadlineExpired);
      throw DiagnosticLinkException(
        kind: expired
            ? DiagnosticFailureKind.deadlineExpired
            : DiagnosticFailureKind.transportFailure,
        message: expired
            ? 'openport_deadline_expired_in_flight'
            : 'openport_${e.reason}',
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

    // One deadline covers the write, the acknowledgement and the delivery.
    // Whatever the exchange holds, a request that ran into it reports the
    // deadline: neither "no data" nor "success" is true of a cut-off wait.
    final pastDeadline = deadline != null && !deadline.isAfter(_now());
    final cutOff = result.end == OpenPortExchangeEnd.deadlineExpired;

    if (pastDeadline) {
      // A cut by the caller's deadline was already reported by
      // [exchangeRead]; this one passed while the result was handed back.
      throw DiagnosticLinkException(
        kind: DiagnosticFailureKind.deadlineExpired,
        message: 'openport_deadline_expired_in_flight',
        cause: result,
      );
    }
    if (cutOff) {
      // This link's own limit cut the exchange (N6): not silence either.
      throw OpenPortUncertainReply._(
        message: 'openport_exchange_time_limit',
        cause: result,
      );
    }

    if (result.transmit == OpenPortTransmitOutcome.quarantined) {
      throw OpenPortQuarantineRefusal._(result, _adapter);
    }
    if (!result.wasAccepted) {
      throw DiagnosticLinkException(
        kind: DiagnosticFailureKind.transportFailure,
        message: 'openport_${result.reason}',
        cause: result,
      );
    }

    _verifyDelivery(
      admitted,
      ownership,
      admissionGeneration,
      revision,
      request.cancellation,
    );

    if (result.mismatchedMessages > 0) {
      final sum = _mismatchedResponsesDiscarded + result.mismatchedMessages;
      _mismatchedResponsesDiscarded = sum > _counterCeiling
          ? _counterCeiling
          : sum;
    }

    DiagnosticMessage convert(OpenPortMessage message) => DiagnosticMessage(
      pdu: ApplicationPdu(message.data),
      sourceAddress: DiagnosticSourceAddress(
        message.sourceId.toRadixString(16).padLeft(3, '0'),
      ),
    );
    final answers = [for (final m in result.messages) convert(m)];
    final pending = [for (final m in result.pendingMessages) convert(m)];

    if (result.pendingResponderIds.isNotEmpty) {
      throw OpenPortUncertainReply._(
        message: 'openport_response_pending_unresolved',
        cause: result,
      );
    }
    if (result.incompleteMessages > 0 || result.messagesOverLimit > 0) {
      // Something from an addressed ECU was received and could not be kept
      // whole. The result would be missing it without saying so.
      throw OpenPortUncertainReply._(
        message: 'openport_response_incomplete',
        cause: result,
      );
    }
    if (result.withheldMessages > 0) {
      // Something came that may be an earlier request's late answer. It is
      // credited to no one, and it is not "no response" either. Whatever
      // else answered, that ECU's own answer is unknown (r11 row 1).
      throw OpenPortUncertainReply._(
        message: answers.isEmpty
            ? 'openport_only_withheld_responses'
            : 'openport_responses_withheld',
        cause: result,
      );
    }
    if (result.mismatchedMessages > 0 &&
        (answers.isEmpty || target == DiagnosticTarget.wholeVehicleObd)) {
      // An addressed ECU sent something that is not an answer to this
      // request: not "no response". Asked together, the one that sent it
      // may still owe its answer while the others' stand (r11 row 1).
      throw OpenPortUncertainReply._(
        message: answers.isEmpty
            ? 'openport_only_mismatched_responses'
            : 'openport_responses_not_answers',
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
        target: target,
        sourceAttributionAvailable: true,
      ),
    );
  }

  /// Returns the adapter's transmit evidence for a classified read. Both this
  /// entry point and [send] enforce the session's ownership and address grant.
  Future<OpenPortExchangeResult> exchangeRead(
    OpenPortAdmittedRequest request, {
    required DiagnosticOwnership ownership,
    required int generation,
    required Duration responseWindow,
    Duration? maxDuration,
    DateTime? deadline,
    DiagnosticCancellation cancellation = DiagnosticCancellation.none,
  }) async {
    if (ownership.mode != DiagnosticOwnershipMode.oneShot) {
      throw DiagnosticLinkException(
        kind: DiagnosticFailureKind.capabilityUnavailable,
        message: 'openport_ownership_mode_unsupported_${ownership.mode.name}',
      );
    }
    if (!_allowed(ownership)) {
      throw const DiagnosticLinkException(
        kind: DiagnosticFailureKind.retiredOperation,
        message: 'openport_owner_not_permitted',
      );
    }
    if (_adapter.generation != generation) {
      throw const DiagnosticLinkException(
        kind: DiagnosticFailureKind.retiredGeneration,
        message: 'openport_generation_mismatch',
      );
    }
    if (request.requestClass == OpenPortRequestClass.ssmReadAddresses &&
        _ssmAddressGate?._allows(request, ownership) != true) {
      throw const DiagnosticLinkException(
        kind: DiagnosticFailureKind.capabilityUnavailable,
        message: 'openport_ssm_address_not_authorized',
      );
    }
    final revision = _ssmAddressGate?._revision;
    if (cancellation.isCancelled) {
      throw const DiagnosticLinkException(
        kind: DiagnosticFailureKind.cancelled,
        message: 'openport_cancelled_before_transmission',
      );
    }
    final remaining = deadline?.difference(_now());
    if (remaining != null && remaining <= Duration.zero) {
      throw const DiagnosticLinkException(
        kind: DiagnosticFailureKind.deadlineExpired,
        message: 'openport_deadline_expired_before_transmission',
      );
    }
    final bound =
        remaining != null && (maxDuration == null || remaining < maxDuration)
        ? remaining
        : maxDuration;
    final exchangeLimit = _adapter.limits.maxExchangeDuration;
    var limit = bound == null || bound > exchangeLimit ? exchangeLimit : bound;
    // Which bound is the nearer one decides how running out is reported:
    // the caller's deadline, or this link's own limit.
    var callerBound = remaining != null && limit == remaining;
    if (limit > Duration.zero) {
      // A large inbound chunk is being dispatched in slices. Wait for it
      // within this read's bound. Meanwhile the grant, the owner, the
      // generation, the cancellation or the deadline can change, so the
      // read is admitted again after the wait; from there to the write
      // nothing suspends (P1).
      while (_adapter.inputPending) {
        final waited = await _adapter.settleInput(limit);
        _readmit(
          request,
          ownership,
          generation,
          revision,
          cancellation,
          deadline,
        );
        if (waited == null) throw _beforeTransmission(callerBound: callerBound);
        limit -= waited;
      }
      final left = deadline?.difference(_now());
      if (left != null && left <= limit) {
        limit = left;
        callerBound = true;
      }
      // Too little is left to hand the pipe a write it accepts.
      if (limit < OpenPortAdapter.minimumWriteTimeout) {
        throw _beforeTransmission(callerBound: callerBound);
      }
    }
    final OpenPortExchangeResult result;
    try {
      result = await _adapter.exchange(
        OpenPortSessionRead._(_adapter, request, ownership),
        responseWindow: responseWindow,
        maxDuration: limit,
      );
    } on OpenPortException catch (e) {
      // A failure after this link's own limit is not the caller's expiry
      // when the caller's deadline is later (N6, exception path).
      if (!e.deadlineExpired || callerBound) rethrow;
      throw OpenPortException(
        e.kind,
        e.reason,
        closureCause: e.closureCause,
        adapterErrorCode: e.adapterErrorCode,
        transmit: e.transmit,
      );
    }
    if (result.transmit == OpenPortTransmitOutcome.notSent) {
      if (result.reason == 'write_revoked') {
        // Withdrawn from the pipe before its first transfer because the
        // grant it was admitted under was revoked (Q4).
        throw const DiagnosticLinkException(
          kind: DiagnosticFailureKind.retiredOperation,
          message: 'openport_ssm_authority_retired',
        );
      }
      // Less than a write needs was left of the bound at the write (Q5).
      throw _beforeTransmission(callerBound: callerBound);
    }
    // Only the caller's own deadline is reported as its expiry. An earlier
    // cut by this link's limit is left in [OpenPortExchangeResult.end] (N6).
    if (deadline != null &&
        (!deadline.isAfter(_now()) ||
            (callerBound &&
                result.end == OpenPortExchangeEnd.deadlineExpired))) {
      throw DiagnosticLinkException(
        kind: DiagnosticFailureKind.deadlineExpired,
        message: 'openport_deadline_expired_in_flight',
        cause: result,
      );
    }
    if (result.wasAccepted) {
      _verifyDelivery(request, ownership, generation, revision, cancellation);
    }
    return result;
  }

  /// A read whose bound ran out before anything was written: the caller's
  /// deadline, or this link's own limit. Neither is a transport failure, and
  /// neither says anything about the vehicle ([DiagnosticNotTransmitted]).
  static DiagnosticLinkException _beforeTransmission({
    required bool callerBound,
  }) => callerBound
      ? const OpenPortNotTransmitted._(
          kind: DiagnosticFailureKind.deadlineExpired,
          message: 'openport_deadline_expired_before_transmission',
        )
      : const OpenPortNotTransmitted._(
          kind: DiagnosticFailureKind.responseTimeout,
          message: 'openport_time_limit_before_transmission',
        );

  /// The checks of [exchangeRead] once more, after it waited: whatever was
  /// withdrawn meanwhile is refused before anything is written (P1).
  void _readmit(
    OpenPortAdmittedRequest request,
    DiagnosticOwnership ownership,
    int generation,
    int? revision,
    DiagnosticCancellation cancellation,
    DateTime? deadline,
  ) {
    if (cancellation.isCancelled) {
      throw const DiagnosticLinkException(
        kind: DiagnosticFailureKind.cancelled,
        message: 'openport_cancelled_before_transmission',
      );
    }
    if (_adapter.generation != generation) {
      throw const DiagnosticLinkException(
        kind: DiagnosticFailureKind.retiredGeneration,
        message: 'openport_generation_changed_before_transmission',
      );
    }
    if (!_allowed(ownership)) {
      throw const DiagnosticLinkException(
        kind: DiagnosticFailureKind.retiredOperation,
        message: 'openport_owner_retired_before_transmission',
      );
    }
    if (request.requestClass == OpenPortRequestClass.ssmReadAddresses &&
        (_ssmAddressGate?._revision != revision ||
            _ssmAddressGate?._allows(request, ownership) != true)) {
      throw const DiagnosticLinkException(
        kind: DiagnosticFailureKind.retiredOperation,
        message: 'openport_ssm_authority_retired',
      );
    }
    if (deadline != null && !deadline.isAfter(_now())) {
      throw const DiagnosticLinkException(
        kind: DiagnosticFailureKind.deadlineExpired,
        message: 'openport_deadline_expired_before_transmission',
      );
    }
  }

  void _verifyDelivery(
    OpenPortAdmittedRequest request,
    DiagnosticOwnership owner,
    int generation,
    int? revision,
    DiagnosticCancellation cancellation,
  ) {
    if (cancellation.isCancelled) {
      throw const DiagnosticLinkException(
        kind: DiagnosticFailureKind.cancelled,
        message: 'openport_cancelled_in_flight',
      );
    }
    if (_adapter.generation != generation) {
      throw const DiagnosticLinkException(
        kind: DiagnosticFailureKind.retiredGeneration,
        message: 'openport_generation_changed_in_flight',
      );
    }
    if (!_allowed(owner)) {
      throw const DiagnosticLinkException(
        kind: DiagnosticFailureKind.retiredOperation,
        message: 'openport_owner_retired_in_flight',
      );
    }
    if (request.requestClass == OpenPortRequestClass.ssmReadAddresses &&
        (_ssmAddressGate?._revision != revision ||
            _ssmAddressGate?._allows(request, owner) != true)) {
      throw const DiagnosticLinkException(
        kind: DiagnosticFailureKind.retiredOperation,
        message: 'openport_ssm_authority_retired',
      );
    }
  }
}
