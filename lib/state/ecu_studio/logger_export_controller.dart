library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ecu_studio/flash/simulation/journal_directory_sync.dart' show checkedEntryType, syncJournalDirectory;
import '../../ecu_studio/identity/ecu_identity_reader.dart' show IdentityOrigin;
import '../../ecu_studio/ssm/logger_definition.dart';
import '../../ecu_studio/ssm/ssm_csv.dart';
import '../../ecu_studio/ssm/ssm_logger.dart';
import '../artifact_operation_gate.dart';
import 'logger_profile.dart';
import 'logger_run_controller.dart';
import 'rom_studio_exports.dart'
    show
        DirectoryEcuStudioExportStore,
        EcuStudioExportFiles,
        EcuStudioExportFilesController,
        EcuStudioExportStore;

enum LoggerExportFailure {
  /// The run holds no samples.
  noSamples,

  /// Another export or artifact operation is in progress.
  busy,

  /// The file could not be written.
  storageFailure,
}

final class LoggerExportState {
  const LoggerExportState({
    this.includeEcuId = false,
    this.writing = false,
    this.path,
    this.rowCount,
    this.failure,
  });

  /// Whether the next export names the ECU id. Off unless the user ticks it.
  final bool includeEcuId;
  final bool writing;

  /// Where the last export was written.
  final String? path;

  /// Samples in the last export.
  final int? rowCount;
  final LoggerExportFailure? failure;
}

/// CSV text for [samples] of a run that logged [parameters]. The ECU id is
/// written only when [ecuId] is given.
String loggerCsv({
  required List<SsmResolvedParameter> parameters,
  required List<SsmSample> samples,
  String? ecuId,
  bool simulatedRigNetwork = false,
}) => ssmSamplesToCsv(
  columns: [for (final p in parameters) SsmCsvColumn.forParameter(p)],
  samples: samples,
  ecuId: ecuId,
  simulatedRigNetwork: simulatedRigNetwork,
);

const loggerRigFilePrefix = 'ssm-log-simulated-rig-network-';

/// Name of an exported log: the UTC time to the second and nothing that
/// identifies a vehicle or an ECU.
String loggerExportFileName(DateTime now, int attempt, {bool simulatedRigNetwork = false}) {
  final utc = now.toUtc();
  String two(int n) => n.toString().padLeft(2, '0');
  final stamp =
      '${utc.year.toString().padLeft(4, '0')}${two(utc.month)}${two(utc.day)}'
      'T${two(utc.hour)}${two(utc.minute)}${two(utc.second)}Z';
  final prefix = simulatedRigNetwork ? loggerRigFilePrefix : 'ssm-log-';
  final suffix = attempt == 0 ? '' : '-$attempt';
  return '$prefix$stamp$suffix.csv';
}

// A receipt names the exact private payload. A directory name alone is never
// evidence of ownership, including for staging left by older app versions.
class _CsvStage {
  _CsvStage(this.directory);
  final Directory directory;
  File get data => File.fromUri(directory.uri.resolve('data'));
  File get _receipt => File.fromUri(directory.uri.resolve('owner.v1'));
  String get _record =>
      'telltale-logger-csv-v1\n${directory.path.split(Platform.pathSeparator).last}/data\n';

  static Future<_CsvStage> create(Directory logs) async {
    final stage = _CsvStage(await logs.createTemp('.pending-'));
    await stage.data.create(exclusive: true);
    await stage._receipt.create(exclusive: true);
    await stage._receipt.writeAsString(stage._record, flush: true);
    // The ownership record must survive before any identifying bytes can.
    await syncJournalDirectory(stage.directory);
    return stage;
  }

  static Future<void> recover(Directory logs) async {
    await for (final entry in logs.list(followLinks: false)) {
      if (entry is! Directory ||
          !entry.path.split(Platform.pathSeparator).last.startsWith('.pending-')) {
        continue;
      }
      final stage = _CsvStage(entry);
      final receipt = stage._receipt;
      if (await checkedEntryType(receipt) != FileSystemEntityType.file ||
          await receipt.length() != utf8.encode(stage._record).length ||
          await receipt.readAsString(encoding: latin1) != stage._record) {
        continue;
      }
      await stage.clean();
    }
  }

  Future<void> clean() async {
    final payload = data;
    final type = await checkedEntryType(payload);
    if (type == FileSystemEntityType.file) {
      await payload.delete();
    } else if (type != FileSystemEntityType.notFound) {
      return;
    }
    // Commit the removal before retiring the only ownership record.
    await syncJournalDirectory(directory);
    await _receipt.delete();
    if (await directory.list(followLinks: false).isEmpty) await directory.delete();
  }
}

Future<void> _ensureExportDirectory(Directory directory) async {
  final type = await checkedEntryType(directory);
  if (type == FileSystemEntityType.directory) return;
  if (type != FileSystemEntityType.notFound) {
    throw FileSystemException('invalid export folder', directory.path);
  }
  await _ensureExportDirectory(directory.parent);
  await directory.create();
  await syncJournalDirectory(directory.parent);
}

Future<String> _publishCsv(File staged, Directory logs, DateTime now, bool rig) async {
  for (var attempt = 0; attempt < 100; attempt++) {
    final name = loggerExportFileName(now, attempt, simulatedRigNetwork: rig);
    final destination = File.fromUri(logs.uri.resolve(name));
    if (await checkedEntryType(destination) != FileSystemEntityType.notFound) continue;
    // The app-wide artifact gate serializes our writers. An outside program
    // could still create this name between the absence check and the rename.
    await staged.rename(destination.path);
    await syncJournalDirectory(logs);
    return destination.path;
  }
  throw FileSystemException('CSV names exhausted', logs.path);
}

/// Writes the buffered samples of the current or last run to a CSV file in
/// the app's documents directory. Only an explicit call writes anything.
class LoggerExportController extends Notifier<LoggerExportState> {
  @override
  LoggerExportState build() {
    ref.listen(ecuStudioLoggerRunProvider.select((s) => s.phase), (_, next) {
      // A new run replaces the samples the last result described.
      if (next == LoggerRunPhase.starting && !state.writing) {
        state = LoggerExportState(includeEcuId: state.includeEcuId);
      }
    });
    return const LoggerExportState();
  }

  void setIncludeEcuId(bool value) {
    if (state.writing) return;
    state = LoggerExportState(
      includeEcuId: value,
      path: state.path,
      rowCount: state.rowCount,
      failure: state.failure,
    );
  }

  Future<void> export() async {
    if (state.writing) return;
    final include = state.includeEcuId;
    final run = ref.read(ecuStudioLoggerRunProvider);
    final samples = ref
        .read(ecuStudioLoggerRunProvider.notifier)
        .bufferedSamples();
    if (samples.isEmpty) {
      state = LoggerExportState(
        includeEcuId: include,
        failure: LoggerExportFailure.noSamples,
      );
      return;
    }
    final gate = ref.read(artifactOperationGateProvider);
    final acquired = gate.tryAcquire(
      'ecu-studio-logger-export',
      ArtifactOperation.export,
    );
    final token = acquired.token;
    if (token == null) {
      state = LoggerExportState(
        includeEcuId: include,
        failure: LoggerExportFailure.busy,
      );
      return;
    }
    state = LoggerExportState(includeEcuId: include, writing: true);
    final directory = ref.read(ecuStudioLoggerExportDirectoryProvider);
    final now = ref.read(ecuStudioLoggerWallClockProvider)();
    LoggerExportState result;
    try {
      final rig = run.origin == IdentityOrigin.rigNetwork;
      final text = loggerCsv(
        parameters: run.parameters,
        samples: samples,
        ecuId: include ? run.ecuId : null,
        simulatedRigNetwork: rig,
      );
      final dir = await directory();
      await _ensureExportDirectory(dir.parent);
      await _ensureExportDirectory(dir);
      await _CsvStage.recover(dir);
      final stage = await _CsvStage.create(dir);
      try {
        final staged = stage.data;
        await staged.writeAsBytes(utf8.encode(text), flush: true);
        final path = await _publishCsv(staged, dir, now, rig);
        result = LoggerExportState(
          includeEcuId: include,
          path: path,
          rowCount: samples.length,
        );
      } finally {
        try {
          await stage.clean();
        } on FileSystemException {
          // The next export retries recorded cleanup. A committed CSV is usable.
        }
      }
    } on Object {
      result = LoggerExportState(
        includeEcuId: include,
        failure: LoggerExportFailure.storageFailure,
      );
    } finally {
      gate.release(token);
    }
    if (ref.mounted) state = result;
  }
}

final ecuStudioLoggerExportProvider =
    NotifierProvider<LoggerExportController, LoggerExportState>(
      LoggerExportController.new,
    );

/// The folder exported logs are written to, as a store the screen can list,
/// copy out of and delete from.
final ecuStudioLoggerExportStoreProvider = Provider<EcuStudioExportStore>(
  (ref) => DirectoryEcuStudioExportStore(
    directory: ref.watch(ecuStudioLoggerExportDirectoryProvider),
    gate: ref.watch(artifactOperationGateProvider),
    ownerId: 'ecu-studio-logger-files',
  ),
);

/// The exported logs. Listed again after every export.
final ecuStudioLoggerExportFilesProvider =
    AsyncNotifierProvider.autoDispose<
      EcuStudioExportFilesController,
      EcuStudioExportFiles
    >(
      () => EcuStudioExportFilesController((ref) {
        ref.watch(ecuStudioLoggerExportProvider.select((state) => state.path));
        return ref.watch(ecuStudioLoggerExportStoreProvider);
      }),
      // A failed listing is already a state; nothing is retried behind the
      // operator's back.
      retry: (_, _) => null,
    );
