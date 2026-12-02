/// Exact-ECU profile schema, version 1.
///
/// A profile describes ONE exact ECU tuple and grants each operation
/// separately (GitLab #138, #146). Parsing is strict and fails closed:
/// an unknown key, a wrong type, a wildcard calibration id or a hash that
/// does not match rejects the whole profile, because a profile that is half
/// understood could grant programming rights its author never wrote.
///
/// The shape follows `ActiveTestProfile` in
/// lib/diagnostics/service_recipes/active_test_profile.dart (snake_case JSON,
/// canonical hash, revocation flag), with typed rejections in place of casts.
library;

import 'dart:convert';

import '../../diagnostics/availability.dart' show OperationRisk;
import '../../diagnostics/service_recipes/active_test_profile.dart'
    show EvidenceQualificationTier;
import '../core/address_interval.dart';
import '../core/content_hash.dart';
import '../core/ecu_operation.dart';

/// Why a profile document was rejected.
enum EcuProfileRejection {
  invalidJson,
  inputTooLarge,
  notAnObject,
  unknownKey,
  missingKey,
  wrongType,
  invalidValue,
  duplicateValue,
  nonCanonicalContent,
  unsupportedSchemaVersion,
  wildcardCalibrationId,
  unknownOperation,
  unknownQualification,
  invalidGeometry,
  invalidAddressing,
  missingEvidence,
  unlistedSource,
  mixedSyntheticQualification,
  invalidSupersedes,
  hashMismatch,
}

/// A profile document that failed validation.
final class EcuProfileFormatException extends FormatException {
  final EcuProfileRejection reason;

  /// Dotted path of the offending key, for the developer reading a log.
  final String field;

  const EcuProfileFormatException(this.reason, this.field)
      : super('ecu_profile_rejected');

  @override
  String toString() => 'EcuProfileFormatException(${reason.name}, $field)';
}

/// What a ROM region is, as far as editing and export are concerned.
enum RomRegionKind {
  calibrationAndCode('calibration_and_code'),

  /// Cannot be read through the diagnostic connector. An export holds
  /// synthetic fill here, which must never be presented as ECU content.
  unreadableOverObd('unreadable_over_obd'),
  checksumTable('checksum_table'),
  protected('protected');

  const RomRegionKind(this.stableId);
  final String stableId;
}

enum EcuBus {
  can11Bit500k('can_11bit_500k');

  const EcuBus(this.stableId);
  final String stableId;
}

enum EcuTransmission {
  manual('manual'),
  automatic('automatic');

  const EcuTransmission(this.stableId);
  final String stableId;
}

/// How far a claim in a profile has been checked.
enum EvidenceStatus {
  confirmed('confirmed'),
  inferred('inferred'),
  unverified('unverified');

  const EvidenceStatus(this.stableId);
  final String stableId;
}

final class ProfileDisplay {
  /// Localisation keys, never sentences: UI text lives outside the engine.
  final String labelKey;
  final String familyLabelKey;

  const ProfileDisplay({required this.labelKey, required this.familyLabelKey});
}

final class EcuHardware {
  final String mcu;

  /// Exact part numbers. Empty means UNKNOWN, never "any".
  final List<String> partNumbers;

  EcuHardware({required this.mcu, required Iterable<String> partNumbers})
      : partNumbers = List.unmodifiable(partNumbers);
}

final class RomRegion {
  final AddressInterval interval;
  final RomRegionKind kind;

  const RomRegion({required this.interval, required this.kind});
}

final class RomGeometry {
  final int totalSize;

  /// Ascending, touching, and covering `[0, totalSize)` exactly.
  final List<RomRegion> regions;

  RomGeometry({required this.totalSize, required Iterable<RomRegion> regions})
      : regions = List.unmodifiable(regions);
}

final class EcuAddressing {
  final EcuBus bus;

  /// Three uppercase hex digits.
  final String requestId;
  final String responseId;

  const EcuAddressing({
    required this.bus,
    required this.requestId,
    required this.responseId,
  });
}

/// The vehicles a profile applies to. Each empty list means UNKNOWN: it is
/// never read as "all", and an unknown value can never be confirmed.
final class ProfileApplicability {
  final List<String> markets;
  final List<int> modelYears;
  final List<EcuTransmission> transmissions;

  ProfileApplicability({
    required Iterable<String> markets,
    required Iterable<int> modelYears,
    required Iterable<EcuTransmission> transmissions,
  })  : markets = List.unmodifiable(markets),
        modelYears = List.unmodifiable(modelYears),
        transmissions = List.unmodifiable(transmissions);
}

final class EvidenceClaim {
  /// A stable claim code, not a sentence.
  final String claim;
  final EvidenceStatus status;
  final String sourceUrl;
  final String sourceRevision;
  final String sourcePath;

  const EvidenceClaim({
    required this.claim,
    required this.status,
    required this.sourceUrl,
    required this.sourceRevision,
    required this.sourcePath,
  });

  @override
  bool operator ==(Object other) =>
      other is EvidenceClaim &&
      claim == other.claim &&
      status == other.status &&
      sourceUrl == other.sourceUrl &&
      sourceRevision == other.sourceRevision &&
      sourcePath == other.sourcePath;

  @override
  int get hashCode =>
      Object.hash(claim, status, sourceUrl, sourceRevision, sourcePath);
}

final class OperationGrant {
  final EvidenceQualificationTier qualification;
  final List<EvidenceClaim> evidence;

  OperationGrant({
    required this.qualification,
    required Iterable<EvidenceClaim> evidence,
  }) : evidence = List.unmodifiable(evidence);
}

final class ProfileSource {
  final String url;
  final String revision;
  final String licence;

  const ProfileSource({
    required this.url,
    required this.revision,
    required this.licence,
  });
}

final class ProfileRevisionRef {
  final String profileId;
  final int revision;

  const ProfileRevisionRef({required this.profileId, required this.revision});

  @override
  bool operator ==(Object other) =>
      other is ProfileRevisionRef &&
      profileId == other.profileId &&
      revision == other.revision;

  @override
  int get hashCode => Object.hash(profileId, revision);

  @override
  String toString() => '$profileId@$revision';
}

/// Where a tier stands, lowest first. Written out instead of using the enum
/// index so that inserting a tier upstream cannot silently reorder grants.
int qualificationRank(EvidenceQualificationTier tier) => switch (tier) {
      EvidenceQualificationTier.syntheticFixture => 0,
      EvidenceQualificationTier.needsSource => 1,
      EvidenceQualificationTier.needsBench => 2,
      EvidenceQualificationTier.benchQualified => 3,
      EvidenceQualificationTier.vehicleQualified => 4,
    };

/// One exact ECU tuple and what may be done with it.
final class EcuProfile {
  static const int supportedSchemaVersion = 1;

  /// Largest profile document accepted, in UTF-16 code units.
  static const int maxDocumentLength = 256 * 1024;

  final String profileId;
  final int schemaVersion;
  final int revision;
  final ProfileDisplay display;
  final String family;
  final EcuHardware hardware;
  final RomGeometry romGeometry;
  final EcuAddressing addressing;
  final ProfileApplicability applicability;

  /// Exact calibration ids. Empty means none has been verified, and then the
  /// profile can never be matched to a vehicle.
  final List<String> calibrationIds;

  /// An operation missing from this map is NOT granted.
  final Map<EcuStudioOperation, OperationGrant> operations;
  final List<ProfileSource> sources;
  final ProfileRevisionRef? supersedes;
  final bool isRevoked;
  final String canonicalHash;

  EcuProfile._({
    required this.profileId,
    required this.schemaVersion,
    required this.revision,
    required this.display,
    required this.family,
    required this.hardware,
    required this.romGeometry,
    required this.addressing,
    required this.applicability,
    required List<String> calibrationIds,
    required Map<EcuStudioOperation, OperationGrant> operations,
    required List<ProfileSource> sources,
    required this.supersedes,
    required this.isRevoked,
    required this.canonicalHash,
  })  : calibrationIds = List.unmodifiable(calibrationIds),
        operations = Map.unmodifiable(operations),
        sources = List.unmodifiable(sources);

  ProfileRevisionRef get ref =>
      ProfileRevisionRef(profileId: profileId, revision: revision);

  /// The tier [operation] is granted at, or null when it is not granted.
  EvidenceQualificationTier? qualificationFor(EcuStudioOperation operation) =>
      operations[operation]?.qualification;

  /// Whether this profile is a fixture. The parser rejects a profile that
  /// mixes fixture grants with real ones, so one fixture grant marks all.
  bool get isSynthetic => operations.values.any(
        (grant) =>
            grant.qualification == EvidenceQualificationTier.syntheticFixture,
      );

  /// Whether this revision grants a programming-class operation at a higher
  /// tier than [previous] did while presenting the same evidence for it.
  ///
  /// GitLab #146: a profile update must not silently expand programming
  /// rights. A higher tier is acceptable only when the evidence list for that
  /// operation changed, which is what puts the change in front of a reviewer.
  bool broadensProgrammingRights(EcuProfile previous) {
    for (final operation in EcuStudioOperation.values) {
      if (operation.risk != OperationRisk.program) continue;
      final now = operations[operation];
      if (now == null) continue;
      final before = previous.operations[operation];
      final rankBefore =
          before == null ? -1 : qualificationRank(before.qualification);
      if (qualificationRank(now.qualification) <= rankBefore) continue;
      final evidenceBefore = before?.evidence ?? const <EvidenceClaim>[];
      if (_sameEvidence(now.evidence, evidenceBefore)) return true;
    }
    return false;
  }

  static bool _sameEvidence(List<EvidenceClaim> a, List<EvidenceClaim> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// Canonical form of a decoded profile document: keys sorted at every
  /// level, no whitespace, `canonical_hash` removed from the top level.
  ///
  /// Only objects, lists, strings of printable ASCII, integers, booleans and
  /// null are accepted. A double or a non-ASCII string has more than one
  /// spelling, and two spellings of one profile would have two hashes.
  static String canonicalJson(Map<String, Object?> document) {
    final buffer = StringBuffer();
    _writeCanonical(
      {
        for (final entry in document.entries)
          if (entry.key != 'canonical_hash') entry.key: entry.value,
      },
      buffer,
      r'$',
    );
    return buffer.toString();
  }

  /// SHA-256 of [canonicalJson] as lowercase hex.
  static String computeCanonicalHash(Map<String, Object?> document) =>
      sha256Hex(utf8.encode(canonicalJson(document)));

  static void _writeCanonical(Object? value, StringBuffer out, String path) {
    if (value == null || value is bool || value is int) {
      out.write(value);
    } else if (value is String) {
      _requireAscii(value, path);
      out.write(jsonEncode(value));
    } else if (value is List) {
      out.write('[');
      for (var i = 0; i < value.length; i++) {
        if (i > 0) out.write(',');
        _writeCanonical(value[i], out, '$path[$i]');
      }
      out.write(']');
    } else if (value is Map) {
      final keys = <String>[];
      for (final key in value.keys) {
        if (key is! String) {
          throw EcuProfileFormatException(
            EcuProfileRejection.nonCanonicalContent,
            path,
          );
        }
        _requireAscii(key, path);
        keys.add(key);
      }
      keys.sort();
      out.write('{');
      for (var i = 0; i < keys.length; i++) {
        if (i > 0) out.write(',');
        out.write(jsonEncode(keys[i]));
        out.write(':');
        _writeCanonical(value[keys[i]], out, '$path.${keys[i]}');
      }
      out.write('}');
    } else {
      throw EcuProfileFormatException(
        EcuProfileRejection.nonCanonicalContent,
        path,
      );
    }
  }

  static void _requireAscii(String value, String path) {
    for (var i = 0; i < value.length; i++) {
      final unit = value.codeUnitAt(i);
      if (unit < 0x20 || unit > 0x7E) {
        throw EcuProfileFormatException(
          EcuProfileRejection.nonCanonicalContent,
          path,
        );
      }
    }
  }

  /// Parses and validates one profile document.
  static EcuProfile fromJsonString(String source) {
    if (source.length > maxDocumentLength) {
      throw const EcuProfileFormatException(
        EcuProfileRejection.inputTooLarge,
        r'$',
      );
    }
    final Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException {
      throw const EcuProfileFormatException(
        EcuProfileRejection.invalidJson,
        r'$',
      );
    }
    return fromJson(decoded);
  }

  /// Validates a decoded profile document. Throws
  /// [EcuProfileFormatException]; never a cast error.
  static EcuProfile fromJson(Object? json) {
    // Checked before anything else is interpreted, including the key list:
    // a newer schema may add keys or give an existing key another meaning,
    // and the useful answer then is "wrong version", not "unknown key".
    if (json is Map) {
      // `is int` first: in Dart the double 1.0 equals the integer 1.
      final declared = json['schema_version'];
      if (declared is! int || declared != supportedSchemaVersion) {
        throw const EcuProfileFormatException(
          EcuProfileRejection.unsupportedSchemaVersion,
          r'$.schema_version',
        );
      }
    }
    final root = _object(json, r'$', const {
      'profile_id',
      'schema_version',
      'revision',
      'display',
      'family',
      'hardware',
      'rom_geometry',
      'addressing',
      'applicability',
      'calibration_ids',
      'operations',
      'sources',
      'supersedes',
      'is_revoked',
      'canonical_hash',
    });

    final schemaVersion = _int(root, 'schema_version', r'$');

    final canonicalHash = _string(root, 'canonical_hash', r'$');
    if (!isSha256Hex(canonicalHash) ||
        computeCanonicalHash(root) != canonicalHash) {
      throw const EcuProfileFormatException(
        EcuProfileRejection.hashMismatch,
        r'$.canonical_hash',
      );
    }

    final profileId = _pattern(root, 'profile_id', r'$', _identifier);
    final revision = _int(root, 'revision', r'$');
    if (revision < 1) {
      throw const EcuProfileFormatException(
        EcuProfileRejection.invalidValue,
        r'$.revision',
      );
    }

    final displayJson = _object(
      root['display'],
      r'$.display',
      const {'label_key', 'family_label_key'},
    );
    final display = ProfileDisplay(
      labelKey: _pattern(displayJson, 'label_key', r'$.display', _labelKey),
      familyLabelKey:
          _pattern(displayJson, 'family_label_key', r'$.display', _labelKey),
    );

    final hardwareJson = _object(
      root['hardware'],
      r'$.hardware',
      const {'mcu', 'part_numbers'},
    );
    final hardware = EcuHardware(
      mcu: _pattern(hardwareJson, 'mcu', r'$.hardware', _token),
      partNumbers: _uniqueStrings(
        hardwareJson,
        'part_numbers',
        r'$.hardware',
        _token,
        EcuProfileRejection.invalidValue,
      ),
    );

    final sources = _parseSources(root);
    final operations = _parseOperations(root, sources);

    final isRevoked = root['is_revoked'];
    if (isRevoked is! bool) {
      throw EcuProfileFormatException(
        root.containsKey('is_revoked')
            ? EcuProfileRejection.wrongType
            : EcuProfileRejection.missingKey,
        r'$.is_revoked',
      );
    }

    return EcuProfile._(
      profileId: profileId,
      schemaVersion: schemaVersion,
      revision: revision,
      display: display,
      family: _pattern(root, 'family', r'$', _identifier),
      hardware: hardware,
      romGeometry: _parseGeometry(root),
      addressing: _parseAddressing(root),
      applicability: _parseApplicability(root),
      calibrationIds: _uniqueStrings(
        root,
        'calibration_ids',
        r'$',
        _calibrationId,
        EcuProfileRejection.wildcardCalibrationId,
      ),
      operations: operations,
      sources: sources,
      supersedes: _parseSupersedes(root, profileId, revision),
      isRevoked: isRevoked,
      canonicalHash: canonicalHash,
    );
  }

  /// The document form, including the stored hash.
  Map<String, Object?> toJson() => {
        'profile_id': profileId,
        'schema_version': schemaVersion,
        'revision': revision,
        'display': {
          'label_key': display.labelKey,
          'family_label_key': display.familyLabelKey,
        },
        'family': family,
        'hardware': {
          'mcu': hardware.mcu,
          'part_numbers': [...hardware.partNumbers],
        },
        'rom_geometry': {
          'total_size': romGeometry.totalSize,
          'regions': [
            for (final region in romGeometry.regions)
              {
                'interval': region.interval.toJson(),
                'kind': region.kind.stableId,
              },
          ],
        },
        'addressing': {
          'bus': addressing.bus.stableId,
          'request_id': addressing.requestId,
          'response_id': addressing.responseId,
        },
        'applicability': {
          'markets': [...applicability.markets],
          'model_years': [...applicability.modelYears],
          'transmissions': [
            for (final t in applicability.transmissions) t.stableId,
          ],
        },
        'calibration_ids': [...calibrationIds],
        'operations': {
          for (final entry in operations.entries)
            entry.key.stableId: {
              'qualification': entry.value.qualification.name,
              'evidence': [
                for (final claim in entry.value.evidence)
                  {
                    'claim': claim.claim,
                    'status': claim.status.stableId,
                    'source_url': claim.sourceUrl,
                    'source_revision': claim.sourceRevision,
                    'source_path': claim.sourcePath,
                  },
              ],
            },
        },
        'sources': [
          for (final source in sources)
            {
              'url': source.url,
              'revision': source.revision,
              'licence': source.licence,
            },
        ],
        'supersedes': supersedes == null
            ? null
            : {
                'profile_id': supersedes!.profileId,
                'revision': supersedes!.revision,
              },
        'is_revoked': isRevoked,
        'canonical_hash': canonicalHash,
      };

  // ---------------------------------------------------------------------
  // Parsing helpers. Each names the path it rejects.

  static const int _maxListLength = 64;
  static const int _maxRomSize = 64 * 1024 * 1024;

  static final RegExp _identifier = RegExp(r'^[a-z0-9_]{1,64}$');
  static final RegExp _labelKey = RegExp(r'^[a-z0-9_.]{1,96}$');
  static final RegExp _token = RegExp(r'^[A-Za-z0-9_-]{1,32}$');
  static final RegExp _canId = RegExp(r'^[0-9A-F]{3}$');

  /// An allowlist, not a list of banned characters: letters, digits, `_`,
  /// `-` and single interior spaces, at most the 16 characters service 09
  /// can carry. `*`, `?`, `%`, `.` and every regex character fall outside
  /// it, so no spelling of a pattern or of a prefix match can be stored.
  static final RegExp _calibrationId =
      RegExp(r'^(?=.{1,16}$)[A-Za-z0-9_-]+( [A-Za-z0-9_-]+)*$');
  static final RegExp _printable = RegExp(r'^[\x21-\x7E]([\x20-\x7E]{0,254}[\x21-\x7E])?$');

  static Map<String, Object?> _object(
    Object? value,
    String path,
    Set<String> allowed,
  ) {
    if (value is! Map) {
      throw EcuProfileFormatException(EcuProfileRejection.notAnObject, path);
    }
    final result = <String, Object?>{};
    for (final entry in value.entries) {
      final key = entry.key;
      if (key is! String || !allowed.contains(key)) {
        throw EcuProfileFormatException(
          EcuProfileRejection.unknownKey,
          '$path.$key',
        );
      }
      result[key] = entry.value;
    }
    for (final key in allowed) {
      if (!result.containsKey(key)) {
        throw EcuProfileFormatException(
          EcuProfileRejection.missingKey,
          '$path.$key',
        );
      }
    }
    return result;
  }

  static int _int(Map<String, Object?> map, String key, String path) {
    final value = map[key];
    if (value is! int) {
      throw EcuProfileFormatException(
        EcuProfileRejection.wrongType,
        '$path.$key',
      );
    }
    return value;
  }

  static String _string(Map<String, Object?> map, String key, String path) {
    final value = map[key];
    if (value is! String) {
      throw EcuProfileFormatException(
        EcuProfileRejection.wrongType,
        '$path.$key',
      );
    }
    return value;
  }

  static String _pattern(
    Map<String, Object?> map,
    String key,
    String path,
    RegExp pattern, [
    EcuProfileRejection rejection = EcuProfileRejection.invalidValue,
  ]) {
    final value = _string(map, key, path);
    if (!pattern.hasMatch(value)) {
      throw EcuProfileFormatException(rejection, '$path.$key');
    }
    return value;
  }

  static List<Object?> _list(
    Map<String, Object?> map,
    String key,
    String path,
  ) {
    final value = map[key];
    if (value is! List) {
      throw EcuProfileFormatException(
        EcuProfileRejection.wrongType,
        '$path.$key',
      );
    }
    if (value.length > _maxListLength) {
      throw EcuProfileFormatException(
        EcuProfileRejection.invalidValue,
        '$path.$key',
      );
    }
    return List<Object?>.from(value);
  }

  static List<String> _uniqueStrings(
    Map<String, Object?> map,
    String key,
    String path,
    RegExp pattern,
    EcuProfileRejection rejection,
  ) {
    final result = <String>[];
    final items = _list(map, key, path);
    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      if (item is! String) {
        throw EcuProfileFormatException(
          EcuProfileRejection.wrongType,
          '$path.$key[$i]',
        );
      }
      if (!pattern.hasMatch(item)) {
        throw EcuProfileFormatException(rejection, '$path.$key[$i]');
      }
      if (result.contains(item)) {
        throw EcuProfileFormatException(
          EcuProfileRejection.duplicateValue,
          '$path.$key[$i]',
        );
      }
      result.add(item);
    }
    return result;
  }

  static RomGeometry _parseGeometry(Map<String, Object?> root) {
    const path = r'$.rom_geometry';
    final json = _object(
      root['rom_geometry'],
      path,
      const {'total_size', 'regions'},
    );
    final totalSize = _int(json, 'total_size', path);
    if (totalSize <= 0 || totalSize > _maxRomSize) {
      throw const EcuProfileFormatException(
        EcuProfileRejection.invalidGeometry,
        '$path.total_size',
      );
    }
    final regions = <RomRegion>[];
    final items = _list(json, 'regions', path);
    var cursor = 0;
    for (var i = 0; i < items.length; i++) {
      final regionPath = '$path.regions[$i]';
      final regionJson =
          _object(items[i], regionPath, const {'interval', 'kind'});
      final intervalJson = _object(
        regionJson['interval'],
        '$regionPath.interval',
        const {'start', 'length'},
      );
      final AddressInterval interval;
      try {
        interval = AddressInterval.fromJson(intervalJson);
      } on FormatException {
        throw EcuProfileFormatException(
          EcuProfileRejection.invalidGeometry,
          '$regionPath.interval',
        );
      }
      // Regions must tile the image in order. A gap would be bytes of
      // unknown kind, and an overlap would give one byte two kinds.
      if (interval.start != cursor || interval.end > totalSize) {
        throw EcuProfileFormatException(
          EcuProfileRejection.invalidGeometry,
          '$regionPath.interval',
        );
      }
      cursor = interval.end;
      final kindId = _string(regionJson, 'kind', regionPath);
      final kind = RomRegionKind.values
          .where((value) => value.stableId == kindId)
          .firstOrNull;
      if (kind == null) {
        throw EcuProfileFormatException(
          EcuProfileRejection.invalidGeometry,
          '$regionPath.kind',
        );
      }
      regions.add(RomRegion(interval: interval, kind: kind));
    }
    if (cursor != totalSize) {
      throw const EcuProfileFormatException(
        EcuProfileRejection.invalidGeometry,
        '$path.regions',
      );
    }
    return RomGeometry(totalSize: totalSize, regions: regions);
  }

  static EcuAddressing _parseAddressing(Map<String, Object?> root) {
    const path = r'$.addressing';
    final json = _object(
      root['addressing'],
      path,
      const {'bus', 'request_id', 'response_id'},
    );
    final busId = _string(json, 'bus', path);
    final bus =
        EcuBus.values.where((value) => value.stableId == busId).firstOrNull;
    if (bus == null) {
      throw const EcuProfileFormatException(
        EcuProfileRejection.invalidAddressing,
        '$path.bus',
      );
    }
    final requestId = _pattern(
      json,
      'request_id',
      path,
      _canId,
      EcuProfileRejection.invalidAddressing,
    );
    final responseId = _pattern(
      json,
      'response_id',
      path,
      _canId,
      EcuProfileRejection.invalidAddressing,
    );
    final request = int.parse(requestId, radix: 16);
    final response = int.parse(responseId, radix: 16);
    // 7DF is the functional (whole vehicle) address: a profile that names it
    // addresses every controller, which is a wildcard by another name.
    if (request > 0x7FF ||
        response > 0x7FF ||
        request == 0x7DF ||
        response == 0x7DF ||
        request == response) {
      throw const EcuProfileFormatException(
        EcuProfileRejection.invalidAddressing,
        path,
      );
    }
    return EcuAddressing(
      bus: bus,
      requestId: requestId,
      responseId: responseId,
    );
  }

  static ProfileApplicability _parseApplicability(Map<String, Object?> root) {
    const path = r'$.applicability';
    final json = _object(
      root['applicability'],
      path,
      const {'markets', 'model_years', 'transmissions'},
    );
    final years = <int>[];
    final yearItems = _list(json, 'model_years', path);
    for (var i = 0; i < yearItems.length; i++) {
      final year = yearItems[i];
      if (year is! int) {
        throw EcuProfileFormatException(
          EcuProfileRejection.wrongType,
          '$path.model_years[$i]',
        );
      }
      if (year < 1980 || year > 2100) {
        throw EcuProfileFormatException(
          EcuProfileRejection.invalidValue,
          '$path.model_years[$i]',
        );
      }
      if (years.contains(year)) {
        throw EcuProfileFormatException(
          EcuProfileRejection.duplicateValue,
          '$path.model_years[$i]',
        );
      }
      years.add(year);
    }
    final transmissions = <EcuTransmission>[];
    final transmissionIds = _uniqueStrings(
      json,
      'transmissions',
      path,
      _identifier,
      EcuProfileRejection.invalidValue,
    );
    for (var i = 0; i < transmissionIds.length; i++) {
      final match = EcuTransmission.values
          .where((value) => value.stableId == transmissionIds[i])
          .firstOrNull;
      if (match == null) {
        throw EcuProfileFormatException(
          EcuProfileRejection.invalidValue,
          '$path.transmissions[$i]',
        );
      }
      transmissions.add(match);
    }
    return ProfileApplicability(
      markets: _uniqueStrings(
        json,
        'markets',
        path,
        _identifier,
        EcuProfileRejection.invalidValue,
      ),
      modelYears: years,
      transmissions: transmissions,
    );
  }

  static List<ProfileSource> _parseSources(Map<String, Object?> root) {
    final sources = <ProfileSource>[];
    final items = _list(root, 'sources', r'$');
    for (var i = 0; i < items.length; i++) {
      final path = '\$.sources[$i]';
      final json =
          _object(items[i], path, const {'url', 'revision', 'licence'});
      final source = ProfileSource(
        url: _httpsUrl(json, 'url', path),
        revision: _pattern(json, 'revision', path, _printable),
        licence: _pattern(json, 'licence', path, _printable),
      );
      if (sources.any(
        (s) => s.url == source.url && s.revision == source.revision,
      )) {
        throw EcuProfileFormatException(
          EcuProfileRejection.duplicateValue,
          path,
        );
      }
      sources.add(source);
    }
    return sources;
  }

  static String _httpsUrl(Map<String, Object?> map, String key, String path) {
    final value = _pattern(map, key, path, _printable);
    final uri = Uri.tryParse(value);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      throw EcuProfileFormatException(
        EcuProfileRejection.invalidValue,
        '$path.$key',
      );
    }
    return value;
  }

  static Map<EcuStudioOperation, OperationGrant> _parseOperations(
    Map<String, Object?> root,
    List<ProfileSource> sources,
  ) {
    const path = r'$.operations';
    final json = root['operations'];
    if (json is! Map) {
      throw const EcuProfileFormatException(
        EcuProfileRejection.notAnObject,
        path,
      );
    }
    final operations = <EcuStudioOperation, OperationGrant>{};
    for (final entry in json.entries) {
      final key = entry.key;
      final operation =
          key is String ? EcuStudioOperation.fromStableId(key) : null;
      if (operation == null) {
        throw EcuProfileFormatException(
          EcuProfileRejection.unknownOperation,
          '$path.$key',
        );
      }
      final grantPath = '$path.$key';
      final grantJson = _object(
        entry.value,
        grantPath,
        const {'qualification', 'evidence'},
      );
      final tierName = _string(grantJson, 'qualification', grantPath);
      final tier = EvidenceQualificationTier.values
          .where((value) => value.name == tierName)
          .firstOrNull;
      if (tier == null) {
        throw EcuProfileFormatException(
          EcuProfileRejection.unknownQualification,
          '$grantPath.qualification',
        );
      }
      final evidence = <EvidenceClaim>[];
      final items = _list(grantJson, 'evidence', grantPath);
      for (var i = 0; i < items.length; i++) {
        final claimPath = '$grantPath.evidence[$i]';
        final claimJson = _object(items[i], claimPath, const {
          'claim',
          'status',
          'source_url',
          'source_revision',
          'source_path',
        });
        final statusId = _string(claimJson, 'status', claimPath);
        final status = EvidenceStatus.values
            .where((value) => value.stableId == statusId)
            .firstOrNull;
        if (status == null) {
          throw EcuProfileFormatException(
            EcuProfileRejection.invalidValue,
            '$claimPath.status',
          );
        }
        final claim = EvidenceClaim(
          claim: _pattern(claimJson, 'claim', claimPath, _identifier),
          status: status,
          sourceUrl: _httpsUrl(claimJson, 'source_url', claimPath),
          sourceRevision:
              _pattern(claimJson, 'source_revision', claimPath, _printable),
          sourcePath:
              _pattern(claimJson, 'source_path', claimPath, _printable),
        );
        // Evidence that cites a source the profile does not list cannot be
        // traced to a revision and a licence.
        if (!sources.any(
          (s) => s.url == claim.sourceUrl && s.revision == claim.sourceRevision,
        )) {
          throw EcuProfileFormatException(
            EcuProfileRejection.unlistedSource,
            claimPath,
          );
        }
        evidence.add(claim);
      }
      final rank = qualificationRank(tier);
      final needsEvidence =
          rank >= qualificationRank(EvidenceQualificationTier.needsBench);
      final needsConfirmed =
          rank >= qualificationRank(EvidenceQualificationTier.benchQualified);
      // A tier that says a source was reviewed must name it, and a tier that
      // says something was qualified must hold at least one confirmed claim.
      if ((needsEvidence && evidence.isEmpty) ||
          (needsConfirmed &&
              !evidence.any((c) => c.status == EvidenceStatus.confirmed))) {
        throw EcuProfileFormatException(
          EcuProfileRejection.missingEvidence,
          '$grantPath.evidence',
        );
      }
      operations[operation] =
          OperationGrant(qualification: tier, evidence: evidence);
    }
    final synthetic = operations.values
        .where(
          (grant) =>
              grant.qualification ==
              EvidenceQualificationTier.syntheticFixture,
        )
        .length;
    if (synthetic != 0 && synthetic != operations.length) {
      throw const EcuProfileFormatException(
        EcuProfileRejection.mixedSyntheticQualification,
        path,
      );
    }
    return operations;
  }

  static ProfileRevisionRef? _parseSupersedes(
    Map<String, Object?> root,
    String profileId,
    int revision,
  ) {
    const path = r'$.supersedes';
    if (root['supersedes'] == null) return null;
    final json = _object(
      root['supersedes'],
      path,
      const {'profile_id', 'revision'},
    );
    final ref = ProfileRevisionRef(
      profileId: _pattern(json, 'profile_id', path, _identifier),
      revision: _int(json, 'revision', path),
    );
    // A revision replaces an older one. Naming itself or a later revision of
    // the same profile would make "which one is current" circular.
    if (ref.revision < 1 ||
        (ref.profileId == profileId && ref.revision >= revision)) {
      throw const EcuProfileFormatException(
        EcuProfileRejection.invalidSupersedes,
        path,
      );
    }
    return ref;
  }
}
