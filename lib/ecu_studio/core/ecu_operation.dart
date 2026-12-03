library;

import '../../diagnostics/availability.dart' show OperationRisk;

/// The operations ECU Studio distinguishes for one exact ECU profile.
///
/// A profile grants each operation separately (#146). Holding one operation
/// never implies another: a profile qualified for [enhancedLogging] says
/// nothing about [romBackup], and nothing here is granted by default.
enum EcuStudioOperation {
  /// SAE J1979 legislated reads (Mode 01/09 ...). Available on any ECU.
  genericObdRead('generic_obd_read', OperationRisk.boundedRead),

  /// Manufacturer enhanced read-only telemetry (e.g. SSM address reads).
  enhancedLogging('enhanced_logging', OperationRisk.boundedRead),

  /// Reading flash memory out of the ECU. On the first target this needs a
  /// programming session, so it is classified with programming, not with
  /// ordinary reads (#140).
  romBackup('rom_backup', OperationRisk.program),

  /// Editing a ROM file on the phone. No wire traffic at all.
  offlineEdit('offline_edit', OperationRisk.display),

  /// Erase/write/verify on a sacrificial bench ECU (#143).
  benchProgram('bench_program', OperationRisk.program),

  /// Erase/write/verify on a vehicle (#145).
  liveProgram('live_program', OperationRisk.program),

  simulatedBackup('simulated_backup', OperationRisk.display),
  simulatedProgram('simulated_program', OperationRisk.display);

  const EcuStudioOperation(this.stableId, this.risk);

  /// Persisted identifier. Never the enum index or `.name`: both move when a
  /// value is inserted or renamed.
  final String stableId;

  /// The existing shared risk class this operation falls under (#10). ECU
  /// Studio does not define a second risk scale.
  final OperationRisk risk;

  bool get isSimulated => this == simulatedBackup || this == simulatedProgram;

  static Iterable<EcuStudioOperation> get realOperations =>
      values.where((op) => !op.isSimulated);

  /// Whether the operation puts bytes on a vehicle bus.
  bool get touchesWire => this != offlineEdit && !isSimulated;

  /// Whether the operation can change ECU flash contents.
  bool get writesFlash => this == benchProgram || this == liveProgram;

  static EcuStudioOperation? fromStableId(String? id) {
    for (final value in values) {
      if (value.stableId == id) return value;
    }
    return null;
  }
}
