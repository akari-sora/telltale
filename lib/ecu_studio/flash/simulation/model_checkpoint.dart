library;

import 'dart:convert';
import 'dart:typed_data';

import '../../core/content_hash.dart';
import '../programming_journal.dart';
import 'simulated_ecu.dart';
import 'simulated_history_archive.dart';

/// Directory loss and file loss both close the engine gate. The operator
/// needs to know which part of the saved rehearsal to restore.
typedef SimulatorJournalSnapshot = ({JournalStoreContent content, bool directoryMissing});

/// Private simulator storage. The programming journal itself stays an audit
/// of session transitions. Neither file contains a job or an authorization.
abstract interface class SimulatorJournalStore implements JournalStore {
  Future<SimulatorJournalSnapshot> readSnapshot();

  Future<String?> readModel();

  /// Compare and replace the model. For an explicit recipe, also compare
  /// the journal tail and durably log the request before installing the model.
  Future<void> saveModel(
    String? expected,
    String next, {
    SimulatedRecipeRequest? recipe,
  });

  /// An observation can only close the history against the model it examined.
  Future<int> appendObserved(String line, String expectedModel);

  /// Preserve the confirmed history and checkpoint before opening a new journal.
  Future<bool> archiveSimulator(
    List<String> expectedLines, String? expectedModel, SimulatedHistoryArchive receipt,
  );

  /// An explicit reset clears both files only if both still match.
  Future<bool> resetSimulator(JournalStoreContent expected, String? expectedModel);
}

bool followsObservedSession(String line, List<String> history) {
  if (history.isEmpty) return false;
  final before = JournalRecord.parse(history.last);
  final next = JournalRecord.parse(line);
  return before.sessionId == next.sessionId &&
      before.sequence + 1 == next.sequence &&
      before.resolution == null &&
      next.resolution == RecoveryResolution.observed &&
      before.target?.matches(next.target) == true;
}

final class SimulatedRecipeRequest {
  const SimulatedRecipeRequest(this.boundary, this.expectedLines, this.recipeId);
  final JournalRecord boundary;
  final List<String> expectedLines;
  final String recipeId;

  bool matches(List<String> current) => sameJournalLines(current, expectedLines);

  String encode() => jsonEncode({
    'simulated': true,
    'session_id': boundary.sessionId,
    'after_sequence': boundary.sequence,
    'requested_recipe': recipeId,
  });
}

/// A checksum covers the mode, unit, session and recipe status as well as the
/// bytes. A truncated or mismatched snapshot supplies no observation evidence.
final class ModelCheckpoint {
  ModelCheckpoint._(
    this.sessionId, this.unit, this.flash, this.programming, this.supply,
    this.recipeApplied,
  );
  final String sessionId;
  final String unit;
  final Uint8List flash;
  final bool programming;
  final int supply;
  final bool recipeApplied;

  static String capture(
    String sessionId,
    SimulatedEcu ecu, {
    required bool recipeApplied,
  }) {
    final body = jsonEncode([
      1,
      sessionId,
      ecu.instanceId,
      ecu.inProgrammingMode,
      ecu.supplyMillivolts,
      recipeApplied,
      base64Encode(ecu.snapshotFlash()),
    ]);
    return jsonEncode([sha256Hex(utf8.encode(body)), body]);
  }

  static ModelCheckpoint? parse(String? raw, int flashSize) {
    if (raw == null) return null;
    try {
      if (jsonDecode(raw) case [final String digest, final String body]) {
        if (sha256Hex(utf8.encode(body)) != digest) return null;
        if (jsonDecode(body) case [
          1, final String session, final String unit, final bool mode,
          final int supply, final bool applied, final String data,
        ]) {
          if (!isProgrammingSessionId(session) ||
              unit.isEmpty ||
              unit.length > 64 ||
              data.length != ((flashSize + 2) ~/ 3) * 4) {
            return null;
          }
          final flash = base64Decode(data);
          if (flash.length == flashSize) {
            return ModelCheckpoint._(session, unit, flash, mode, supply, applied);
          }
        }
      }
    } on FormatException {
      return null;
    }
    return null;
  }
}
