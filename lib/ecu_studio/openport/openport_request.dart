library;

import 'dart:typed_data';

// Classifies read-only requests and matches ECU responses. A classification
// is not a wire credential. The owning link binds it to the active owner and
// SSM grant before handing an OpenPortSessionRead to the adapter.
//
// Request shapes follow SAE J1979 (services 01, 02, 03, 06, 07, 09, 0A on
// ISO 15765-4) and ISO 14229-1 (22, 19 02, 19 0A). The Subaru SSM codes
// (A8 answered by E8, AA answered by EA, three-byte addresses, one data byte
// per address) are facts from RomRaider/RomRaider@9ee89f86
// `src/main/java/com/romraider/io/protocol/ssm/iso15765/SSMProtocol.java`
// lines 45-56.

/// The read-only requests the link admits. Anything that does not classify
/// is refused.
enum OpenPortRequestClass {
  /// `01 <pid>...`, one to six PIDs.
  obdCurrentData,

  /// `02 <pid> <frame>...`, one to three pairs.
  obdFreezeFrame,

  /// `03`
  obdStoredDtcs,

  /// `06 <mid>...`
  obdMonitorResults,

  /// `07`
  obdPendingDtcs,

  /// `09 <infotype>...`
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

/// What a received message is, relative to one admitted request.
enum OpenPortResponseVerdict {
  /// The positive response, with the echoes and the length the request
  /// implies.
  answer,

  /// `7F <sid> <nrc>` naming the request's service.
  negative,

  /// `7F <sid> 78`: the ECU needs more time. Not an answer.
  pending,

  /// Anything else. It is not this request's data.
  mismatch,
}

/// A request the allowlist admitted, frozen at the moment of admission.
///
/// Final and without a public constructor: it cannot be built, subclassed or
/// implemented outside this library, so holding one is proof that
/// [OpenPortRequestPolicy] classified exactly these bytes for exactly these
/// ids.
final class OpenPortAdmittedRequest {
  final OpenPortRequestClass requestClass;

  /// The request bytes, copied at admission. Unmodifiable.
  final Uint8List bytes;

  /// 11-bit CAN id the request is sent to.
  final int requestId;

  /// The ids whose answers count. Unmodifiable.
  final Set<int> responderIds;

  /// True for a request to the functional id, which any number of ECUs may
  /// answer; false when exactly one ECU was asked.
  final bool isFunctional;

  OpenPortAdmittedRequest._(
    this.requestClass,
    Uint8List bytes,
    this.requestId,
    Set<int> responderIds, {
    required this.isFunctional,
  }) : bytes = bytes.asUnmodifiableView(),
       responderIds = Set.unmodifiable(responderIds);

  /// Judges [response] against this exact request.
  ///
  /// A frame carries nothing that ties it to a request, so the bytes are the
  /// only evidence. The positive response must carry the service code, every
  /// selector the service echoes, and a length the request allows. A
  /// response that only "looks like the right service" is a mismatch.
  OpenPortResponseVerdict judge(List<int> response) =>
      OpenPortRequestPolicy._judge(requestClass, bytes, response);

  @override
  String toString() =>
      'OpenPortAdmittedRequest(${requestClass.name}, '
      '0x${requestId.toRadixString(16)}, ${bytes.length} bytes)';
}

/// The request allowlist. Pure functions of the bytes and the ids.
abstract final class OpenPortRequestPolicy {
  /// Most three-byte addresses one SSM read may name. A bound chosen here,
  /// not a measured ECU limit.
  static const int maxSsmAddresses = 32;

  /// SAE J1979 functional request id and the ids legislated ECUs answer
  /// from.
  static const int functionalRequestId = 0x7DF;
  static const int firstFunctionalResponderId = 0x7E8;
  static const int lastFunctionalResponderId = 0x7EF;

  /// The eight ids a functional request can be answered from.
  static Set<int> functionalResponderIds() => {
    for (
      var id = firstFunctionalResponderId;
      id <= lastFunctionalResponderId;
      id++
    )
      id,
  };

  /// A "supported" selector: PID, MID or InfoType 00, 20, 40 ... E0. Its
  /// answer is a four-byte bitmap.
  static bool _isAvailability(int selector) => selector % 0x20 == 0;

  // Fixed SAE J1979 PID data widths for the supported value queries, including
  // the project's PidLibrary. A selector of unknown width has no safe boundary.
  static int? _pidWidth(int pid) => switch (pid) {
    0x01 => 4,
    0x02 || 0x03 || 0x0C || 0x10 || 0x1F || 0x21 || 0x42 || 0x43 || 0x5E => 2,
    0x04 ||
    0x05 ||
    0x06 ||
    0x07 ||
    0x08 ||
    0x09 ||
    0x0A ||
    0x0B ||
    0x0D ||
    0x0E ||
    0x0F ||
    0x11 ||
    0x2C ||
    0x2F ||
    0x33 ||
    0x45 ||
    0x46 ||
    0x5C => 1,
    _ => null,
  };

  static bool _knownPid(int pid) =>
      _isAvailability(pid) || _pidWidth(pid) != null;

  /// One to six distinct selectors, all availability or all value.
  static bool _selectorsOk(List<int> selectors, {required bool singleValue}) {
    if (selectors.isEmpty || selectors.length > 6) return false;
    if (selectors.toSet().length != selectors.length) return false;
    final availability = selectors.where(_isAvailability).length;
    if (availability == selectors.length) return true;
    if (availability != 0) return false;
    return !singleValue || selectors.length == 1;
  }

  /// Returns the class of an admitted request, or null when the request must
  /// be refused. The match is on the whole PDU: a known service byte with an
  /// unexpected length or selector mix is refused.
  ///
  /// Selector rules (SAE J1979, ISO 15765-4 column):
  ///  * 01 and 02 take up to six PIDs (02: up to three PID/frame pairs), and
  ///    a request for "supported" bitmaps must not also ask for values;
  ///  * 06 and 09 take up to six "supported" selectors, but exactly one MID
  ///    or InfoType when asking for data;
  ///  * no selector is repeated, so every echoed selector in the answer maps
  ///    to exactly one requested selector.
  static OpenPortRequestClass? classify(List<int> pdu) {
    if (pdu.isEmpty || pdu.length > 2 + 3 * maxSsmAddresses) return null;
    for (final b in pdu) {
      if (b < 0 || b > 0xFF) return null;
    }
    final length = pdu.length;
    switch (pdu[0]) {
      case 0x01:
        return length <= 7 &&
                pdu.skip(1).every(_knownPid) &&
                _selectorsOk(pdu.sublist(1), singleValue: false)
            ? OpenPortRequestClass.obdCurrentData
            : null;
      case 0x02:
        if (length != 3 && length != 5 && length != 7) return null;
        final pids = <int>[];
        final pairs = <int>{};
        for (var i = 1; i < length; i += 2) {
          if (!_knownPid(pdu[i])) return null;
          pids.add(pdu[i]);
          pairs.add((pdu[i] << 8) | pdu[i + 1]);
        }
        if (pairs.length != pids.length) return null;
        final availability = pids.where(_isAvailability).length;
        if (availability != 0 && availability != pids.length) return null;
        return OpenPortRequestClass.obdFreezeFrame;
      case 0x03:
        return length == 1 ? OpenPortRequestClass.obdStoredDtcs : null;
      case 0x06:
        return _selectorsOk(pdu.sublist(1), singleValue: true)
            ? OpenPortRequestClass.obdMonitorResults
            : null;
      case 0x07:
        return length == 1 ? OpenPortRequestClass.obdPendingDtcs : null;
      case 0x09:
        if (length < 2 ||
            !pdu
                .skip(1)
                .every(
                  (id) =>
                      _isAvailability(id) || const {2, 4, 6, 10}.contains(id),
                )) {
          return null;
        }
        return _selectorsOk(pdu.sublist(1), singleValue: true)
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

  static bool _isSsm(OpenPortRequestClass requestClass) =>
      requestClass == OpenPortRequestClass.ssmEcuInit ||
      requestClass == OpenPortRequestClass.ssmReadAddresses;

  /// Admits [pdu] as a request to the functional id 0x7DF, answered from
  /// 0x7E8..0x7EF. Null when refused.
  ///
  /// SSM requests are refused here: they address one ECU, and an `E8` answer
  /// echoes nothing that could tell two ECUs' answers apart.
  static OpenPortAdmittedRequest? admitFunctional(List<int> pdu) {
    final snapshot = _snapshot(pdu);
    final requestClass = classify(snapshot);
    if (requestClass == null || _isSsm(requestClass)) return null;
    return OpenPortAdmittedRequest._(
      requestClass,
      snapshot,
      functionalRequestId,
      functionalResponderIds(),
      isFunctional: true,
    );
  }

  /// Admits [pdu] as a request to one ECU. Null when refused.
  ///
  /// The functional id is never a physical target: a request sent there
  /// reaches every ECU, and flow control sent there reaches none of them
  /// (bisak/openport-j2534 docs/PROTOCOL.md section 11).
  ///
  /// An SSM address read is admitted only when every address it names is in
  /// [authorizedSsmAddresses]. The default is the empty set: the shape of an
  /// `A8` request alone never admits it, because that would be a way to read
  /// any ECU memory address.
  static OpenPortAdmittedRequest? admitPhysical(
    List<int> pdu, {
    required int requestId,
    required int responderId,
    Set<int> authorizedSsmAddresses = const {},
  }) {
    if (!isPhysicalId(requestId) || !isPhysicalId(responderId)) return null;
    if (requestId == responderId) return null;
    final snapshot = _snapshot(pdu);
    final requestClass = classify(snapshot);
    if (requestClass == null) return null;
    if (requestClass == OpenPortRequestClass.ssmReadAddresses) {
      for (final address in ssmAddresses(snapshot)) {
        if (!authorizedSsmAddresses.contains(address)) return null;
      }
    }
    return OpenPortAdmittedRequest._(requestClass, snapshot, requestId, {
      responderId,
    }, isFunctional: false);
  }

  /// The 24-bit addresses an `A8 00 ...` request names, in request order.
  /// Empty for anything that is not an admitted SSM address read.
  static List<int> ssmAddresses(List<int> pdu) {
    if (classify(pdu) != OpenPortRequestClass.ssmReadAddresses) return const [];
    return [
      for (var i = 2; i + 2 < pdu.length; i += 3)
        (pdu[i] << 16) | (pdu[i + 1] << 8) | pdu[i + 2],
    ];
  }

  /// An 11-bit id that addresses one ECU.
  static bool isPhysicalId(int id) =>
      id >= 0 && id <= 0x7FF && id != functionalRequestId;

  /// Reads [pdu] exactly once. A list whose contents change between a check
  /// and a use (an overridden getter, a growable list mutated meanwhile)
  /// therefore cannot be admitted as one thing and sent as another.
  static Uint8List _snapshot(List<int> pdu) {
    final length = pdu.length;
    if (length > 2 + 3 * maxSsmAddresses) return Uint8List(0);
    final copy = Uint8List(length);
    for (var i = 0; i < length; i++) {
      final byte = pdu[i];
      if (byte < 0 || byte > 255) return Uint8List(0);
      copy[i] = byte;
    }
    return copy;
  }

  /// Judges [response] against [request] without admitting it. Null when
  /// [request] is not an admitted shape.
  static OpenPortResponseVerdict? judge(List<int> request, List<int> response) {
    final requestClass = classify(request);
    if (requestClass == null) return null;
    return _judge(requestClass, request, response);
  }

  /// `<key bytes> <4 bitmap bytes>` records: at least one, at most one per
  /// requested key, each key requested and none repeated.
  static bool _bitmapRecords(
    List<int> response,
    int keyWidth,
    Set<int> requestedKeys,
  ) {
    final recordLength = keyWidth + 4;
    final bodyLength = response.length - 1;
    if (bodyLength < recordLength || bodyLength % recordLength != 0) {
      return false;
    }
    final count = bodyLength ~/ recordLength;
    if (count > requestedKeys.length) return false;
    final seen = <int>{};
    for (var i = 0; i < count; i++) {
      final at = 1 + i * recordLength;
      var key = 0;
      for (var k = 0; k < keyWidth; k++) {
        key = (key << 8) | response[at + k];
      }
      if (!requestedKeys.contains(key) || !seen.add(key)) return false;
    }
    return true;
  }

  static bool answers(List<int> request, List<int> response) {
    final verdict = judge(request, response);
    return verdict != null && verdict != OpenPortResponseVerdict.mismatch;
  }

  static bool isResponsePending(List<int> request, List<int> response) =>
      judge(request, response) == OpenPortResponseVerdict.pending;

  static bool _pidRecords(
    List<int> request,
    List<int> response, {
    required bool freeze,
  }) {
    final stride = freeze ? 2 : 1;
    final keys = {
      for (var i = 1; i < request.length; i += stride)
        freeze ? (request[i] << 8) | request[i + 1] : request[i],
    };
    var at = 1;
    if (at == response.length) return false;
    while (at < response.length) {
      if (at + stride > response.length) return false;
      final pid = response[at];
      final key = freeze ? (pid << 8) | response[at + 1] : pid;
      final width = _pidWidth(pid);
      if (!keys.remove(key) || width == null) return false;
      at += stride + width;
    }
    return at == response.length;
  }

  static OpenPortResponseVerdict _judge(
    OpenPortRequestClass requestClass,
    List<int> request,
    List<int> response,
  ) {
    if (response.isEmpty ||
        response.length > 4095 ||
        response.any((b) => b < 0 || b > 255)) {
      return OpenPortResponseVerdict.mismatch;
    }
    final sid = request[0];
    final length = response.length;
    if (response[0] == 0x7F) {
      if (length != 3 || response[1] != sid) {
        return OpenPortResponseVerdict.mismatch;
      }
      return response[2] == 0x78
          ? OpenPortResponseVerdict.pending
          : OpenPortResponseVerdict.negative;
    }
    if (response[0] != ((sid + 0x40) & 0xFF)) {
      return OpenPortResponseVerdict.mismatch;
    }
    final bool ok;
    switch (requestClass) {
      case OpenPortRequestClass.obdCurrentData:
        final selectors = request.sublist(1);
        if (_isAvailability(selectors.first)) {
          ok = _bitmapRecords(response, 1, selectors.toSet());
        } else {
          ok = _pidRecords(request, response, freeze: false);
        }
      case OpenPortRequestClass.obdFreezeFrame:
        final pairs = <int>{
          for (var i = 1; i < request.length; i += 2)
            (request[i] << 8) | request[i + 1],
        };
        if (_isAvailability(request[1])) {
          ok = _bitmapRecords(response, 2, pairs);
        } else {
          ok = _pidRecords(request, response, freeze: true);
        }
      case OpenPortRequestClass.obdStoredDtcs:
      case OpenPortRequestClass.obdPendingDtcs:
      case OpenPortRequestClass.obdPermanentDtcs:
        // ISO 15765-4 form: a count, then two bytes per DTC.
        ok = length >= 2 && length == 2 + 2 * response[1];
      case OpenPortRequestClass.obdMonitorResults:
        final selectors = request.sublist(1);
        if (_isAvailability(selectors.first)) {
          ok = _bitmapRecords(response, 1, selectors.toSet());
        } else {
          // Nine-byte records: MID, TID, unit id, value, minimum, maximum.
          var records = length >= 10 && (length - 1) % 9 == 0;
          for (var at = 1; records && at < length; at += 9) {
            if (response[at] != selectors.first) records = false;
          }
          ok = records;
        }
      case OpenPortRequestClass.obdVehicleInfo:
        final selectors = request.sublist(1);
        if (_isAvailability(selectors.first)) {
          ok = _bitmapRecords(response, 1, selectors.toSet());
        } else if (selectors.first == 0x02) {
          // The VIN: one data item of exactly 17 characters.
          ok = length == 20 && response[1] == 0x02 && response[2] == 0x01;
        } else {
          // ISO 15031-5 section 7.9: CALID (16 per item), CVN (4 per
          // item) and ECU name (one 20-byte item).
          final type = selectors.first;
          final width = type == 4
              ? 16
              : type == 6
              ? 4
              : 20;
          ok =
              length >= 3 &&
              response[1] == type &&
              response[2] > 0 &&
              (type != 10 || response[2] == 1) &&
              length == 3 + width * response[2];
        }
      case OpenPortRequestClass.udsReadDataByIdentifier:
        ok =
            length >= 4 &&
            response[1] == request[1] &&
            response[2] == request[2];
      case OpenPortRequestClass.udsReadDtcByStatusMask:
      case OpenPortRequestClass.udsReadSupportedDtcs:
        // Sub-function echo, availability mask, then four bytes per DTC.
        ok = length >= 3 && response[1] == request[1] && (length - 3) % 4 == 0;
      case OpenPortRequestClass.ssmEcuInit:
        ok = length >= 9;
      case OpenPortRequestClass.ssmReadAddresses:
        // One data byte per requested address, nothing else.
        ok = length == 1 + (request.length - 2) ~/ 3;
    }
    return ok
        ? OpenPortResponseVerdict.answer
        : OpenPortResponseVerdict.mismatch;
  }
}
