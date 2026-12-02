/// Subaru SSM application-layer codec for ISO-TP on CAN, read-only subset.
///
/// Only two requests can be built here: ECU init (`AA`) and address read
/// (`A8`). There is deliberately no generic `(sid, payload)` builder, so the
/// SSM write services (`B0` write memory, `B8` write address, and the
/// reset-by-write of address 0x000060 that RomRaider performs with `B8`)
/// cannot be constructed through this library, and their positive responses
/// (`F0`, `F8`) decode as malformed.
///
/// Wire facts adapted from RomRaider (GPL-2.0-or-later)
/// RomRaider/RomRaider@9ee89f863c653105c673c694216128b8a426c352:
/// - `src/main/java/com/romraider/io/protocol/ssm/iso15765/SSMProtocol.java`
///   lines 42-53 (service ids), 63 (`000007E0 AA`), 107 (`A8 padding
///   [address1] ... [addressN]`), 125-128 (init response layout).
/// - `src/main/java/com/romraider/io/protocol/ssm/iso15765/SSMResponseProcessor.java`
///   lines 52-53 and 74-84 (negative response `7F <sid> <code>`).
/// - `src/main/java/com/romraider/logger/ecu/comms/query/SSMEcuInit.java`
///   lines 35-41 (ECU id = 5 bytes at offset 3 of the data after `EA`,
///   rendered as upper-case hex).
/// No code was copied; the layout was re-implemented with stricter length
/// checks than the source, which copies a response into a pre-sized buffer
/// without comparing lengths.
library;

import '../../diagnostics/diagnostic_link.dart' show ApplicationPdu;

/// ECU init request service id (CAN variant; K-line SSM uses `BF`).
const int ssmEcuInitRequestSid = 0xAA;

/// ECU init positive response service id.
const int ssmEcuInitResponseSid = 0xEA;

/// Address read request service id.
const int ssmReadAddressRequestSid = 0xA8;

/// Address read positive response service id.
const int ssmReadAddressResponseSid = 0xE8;

/// Negative response marker.
const int ssmNegativeResponseSid = 0x7F;

/// The byte after `A8`. `00` is a single read. `01` asks a K-line ECU to keep
/// streaming until another command arrives, which is never requested here
/// because an unbounded stream cannot be owned or cancelled per request.
const int ssmReadOncePadding = 0x00;

/// Largest reassembled ISO-TP payload (ISO 15765-2 12-bit length).
const int ssmIsoTpMaxPayloadBytes = 4095;

/// Upper bound on addresses in one `A8` request.
///
/// RomRaider has no numeric per-request cap for the ECU on CAN (its only CAN
/// rule is one parameter per request for the TCU, SSMLoggerConnection.java
/// lines 95-98), so the only hard bound is the transport: two header bytes
/// plus three bytes per address must fit one ISO-TP payload.
/// (4095 - 2) ~/ 3 = 1364. What a real ECU accepts is not known from the
/// sources; callers lower this through their acquisition budget.
const int ssmMaxAddressesPerReadRequest = 1364;

/// Largest 24-bit SSM address.
const int ssmMaxAddress = 0xFFFFFF;

/// Bytes after `EA` that precede the capability bytes: 3 bytes whose meaning
/// the sources do not document, then the 5-byte ECU id.
const int ssmEcuInitFixedBytes = 8;

/// Thrown when a request cannot be built from the given addresses.
class SsmRequestException implements Exception {
  const SsmRequestException(this.reason);

  final SsmRequestRejection reason;

  @override
  String toString() => 'SsmRequestException(${reason.name})';
}

enum SsmRequestRejection { noAddresses, tooManyAddresses, addressOutOfRange }

/// Why a response was refused.
enum SsmMalformedReason {
  empty,
  tooLong,
  unexpectedServiceId,
  wrongLength,
  negativeForOtherService,
}

/// `AA`.
ApplicationPdu ssmBuildEcuInitRequest() =>
    ApplicationPdu(const [ssmEcuInitRequestSid]);

/// `A8 00 <addr1> ... <addrN>`, each address three bytes big-endian.
///
/// Repeating an address is allowed: RomRaider only drops identical queries
/// (SSMLoggerProtocol.java lines 123-131, equality by full address string in
/// EcuQueryImpl.java lines 64-66), so two parameters that overlap in part still
/// put the same address on the wire twice, and the ECU answers one byte per
/// requested address either way.
ApplicationPdu ssmBuildReadAddressRequest(List<int> addresses) {
  if (addresses.isEmpty) {
    throw const SsmRequestException(SsmRequestRejection.noAddresses);
  }
  if (addresses.length > ssmMaxAddressesPerReadRequest) {
    throw const SsmRequestException(SsmRequestRejection.tooManyAddresses);
  }
  final bytes = <int>[ssmReadAddressRequestSid, ssmReadOncePadding];
  for (final address in addresses) {
    if (address < 0 || address > ssmMaxAddress) {
      throw const SsmRequestException(SsmRequestRejection.addressOutOfRange);
    }
    bytes
      ..add((address >> 16) & 0xFF)
      ..add((address >> 8) & 0xFF)
      ..add(address & 0xFF);
  }
  return ApplicationPdu(bytes);
}

/// Decoded ECU init answer.
class SsmEcuInit {
  SsmEcuInit._(List<int> data) : data = List.unmodifiable(data);

  /// Every byte after `EA`. Capability indexes in a logger definition
  /// (`ecubyteindex`) count from the start of this list, so index 8 is the
  /// first capability byte (LoggerDefinitionHandler.java lines 462-469 index
  /// the same array that SSMEcuInit.java reads the id from at offset 3).
  final List<int> data;

  /// The 5-byte ECU (ROM) id as ten upper-case hex digits.
  String get ecuId {
    final buffer = StringBuffer();
    for (var i = 3; i < ssmEcuInitFixedBytes; i++) {
      buffer.write(data[i].toRadixString(16).padLeft(2, '0').toUpperCase());
    }
    return buffer.toString();
  }

  /// The bytes after the ECU id.
  List<int> get capabilityBytes => data.sublist(ssmEcuInitFixedBytes);

  /// Whether the capability bit is set, or null when it cannot be known.
  ///
  /// Null covers an index inside the fixed prefix (those bytes are an id, not
  /// flags), an index past the end of the answer, and a bit outside 0..7.
  /// Callers treat null as not available.
  bool? capabilityBit(int byteIndex, int bit) {
    if (bit < 0 || bit > 7) return null;
    if (byteIndex < ssmEcuInitFixedBytes || byteIndex >= data.length) {
      return null;
    }
    return (data[byteIndex] & (1 << bit)) != 0;
  }
}

/// Outcome of decoding an ECU init answer.
sealed class SsmEcuInitResult {
  const SsmEcuInitResult();
}

class SsmEcuInitOk extends SsmEcuInitResult {
  const SsmEcuInitOk(this.init);

  final SsmEcuInit init;
}

class SsmEcuInitNegative extends SsmEcuInitResult {
  const SsmEcuInitNegative(this.code);

  /// The third byte of `7F AA <code>`.
  final int code;
}

class SsmEcuInitMalformed extends SsmEcuInitResult {
  const SsmEcuInitMalformed(this.reason);

  final SsmMalformedReason reason;
}

/// Outcome of decoding an address read answer.
sealed class SsmReadResult {
  const SsmReadResult();
}

class SsmReadOk extends SsmReadResult {
  SsmReadOk._(List<int> data) : data = List.unmodifiable(data);

  /// One byte per requested address, in request order.
  final List<int> data;
}

class SsmReadNegative extends SsmReadResult {
  const SsmReadNegative(this.code);

  /// The third byte of `7F A8 <code>`.
  final int code;
}

class SsmReadMalformed extends SsmReadResult {
  const SsmReadMalformed(this.reason);

  final SsmMalformedReason reason;
}

/// Returns the negative code, a malformed reason, or null when [bytes] is
/// not a negative response at all.
Object? _decodeNegative(List<int> bytes, int requestSid) {
  if (bytes[0] != ssmNegativeResponseSid) return null;
  if (bytes.length != 3) return SsmMalformedReason.wrongLength;
  if (bytes[1] != requestSid) return SsmMalformedReason.negativeForOtherService;
  return bytes[2];
}

/// Decodes `EA <3 bytes> <5-byte ECU id> <capability bytes...>`.
///
/// Fewer than eight bytes after `EA` is malformed: without the full id no
/// definition entry can be matched, and a short id must not be padded.
SsmEcuInitResult ssmDecodeEcuInitResponse(List<int> bytes) {
  if (bytes.isEmpty) {
    return const SsmEcuInitMalformed(SsmMalformedReason.empty);
  }
  if (bytes.length > ssmIsoTpMaxPayloadBytes) {
    return const SsmEcuInitMalformed(SsmMalformedReason.tooLong);
  }
  final negative = _decodeNegative(bytes, ssmEcuInitRequestSid);
  if (negative is SsmMalformedReason) return SsmEcuInitMalformed(negative);
  if (negative is int) return SsmEcuInitNegative(negative);
  if (bytes[0] != ssmEcuInitResponseSid) {
    return const SsmEcuInitMalformed(SsmMalformedReason.unexpectedServiceId);
  }
  if (bytes.length < 1 + ssmEcuInitFixedBytes) {
    return const SsmEcuInitMalformed(SsmMalformedReason.wrongLength);
  }
  return SsmEcuInitOk(SsmEcuInit._(bytes.sublist(1)));
}

/// Decodes `E8 <N data bytes>` for a request of [addressCount] addresses.
///
/// The data length must equal [addressCount] exactly. A short or long answer
/// is refused whole: using a prefix would attach bytes to the wrong
/// parameters whenever the ECU dropped or added one in the middle.
SsmReadResult ssmDecodeReadAddressResponse(List<int> bytes, int addressCount) {
  if (addressCount < 1 || addressCount > ssmMaxAddressesPerReadRequest) {
    throw ArgumentError.value(addressCount, 'addressCount');
  }
  if (bytes.isEmpty) {
    return const SsmReadMalformed(SsmMalformedReason.empty);
  }
  if (bytes.length > ssmIsoTpMaxPayloadBytes) {
    return const SsmReadMalformed(SsmMalformedReason.tooLong);
  }
  final negative = _decodeNegative(bytes, ssmReadAddressRequestSid);
  if (negative is SsmMalformedReason) return SsmReadMalformed(negative);
  if (negative is int) return SsmReadNegative(negative);
  if (bytes[0] != ssmReadAddressResponseSid) {
    return const SsmReadMalformed(SsmMalformedReason.unexpectedServiceId);
  }
  if (bytes.length != 1 + addressCount) {
    return const SsmReadMalformed(SsmMalformedReason.wrongLength);
  }
  return SsmReadOk._(bytes.sublist(1));
}
