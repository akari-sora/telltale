library;

import 'dart:convert';

import '../programming_journal.dart';

/// A simulator-only audit event. It never counts as a programming transition
/// or an observation that resolved the session.
final class SimulatedHistoryArchive {
  SimulatedHistoryArchive(this.sessionId, this.afterSequence, DateTime time)
      : archivedAt = time.toUtc();

  final String sessionId;
  final int afterSequence;
  final DateTime archivedAt;

  String get directoryName =>
      'archive-${archivedAt.toIso8601String().replaceAll(':', '-')}-$sessionId';

  static final _directoryPattern = RegExp(
    r'^archive-\d{4}-\d{2}-\d{2}T\d{2}-\d{2}-\d{2}\.\d{3}(?:\d{3})?Z-[a-z0-9][a-z0-9-]{7,63}$',
  );
  static bool isArchiveDirectoryName(String name) => _directoryPattern.hasMatch(name);

  String encode() => jsonEncode({
    'event': 'operator_archived_simulated_history',
    'simulated': true,
    'session_id': sessionId,
    'after_sequence': afterSequence,
    'archived_at': archivedAt.toIso8601String(),
  });

  bool follows(Iterable<String> historyNewestFirst) {
    for (final line in historyNewestFirst) {
      try {
        final record = JournalRecord.parse(line);
        return record.simulated && record.resolution == null &&
            record.sessionId == sessionId && record.sequence == afterSequence;
      } on JournalRecordRejected {
        // A torn line is kept verbatim in the archive. It supplies no boundary.
      }
    }
    return false;
  }

  static SimulatedHistoryArchive? atEndOf(List<String> lines) {
    if (lines.length < 2 || !lines.last.startsWith('{"event":"operator_archived_simulated_history",')) {
      return null;
    }
    try {
      if (jsonDecode(lines.last) case {
        'simulated': true, 'session_id': final String id,
        'after_sequence': final int sequence, 'archived_at': final String timestamp,
      }) {
        final time = DateTime.tryParse(timestamp);
        if (isProgrammingSessionId(id) && sequence >= 0 && time != null && time.isUtc) {
          final receipt = SimulatedHistoryArchive(id, sequence, time);
          if (receipt.encode() == lines.last && receipt.follows(lines.reversed.skip(1))) return receipt;
        }
      }
    } on FormatException {
      // An incomplete operator record never authorizes a move.
    }
    return null;
  }
}

bool sameJournalLines(List<String> left, List<String> right) {
  if (left.length != right.length) return false;
  for (var i = 0; i < left.length; i++) {
    if (left[i] != right[i]) return false;
  }
  return true;
}
