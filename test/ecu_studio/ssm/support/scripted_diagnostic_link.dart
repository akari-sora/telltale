library;

import 'dart:async';
import 'dart:collection';

import 'package:torque_obd/diagnostics/diagnostic_link.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_identity_reader.dart'
    show DiagnosticRetryLater;
import 'package:torque_obd/ecu_studio/ssm/ssm_codec.dart';

import 'fake_time.dart';

/// What the scripted link does with one request.
class LinkStep {
  LinkStep._(this._run);

  final Future<DiagnosticResponse> Function(
    ScriptedDiagnosticLink link,
    DiagnosticRequest request,
  )
  _run;

  /// One message carrying [bytes] from [source], after [delay] of fake time.
  factory LinkStep.reply(
    List<int> bytes, {
    String? source = '7E8',
    Duration delay = Duration.zero,
  }) => LinkStep.messages([(bytes, source)], delay: delay);

  /// Several messages in one response, each with its own source.
  factory LinkStep.messages(
    List<(List<int>, String?)> messages, {
    Duration delay = Duration.zero,
    bool attributed = true,
    String? requestIdOverride,
    int? acceptedGenerationOverride,
    int? provenanceGenerationOverride,
  }) => LinkStep._((link, request) {
    final response = DiagnosticResponse(
      requestId: requestIdOverride == null
          ? request.id
          : DiagnosticRequestId(requestIdOverride),
      acceptedGeneration:
          acceptedGenerationOverride ?? request.connectionGeneration,
      messages: [
        for (final (bytes, source) in messages)
          DiagnosticMessage(
            pdu: ApplicationPdu(bytes),
            sourceAddress: source == null
                ? null
                : DiagnosticSourceAddress(source),
          ),
      ],
      status: DiagnosticResponseStatus.success,
      provenance: DiagnosticResponseProvenance(
        backendId: 'scripted',
        connectionGeneration:
            provenanceGenerationOverride ?? request.connectionGeneration,
        target: request.target,
        sourceAttributionAvailable: attributed,
      ),
    );
    if (delay == Duration.zero) return Future.value(response);
    final completer = Completer<DiagnosticResponse>();
    link.time.schedule(delay, () => completer.complete(response));
    return completer.future;
  });

  /// A response with the given non-success [status] and no messages.
  factory LinkStep.status(DiagnosticResponseStatus status) =>
      LinkStep._((link, request) {
        return Future.value(
          DiagnosticResponse(
            requestId: request.id,
            acceptedGeneration: request.connectionGeneration,
            messages: const [],
            status: status,
            provenance: DiagnosticResponseProvenance(
              backendId: 'scripted',
              connectionGeneration: request.connectionGeneration,
              target: request.target,
              sourceAttributionAvailable: true,
            ),
          ),
        );
      });

  /// The link throws a typed failure.
  factory LinkStep.fail(DiagnosticFailureKind kind) => LinkStep._((_, _) {
    return Future.error(
      DiagnosticLinkException(kind: kind, message: 'scripted'),
    );
  });

  /// The link refuses before sending anything and names when the request
  /// may be made, as the OpenPort link does for a responder inside its
  /// guard. The wait runs on the scripted time.
  factory LinkStep.heldBack(Duration retryAfter) => LinkStep._(
    (link, _) => Future.error(HeldBackRefusal(retryAfter, link.time)),
  );

  /// The link does not answer until the test completes [HeldRequest].
  factory LinkStep.hold(HeldRequest held) => LinkStep._((link, request) {
    held.request = request;
    return held._completer.future;
  });
}

/// What [LinkStep.heldBack] throws.
final class HeldBackRefusal extends DiagnosticLinkException
    implements DiagnosticRetryLater {
  HeldBackRefusal(this.retryAfter, this._time)
    : super(
        kind: DiagnosticFailureKind.capabilityUnavailable,
        message: 'scripted_held_back',
      );

  @override
  final Duration retryAfter;
  final FakeTime _time;

  @override
  Future<void> untilRetry() {
    final done = Completer<void>();
    _time.schedule(retryAfter, done.complete);
    return done.future;
  }
}

/// Handle for a request the link is sitting on.
class HeldRequest {
  final Completer<DiagnosticResponse> _completer = Completer();
  DiagnosticRequest? request;

  void answer(List<int> bytes, {String source = '7E8'}) {
    final held = request!;
    _completer.complete(
      DiagnosticResponse(
        requestId: held.id,
        acceptedGeneration: held.connectionGeneration,
        messages: [
          DiagnosticMessage(
            pdu: ApplicationPdu(bytes),
            sourceAddress: DiagnosticSourceAddress(source),
          ),
        ],
        status: DiagnosticResponseStatus.success,
        provenance: DiagnosticResponseProvenance(
          backendId: 'scripted',
          connectionGeneration: held.connectionGeneration,
          target: held.target,
          sourceAttributionAvailable: true,
        ),
      ),
    );
  }

  void fail(DiagnosticFailureKind kind) {
    _completer.completeError(
      DiagnosticLinkException(kind: kind, message: 'scripted'),
    );
  }
}

/// A [DiagnosticLink] that records every request and answers from a script.
/// A request with no scripted step is a test error, so an unexpected extra
/// request can never pass unnoticed.
class ScriptedDiagnosticLink implements DiagnosticLink, SsmReadCapacity {
  ScriptedDiagnosticLink(this.time);

  final FakeTime time;
  final Queue<LinkStep> script = Queue();
  final List<DiagnosticRequest> requests = [];

  /// Requests that arrived with the script empty. Tests assert this is zero.
  int unscripted = 0;

  /// Fake-clock reading at each send.
  final List<int> sendTimes = [];

  @override
  Set<DiagnosticCapability> capabilities = {
    DiagnosticCapability.applicationPdu,
    DiagnosticCapability.physicalEcuAddressing,
  };

  @override
  int connectionGeneration = 7;
  @override
  int maxSsmAddressesPerRequest = 1364;

  List<List<int>> get sentBytes => [for (final r in requests) r.pdu.bytes];

  @override
  Future<DiagnosticResponse> send(DiagnosticRequest request) {
    requests.add(request);
    sendTimes.add(time.nowMicros);
    if (script.isEmpty) {
      unscripted++;
      throw StateError('unscripted request ${request.pdu}');
    }
    return script.removeFirst()._run(this, request);
  }
}
