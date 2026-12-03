library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ecu_studio/ssm/logger_definition.dart';
import 'logger_engine.dart';
import 'logger_profile.dart';

/// A definition file that parsed.
final class LoggerDefinitionLoaded {
  LoggerDefinitionLoaded({required this.fileName, required this.definition})
    : parameterCount = definition.entries
          .where(
            (e) =>
                e.kind == SsmEntryKind.standardParameter ||
                e.kind == SsmEntryKind.derived,
          )
          .length,
      switchCount = definition.entries
          .where((e) => e.kind == SsmEntryKind.switchBit)
          .length,
      extendedCount = definition.entries
          .where((e) => e.kind == SsmEntryKind.extendedParameter)
          .length;

  /// Base name of the imported file.
  final String fileName;
  final SsmLoggerDefinition definition;

  /// Standard parameters, including derived ones the logger cannot read.
  final int parameterCount;
  final int switchCount;

  /// Parameters the file lists per ECU id.
  final int extendedCount;

  /// First twelve hex digits of the file's SHA-256.
  String get shortSha256 {
    final sha = definition.sourceSha256;
    return sha.length <= 12 ? sha : sha.substring(0, 12);
  }
}

/// Why the last import attempt did not replace the definition.
sealed class LoggerDefinitionIssue {
  const LoggerDefinitionIssue();
}

/// The parser refused the file.
final class LoggerDefinitionRejected extends LoggerDefinitionIssue {
  const LoggerDefinitionRejected({
    required this.fileName,
    required this.reason,
  });

  final String fileName;
  final SsmDefinitionFailure reason;
}

/// The system file picker failed or the file could not be read.
final class LoggerDefinitionPickerFailed extends LoggerDefinitionIssue {
  const LoggerDefinitionPickerFailed();
}

final class LoggerDefinitionState {
  const LoggerDefinitionState({this.loaded, this.loading = false, this.issue});

  /// The definition in use, or null. The app ships none.
  final LoggerDefinitionLoaded? loaded;
  final bool loading;

  /// Outcome of the last attempt when it failed. A failed attempt leaves
  /// [loaded] as it was.
  final LoggerDefinitionIssue? issue;
}

/// Holds the one logger definition the user imported in this app run.
/// Nothing is persisted.
class LoggerDefinitionController extends Notifier<LoggerDefinitionState> {
  @override
  LoggerDefinitionState build() => const LoggerDefinitionState();

  /// Opens the picker and parses the chosen file. Returns false when the
  /// request was refused because an import or a logger operation is running.
  /// A cancelled picker leaves the state untouched.
  Future<bool> import(String dialogTitle) async {
    if (state.loading) return false;
    final engine = ref.read(ecuStudioLoggerEngineProvider);
    if (engine.activity != LoggerEngineActivity.idle) return false;
    final before = state.loaded;
    state = LoggerDefinitionState(loaded: before, loading: true);
    final LoggerPickedFile? picked;
    try {
      picked = await ref.read(ecuStudioLoggerDefinitionPickerProvider)(
        dialogTitle,
      );
    } on Object {
      if (!ref.mounted) return true;
      state = LoggerDefinitionState(
        loaded: before,
        issue: const LoggerDefinitionPickerFailed(),
      );
      return true;
    }
    if (!ref.mounted) return true;
    if (picked == null) {
      state = LoggerDefinitionState(loaded: before);
      return true;
    }
    final bytes = picked.bytes;
    if (bytes == null) {
      state = LoggerDefinitionState(
        loaded: before,
        issue: LoggerDefinitionRejected(
          fileName: picked.name,
          reason: SsmDefinitionFailure.tooLarge,
        ),
      );
      return true;
    }
    // A logger operation that began while the picker was open keeps the
    // definition it started with.
    if (engine.activity != LoggerEngineActivity.idle) {
      state = LoggerDefinitionState(loaded: before);
      return false;
    }
    state = switch (ssmLoadLoggerDefinition(bytes)) {
      SsmDefinitionLoaded(:final definition) => LoggerDefinitionState(
        loaded: LoggerDefinitionLoaded(
          fileName: picked.name,
          definition: definition,
        ),
      ),
      SsmDefinitionRejected(:final reason) => LoggerDefinitionState(
        loaded: before,
        issue: LoggerDefinitionRejected(fileName: picked.name, reason: reason),
      ),
    };
    return true;
  }
}

final ecuStudioLoggerDefinitionProvider =
    NotifierProvider<LoggerDefinitionController, LoggerDefinitionState>(
      LoggerDefinitionController.new,
    );
