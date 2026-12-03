library;

import 'dart:typed_data';

import '../../core/address_interval.dart';
import 'rom_backup_manifest.dart';
import 'rom_image.dart';

/// Bytes and coverage delivered by the simulator. Only its accumulator can
/// issue this receipt. A device origin will be added with the wire backend
/// under #143. Until then workspace flash review (W1) is never eligible.
final class ReadbackAcquisition {
  final RomImage image;
  final List<RomCoverageSegment> coverage;

  ReadbackAcquisition._(this.image, List<RomCoverageSegment> segments)
    : coverage = List.unmodifiable(segments);
}

/// Why a chunk was refused by [RomReadbackAccumulator.addChunk].
enum RomReadbackChunkRejection {
  /// The data is not as long as the read that was asked for (or is empty).
  wrongLength,

  /// The chunk does not lie inside `[0, totalLength)`.
  outOfRange,

  /// An element is not a byte.
  nonByteValue,

  /// The chunk covers bytes read before and disagrees with them. Neither
  /// read can be trusted, so neither is preferred.
  conflictsWithEarlierRead,
}

/// A chunk the accumulator did not take. Its state is unchanged.
final class RomReadbackChunkRejected implements Exception {
  final RomReadbackChunkRejection reason;
  final int offset;

  /// First disagreeing address for
  /// [RomReadbackChunkRejection.conflictsWithEarlierRead].
  final int? conflictAt;

  const RomReadbackChunkRejected(this.reason, this.offset, [this.conflictAt]);

  @override
  String toString() =>
      'RomReadbackChunkRejected($reason, offset: $offset'
      '${conflictAt == null ? '' : ', conflictAt: $conflictAt'})';
}

/// Outcome of a readback. The two cases are separate types so that code
/// wanting a whole image has to name [CompleteReadback]; a partial result
/// cannot be passed where a complete one is required.
///
/// The base type carries no image and no manifest on purpose: both are only
/// reachable after the caller has said which case it is handling.
sealed class RomReadbackResult {
  const RomReadbackResult._();
}

/// The simulator delivered every requested byte.
final class CompleteReadback extends RomReadbackResult {
  final RomImage image;
  final RomBackupManifest manifest;

  const CompleteReadback._(this.image, this.manifest) : super._();
}

/// Some bytes never arrived. They hold [RomReadbackAccumulator.placeholder]
/// in [image] and are `not_read` in [manifest].
final class PartialReadback extends RomReadbackResult {
  /// The unread regions, ascending and merged. Never empty.
  final List<AddressInterval> missing;

  /// The delivered bytes with placeholders in the gaps. Not a ROM image
  /// of the device.
  final RomImage image;
  final RomBackupManifest manifest;

  const PartialReadback._(this.image, this.manifest, this.missing) : super._();
}

/// Collects the chunks of one simulated readback. A device origin will be
/// added together with the wire backend under #143. Until then the workspace
/// flash-review path (W1) is never eligible.
///
/// Used by the mock read path: chunks may come in any order and a session
/// may end early. The result records exactly which bytes were delivered, so
/// an interrupted read can never be stored as a full backup.
final class RomReadbackAccumulator {
  /// Value written where nothing was read. It is a placeholder, not a claim
  /// that the flash is erased there.
  static const int placeholder = 0xFF;

  final int totalLength;
  final Uint8List _data;
  final Uint8List _covered;

  /// Throws [RomImageRejected] when [totalLength] is not a possible image
  /// size.
  RomReadbackAccumulator.simulated(this.totalLength)
    : _data = _allocate(totalLength),
      _covered = Uint8List(totalLength);

  static Uint8List _allocate(int totalLength) {
    if (totalLength <= 0) {
      throw RomImageRejected(RomImageRejection.empty, totalLength);
    }
    if (totalLength > RomImage.maxLength) {
      throw RomImageRejected(RomImageRejection.oversize, totalLength);
    }
    return Uint8List(totalLength)..fillRange(0, totalLength, placeholder);
  }

  /// Records [bytes] as the answer to a read of [requestedLength] bytes at
  /// [offset].
  ///
  /// A chunk that repeats earlier bytes exactly is accepted (a retried
  /// read). Throws [RomReadbackChunkRejected] otherwise; a refused chunk
  /// changes nothing.
  void addChunk({
    required int offset,
    required int requestedLength,
    required List<int> bytes,
  }) {
    if (requestedLength <= 0 || bytes.length != requestedLength) {
      throw RomReadbackChunkRejected(
        RomReadbackChunkRejection.wrongLength,
        offset,
      );
    }
    if (offset < 0 || offset > totalLength - requestedLength) {
      throw RomReadbackChunkRejected(
        RomReadbackChunkRejection.outOfRange,
        offset,
      );
    }
    for (var i = 0; i < requestedLength; i++) {
      final value = bytes[i];
      if (value < 0 || value > 0xFF) {
        throw RomReadbackChunkRejected(
          RomReadbackChunkRejection.nonByteValue,
          offset,
        );
      }
      if (_covered[offset + i] == 1 && _data[offset + i] != value) {
        throw RomReadbackChunkRejected(
          RomReadbackChunkRejection.conflictsWithEarlierRead,
          offset,
          offset + i,
        );
      }
    }
    _data.setRange(offset, offset + requestedLength, bytes);
    _covered.fillRange(offset, offset + requestedLength, 1);
  }

  List<AddressInterval> _runs(int flag) {
    final runs = <AddressInterval>[];
    var start = -1;
    for (var i = 0; i <= totalLength; i++) {
      final inRun = i < totalLength && _covered[i] == flag;
      if (inRun && start < 0) start = i;
      if (!inRun && start >= 0) {
        runs.add(AddressInterval.fromBounds(start, i));
        start = -1;
      }
    }
    return List.unmodifiable(runs);
  }

  /// Regions delivered so far, ascending and merged.
  List<AddressInterval> get coveredIntervals => _runs(1);

  /// Regions not delivered yet, ascending and merged.
  List<AddressInterval> get missingIntervals => _runs(0);

  /// Builds the image and its manifest from what has arrived.
  ///
  /// A partial pass stays unverified. Delivered fixture bytes have unknown
  /// device provenance. Metadata cannot change the source of the pass.
  RomReadbackResult finish({
    required RomToolInfo tool,
    required String capturedAt,
    RomAdapterInfo? adapter,
    RomProfileRef? profile,
    String? calibrationFingerprint,
    String? notes,
  }) {
    final image = RomImage.fromBytes(_data);
    final coverage = <RomCoverageSegment>[];
    var start = 0;
    for (var i = 1; i <= totalLength; i++) {
      if (i < totalLength && _covered[i] == _covered[start]) continue;
      if (coverage.length == RomBackupManifest.maxCoverageSegments) {
        throw const RomManifestRejected(
          RomManifestRejection.coverageTooManySegments,
          'coverage',
        );
      }
      coverage.add(
        RomCoverageSegment(
          interval: AddressInterval.fromBounds(start, i),
          kind: _covered[start] == 0
              ? RomCoverageKind.notRead
              : RomCoverageKind.unknownProvenance,
        ),
      );
      start = i;
    }
    final manifest = RomBackupManifest.fromAcquisition(
      ReadbackAcquisition._(image, coverage),
      tool: tool,
      capturedAt: capturedAt,
      adapter: adapter,
      profile: profile,
      calibrationFingerprint: calibrationFingerprint,
      notes: notes,
    );
    final missing = missingIntervals;
    return missing.isEmpty
        ? CompleteReadback._(image, manifest)
        : PartialReadback._(image, manifest, missing);
  }
}
