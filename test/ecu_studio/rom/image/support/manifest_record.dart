library;

import 'package:torque_obd/ecu_studio/rom/image/rom_backup_manifest.dart';

/// A historical schema-v1 document. It supplies no in-process evidence.
RomBackupManifest storedManifest({
  required String imageSha256,
  required int imageLength,
  required RomImageOrigin origin,
  required List<RomCoverageSegment> coverage,
  required RomToolInfo tool,
  required String capturedAt,
  RomAdapterInfo? adapter,
  RomProfileRef? profile,
  String? calibrationFingerprint,
  RomVerification verification = RomVerification.unverified,
  String? baselineSha256,
  String? parentImageSha256,
  String? notes,
}) => RomBackupManifest.fromJson({
  'schema_version': 1,
  'image_sha256': imageSha256,
  'image_length': imageLength,
  'origin': origin.stableId,
  'coverage': [for (final item in coverage) item.toJson()],
  'tool': tool.toJson(),
  'adapter': adapter?.toJson(),
  'profile': profile?.toJson(),
  'calibration_fingerprint': calibrationFingerprint,
  'verification': verification.stableId,
  'baseline_sha256': baselineSha256,
  'captured_at': capturedAt,
  'parent_image_sha256': parentImageSha256,
  'notes': notes,
});
