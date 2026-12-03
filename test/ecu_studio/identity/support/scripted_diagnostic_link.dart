library;

import 'package:torque_obd/diagnostics/diagnostic_link.dart';

/// One reply line of a script: who answered and with which application PDU.
/// A null [source] models a link that could not attribute the message.
typedef ScriptedMessage = ({String? source, List<int> bytes});

ScriptedMessage from(String? source, List<int> bytes) =>
    (source: source, bytes: bytes);

/// A [DiagnosticLink] that answers from a script and records every request.
///
/// A request with no script entry gets an empty `noData` response, which is
/// how the ELM327 link reports silence. Nothing here waits on a real timer.
class ScriptedDiagnosticLink implements DiagnosticLink {
  ScriptedDiagnosticLink({this.backendId = 'scripted', this.generation = 1});

  /// Backend named in response provenance. Mutable so a script can change
  /// it part way through a read.
  String backendId;
  int generation;

  /// When set, responses carry this request id instead of the request's.
  DiagnosticRequestId? requestIdOverride;

  /// When set, response provenance names this target instead of the
  /// request's.
  DiagnosticTarget? targetOverride;

  /// When set, overrides the provenance attribution flag, which otherwise
  /// is true exactly when every scripted message has a source.
  bool? attributionOverride;

  /// Generation stamped on responses. Null follows [generation].
  int? acceptedGenerationOverride;

  /// Generation stamped on response provenance. Null follows [generation].
  int? provenanceGenerationOverride;

  final List<DiagnosticRequest> requests = [];
  final Map<String, List<ScriptedMessage>> _replies = {};
  final Map<String, DiagnosticFailureKind> _failures = {};
  final Set<String> _adapterErrors = {};
  final Set<String> _noDataWithMessages = {};
  final Map<String, void Function()> _beforeReply = {};
  final Map<String, void Function()> _afterReply = {};

  @override
  Set<DiagnosticCapability> capabilities = const {
    DiagnosticCapability.applicationPdu,
    DiagnosticCapability.wholeVehicleObd,
  };

  @override
  int get connectionGeneration => generation;

  static String hexOf(List<int> bytes) => bytes
      .map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase())
      .join();

  void reply(String requestHex, List<ScriptedMessage> messages) {
    _replies[requestHex] = messages;
  }

  /// Answers with status `error`, as the ELM327 link does for an adapter or
  /// bus error line, optionally with whatever messages were parsed before it.
  void replyAdapterError(
    String requestHex, [
    List<ScriptedMessage> messages = const [],
  ]) {
    _replies[requestHex] = messages;
    _adapterErrors.add(requestHex);
  }

  /// Answers with status `noData` while still attaching [messages]: a
  /// response that contradicts itself.
  void replyNoDataWith(String requestHex, List<ScriptedMessage> messages) {
    _replies[requestHex] = messages;
    _noDataWithMessages.add(requestHex);
  }

  void fail(String requestHex, DiagnosticFailureKind kind) {
    _failures[requestHex] = kind;
  }

  /// Runs when the request arrives, before the reply is built.
  void before(String requestHex, void Function() hook) {
    _beforeReply[requestHex] = hook;
  }

  /// Runs after the reply is built, before it is returned.
  void after(String requestHex, void Function() hook) {
    _afterReply[requestHex] = hook;
  }

  /// The request PDUs seen so far, as hex.
  List<String> get sentHex => [for (final r in requests) hexOf(r.pdu.bytes)];

  int countOf(String requestHex) =>
      sentHex.where((hex) => hex == requestHex).length;

  @override
  Future<DiagnosticResponse> send(DiagnosticRequest request) async {
    requests.add(request);
    final key = hexOf(request.pdu.bytes);
    _beforeReply[key]?.call();
    final failure = _failures[key];
    if (failure != null) {
      throw DiagnosticLinkException(kind: failure, message: 'scripted');
    }
    final accepted = acceptedGenerationOverride ?? generation;
    final messages = _replies[key] ?? const <ScriptedMessage>[];
    final response = DiagnosticResponse(
      requestId: requestIdOverride ?? request.id,
      acceptedGeneration: accepted,
      messages: [
        for (final message in messages)
          DiagnosticMessage(
            pdu: ApplicationPdu(message.bytes),
            sourceAddress: message.source == null
                ? null
                : DiagnosticSourceAddress(message.source!),
          ),
      ],
      status: _adapterErrors.contains(key)
          ? DiagnosticResponseStatus.error
          : messages.isEmpty || _noDataWithMessages.contains(key)
          ? DiagnosticResponseStatus.noData
          : DiagnosticResponseStatus.success,
      provenance: DiagnosticResponseProvenance(
        backendId: backendId,
        connectionGeneration: provenanceGenerationOverride ?? generation,
        target: targetOverride ?? request.target,
        sourceAttributionAvailable:
            attributionOverride ?? messages.every((m) => m.source != null),
      ),
    );
    _afterReply[key]?.call();
    return response;
  }
}
