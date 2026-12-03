library;

import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/app_wakelock.dart';
import '../../diagnostics/diagnostic_link.dart';
import '../../ecu_studio/openport/openport_diagnostic_link.dart'
    show OpenPortRequestPolicy;
import '../../ecu_studio/rom/definition/definition_xml.dart'
    show maxDefinitionFileBytes;
import '../../ecu_studio/ssm/ssm_logger.dart';
import '../obd_session.dart';
import 'rom_studio_seams.dart'
    show
        EcuStudioReadLimitExceeded,
        ecuStudioPickerCopyRemoverProvider,
        ecuStudioReadAtMost;

export 'ecu_studio_session.dart'
    show EcuStudioLoggerAddressGate, ecuStudioLoggerAddressGateProvider;

/// One request/response CAN identifier pair the logger screen may address.
final class EcuStudioLoggerTarget {
  const EcuStudioLoggerTarget({
    required this.requestId,
    required this.responseId,
  });

  /// 11-bit identifier the request is sent to.
  final int requestId;

  /// 11-bit identifier the answer must come from.
  final int responseId;

  PhysicalCanDiagnosticTarget get target => PhysicalCanDiagnosticTarget(
    requestIdentifier: DiagnosticCanIdentifier.standard(requestId),
    expectedResponderIdentifier: DiagnosticCanIdentifier.standard(responseId),
  );

  static String _hex(int id) =>
      '0x${id.toRadixString(16).toUpperCase().padLeft(3, '0')}';

  String get requestHex => _hex(requestId);
  String get responseHex => _hex(responseId);
}

/// Every number the logger screen runs with.
///
/// The bundled ECU profiles (`lib/ecu_studio/identity/`) carry no SSM
/// addressing and no logging budget, so these values live here. None of them
/// is a measured ECU limit: they are conservative choices that keep the
/// logger inside what the OpenPort link admits, and nothing on screen turns
/// any of them into a promised rate.
final class EcuStudioLoggerProfile {
  const EcuStudioLoggerProfile({
    required this.targets,
    required this.minCycleInterval,
    required this.requestTimeout,
    required this.maxAddressesPerRequest,
    required this.maxConsecutiveFailures,
    required this.backoffInitial,
    required this.backoffMax,
    required this.backoffMultiplier,
    required this.statsWindow,
    required this.maxSelectedParameters,
    required this.sampleBufferCap,
    required this.tickInterval,
  });

  /// Addresses the screen offers. The first is the one it uses; with a
  /// single entry the address is shown as text and cannot be edited.
  final List<EcuStudioLoggerTarget> targets;
  final Duration minCycleInterval;
  final Duration requestTimeout;
  final int maxAddressesPerRequest;
  final int maxConsecutiveFailures;
  final Duration backoffInitial;
  final Duration backoffMax;
  final int backoffMultiplier;
  final Duration statsWindow;

  /// Most parameters one run may log.
  final int maxSelectedParameters;

  /// Most samples kept in memory; older ones are dropped and counted.
  final int sampleBufferCap;

  /// How often age and elapsed time are refreshed between samples.
  final Duration tickInterval;

  SsmLoggerBudget budget() => SsmLoggerBudget(
    minCycleInterval: minCycleInterval,
    requestTimeout: requestTimeout,
    maxAddressesPerRequest: maxAddressesPerRequest,
    maxConsecutiveFailures: maxConsecutiveFailures,
    backoff: SsmBackoff(
      initial: backoffInitial,
      max: backoffMax,
      multiplier: backoffMultiplier,
    ),
  );
}

/// The profile shipped with this slice: the engine ECU at 0x7E0 answering on
/// 0x7E8, which is the pair RomRaider uses for SSM over CAN.
const EcuStudioLoggerProfile ecuStudioLoggerDefaultProfile =
    EcuStudioLoggerProfile(
      targets: [EcuStudioLoggerTarget(requestId: 0x7E0, responseId: 0x7E8)],
      minCycleInterval: Duration(milliseconds: 100),
      requestTimeout: Duration(seconds: 1),
      // The OpenPort link refuses a read naming more addresses than this.
      maxAddressesPerRequest: OpenPortRequestPolicy.maxSsmAddresses,
      maxConsecutiveFailures: 5,
      backoffInitial: Duration(milliseconds: 250),
      backoffMax: Duration(seconds: 2),
      backoffMultiplier: 2,
      statsWindow: Duration(seconds: 5),
      maxSelectedParameters: 24,
      sampleBufferCap: 5000,
      tickInterval: Duration(seconds: 1),
    );

final ecuStudioLoggerProfileProvider = Provider<EcuStudioLoggerProfile>(
  (ref) => ecuStudioLoggerDefaultProfile,
);

/// Monotonic microseconds for the logger. Tests override it with a fake.
final ecuStudioLoggerClockProvider = Provider<SsmMonotonicMicros>((ref) {
  final stopwatch = Stopwatch()..start();
  return () => stopwatch.elapsedMicroseconds;
});

final ecuStudioLoggerSchedulerProvider = Provider<SsmScheduler>(
  (ref) => const SsmTimerScheduler(),
);

/// Wall clock, used only to name an exported file.
final ecuStudioLoggerWallClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

/// Keeps the display on while a run is active.
abstract interface class EcuStudioLoggerWake {
  Future<void> hold();
  Future<void> release();
}

final class _AppWake implements EcuStudioLoggerWake {
  const _AppWake(this._ref);

  final Ref _ref;

  @override
  Future<void> hold() => setAppWakelock(true);

  @override
  Future<void> release() async {
    // The platform lock is one global switch that the app shell also holds
    // while an OBD session is connected. Switching it off here would let the
    // dashboard go dark, so it is left on for the shell to release.
    if (_ref.read(obdSessionProvider).isConnected) return;
    await setAppWakelock(false);
  }
}

final ecuStudioLoggerWakeProvider = Provider<EcuStudioLoggerWake>(_AppWake.new);

/// A file the user chose, already read.
final class LoggerPickedFile {
  const LoggerPickedFile({required this.name, required this.bytes});

  /// Base name only, never a path.
  final String name;

  /// Null when the file is larger than the definition loader accepts; it is
  /// then not read at all.
  final Uint8List? bytes;
}

/// Opens the system file picker. Returns null when the user cancels and
/// throws when the picker or the read fails.
typedef LoggerDefinitionPicker = Future<LoggerPickedFile?> Function(
  String dialogTitle,
);

String _baseName(String name) {
  final cut = name.lastIndexOf(RegExp(r'[/\\]'));
  return cut < 0 ? name : name.substring(cut + 1);
}

final ecuStudioLoggerDefinitionPickerProvider =
    Provider<LoggerDefinitionPicker>((ref) {
      final copies = ref.watch(ecuStudioPickerCopyRemoverProvider);
      return (dialogTitle) async {
        final picked = await copies.guardPick(
          () => FilePicker.pickFile(
            dialogTitle: dialogTitle,
            type: FileType.custom,
            allowedExtensions: const ['xml'],
          ),
        );
        if (picked == null) return null;
        // On Android the picker hands over a copy in the app's cache and
        // never removes it; it goes as soon as the bytes are in memory, or
        // unread when the file is too large.
        try {
          final name = _baseName(picked.name);
          int? stated;
          try {
            stated = await picked.length();
          } on Object {
            // Unknown size: the bounded read below decides.
            stated = null;
          }
          if (stated != null && stated > maxDefinitionFileBytes) {
            return LoggerPickedFile(name: name, bytes: null);
          }
          try {
            return LoggerPickedFile(
              name: name,
              // Bounded whatever size was stated: a size that is too small
              // or unknown must not let a larger file into memory.
              bytes: await ecuStudioReadAtMost(
                picked.readAsByteStream(),
                maxDefinitionFileBytes,
              ),
            );
          } on EcuStudioReadLimitExceeded {
            return LoggerPickedFile(name: name, bytes: null);
          }
        } finally {
          await copies.remove(picked.path);
        }
      };
    });

/// Directory exported logs are written to.
final ecuStudioLoggerExportDirectoryProvider =
    Provider<Future<Directory> Function()>((ref) {
      return () async {
        final documents = await getApplicationDocumentsDirectory();
        return Directory('${documents.path}/ecu_studio/logs');
      };
    });
