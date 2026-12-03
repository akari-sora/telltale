library;

// Pure decoding of SAE J1979 service 09 (vehicle information) application
// PDUs on ISO 15765-4 CAN.
//
// Every input is one ISO-TP-reassembled PDU from one responder. Nothing here
// throws on wire content and nothing is repaired: a reply that does not fit
// the fixed J1979 layout is returned as a typed malformed field with its raw
// bytes, because a shortened or padded-out identity is a different vehicle,
// not a lesser answer.
//
// Which rule comes from which source:
//
//  * Envelope `49 <requested info type>`, info type 00 = four MSB-first
//    bitmap bytes with no item count, info types 02/04/06/0A = an item count
//    followed by 1 x 17 VIN, n x 16 calibration id, n x 4 CVN and 1 x 20 ECU
//    name bytes: ISO 15031-5:2006 section 7.9 with Annexes A and G, as
//    summarized in finding I3. Annex G, Table G.2 specifies unpadded CAN VINs. The
//    17-byte VIN after `49 02 01` is also what the GitLab #122 capture
//    shows and what `PollingEngine.readVin` (lib/obd/polling_engine.dart,
//    CAN branch) documents.
//  * ECU name: bytes 1-4 an acronym filled with 0x00, byte 5 a hyphen
//    (0x2D), bytes 6-20 text filled with 0x00: Annex G, Table G.10.
//  * Leading 0x00 fill on a VIN is a legacy (non-CAN) form. The existing
//    Telltale reader strips it; this codec does not accept it on CAN
//    because nothing justifies it there. The bytes are kept as a malformed
//    observation.
//  * The bound on item counts ([Mode09Codec.maxDataItems]) is this
//    module's own; the standard sets none.

import '../../diagnostics/diagnostic_link.dart' show ApplicationPdu;

/// The service 09 info types ECU Studio reads.
enum Mode09InfoType {
  supportBitmap(0x00, 'support_bitmap'),
  vin(0x02, 'vin'),
  calibrationIds(0x04, 'calibration_ids'),
  cvns(0x06, 'cvns'),
  ecuName(0x0A, 'ecu_name');

  const Mode09InfoType(this.id, this.stableId);

  /// The info type byte on the wire.
  final int id;

  /// Persisted identifier. Never the enum index or `.name`.
  final String stableId;
}

/// What one responder said about one identity field.
enum IdentityFieldStatus {
  /// A well-formed value was decoded.
  ok,

  /// The responder gave no value for this field.
  absent,

  /// The responder's own support bitmap says it does not carry this field.
  unsupported,

  /// The responder answered with bytes that do not fit the J1979 layout.
  malformed,

  /// The responder answered `7F 09 <nrc>`.
  negative,
}

/// Why a reply was classed as [IdentityFieldStatus.malformed].
enum Mode09MalformedReason {
  tooShort,
  wrongServiceEcho,
  wrongInfoTypeEcho,
  malformedNegativeResponse,
  wrongLength,
  itemCountOutOfRange,
  itemCountMismatch,
  invalidCharacters,

  /// The right length, but not the field layout the standard gives.
  nonStandardLayout,

  /// No responder can be associated with this calibration identifier.
  unattributedSource,

  /// One responder answered the same request more than once. Neither reply is
  /// chosen.
  duplicateResponse,
}

/// One decoded identity field with its status and the bytes it came from.
final class IdentityField<T extends Object> {
  final IdentityFieldStatus status;

  /// Present only when [status] is [IdentityFieldStatus.ok].
  final T? value;

  /// The whole application PDU as received, or empty when nothing was
  /// received (or when duplicates made the choice of one reply a guess).
  final List<int> rawBytes;

  /// Present only when [status] is [IdentityFieldStatus.negative].
  final int? negativeResponseCode;

  /// Present only when [status] is [IdentityFieldStatus.malformed].
  final Mode09MalformedReason? malformedReason;

  const IdentityField._({
    required this.status,
    required this.rawBytes,
    this.value,
    this.negativeResponseCode,
    this.malformedReason,
  });

  IdentityField.ok(T this.value, List<int> rawBytes)
    : status = IdentityFieldStatus.ok,
      rawBytes = List.unmodifiable(rawBytes),
      negativeResponseCode = null,
      malformedReason = null;

  const IdentityField.absent()
    : this._(status: IdentityFieldStatus.absent, rawBytes: const <int>[]);

  /// The responder answered with zero data items: it carries the info type
  /// and has nothing in it.
  IdentityField.reportedEmpty(List<int> rawBytes)
    : status = IdentityFieldStatus.absent,
      value = null,
      rawBytes = List.unmodifiable(rawBytes),
      negativeResponseCode = null,
      malformedReason = null;

  const IdentityField.unsupported()
    : this._(status: IdentityFieldStatus.unsupported, rawBytes: const <int>[]);

  IdentityField.malformed(
    Mode09MalformedReason this.malformedReason,
    List<int> rawBytes,
  ) : status = IdentityFieldStatus.malformed,
      value = null,
      rawBytes = List.unmodifiable(rawBytes),
      negativeResponseCode = null;

  IdentityField.negative(int this.negativeResponseCode, List<int> rawBytes)
    : status = IdentityFieldStatus.negative,
      value = null,
      rawBytes = List.unmodifiable(rawBytes),
      malformedReason = null;

  bool get isOk => status == IdentityFieldStatus.ok;

  @override
  String toString() => 'IdentityField<$T>($status)';
}

/// The info types one responder reports in its `49 00` bitmap.
final class Mode09Support {
  /// Info type numbers 0x01..0x20 whose bit is set.
  final Set<int> supportedInfoTypes;

  Mode09Support(Iterable<int> supportedInfoTypes)
    : supportedInfoTypes = Set.unmodifiable(supportedInfoTypes);

  bool supports(Mode09InfoType type) => supportedInfoTypes.contains(type.id);
}

/// One 16-byte calibration identification.
final class CalibrationId {
  /// Exactly [Mode09Codec.calibrationIdWidth] bytes as sent.
  final List<int> rawBytes;

  /// The id with trailing 0x00 fill removed, or null when what is left is
  /// empty or holds anything but printable ASCII. Trailing spaces are not
  /// fill and stay in the value. A null display is never matched against a
  /// profile.
  final String? display;

  CalibrationId._(List<int> rawBytes, this.display)
    : rawBytes = List.unmodifiable(rawBytes);

  bool get isPrintable => display != null;
}

/// The 20-byte ECU name of info type 0A, in its standard layout only.
final class EcuName {
  /// Exactly [Mode09Codec.ecuNameWidth] bytes as sent.
  final List<int> rawBytes;

  /// Bytes 1-4 without their 0x00 fill. One to four printable characters.
  final String acronym;

  /// Bytes 6-20 without their 0x00 fill. May be empty.
  final String text;

  EcuName._(List<int> rawBytes, this.acronym, this.text)
    : rawBytes = List.unmodifiable(rawBytes);

  /// `<acronym>-<text>`.
  String get display => '$acronym-$text';

  /// Only printable names with the specified layout produce an [EcuName].
  bool get isPrintable => true;
}

/// Request builders and response decoders for service 09.
abstract final class Mode09Codec {
  static const int requestService = 0x09;
  static const int positiveResponseService = 0x49;
  static const int negativeResponseService = 0x7F;

  static const int vinWidth = 17;

  /// Padding used on pre-CAN transports (ISO 15031-5:2006, Table G.2).
  static const int legacyVinPadding = 3;
  static const int calibrationIdWidth = 16;
  static const int cvnWidth = 4;
  static const int ecuNameWidth = 20;
  static const int supportBitmapWidth = 4;

  /// Bytes of the ECU name that hold the acronym; the hyphen follows them.
  static const int ecuNameAcronymWidth = 4;

  /// Upper bound on calibration ids or CVNs in one reply. J1979 sets no
  /// limit; a bound is kept so one reply cannot grow a list without end.
  static const int maxDataItems = 32;

  /// ISO 3779: 17 characters, no I, O or Q.
  static final RegExp _vinPattern = RegExp(r'^[A-HJ-NPR-Z0-9]{17}$');

  static ApplicationPdu request(Mode09InfoType type) =>
      ApplicationPdu([requestService, type.id]);

  /// Whether [candidate] is one complete ISO 3779 VIN.
  static bool isCompleteVin(String candidate) =>
      _vinPattern.hasMatch(candidate);

  /// `49 00 <4 bitmap bytes>`. Info type 00 carries no item count.
  static IdentityField<Mode09Support> decodeSupport(ApplicationPdu pdu) {
    final bytes = pdu.bytes;
    final failure = _envelope<Mode09Support>(
      bytes,
      Mode09InfoType.supportBitmap,
      minimumLength: 2,
    );
    if (failure != null) return failure;
    if (bytes.length != 2 + supportBitmapWidth) {
      return IdentityField.malformed(Mode09MalformedReason.wrongLength, bytes);
    }
    final supported = <int>{};
    for (var index = 0; index < supportBitmapWidth * 8; index++) {
      final byte = bytes[2 + (index >> 3)];
      if (byte & (0x80 >> (index & 7)) != 0) supported.add(index + 1);
    }
    return IdentityField.ok(Mode09Support(supported), bytes);
  }

  /// `49 02 01 <17 bytes>` and nothing else.
  static IdentityField<String> decodeVin(ApplicationPdu pdu) {
    final bytes = pdu.bytes;
    final failure = _envelope<String>(bytes, Mode09InfoType.vin);
    if (failure != null) return failure;
    final count = bytes[2];
    final data = bytes.sublist(3);
    if (count == 0 && data.isEmpty) return IdentityField.reportedEmpty(bytes);
    if (count != 1) {
      return IdentityField.malformed(
        Mode09MalformedReason.itemCountOutOfRange,
        bytes,
      );
    }
    if (data.length != vinWidth) {
      return IdentityField.malformed(
        Mode09MalformedReason.itemCountMismatch,
        bytes,
      );
    }
    final text = String.fromCharCodes(data);
    if (!_vinPattern.hasMatch(text)) {
      return IdentityField.malformed(
        Mode09MalformedReason.invalidCharacters,
        bytes,
      );
    }
    return IdentityField.ok(text, bytes);
  }

  /// `49 04 <n> <n x 16 bytes>`.
  static IdentityField<List<CalibrationId>> decodeCalibrationIds(
    ApplicationPdu pdu,
  ) {
    final bytes = pdu.bytes;
    final failure = _envelope<List<CalibrationId>>(
      bytes,
      Mode09InfoType.calibrationIds,
    );
    if (failure != null) return failure;
    final items = _items<List<CalibrationId>>(bytes, calibrationIdWidth);
    if (items.failure != null) return items.failure!;
    return IdentityField.ok(
      List<CalibrationId>.unmodifiable([
        for (final item in items.items)
          CalibrationId._(item, _calibrationDisplay(item)),
      ]),
      bytes,
    );
  }

  /// `49 06 <n> <n x 4 bytes>`. Each CVN is returned as 8 uppercase hex
  /// characters and carries no meaning beyond its bytes: it says nothing
  /// about whether a calibration is original.
  static IdentityField<List<String>> decodeCvns(ApplicationPdu pdu) {
    final bytes = pdu.bytes;
    final failure = _envelope<List<String>>(bytes, Mode09InfoType.cvns);
    if (failure != null) return failure;
    final items = _items<List<String>>(bytes, cvnWidth);
    if (items.failure != null) return items.failure!;
    return IdentityField.ok(
      List<String>.unmodifiable([for (final item in items.items) hexOf(item)]),
      bytes,
    );
  }

  /// `49 0A 01 <20 bytes>`. ISO 15031-5:2006 Table G.10 assigns bytes
  /// 1–4 to the acronym, byte 5 to the hyphen, and bytes 6–20 to the name.
  static IdentityField<EcuName> decodeEcuName(ApplicationPdu pdu) {
    final bytes = pdu.bytes;
    final failure = _envelope<EcuName>(bytes, Mode09InfoType.ecuName);
    if (failure != null) return failure;
    final count = bytes[2];
    final data = bytes.sublist(3);
    if (count == 0 && data.isEmpty) return IdentityField.reportedEmpty(bytes);
    if (count != 1) {
      return IdentityField.malformed(
        Mode09MalformedReason.itemCountOutOfRange,
        bytes,
      );
    }
    if (data.length != ecuNameWidth) {
      return IdentityField.malformed(
        Mode09MalformedReason.itemCountMismatch,
        bytes,
      );
    }
    final acronym = _filledText(data.sublist(0, ecuNameAcronymWidth));
    final text = _filledText(data.sublist(ecuNameAcronymWidth + 1));
    if (data[ecuNameAcronymWidth] != 0x2D ||
        acronym == null ||
        acronym.trim().isEmpty ||
        text == null) {
      return IdentityField.malformed(
        Mode09MalformedReason.nonStandardLayout,
        bytes,
      );
    }
    return IdentityField.ok(EcuName._(data, acronym, text), bytes);
  }

  /// Uppercase hex without separators.
  static String hexOf(List<int> bytes) => bytes
      .map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase())
      .join();

  /// Checks the service and info type echo. Returns the failure field, or
  /// null when [bytes] is a positive response of at least [minimumLength].
  static IdentityField<T>? _envelope<T extends Object>(
    List<int> bytes,
    Mode09InfoType type, {
    int minimumLength = 3,
  }) {
    if (bytes[0] == negativeResponseService) {
      if (bytes.length == 3 && bytes[1] == requestService) {
        return IdentityField.negative(bytes[2], bytes);
      }
      return IdentityField.malformed(
        Mode09MalformedReason.malformedNegativeResponse,
        bytes,
      );
    }
    if (bytes[0] != positiveResponseService) {
      return IdentityField.malformed(
        Mode09MalformedReason.wrongServiceEcho,
        bytes,
      );
    }
    if (bytes.length < 2) {
      return IdentityField.malformed(Mode09MalformedReason.tooShort, bytes);
    }
    if (bytes[1] != type.id) {
      return IdentityField.malformed(
        Mode09MalformedReason.wrongInfoTypeEcho,
        bytes,
      );
    }
    if (bytes.length < minimumLength) {
      return IdentityField.malformed(Mode09MalformedReason.tooShort, bytes);
    }
    return null;
  }

  static ({IdentityField<T>? failure, List<List<int>> items})
  _items<T extends Object>(List<int> bytes, int width) {
    final count = bytes[2];
    final data = bytes.sublist(3);
    if (count == 0 && data.isEmpty) {
      return (failure: IdentityField.reportedEmpty(bytes), items: const []);
    }
    if (count == 0 || count > maxDataItems) {
      return (
        failure: IdentityField.malformed(
          Mode09MalformedReason.itemCountOutOfRange,
          bytes,
        ),
        items: const [],
      );
    }
    if (data.length != count * width) {
      return (
        failure: IdentityField.malformed(
          Mode09MalformedReason.itemCountMismatch,
          bytes,
        ),
        items: const [],
      );
    }
    return (
      failure: null,
      items: [
        for (var i = 0; i < count; i++)
          data.sublist(i * width, (i + 1) * width),
      ],
    );
  }

  static bool _isPrintable(int byte) => byte >= 0x20 && byte <= 0x7E;

  static String? _calibrationDisplay(List<int> item) {
    var end = item.length;
    while (end > 0 && item[end - 1] == 0x00) {
      end--;
    }
    if (end == 0) return null;
    final body = item.sublist(0, end);
    if (!body.every(_isPrintable)) return null;
    return String.fromCharCodes(body);
  }

  /// Printable ASCII followed only by 0x00 fill. Returns the text without
  /// the fill, or null when a byte is not printable or text follows fill.
  static String? _filledText(List<int> field) {
    var end = field.length;
    while (end > 0 && field[end - 1] == 0x00) {
      end--;
    }
    final body = field.sublist(0, end);
    if (!body.every(_isPrintable)) return null;
    return String.fromCharCodes(body);
  }
}
