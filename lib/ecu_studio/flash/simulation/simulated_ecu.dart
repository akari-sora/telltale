library;

import 'dart:typed_data';

import '../../core/address_interval.dart';
import '../../core/content_hash.dart';
import '../../identity/ecu_profile.dart';

// A deterministic model ECU for the programming workflow's fault tests.
//
// It models outcomes only: flash memory laid out by a profile's geometry,
// protected regions, erase to 0xFF, write only into erased bytes, a
// watchdog that drops programming mode, a supply voltage and an identity.
// It speaks no protocol. Its refusal codes are numbers of this model and
// correspond to no diagnostic standard.
//
// It keeps its own counters of what physically happened. They are the
// oracle the tests compare the session's belief against, so nothing in the
// session can read or write them.

/// Why the model refused a step. The codes are internal to the model.
enum SimRefusal {
  notInProgrammingMode(1),
  alreadyInProgrammingMode(2),
  protectedRegion(3),
  outsideFlash(4),
  notErased(5),
  lengthMismatch(6),

  /// A refusal a fault plan asked for.
  injected(7);

  const SimRefusal(this.code);

  final int code;
}

enum SimAnswerKind {
  accepted,
  refused,

  /// The model is not powered well enough to answer.
  silent,
}

/// How the model answered one step.
final class SimAnswer {
  final SimAnswerKind kind;
  final SimRefusal? refusal;

  const SimAnswer.accepted() : kind = SimAnswerKind.accepted, refusal = null;

  const SimAnswer.refused(SimRefusal this.refusal)
    : kind = SimAnswerKind.refused;

  const SimAnswer.silent() : kind = SimAnswerKind.silent, refusal = null;
}

/// What physically happened inside the model, counted by the model.
final class SimulatedEcuCounters {
  final int enters;
  final int leaves;
  final int erases;
  final int writes;
  final int bytesErased;
  final int bytesWritten;
  final int refusals;
  final int watchdogResets;

  const SimulatedEcuCounters({
    required this.enters,
    required this.leaves,
    required this.erases,
    required this.writes,
    required this.bytesErased,
    required this.bytesWritten,
    required this.refusals,
    required this.watchdogResets,
  });

  @override
  bool operator ==(Object other) =>
      other is SimulatedEcuCounters &&
      enters == other.enters &&
      leaves == other.leaves &&
      erases == other.erases &&
      writes == other.writes &&
      bytesErased == other.bytesErased &&
      bytesWritten == other.bytesWritten &&
      refusals == other.refusals &&
      watchdogResets == other.watchdogResets;

  @override
  int get hashCode => Object.hash(
    enters,
    leaves,
    erases,
    writes,
    bytesErased,
    bytesWritten,
    refusals,
    watchdogResets,
  );

  @override
  String toString() =>
      'SimulatedEcuCounters(enters: $enters, leaves: $leaves, '
      'erases: $erases, writes: $writes, bytesErased: $bytesErased, '
      'bytesWritten: $bytesWritten, refusals: $refusals, '
      'watchdogResets: $watchdogResets)';
}

/// The model ECU.
final class SimulatedEcu {
  /// Value of an erased byte.
  static const int erased = 0xFF;

  final RomGeometry geometry;

  /// Where the model keeps the text it reports as its calibration.
  final AddressInterval fingerprintField;

  /// Below this the model does not answer and does nothing.
  final int minOperatingMillivolts;

  /// Ticks the model stays in programming mode without being serviced.
  final int watchdogBudgetTicks;

  final Uint8List _flash;
  int _flashRevision = 0;
  int get flashRevision => _flashRevision;
  String _instanceId;

  /// The supply the model sees. Tests and fault plans may change it.
  int supplyMillivolts;
  bool _programmingMode = false;
  int _ticks = 0;
  int _lastServiceTick = 0;
  int _enters = 0;
  int _leaves = 0;
  int _erases = 0;
  int _writes = 0;
  int _bytesErased = 0;
  int _bytesWritten = 0;
  int _refusals = 0;
  int _watchdogResets = 0;

  /// Every value is supplied by the caller. The model has no built-in
  /// voltage, timing or identity.
  SimulatedEcu({
    required this.geometry,
    required List<int> initialFlash,
    required this.fingerprintField,
    required this._instanceId,
    required this.supplyMillivolts,
    required this.minOperatingMillivolts,
    required this.watchdogBudgetTicks,
  }) : _flash = Uint8List.fromList(initialFlash) {
    if (initialFlash.length != geometry.totalSize) {
      throw ArgumentError.value(
        initialFlash.length,
        'initialFlash',
        'Must be ${geometry.totalSize} bytes.',
      );
    }
    if (initialFlash.any((value) => value < 0 || value > 0xFF)) {
      throw ArgumentError.value('initialFlash', 'initialFlash', 'Not bytes.');
    }
    if (fingerprintField.end > geometry.totalSize) {
      throw ArgumentError.value(
        fingerprintField,
        'fingerprintField',
        'Outside the flash.',
      );
    }
    if (watchdogBudgetTicks < 1) {
      throw ArgumentError.value(
        watchdogBudgetTicks,
        'watchdogBudgetTicks',
        'Must be positive.',
      );
    }
  }

  SimulatedEcuCounters get counters => SimulatedEcuCounters(
    enters: _enters,
    leaves: _leaves,
    erases: _erases,
    writes: _writes,
    bytesErased: _bytesErased,
    bytesWritten: _bytesWritten,
    refusals: _refusals,
    watchdogResets: _watchdogResets,
  );

  bool get inProgrammingMode => _programmingMode;

  bool get powered => supplyMillivolts >= minOperatingMillivolts;

  String get instanceId => _instanceId;

  /// Swaps the unit behind the connector: another instance with other
  /// flash contents, outside programming mode.
  void replaceUnit({required String instanceId, required List<int> flash}) {
    restoreContents(instanceId: instanceId, flash: flash, programming: false);
  }

  /// Reconstructs physical model state without issuing backend operations or
  /// fabricating counters for work done by a previous process.
  void restoreContents({required String instanceId, required List<int> flash,
      required bool programming}) {
    if (flash.length != _flash.length) {
      throw ArgumentError.value(flash.length, 'flash', 'Wrong size.');
    }
    _instanceId = instanceId;
    _flash.setAll(0, flash);
    _flashRevision++;
    _programmingMode = programming;
    _lastServiceTick = _ticks;
  }

  /// A copy of the flash as it physically is.
  Uint8List snapshotFlash() => Uint8List.fromList(_flash);

  /// The calibration text in the flash, or null when the field does not
  /// hold printable ASCII. An erased or half-written field has no
  /// fingerprint; it is not reported as some other calibration.
  String? get calibrationFingerprint {
    final field = _flash.sublist(fingerprintField.start, fingerprintField.end);
    if (field.any((value) => value < 0x20 || value > 0x7E)) return null;
    return String.fromCharCodes(field);
  }

  /// Lets model time pass. In programming mode an unserviced watchdog
  /// drops the mode without telling anyone.
  void advance(int ticks) {
    if (ticks < 0) throw ArgumentError.value(ticks, 'ticks', 'Negative.');
    _ticks += ticks;
    if (_programmingMode && _ticks - _lastServiceTick > watchdogBudgetTicks) {
      _programmingMode = false;
      _watchdogResets++;
    }
  }

  SimAnswer _refuse(SimRefusal refusal) {
    _refusals++;
    return SimAnswer.refused(refusal);
  }

  bool _inside(AddressInterval interval) => interval.end <= geometry.totalSize;

  bool _writable(AddressInterval interval) => geometry.regions.any(
    (region) =>
        region.interval.containsInterval(interval) &&
        (region.kind == RomRegionKind.calibrationAndCode ||
            region.kind == RomRegionKind.checksumTable),
  );

  bool _readable(AddressInterval interval) => !geometry.regions.any(
    (region) =>
        region.kind == RomRegionKind.unreadableOverObd &&
        region.interval.overlaps(interval),
  );

  SimAnswer enterProgramming() {
    if (!powered) return const SimAnswer.silent();
    if (_programmingMode) return _refuse(SimRefusal.alreadyInProgrammingMode);
    _programmingMode = true;
    _lastServiceTick = _ticks;
    _enters++;
    return const SimAnswer.accepted();
  }

  SimAnswer leaveProgramming() {
    if (!powered) return const SimAnswer.silent();
    if (!_programmingMode) return _refuse(SimRefusal.notInProgrammingMode);
    _programmingMode = false;
    _leaves++;
    return const SimAnswer.accepted();
  }

  SimAnswer? _precheck(AddressInterval interval, {required bool mutating}) {
    if (!powered) return const SimAnswer.silent();
    if (!_programmingMode) return _refuse(SimRefusal.notInProgrammingMode);
    if (!_inside(interval)) return _refuse(SimRefusal.outsideFlash);
    if (mutating ? !_writable(interval) : !_readable(interval)) {
      return _refuse(SimRefusal.protectedRegion);
    }
    _lastServiceTick = _ticks;
    return null;
  }

  SimAnswer erase(AddressInterval interval) {
    final refused = _precheck(interval, mutating: true);
    if (refused != null) return refused;
    _flash.fillRange(interval.start, interval.end, erased);
    _flashRevision++;
    _erases++;
    _bytesErased += interval.length;
    return const SimAnswer.accepted();
  }

  /// Writes [bytes] at [interval]. With [count] only the first [count]
  /// bytes are applied, which is how an interrupted transfer is modelled.
  SimAnswer write(AddressInterval interval, List<int> bytes, {int? count}) {
    final refused = _precheck(interval, mutating: true);
    if (refused != null) return refused;
    if (bytes.length != interval.length) {
      return _refuse(SimRefusal.lengthMismatch);
    }
    final applied = count ?? bytes.length;
    if (applied < 0 || applied > bytes.length) {
      throw ArgumentError.value(count, 'count', 'Outside the block.');
    }
    for (var i = 0; i < applied; i++) {
      if (_flash[interval.start + i] != erased) {
        return _refuse(SimRefusal.notErased);
      }
    }
    _flash.setRange(interval.start, interval.start + applied, bytes);
    _flashRevision++;
    _writes++;
    _bytesWritten += applied;
    return const SimAnswer.accepted();
  }

  /// The bytes at [interval], or the answer that explains their absence.
  (SimAnswer, Uint8List?) read(AddressInterval interval) {
    final refused = _precheck(interval, mutating: false);
    if (refused != null) return (refused, null);
    return (
      const SimAnswer.accepted(),
      Uint8List.fromList(_flash.sublist(interval.start, interval.end)),
    );
  }

  /// Whether the flash at [interval] has digest [expectedSha256].
  (SimAnswer, bool?) regionMatches(
    AddressInterval interval,
    String expectedSha256,
  ) {
    final refused = _precheck(interval, mutating: false);
    if (refused != null) return (refused, null);
    final actual = sha256Hex(_flash.sublist(interval.start, interval.end));
    return (const SimAnswer.accepted(), actual == expectedSha256);
  }
}
