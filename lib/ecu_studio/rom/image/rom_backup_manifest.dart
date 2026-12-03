library;

import 'dart:convert';

import '../../core/address_interval.dart';
import '../../core/content_hash.dart';
import 'rom_image.dart';
import 'rom_readback.dart';

/// What is known about how the bytes of one region got into the file.
enum RomCoverageKind {
  /// Returned by the ECU through a read path.
  readFromEcu('read_from_ecu'),

  /// Written by a tool as a constant filler. Never device content.
  syntheticFill('synthetic_fill'),

  /// Not read. The bytes in the file are placeholders.
  notRead('not_read'),

  /// Nobody stated where the bytes came from.
  unknownProvenance('unknown_provenance');

  const RomCoverageKind(this.stableId);

  /// Persisted identifier. Never the enum index or `.name`.
  final String stableId;

  static RomCoverageKind? fromStableId(Object? id) {
    for (final value in values) {
      if (value.stableId == id) return value;
    }
    return null;
  }
}

/// How the file as a whole came to exist.
enum RomImageOrigin {
  desktopToolImport('desktop_tool_import'),

  /// Historical schema-v1 label. Imports expose desktopToolImport as origin.
  ecuReadback('ecu_readback'),
  syntheticFixture('synthetic_fixture'),
  editedExport('edited_export');

  const RomImageOrigin(this.stableId);

  final String stableId;

  static RomImageOrigin? fromStableId(Object? id) {
    for (final value in values) {
      if (value.stableId == id) return value;
    }
    return null;
  }
}

/// What has been done to confirm the bytes.
enum RomVerification {
  unverified('unverified'),
  readTwiceIdentical('read_twice_identical'),
  matchesBaseline('matches_baseline');

  const RomVerification(this.stableId);

  final String stableId;

  static RomVerification? fromStableId(Object? id) {
    for (final value in values) {
      if (value.stableId == id) return value;
    }
    return null;
  }
}

/// Why a manifest was refused, at construction or at parse.
enum RomManifestRejection {
  inputTooLarge,
  notJson,
  notAnObject,
  unknownKey,
  missingKey,
  wrongType,
  unsupportedSchemaVersion,
  unknownEnumValue,
  invalidSha256,
  invalidLength,
  invalidText,
  invalidTimestamp,
  invalidInterval,
  invalidRevision,

  /// `fill_byte` missing on a synthetic fill, present on another kind, or
  /// not a byte.
  invalidFillByte,
  coverageEmpty,
  coverageTooManySegments,

  /// Some byte of the image is described by no segment.
  coverageGap,

  /// Segments overlap or are not in ascending order.
  coverageOverlap,

  /// A segment runs past `image_length`.
  coveragePastEnd,
  baselineRequired,
  baselineNotAllowed,
  parentRequired,
  parentNotAllowed,

  /// A verification claim on an image that has unread bytes.
  verificationWithUnreadBytes,

  /// Readback results may only be labelled as a device read or a fixture.
  originNotAllowedForReadback,
  sameAcquisition,
  comparisonUnproven,
  comparisonMismatch,
}

/// A manifest that breaks the schema or one of its invariants.
final class RomManifestRejected implements Exception {
  final RomManifestRejection reason;

  /// Path of the offending field, when one field is at fault: schema key
  /// names joined by `.`, list positions as `[i]`, no root marker (for
  /// example `image_length`, `tool.name`, `coverage[2].interval.start`).
  /// Segment-level checks made by [RomCoverageSegment] itself report the
  /// bare key `fill_byte`.
  final String? field;

  const RomManifestRejected(this.reason, [this.field]);

  @override
  String toString() =>
      'RomManifestRejected($reason${field == null ? '' : ', $field'})';
}

/// How an image disagrees with the manifest that claims to describe it.
enum RomManifestImageMismatchReason {
  lengthMismatch,
  shaMismatch,

  /// A byte inside a `synthetic_fill` segment is not the stated fill byte.
  fillByteMismatch,
}

/// The image is not the one the manifest describes.
final class RomManifestImageMismatch implements Exception {
  final RomManifestImageMismatchReason reason;

  /// First offending offset for [RomManifestImageMismatchReason.fillByteMismatch].
  final int? offset;

  const RomManifestImageMismatch(this.reason, [this.offset]);

  @override
  String toString() =>
      'RomManifestImageMismatch($reason${offset == null ? '' : ', $offset'})';
}

const int _maxShortText = 128;
const int _maxNotes = 4096;

String _checkText(String value, String field, {int max = _maxShortText}) {
  if (value.isEmpty || value.length > max) {
    throw RomManifestRejected(RomManifestRejection.invalidText, field);
  }
  for (final unit in value.codeUnits) {
    // Control characters would let one field forge the look of another
    // when a manifest is shown or logged.
    if (unit < 0x20 || unit == 0x7F) {
      throw RomManifestRejected(RomManifestRejection.invalidText, field);
    }
  }
  return value;
}

String _checkSha(String value, String field) {
  if (!isSha256Hex(value)) {
    throw RomManifestRejected(RomManifestRejection.invalidSha256, field);
  }
  return value;
}

final RegExp _timestampPattern = RegExp(
  r'^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})(\.\d{1,9})?'
  r'(Z|[+-](\d{2}):(\d{2}))$',
);

String _checkTimestamp(String value, String field) {
  const reason = RomManifestRejection.invalidTimestamp;
  final match = _timestampPattern.firstMatch(value);
  if (match == null) throw RomManifestRejected(reason, field);
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final hour = int.parse(match.group(4)!);
  final minute = int.parse(match.group(5)!);
  final second = int.parse(match.group(6)!);
  // DateTime normalises impossible dates (month 13, 30 February) instead of
  // refusing them, so the calendar check is a round trip.
  final date = DateTime.utc(year, month, day);
  if (date.year != year || date.month != month || date.day != day) {
    throw RomManifestRejected(reason, field);
  }
  if (hour > 23 || minute > 59 || second > 59) {
    throw RomManifestRejected(reason, field);
  }
  if (match.group(9) != null) {
    if (int.parse(match.group(9)!) > 23 || int.parse(match.group(10)!) > 59) {
      throw RomManifestRejected(reason, field);
    }
  }
  return value;
}

/// One region of the image and what is known about its bytes.
final class RomCoverageSegment {
  final AddressInterval interval;
  final RomCoverageKind kind;

  /// The filler value. Set exactly when [kind] is
  /// [RomCoverageKind.syntheticFill].
  final int? fillByte;

  RomCoverageSegment({
    required this.interval,
    required this.kind,
    this.fillByte,
  }) {
    final fill = fillByte;
    final needsFill = kind == RomCoverageKind.syntheticFill;
    if (needsFill != (fill != null) ||
        (fill != null && (fill < 0 || fill > 0xFF))) {
      throw const RomManifestRejected(
        RomManifestRejection.invalidFillByte,
        'fill_byte',
      );
    }
  }

  Map<String, Object> toJson() => {
    'interval': {'start': interval.start, 'length': interval.length},
    'kind': kind.stableId,
    'fill_byte': ?fillByte,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RomCoverageSegment &&
          interval == other.interval &&
          kind == other.kind &&
          fillByte == other.fillByte;

  @override
  int get hashCode => Object.hash(interval, kind, fillByte);

  @override
  String toString() =>
      'RomCoverageSegment($interval, ${kind.stableId}'
      '${fillByte == null ? '' : ', fill: $fillByte'})';
}

/// The program that produced the file.
final class RomToolInfo {
  final String name;
  final String version;

  RomToolInfo({required String name, required String version})
    : name = _checkText(name, 'tool.name'),
      version = _checkText(version, 'tool.version');

  Map<String, Object> toJson() => {'name': name, 'version': version};
}

/// The adapter a readback went through.
final class RomAdapterInfo {
  final String model;
  final String firmware;

  RomAdapterInfo({required String model, required String firmware})
    : model = _checkText(model, 'adapter.model'),
      firmware = _checkText(firmware, 'adapter.firmware');

  Map<String, Object> toJson() => {'model': model, 'firmware': firmware};
}

/// The exact ECU profile revision the file is attributed to.
final class RomProfileRef {
  final String profileId;
  final int revision;
  final String canonicalHash;

  RomProfileRef({
    required String profileId,
    required this.revision,
    required String canonicalHash,
  }) : profileId = _checkText(profileId, 'profile.profile_id'),
       canonicalHash = _checkSha(canonicalHash, 'profile.canonical_hash') {
    if (revision < 0) {
      throw const RomManifestRejected(
        RomManifestRejection.invalidRevision,
        'profile.revision',
      );
    }
  }

  Map<String, Object> toJson() => {
    'profile_id': profileId,
    'revision': revision,
    'canonical_hash': canonicalHash,
  };
}

/// A schema-v1 description of an image and the acquisition it records.
///
/// Imported verification and coverage describe the saved record. A device
/// origin will be added with the wire backend under #143. Until then neither
/// a file nor a simulated acquisition can qualify for workspace flash review.
final class RomBackupManifest {
  static const int schemaVersion = 1;

  /// Bounds the coverage list a parsed manifest may carry.
  static const int maxCoverageSegments = 4096;

  /// Bounds the JSON text [parse] will look at.
  static const int maxJsonLength = 1024 * 1024;

  final String imageSha256;
  final int imageLength;

  /// Origin of the saved record, retained for schema-v1 round trips.
  final RomImageOrigin _recordedOrigin;

  /// How this process obtained the image. Historical device claims are imports.
  RomImageOrigin get origin => _recordedOrigin == RomImageOrigin.ecuReadback
      ? RomImageOrigin.desktopToolImport
      : _recordedOrigin;

  /// Ascending segments that tile `[0, imageLength)` exactly. In a saved
  /// device record these describe the coverage originally claimed.
  final List<RomCoverageSegment> coverage;
  final RomToolInfo tool;
  final RomAdapterInfo? adapter;

  /// Null means the profile is unknown, not that any profile fits.
  final RomProfileRef? profile;
  final String? calibrationFingerprint;
  final RomVerification verification;

  /// Set exactly when [verification] is [RomVerification.matchesBaseline].
  final String? baselineSha256;

  /// ISO-8601 instant supplied by the caller. Engine code has no clock.
  final String capturedAt;

  /// Set exactly when [origin] is [RomImageOrigin.editedExport].
  final String? parentImageSha256;
  final String? notes;

  /// Physical verification requires the wire acquisition backend tracked by #143.
  bool get verifiedInProcess => false;

  RomBackupManifest._({
    required String imageSha256,
    required this.imageLength,
    required RomImageOrigin origin,
    required List<RomCoverageSegment> coverage,
    required this.tool,
    required String capturedAt,
    this.adapter,
    this.profile,
    String? calibrationFingerprint,
    this.verification = RomVerification.unverified,
    String? baselineSha256,
    String? parentImageSha256,
    String? notes,
  }) : _recordedOrigin = origin,
       imageSha256 = _checkSha(imageSha256, 'image_sha256'),
       coverage = List.unmodifiable(coverage),
       capturedAt = _checkTimestamp(capturedAt, 'captured_at'),
       calibrationFingerprint = calibrationFingerprint == null
           ? null
           : _checkText(calibrationFingerprint, 'calibration_fingerprint'),
       baselineSha256 = baselineSha256 == null
           ? null
           : _checkSha(baselineSha256, 'baseline_sha256'),
       parentImageSha256 = parentImageSha256 == null
           ? null
           : _checkSha(parentImageSha256, 'parent_image_sha256'),
       notes = notes == null
           ? null
           : _checkText(notes, 'notes', max: _maxNotes) {
    if (imageLength <= 0 || imageLength > RomImage.maxLength) {
      throw const RomManifestRejected(
        RomManifestRejection.invalidLength,
        'image_length',
      );
    }
    _checkTiling();
    final isBaseline = verification == RomVerification.matchesBaseline;
    if (isBaseline && this.baselineSha256 == null) {
      throw const RomManifestRejected(
        RomManifestRejection.baselineRequired,
        'baseline_sha256',
      );
    }
    if (!isBaseline && this.baselineSha256 != null) {
      throw const RomManifestRejected(
        RomManifestRejection.baselineNotAllowed,
        'baseline_sha256',
      );
    }
    final isEdit = origin == RomImageOrigin.editedExport;
    if (isEdit && this.parentImageSha256 == null) {
      throw const RomManifestRejected(
        RomManifestRejection.parentRequired,
        'parent_image_sha256',
      );
    }
    if (!isEdit && this.parentImageSha256 != null) {
      throw const RomManifestRejected(
        RomManifestRejection.parentNotAllowed,
        'parent_image_sha256',
      );
    }
  }

  void _checkTiling() {
    if (coverage.isEmpty) {
      throw const RomManifestRejected(
        RomManifestRejection.coverageEmpty,
        'coverage',
      );
    }
    if (coverage.length > maxCoverageSegments) {
      throw const RomManifestRejected(
        RomManifestRejection.coverageTooManySegments,
        'coverage',
      );
    }
    var cursor = 0;
    for (var i = 0; i < coverage.length; i++) {
      final interval = coverage[i].interval;
      final field = 'coverage[$i]';
      if (interval.start > cursor) {
        throw RomManifestRejected(RomManifestRejection.coverageGap, field);
      }
      if (interval.start < cursor) {
        throw RomManifestRejected(RomManifestRejection.coverageOverlap, field);
      }
      if (interval.end > imageLength) {
        throw RomManifestRejected(RomManifestRejection.coveragePastEnd, field);
      }
      cursor = interval.end;
    }
    if (cursor < imageLength) {
      throw const RomManifestRejected(
        RomManifestRejection.coverageGap,
        'coverage',
      );
    }
  }

  /// Constructed by the readback path. The receipt fixes source, coverage
  /// and bytes together; metadata supplied here cannot create evidence.
  factory RomBackupManifest.fromAcquisition(
    ReadbackAcquisition acquisition, {
    required RomToolInfo tool,
    required String capturedAt,
    RomAdapterInfo? adapter,
    RomProfileRef? profile,
    String? calibrationFingerprint,
    String? notes,
  }) => RomBackupManifest._(
    imageSha256: acquisition.image.sha256,
    imageLength: acquisition.image.length,
    origin: RomImageOrigin.syntheticFixture,
    coverage: acquisition.coverage,
    tool: tool,
    capturedAt: capturedAt,
    adapter: adapter,
    profile: profile,
    calibrationFingerprint: calibrationFingerprint,
    notes: notes,
  );

  /// A desktop file can substantiate a declared constant fill. Its other
  /// bytes have unknown device provenance, including old read declarations.
  factory RomBackupManifest.forDesktopImport({
    required RomImage image,
    required RomToolInfo tool,
    required String capturedAt,
    List<RomCoverageSegment>? statedCoverage,
    RomProfileRef? profile,
    String? calibrationFingerprint,
    String? notes,
  }) {
    final manifest = RomBackupManifest._(
      imageSha256: image.sha256,
      imageLength: image.length,
      origin: RomImageOrigin.desktopToolImport,
      coverage: statedCoverage == null
          ? [
              RomCoverageSegment(
                interval: image.extent,
                kind: RomCoverageKind.unknownProvenance,
              ),
            ]
          : [for (final item in statedCoverage) _desktopCoverage(item)],
      tool: tool,
      capturedAt: capturedAt,
      profile: profile,
      calibrationFingerprint: calibrationFingerprint,
      notes: notes,
    );
    manifest.validateAgainst(image);
    return manifest;
  }

  static RomCoverageSegment _desktopCoverage(RomCoverageSegment item) =>
      item.kind == RomCoverageKind.syntheticFill
      ? item
      : RomCoverageSegment(
          interval: item.interval,
          kind: RomCoverageKind.unknownProvenance,
        );

  /// A byte-validated parent supplies its fill and unread regions. Historical
  /// device coverage becomes unknown on export. Every stated fill is checked
  /// against the edited bytes, including checksum changes.
  factory RomBackupManifest.forEditedExport({
    required RomImage image,
    required RomImage parent,
    RomBackupManifest? parentManifest,
    required RomToolInfo tool,
    required String capturedAt,
  }) {
    if (image.length != parent.length) {
      throw const RomManifestImageMismatch(
        RomManifestImageMismatchReason.lengthMismatch,
      );
    }
    parentManifest?.validateAgainst(parent);
    final coverage = parentManifest == null
        ? [
            RomCoverageSegment(
              interval: image.extent,
              kind: RomCoverageKind.unknownProvenance,
            ),
          ]
        : [
            for (final item in parentManifest.coverage)
              if (item.kind == RomCoverageKind.readFromEcu)
                _desktopCoverage(item)
              else
                item,
          ];
    final manifest = RomBackupManifest._(
      imageSha256: image.sha256,
      imageLength: image.length,
      origin: RomImageOrigin.editedExport,
      coverage: coverage,
      tool: tool,
      capturedAt: capturedAt,
      parentImageSha256: parent.sha256,
      profile: parentManifest?.profile,
    );
    manifest.validateAgainst(image);
    return manifest;
  }

  /// Caller-delivered buffers cannot attest two physical reads (ADR §2.5, #143).
  static RomBackupManifest verifyReadTwice(
    CompleteReadback first,
    CompleteReadback second,
  ) => throw const RomManifestRejected(RomManifestRejection.comparisonUnproven);

  /// A caller-delivered baseline cannot attest a physical read (ADR §2.5, #143).
  static RomBackupManifest verifyAgainstBaseline(
    CompleteReadback read,
    RomBackup baseline,
  ) => throw const RomManifestRejected(RomManifestRejection.comparisonUnproven);

  /// Merged intervals whose bytes are of [kind].
  List<AddressInterval> intervalsOfKind(RomCoverageKind kind) =>
      AddressInterval.normalise([
        for (final segment in coverage)
          if (segment.kind == kind) segment.interval,
      ]);

  int byteCountOfKind(RomCoverageKind kind) {
    var total = 0;
    for (final segment in coverage) {
      if (segment.kind == kind) total += segment.interval.length;
    }
    return total;
  }

  /// No public acquisition is a device readback before the #143 wire backend.
  bool get isCompleteDeviceReadback => false;

  /// Checks that [image] is the file this manifest describes.
  ///
  /// Throws [RomManifestImageMismatch] when the length or hash differs, or
  /// when a region declared as a synthetic fill holds anything but its fill
  /// byte.
  void validateAgainst(RomImage image) {
    if (image.length != imageLength) {
      throw const RomManifestImageMismatch(
        RomManifestImageMismatchReason.lengthMismatch,
      );
    }
    if (image.sha256 != imageSha256) {
      throw const RomManifestImageMismatch(
        RomManifestImageMismatchReason.shaMismatch,
      );
    }
    final bytes = image.bytes;
    for (final segment in coverage) {
      final fill = segment.fillByte;
      if (fill == null) continue;
      for (var i = segment.interval.start; i < segment.interval.end; i++) {
        if (bytes[i] != fill) {
          throw RomManifestImageMismatch(
            RomManifestImageMismatchReason.fillByteMismatch,
            i,
          );
        }
      }
    }
  }

  /// JSON object with a fixed key order, so equal manifests encode to equal
  /// text and a stored manifest can be compared or hashed as text.
  Map<String, Object?> toJson() => {
    'schema_version': schemaVersion,
    'image_sha256': imageSha256,
    'image_length': imageLength,
    'origin': _recordedOrigin.stableId,
    'coverage': [for (final segment in coverage) segment.toJson()],
    'tool': tool.toJson(),
    'adapter': adapter?.toJson(),
    'profile': profile?.toJson(),
    'calibration_fingerprint': calibrationFingerprint,
    'verification': verification.stableId,
    'baseline_sha256': baselineSha256,
    'captured_at': capturedAt,
    'parent_image_sha256': parentImageSha256,
    'notes': notes,
  };

  String encode() => jsonEncode(toJson());

  /// Parses manifest text. Throws [RomManifestRejected].
  static RomBackupManifest parse(String text) {
    if (text.length > maxJsonLength) {
      throw const RomManifestRejected(RomManifestRejection.inputTooLarge);
    }
    final Object? decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException {
      throw const RomManifestRejected(RomManifestRejection.notJson);
    }
    return fromJson(decoded);
  }

  /// Builds a manifest from decoded JSON. Every key at every level must be
  /// known and present; nothing is defaulted. Throws [RomManifestRejected].
  static RomBackupManifest fromJson(Object? json) {
    final root = _object(json, null, const {
      'schema_version',
      'image_sha256',
      'image_length',
      'origin',
      'coverage',
      'tool',
      'adapter',
      'profile',
      'calibration_fingerprint',
      'verification',
      'baseline_sha256',
      'captured_at',
      'parent_image_sha256',
      'notes',
    });
    // `1.0 == 1` in Dart, so the type is checked as well as the value.
    final version = root['schema_version'];
    if (version is! int || version != schemaVersion) {
      throw const RomManifestRejected(
        RomManifestRejection.unsupportedSchemaVersion,
        'schema_version',
      );
    }
    final origin = RomImageOrigin.fromStableId(root['origin']);
    if (origin == null) {
      throw const RomManifestRejected(
        RomManifestRejection.unknownEnumValue,
        'origin',
      );
    }
    final verification = RomVerification.fromStableId(root['verification']);
    if (verification == null) {
      throw const RomManifestRejected(
        RomManifestRejection.unknownEnumValue,
        'verification',
      );
    }
    final rawCoverage = root['coverage'];
    if (rawCoverage is! List) {
      throw const RomManifestRejected(
        RomManifestRejection.wrongType,
        'coverage',
      );
    }
    if (rawCoverage.length > maxCoverageSegments) {
      throw const RomManifestRejected(
        RomManifestRejection.coverageTooManySegments,
        'coverage',
      );
    }
    final coverage = <RomCoverageSegment>[
      for (var i = 0; i < rawCoverage.length; i++)
        _segment(rawCoverage[i], 'coverage[$i]'),
    ];

    if (verification != RomVerification.unverified &&
        coverage.any((segment) => segment.kind == RomCoverageKind.notRead)) {
      throw const RomManifestRejected(
        RomManifestRejection.verificationWithUnreadBytes,
        'verification',
      );
    }

    final tool = _object(root['tool'], 'tool', const {'name', 'version'});
    final rawAdapter = root['adapter'];
    final adapter = rawAdapter == null
        ? null
        : _object(rawAdapter, 'adapter', const {'model', 'firmware'});
    final rawProfile = root['profile'];
    final profile = rawProfile == null
        ? null
        : _object(rawProfile, 'profile', const {
            'profile_id',
            'revision',
            'canonical_hash',
          });

    return RomBackupManifest._(
      imageSha256: _string(root, 'image_sha256', 'image_sha256'),
      imageLength: _int(root, 'image_length', 'image_length'),
      origin: origin,
      coverage: origin == RomImageOrigin.desktopToolImport
          ? coverage.map(_desktopCoverage).toList()
          : origin == RomImageOrigin.syntheticFixture
          ? [
              for (final item in coverage)
                if (item.kind == RomCoverageKind.readFromEcu)
                  _desktopCoverage(item)
                else
                  item,
            ]
          : coverage,
      tool: RomToolInfo(
        name: _string(tool, 'name', 'tool.name'),
        version: _string(tool, 'version', 'tool.version'),
      ),
      capturedAt: _string(root, 'captured_at', 'captured_at'),
      adapter: adapter == null
          ? null
          : RomAdapterInfo(
              model: _string(adapter, 'model', 'adapter.model'),
              firmware: _string(adapter, 'firmware', 'adapter.firmware'),
            ),
      profile: profile == null
          ? null
          : RomProfileRef(
              profileId: _string(profile, 'profile_id', 'profile.profile_id'),
              revision: _int(profile, 'revision', 'profile.revision'),
              canonicalHash: _string(
                profile,
                'canonical_hash',
                'profile.canonical_hash',
              ),
            ),
      calibrationFingerprint: _nullableString(root, 'calibration_fingerprint'),
      verification: verification,
      baselineSha256: _nullableString(root, 'baseline_sha256'),
      parentImageSha256: _nullableString(root, 'parent_image_sha256'),
      notes: _nullableString(root, 'notes'),
    );
  }
}

/// A manifest together with the image it is claimed to describe.
///
/// Holding the pair does not prove they belong together; consumers call
/// [RomBackupManifest.validateAgainst] (comparison does so itself).
final class RomBackup {
  final RomBackupManifest manifest;
  final RomImage image;

  const RomBackup({required this.manifest, required this.image});
}

String _join(String? path, Object? key) => path == null ? '$key' : '$path.$key';

Map<String, Object?> _object(Object? json, String? path, Set<String> keys) {
  if (json is! Map) {
    throw RomManifestRejected(RomManifestRejection.notAnObject, path);
  }
  final result = <String, Object?>{};
  for (final entry in json.entries) {
    final key = entry.key;
    if (key is! String || !keys.contains(key)) {
      throw RomManifestRejected(
        RomManifestRejection.unknownKey,
        _join(path, key),
      );
    }
    result[key] = entry.value;
  }
  for (final key in keys) {
    if (!result.containsKey(key)) {
      throw RomManifestRejected(
        RomManifestRejection.missingKey,
        _join(path, key),
      );
    }
  }
  return result;
}

String _string(Map<String, Object?> map, String key, String path) {
  final value = map[key];
  if (value is! String) {
    throw RomManifestRejected(RomManifestRejection.wrongType, path);
  }
  return value;
}

String? _nullableString(Map<String, Object?> map, String key) {
  final value = map[key];
  if (value == null) return null;
  if (value is! String) {
    throw RomManifestRejected(RomManifestRejection.wrongType, key);
  }
  return value;
}

int _int(Map<String, Object?> map, String key, String path) {
  final value = map[key];
  if (value is! int) {
    throw RomManifestRejected(RomManifestRejection.wrongType, path);
  }
  return value;
}

RomCoverageSegment _segment(Object? json, String path) {
  if (json is! Map) {
    throw RomManifestRejected(RomManifestRejection.notAnObject, path);
  }
  // `fill_byte` is part of the object only for a synthetic fill, so the
  // allowed key set depends on the kind.
  final kind = RomCoverageKind.fromStableId(json['kind']);
  if (kind == null) {
    throw RomManifestRejected(
      RomManifestRejection.unknownEnumValue,
      '$path.kind',
    );
  }
  final hasFill = json.containsKey('fill_byte');
  if (hasFill != (kind == RomCoverageKind.syntheticFill)) {
    throw RomManifestRejected(
      RomManifestRejection.invalidFillByte,
      '$path.fill_byte',
    );
  }
  final map = _object(json, path, {
    'interval',
    'kind',
    if (hasFill) 'fill_byte',
  });
  final rawInterval = _object(map['interval'], '$path.interval', const {
    'start',
    'length',
  });
  final AddressInterval interval;
  try {
    interval = AddressInterval(
      start: _int(rawInterval, 'start', '$path.interval.start'),
      length: _int(rawInterval, 'length', '$path.interval.length'),
    );
  } on ArgumentError {
    throw RomManifestRejected(
      RomManifestRejection.invalidInterval,
      '$path.interval',
    );
  }
  final fill = map['fill_byte'];
  if (hasFill && fill is! int) {
    throw RomManifestRejected(
      RomManifestRejection.invalidFillByte,
      '$path.fill_byte',
    );
  }
  return RomCoverageSegment(
    interval: interval,
    kind: kind,
    fillByte: hasFill ? fill as int? : null,
  );
}
