library;

// Source-attributed vehicle identity over any [DiagnosticLink].
//
// The reader asks each service 09 info type at most once per read and never
// repeats a request, whatever came back. GitLab #124 is a polling loop that
// re-sent a request about 65 times a second because a negative response was
// treated as a reason to ask again; an identity read has no such path. The
// one exception sends nothing twice: a link that refused a request before
// sending anything ([DiagnosticRetryLater]) gets it once more after the wait.

import '../../diagnostics/diagnostic_link.dart';
import 'mode09_codec.dart';

/// Where an identity snapshot came from. Always stated by the caller: the
/// reader cannot tell a simulator from a vehicle, and a guess here would let
/// demo data through a live-vehicle gate.
enum IdentityOrigin {
  liveVehicle('live_vehicle'),
  rigNetwork('rig_network'),
  demo('demo'),
  replay('replay'),
  imported('imported');

  const IdentityOrigin(this.stableId);
  final String stableId;
}

/// What the responders, taken together, say about the VIN.
enum VinVerdict {
  /// At least one responder the link could name reported a valid VIN, and
  /// every valid VIN reported, named or not, is the same one.
  singleVin('single_vin'),

  /// No responder the link could name reported a valid VIN. A valid VIN in
  /// an unattributed message alone is not the vehicle's VIN: nothing says
  /// which controller, or which request, it belongs to. Also the verdict of
  /// a read that saw a reply it could not attribute
  /// ([IdentityReadInterruption.uncertainReply]): a VIN it recorded is not
  /// confirmed, since the reply it could not place may have been another.
  noVin('no_vin'),

  /// Two different valid VINs were reported. Bus order is not evidence that
  /// one of them is right, so no VIN is offered. An unattributed VIN counts
  /// here: it cannot supply the identity, and it can still contradict it.
  conflictingVins('conflicting_vins');

  const VinVerdict(this.stableId);
  final String stableId;
}

/// What happened to the one request for an info type.
enum InfoTypeReadState {
  /// At least one responder answered.
  answered('answered'),

  /// The request went out and nothing came back in time.
  noResponse('no_response'),

  /// Not requested: no responder's support bitmap lists it.
  notRequestedUnsupported('not_requested_unsupported'),

  /// Not requested: no usable support bitmap was obtained.
  notRequestedSupportUnknown('not_requested_support_unknown'),

  /// Not read because the read was interrupted first.
  notRead('not_read');

  const InfoTypeReadState(this.stableId);
  final String stableId;
}

/// Why a read stopped before every planned request was made, or, for
/// [noSupportBitmap], why one that ran to its end is still not a complete
/// identity.
enum IdentityReadInterruption {
  cancelled('cancelled'),
  generationChanged('generation_changed'),
  linkFailure('link_failure'),

  /// The link returned a response marked as an adapter or bus error. That is
  /// not silence from the vehicle, and whatever messages came with it may be
  /// cut short, so none of them is used.
  adapterError('adapter_error'),

  /// A response did not belong to the request it was returned for (another
  /// request id or target), or named a different backend than an earlier
  /// response of the same read. Nothing is taken from it.
  inconsistentResponse('inconsistent_response'),

  /// The link held a request back without sending it ([DiagnosticRetryLater])
  /// for longer than the reader waits, or again after its one wait. Nothing
  /// is wrong with the connection; a later read can succeed.
  temporarilyRefused('temporarily_refused'),

  /// No usable `09 00` bitmap was obtained, so nobody said which fields
  /// exist: the ones not requested may hold values. The read ran to its
  /// end, VIN fallback included, and is still not a complete identity (Q6).
  noSupportBitmap('no_support_bitmap'),

  /// A transmitted request drew something from an ECU that the link could
  /// not take as its answer ([DiagnosticUncertainReply]). That is not
  /// silence: what that ECU would have reported is unknown, so the read
  /// stops, and no VIN is confirmed (r11 row 1).
  uncertainReply('uncertain_reply');

  const IdentityReadInterruption(this.stableId);
  final String stableId;
}

/// The identity fields one responder reported.
final class ResponderIdentity {
  /// Null when the link could not say which controller sent the message. An
  /// unattributed message is kept as a responder of its own holding only that
  /// one field: joining two unattributed messages would be a guess that the
  /// same controller sent both.
  final DiagnosticSourceAddress? sourceAddress;

  final IdentityField<Mode09Support> support;
  final IdentityField<String> vin;
  final IdentityField<List<CalibrationId>> calibrationIds;
  final IdentityField<List<String>> cvns;
  final IdentityField<EcuName> ecuName;

  const ResponderIdentity({
    required this.sourceAddress,
    this.support = const IdentityField.absent(),
    this.vin = const IdentityField.absent(),
    this.calibrationIds = const IdentityField.absent(),
    this.cvns = const IdentityField.absent(),
    this.ecuName = const IdentityField.absent(),
  });
}

/// The result of one identity read, complete or partial.
final class VehicleIdentitySnapshot {
  final IdentityOrigin origin;

  /// Backend named by the link's response provenance, or null when no
  /// response was received.
  final String? backendId;

  /// The link generation every field in this snapshot belongs to.
  final int connectionGeneration;

  /// Reading of the injected monotonic clock when the read ended. Not a wall
  /// clock time and not comparable across processes.
  final Duration capturedAt;

  final List<ResponderIdentity> responders;

  /// One entry for every [Mode09InfoType].
  final Map<Mode09InfoType, InfoTypeReadState> readStates;

  /// False when no usable `09 00` bitmap was obtained.
  final bool supportKnown;

  /// Null when the read ran to its end.
  final IdentityReadInterruption? interruption;

  /// The link failure behind [IdentityReadInterruption.linkFailure].
  final DiagnosticFailureKind? failureKind;

  /// How many requests were handed to the link, including any that failed.
  final int requestsSent;

  VehicleIdentitySnapshot({
    required this.origin,
    required this.backendId,
    required this.connectionGeneration,
    required this.capturedAt,
    required Iterable<ResponderIdentity> responders,
    required Map<Mode09InfoType, InfoTypeReadState> readStates,
    required this.supportKnown,
    required this.requestsSent,
    this.interruption,
    this.failureKind,
  }) : responders = List.unmodifiable(responders),
       readStates = Map.unmodifiable({
         for (final type in Mode09InfoType.values)
           type: readStates[type] ?? InfoTypeReadState.notRead,
       });

  bool get isComplete => interruption == null;

  /// Info types the read was interrupted before reaching.
  List<Mode09InfoType> get fieldsNotRead => List.unmodifiable([
    for (final type in Mode09InfoType.values)
      if (readStates[type] == InfoTypeReadState.notRead) type,
  ]);

  Set<String> _validVins({required bool attributed}) => {
    for (final responder in responders)
      if (responder.vin.isOk &&
          Mode09Codec.isCompleteVin(responder.vin.value!) &&
          (responder.sourceAddress != null) == attributed)
        responder.vin.value!,
  };

  VinVerdict get vinVerdict {
    if (interruption == IdentityReadInterruption.uncertainReply) {
      return VinVerdict.noVin;
    }
    final named = _validVins(attributed: true);
    final all = {...named, ..._validVins(attributed: false)};
    if (all.length > 1) return VinVerdict.conflictingVins;
    return named.length == 1 ? VinVerdict.singleVin : VinVerdict.noVin;
  }

  /// The VIN, only when [vinVerdict] is [VinVerdict.singleVin].
  String? get vin => vinVerdict == VinVerdict.singleVin
      ? _validVins(attributed: true).single
      : null;

  /// Public observations keep calibration IDs and ECU names status-only.
  /// Either free-form field can contain VIN bytes even if no VIN was read.
  /// CVNs that repeat VIN reply bytes are withheld.
  Map<String, Object?> toPublicJson() => _toJson(private: false);

  /// The full snapshot for use on this device only. Contains the VIN.
  Map<String, Object?> toPrivateJson() => _toJson(private: true);

  Map<String, Object?> _toJson({required bool private}) {
    final vinEvidence = <List<int>>[
      for (final responder in responders)
        if (responder.vin.rawBytes.length > 3)
          responder.vin.rawBytes.sublist(3),
    ];
    return {
      'origin': origin.stableId,
      'backend_id': backendId,
      'connection_generation': connectionGeneration,
      'captured_at_us': capturedAt.inMicroseconds,
      'requests_sent': requestsSent,
      'support_known': supportKnown,
      'complete': isComplete,
      'interruption': interruption?.stableId,
      'failure_kind': failureKind?.name,
      'vin_verdict': vinVerdict.stableId,
      if (private) 'vin': vin,
      'read_states': {
        for (final type in Mode09InfoType.values)
          type.stableId: readStates[type]!.stableId,
      },
      'fields_not_read': [for (final type in fieldsNotRead) type.stableId],
      'responders': [
        for (final responder in responders)
          {
            'source_address': responder.sourceAddress?.value,
            'support': {
              ..._fieldHeader(responder.support, private: private),
              if (responder.support.isOk)
                'supported_info_types':
                    responder.support.value!.supportedInfoTypes.toList()
                      ..sort(),
            },
            'vin': {
              ..._fieldHeader(responder.vin, private: private),
              if (private && responder.vin.isOk) 'value': responder.vin.value,
            },
            'calibration_ids': {
              ..._fieldHeader(responder.calibrationIds, private: private),
              if (private && responder.calibrationIds.isOk)
                'values': [
                  for (final id in responder.calibrationIds.value!)
                    {
                      'display': id.display,
                      'raw_hex': Mode09Codec.hexOf(id.rawBytes),
                    },
                ],
            },
            'cvns': {
              ..._fieldHeader(responder.cvns, private: private),
              if (responder.cvns.isOk)
                'values': [
                  for (final cvn in responder.cvns.value!)
                    if (!private &&
                        _repeatsVinBytes(
                          _bytesOfHex(cvn),
                          vinEvidence,
                          _minimumSharedRun,
                        ))
                      null
                    else
                      cvn,
                ],
            },
            'ecu_name': {
              ..._fieldHeader(responder.ecuName, private: private),
              if (private && responder.ecuName.isOk)
                'value': responder.ecuName.value!.display,
            },
          },
      ],
    };
  }

  /// Shortest run of bytes shared with a VIN reply that withholds a
  /// CVN from the public form. Calibration identifiers are always private.
  static const int _minimumSharedRun = 3;

  static Map<String, Object?> _fieldHeader(
    IdentityField<Object> field, {
    required bool private,
  }) => {
    'status': field.status.name,
    if (field.malformedReason != null)
      'malformed_reason': field.malformedReason!.name,
    if (field.negativeResponseCode != null)
      'negative_response_code': field.negativeResponseCode,
    if (private) 'raw_hex': Mode09Codec.hexOf(field.rawBytes),
  };

  static List<int> _bytesOfHex(String hex) => [
    for (var i = 0; i + 1 < hex.length; i += 2)
      int.parse(hex.substring(i, i + 2), radix: 16),
  ];

  /// Whether [candidate] and any of [vinEvidence] share [minimumRun] or more
  /// consecutive bytes. Runs of 0x00 or space fill are not VIN content and
  /// do not count.
  static bool _repeatsVinBytes(
    List<int> candidate,
    List<List<int>> vinEvidence,
    int minimumRun,
  ) {
    for (final evidence in vinEvidence) {
      for (var i = 0; i + minimumRun <= candidate.length; i++) {
        for (var j = 0; j + minimumRun <= evidence.length; j++) {
          var run = 0;
          while (run < minimumRun && candidate[i + run] == evidence[j + run]) {
            run++;
          }
          if (run == minimumRun &&
              candidate
                  .sublist(i, i + minimumRun)
                  .any((byte) => byte != 0x00 && byte != 0x20)) {
            return true;
          }
        }
      }
    }
    return false;
  }
}

/// A link failure raised before the request was transmitted, for a reason
/// that is not the vehicle's (the OpenPort link ran out of its time bound
/// before it could write). Whatever its [DiagnosticFailureKind], it says
/// nothing about the ECUs: [EcuIdentityReader] stops the read instead of
/// taking it for silence (Q6).
abstract interface class DiagnosticNotTransmitted {}

/// A link failure raised after the request was transmitted, when something
/// from an addressed ECU arrived that the link could not take as the answer:
/// held back as possibly an earlier request's late reply, cut short, over a
/// limit, left pending, or not an answer to this request while other ECUs
/// answered it. Whatever its [DiagnosticFailureKind], it is not silence:
/// [EcuIdentityReader] stops the read, incomplete, and tries no fallback.
abstract interface class DiagnosticUncertainReply {}

/// A link failure that sent nothing and names when the same request may be
/// made. A link that bars a responder for a guard time after a request it
/// did not answer throws one (OpenPort). [EcuIdentityReader] and the SSM
/// logger then wait once, for no longer than one request timeout, and hand
/// that request over once more; past that it is a temporary refusal, not a
/// link failure.
abstract interface class DiagnosticRetryLater {
  /// How long until the refused request may be made.
  Duration get retryAfter;

  /// Completes once [retryAfter] has passed on the link's own clock.
  Future<void> untilRetry();
}

/// Reads [VehicleIdentitySnapshot]s through a [DiagnosticLink].
final class EcuIdentityReader {
  final DiagnosticLink link;

  /// Stamped on every request. The existing ELM327 link admits only
  /// [DiagnosticOwnershipMode.oneShot].
  final DiagnosticOwnership ownership;

  /// A clock that never goes backwards, such as `Stopwatch.elapsed`.
  final Duration Function() monotonicClock;

  /// How long the link may wait for the replies to one request.
  final Duration requestTimeout;

  int _requestsSent = 0;
  // Multiple readers may share the same backend and connection generation.
  static int _reads = 0;

  EcuIdentityReader({
    required this.link,
    required this.ownership,
    required this.monotonicClock,
    required this.requestTimeout,
  }) {
    if (requestTimeout <= Duration.zero) {
      throw ArgumentError.value(
        requestTimeout,
        'requestTimeout',
        'Must be positive.',
      );
    }
  }

  /// Requests handed to the link over this reader's lifetime. A request the
  /// link refused with [DiagnosticRetryLater] and that was handed over again
  /// after the wait counts once: the refusal sent nothing.
  int get requestsSent => _requestsSent;

  /// The most requests one [read] can make: one per info type.
  static int get maxRequestsPerRead => Mode09InfoType.values.length;

  /// Reads the identity once. Sends `09 00`, then only the info types some
  /// responder lists as supported. When `09 00` draws no reply at all, sends
  /// `09 02` once and reports support as unknown. When `09 00` is answered
  /// but no reply holds a usable bitmap, nothing further is sent: a refusal
  /// is not a reason to probe.
  Future<VehicleIdentitySnapshot> read({
    required IdentityOrigin origin,
    DiagnosticCancellation cancellation = DiagnosticCancellation.none,
  }) async {
    final run = _ReadRun(
      reader: this,
      readIndex: ++_reads,
      generation: link.connectionGeneration,
      cancellation: cancellation,
    );

    final supportReplied = await run.exchange(Mode09InfoType.supportBitmap);
    const identityTypes = [
      Mode09InfoType.vin,
      Mode09InfoType.calibrationIds,
      Mode09InfoType.cvns,
      Mode09InfoType.ecuName,
    ];
    var supportKnown = false;
    if (run.checkCurrent()) {
      if (!supportReplied) {
        await run.exchange(Mode09InfoType.vin);
        run.checkCurrent();
        for (final type in identityTypes.skip(1)) {
          run.states[type] = InfoTypeReadState.notRequestedSupportUnknown;
        }
      } else {
        final supported = <int>{};
        for (final responder in run.responders) {
          if (responder.support.isOk) {
            supportKnown = true;
            supported.addAll(responder.support.value!.supportedInfoTypes);
          }
        }
        for (final type in identityTypes) {
          if (!supportKnown) {
            run.states[type] = InfoTypeReadState.notRequestedSupportUnknown;
          } else if (!supported.contains(type.id)) {
            run.states[type] = InfoTypeReadState.notRequestedUnsupported;
          } else if (run.interruption == null) {
            await run.exchange(type);
            run.checkCurrent();
          }
        }
      }
    }

    if (run.interruption == null && !supportKnown) {
      run.interruption = IdentityReadInterruption.noSupportBitmap;
    }
    return VehicleIdentitySnapshot(
      origin: origin,
      backendId: run.backendId,
      connectionGeneration: run.generation,
      capturedAt: monotonicClock(),
      responders: [for (final r in run.responders) r.build()],
      readStates: run.states,
      supportKnown: supportKnown,
      requestsSent: run.sent,
      interruption: run.interruption,
      failureKind: run.failureKind,
    );
  }
}

class _ResponderBuilder {
  _ResponderBuilder(this.sourceAddress);

  final DiagnosticSourceAddress? sourceAddress;
  IdentityField<Mode09Support> support = const IdentityField.absent();
  IdentityField<String>? vin;
  IdentityField<List<CalibrationId>>? calibrationIds;
  IdentityField<List<String>>? cvns;
  IdentityField<EcuName>? ecuName;

  /// A field with no reply is [IdentityFieldStatus.unsupported] only when
  /// this responder's own bitmap says so. Otherwise it is simply absent.
  IdentityField<T> _orDefault<T extends Object>(
    IdentityField<T>? field,
    Mode09InfoType type,
  ) {
    if (field != null) return field;
    if (support.isOk && !support.value!.supports(type)) {
      return const IdentityField.unsupported();
    }
    return const IdentityField.absent();
  }

  ResponderIdentity build() => ResponderIdentity(
    sourceAddress: sourceAddress,
    support: support,
    vin: _orDefault(vin, Mode09InfoType.vin),
    calibrationIds: _orDefault(calibrationIds, Mode09InfoType.calibrationIds),
    cvns: _orDefault(cvns, Mode09InfoType.cvns),
    ecuName: _orDefault(ecuName, Mode09InfoType.ecuName),
  );
}

class _ReadRun {
  _ReadRun({
    required this.reader,
    required this.readIndex,
    required this.generation,
    required this.cancellation,
  });

  final EcuIdentityReader reader;
  final int readIndex;
  final int generation;
  final DiagnosticCancellation cancellation;

  final List<_ResponderBuilder> responders = [];
  final Map<String, _ResponderBuilder> _attributed = {};
  final Map<Mode09InfoType, InfoTypeReadState> states = {};

  int sent = 0;
  String? backendId;
  IdentityReadInterruption? interruption;
  DiagnosticFailureKind? failureKind;

  /// Rechecks ownership at each async boundary, including failed exchanges.
  bool checkCurrent() {
    if (interruption != null) return false;
    if (cancellation.isCancelled) {
      interruption = IdentityReadInterruption.cancelled;
    } else if (reader.link.connectionGeneration != generation) {
      interruption = IdentityReadInterruption.generationChanged;
    }
    return interruption == null;
  }

  /// Hands [request] to the link. A refusal that sent nothing and names a
  /// wait no longer than one request timeout ([DiagnosticRetryLater]) is
  /// waited out once; the read is then checked again, generation included,
  /// and the same request is handed over once more. Any failure of that
  /// second attempt is final. Null when the read stopped during the wait.
  Future<DiagnosticResponse?> _send(DiagnosticRequest request) async {
    try {
      return await reader.link.send(request);
    } on DiagnosticLinkException catch (error) {
      if (error is! DiagnosticRetryLater) rethrow;
      final later = error as DiagnosticRetryLater;
      if (later.retryAfter > reader.requestTimeout || !checkCurrent()) {
        rethrow;
      }
      await later.untilRetry();
      if (!checkCurrent()) return null;
      return reader.link.send(request);
    }
  }

  /// Sends the one request for [type]. Returns whether any responder
  /// answered. Sets [interruption] when the read must stop.
  Future<bool> exchange(Mode09InfoType type) async {
    if (!checkCurrent()) return false;

    sent++;
    reader._requestsSent++;
    final request = DiagnosticRequest(
      id: DiagnosticRequestId('ecu-identity-$readIndex-${type.stableId}'),
      pdu: Mode09Codec.request(type),
      target: DiagnosticTarget.wholeVehicleObd,
      requiredCapabilities: const {
        DiagnosticCapability.applicationPdu,
        DiagnosticCapability.wholeVehicleObd,
      },
      connectionGeneration: generation,
      responseTimeout: reader.requestTimeout,
      cancellation: cancellation,
      ownership: reader.ownership,
    );
    final DiagnosticResponse? response;
    try {
      response = await _send(request);
    } on DiagnosticLinkException catch (error) {
      if (!checkCurrent()) return false;
      if (error is DiagnosticRetryLater) {
        // Held back again, or for longer than one wait: nothing was sent.
        interruption = IdentityReadInterruption.temporarilyRefused;
        return false;
      }
      if (error is DiagnosticNotTransmitted) {
        // Never transmitted: not silence from the vehicle. The read stops
        // here, before any VIN fallback (Q6).
        interruption = IdentityReadInterruption.linkFailure;
        failureKind = error.kind;
        return false;
      }
      if (error is DiagnosticUncertainReply) {
        // Something came that could not be placed: not silence either. The
        // VIN fallback is for a support query that drew nothing at all.
        interruption = IdentityReadInterruption.uncertainReply;
        failureKind = error.kind;
        return false;
      }
      switch (error.kind) {
        case DiagnosticFailureKind.responseTimeout:
          states[type] = InfoTypeReadState.noResponse;
        case DiagnosticFailureKind.cancelled:
          interruption = IdentityReadInterruption.cancelled;
        case DiagnosticFailureKind.retiredGeneration:
          interruption = IdentityReadInterruption.generationChanged;
        case DiagnosticFailureKind.capabilityUnavailable:
        case DiagnosticFailureKind.unsupportedTarget:
        case DiagnosticFailureKind.deadlineExpired:
        case DiagnosticFailureKind.retiredOperation:
        case DiagnosticFailureKind.transportFailure:
          interruption = IdentityReadInterruption.linkFailure;
          failureKind = error.kind;
      }
      return false;
    }
    // The read stopped while waiting to hand the request over again.
    if (response == null) return false;

    if (!checkCurrent()) return false;
    // A reply accepted under another generation belongs to another
    // connection, possibly another vehicle. It is dropped whole.
    if (response.acceptedGeneration != generation ||
        response.provenance.connectionGeneration != generation) {
      interruption = IdentityReadInterruption.generationChanged;
      return false;
    }

    // A response is evidence only for the request it answers. One carrying
    // another request id or target is some other exchange's reply, and one
    // naming another backend than earlier in this read means the link under
    // the reader changed. All of this is checked before a single field is
    // taken, and before the status is even looked at.
    if (response.requestId != request.id ||
        response.provenance.target != request.target ||
        (backendId != null && response.provenance.backendId != backendId)) {
      interruption = IdentityReadInterruption.inconsistentResponse;
      return false;
    }
    backendId = response.provenance.backendId;
    switch (response.status) {
      case DiagnosticResponseStatus.error:
        interruption = IdentityReadInterruption.adapterError;
        return false;
      case DiagnosticResponseStatus.noData:
        // The link says nothing arrived. Any message attached to that
        // statement contradicts it and is not used.
        states[type] = InfoTypeReadState.noResponse;
        return false;
      case DiagnosticResponseStatus.success:
        break;
    }
    if (response.messages.isEmpty) {
      states[type] = InfoTypeReadState.noResponse;
      return false;
    }
    states[type] = InfoTypeReadState.answered;
    // When the link says it could not attribute this response, an address
    // on a message is not trusted either.
    final attributable = response.provenance.sourceAttributionAvailable;

    final answeredThisRequest = <String>{};
    for (final message in response.messages) {
      final source = attributable ? message.sourceAddress : null;
      final _ResponderBuilder builder;
      var duplicate = false;
      if (source == null) {
        builder = _ResponderBuilder(null);
        responders.add(builder);
      } else {
        builder = _attributed.putIfAbsent(source.value, () {
          final created = _ResponderBuilder(source);
          responders.add(created);
          return created;
        });
        duplicate = !answeredThisRequest.add(source.value);
      }
      _store(builder, type, message.pdu, duplicate: duplicate);
    }
    return true;
  }

  static IdentityField<T> _duplicate<T extends Object>() =>
      IdentityField<T>.malformed(
        Mode09MalformedReason.duplicateResponse,
        const <int>[],
      );

  void _store(
    _ResponderBuilder builder,
    Mode09InfoType type,
    ApplicationPdu pdu, {
    required bool duplicate,
  }) {
    switch (type) {
      case Mode09InfoType.supportBitmap:
        builder.support = duplicate
            ? _duplicate()
            : Mode09Codec.decodeSupport(pdu);
      case Mode09InfoType.vin:
        builder.vin = duplicate ? _duplicate() : Mode09Codec.decodeVin(pdu);
      case Mode09InfoType.calibrationIds:
        final field = duplicate
            ? _duplicate<List<CalibrationId>>()
            : Mode09Codec.decodeCalibrationIds(pdu);
        builder.calibrationIds = builder.sourceAddress == null && field.isOk
            ? IdentityField.malformed(
                Mode09MalformedReason.unattributedSource,
                pdu.bytes,
              )
            : field;
      case Mode09InfoType.cvns:
        builder.cvns = duplicate ? _duplicate() : Mode09Codec.decodeCvns(pdu);
      case Mode09InfoType.ecuName:
        builder.ecuName = duplicate
            ? _duplicate()
            : Mode09Codec.decodeEcuName(pdu);
    }
  }
}
