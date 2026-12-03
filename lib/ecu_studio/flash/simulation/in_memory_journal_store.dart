library;

import '../programming_journal.dart';
import 'model_checkpoint.dart';
import 'simulated_history_archive.dart';

// A journal store in memory whose failures can be scripted, standing in for
// a file that is flushed before append returns.
//
// "Durable" here means: in [lines]. A line that was not fully stored is
// kept as the torn fragment a real file would hold after a short write, so
// a restart sees a damaged last line and not a clean journal.

/// How one append goes wrong.
enum JournalFaultMode {
  /// The store throws and keeps nothing of the line.
  appendThrows,

  /// The store keeps the first half of the line and reports that length.
  shortWrite,
}

final class InMemoryJournalStore implements SimulatorJournalStore {
  /// Bounds the store.
  static const int maxLines = 8192;

  final List<String> _lines = [];
  final Map<int, JournalFaultMode> _appendFaults = {};
  int _appendCalls = 0;
  bool _exists = true;
  bool _firstUse = false;

  InMemoryJournalStore();
  InMemoryJournalStore.unprovisioned() : _exists = false, _firstUse = true;
  bool _readThrows = false;
  String? _model;
  final List<String> _recipes = [];

  final _archives = <String, ({List<String> journal, String? model, List<String> recipes})>{};

  @override
  Future<bool> archiveSimulator(
    List<String> expectedLines, String? expectedModel, SimulatedHistoryArchive receipt,
  ) async {
    if (_readThrows || !_exists || expectedModel != _model ||
        !sameJournalLines(_lines, expectedLines) || !receipt.follows(_lines.reversed) ||
        _archives.containsKey(receipt.directoryName)) {
      return false;
    }
    final audit = receipt.encode();
    if (_appendLine(audit) != audit.length) return false;
    _archives[receipt.directoryName] = (
      journal: List.unmodifiable(_lines), model: _model, recipes: List.unmodifiable(_recipes),
    );
    _lines.clear();
    _recipes.clear();
    _model = null;
    return true;
  }

  @override
  Future<String?> readModel() async => _model;

  @override
  Future<void> saveModel(String? expected, String next, {SimulatedRecipeRequest? recipe}) async {
    if (_model != expected || !_exists) throw StateError('model store changed');
    if (recipe != null) {
      if (!recipe.matches(_lines)) throw StateError('recipe history changed');
      _recipes.add(recipe.encode());
    }
    _model = next;
  }

  @override
  Future<int> appendObserved(String line, String expectedModel) async {
    if (_model != expectedModel) throw StateError('observed model changed');
    if (!followsObservedSession(line, _lines)) throw StateError('observed journal changed');
    return append(line);
  }

  /// What a restart would find.
  List<String> get lines => List.unmodifiable(_lines);

  int get appendCalls => _appendCalls;

  /// Makes append number [index] (from 0) fail in [mode].
  void failAppend(int index, JournalFaultMode mode) {
    _appendFaults[index] = mode;
  }

  /// Models the file being gone at restart.
  void deleteFile() {
    _firstUse = false;
    _lines.clear();
    _exists = false;
  }

  /// Models a damaged last line found at restart.
  void corruptLastLine() {
    if (_lines.isEmpty) return;
    final last = _lines.removeLast();
    _lines.add(last.substring(0, last.length ~/ 2));
  }

  set readThrows(bool value) => _readThrows = value;

  @override
  Object get storageIdentity => this;

  @override
  Future<int> append(String line) async => _appendLine(line);

  int _appendLine(String line) {
    if (!_exists) throw StateError('journal missing');
    final index = _appendCalls++;
    switch (_appendFaults[index]) {
      case JournalFaultMode.appendThrows:
        throw StateError('scripted append failure');
      case JournalFaultMode.shortWrite:
        final kept = line.substring(0, line.length ~/ 2);
        _lines.add(kept);
        _exists = true;
        return kept.length;
      case null:
        break;
    }
    if (_lines.length >= maxLines) throw StateError('journal store is full');
    _lines.add(line);
    _exists = true;
    return line.length;
  }

  @override
  Future<SimulatorJournalSnapshot> readSnapshot() async =>
      (content: await readAll(), directoryMissing: false);

  @override
  Future<JournalStoreContent> readAll() async {
    if (_readThrows) throw StateError('scripted read failure');
    if (_firstUse) return const JournalStoreContent.firstUse();
    if (!_exists) return const JournalStoreContent.missing();
    return JournalStoreContent.lines(_lines);
  }

  @override
  Future<bool> replace(JournalStoreContent expected, List<String> lines) =>
      _replace(expected, lines);

  @override
  Future<bool> resetSimulator(JournalStoreContent expected, String? expectedModel) =>
      _replace(expected, const [], reset: true, expectedModel: expectedModel);

  Future<bool> _replace(JournalStoreContent expected, List<String> lines, {
    bool reset = false,
    String? expectedModel,
  }) async {
    if (reset && (!_exists || _model != expectedModel)) return false;
    if (_readThrows ||
        lines.length > maxLines ||
        expected.firstUse != _firstUse ||
        expected.exists != _exists ||
        expected.lines.length != _lines.length) {
      return false;
    }
    for (var i = 0; i < _lines.length; i++) {
      if (expected.lines[i] != _lines[i]) return false;
    }
    _lines
      ..clear()
      ..addAll(lines);
    if (reset) {
      _model = null;
      _recipes.clear();
    }
    _exists = true;
    _firstUse = false;
    return true;
  }
}
