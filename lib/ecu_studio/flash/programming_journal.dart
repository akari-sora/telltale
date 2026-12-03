library;

import 'dart:convert';

import '../core/address_interval.dart';
import '../core/content_hash.dart';
import 'programming_backend.dart';
import 'programming_state.dart';
import 'programming_requirements.dart';
import 'programming_session.dart'
    show ProgrammingSessionRegistry, SessionRecoveryEvidence;

// A record of facts about a programming session, one JSON line per phase
// boundary. It is not a command queue: nothing here turns stored lines into
// pending work, and the most a restart can derive from them is that the
// outcome is unknown or that recovery is required (GitLab #142, #86:
// "Persisted audit is never a command queue").
//
// The journal cannot prove the physical state of an ECU (GitLab #144). It
// holds no VIN, no consent and no field an authorization could be rebuilt
// from.

/// The simulator models durability in memory. A persistent implementation
/// would have to flush each record before [append] completes.
///
/// A store is created, empty, when it is set up, and [readAll] reports it
/// missing only when a store that was created is gone. The session treats a
/// missing store as damage and starts nothing until it exists again.
abstract interface class JournalStore {
  /// Stable identity of the underlying store, shared by its wrappers.
  Object get storageIdentity;

  /// Appends [line] plus a line terminator and completes once it is
  /// durable. Returns the number of bytes of [line] that were stored; a
  /// value below the line's length is a short write.
  Future<int> append(String line);

  /// Every stored line in order, or a result saying the store does not
  /// exist.
  Future<JournalStoreContent> readAll();

  /// Atomic, durable compare-and-replace for provisioning, loss recovery
  /// and compaction. An intervening write or changed provisioning marker wins.
  Future<bool> replace(JournalStoreContent expected, List<String> lines);
}

/// What a [JournalStore] holds.
final class JournalStoreContent {
  final bool firstUse;
  final bool exists;
  final List<String> lines;

  const JournalStoreContent.missing()
    : exists = false,
      firstUse = false,
      lines = const [];
  const JournalStoreContent.firstUse()
    : exists = false,
      firstUse = true,
      lines = const [];

  JournalStoreContent.lines(Iterable<String> lines)
    : exists = true,
      firstUse = false,
      lines = List.unmodifiable(lines);
}

/// Why a line is not a journal record.
enum JournalRecordRejection {
  lineTooLong,
  notJson,
  notAnObject,
  unknownKey,
  missingKey,
  wrongType,
  unsupportedSchemaVersion,
  invalidValue,

  /// The simulated flag, the backend kind and the state contradict each
  /// other, for example a simulated record claiming `verified`.
  inconsistentSimulationLabel,
}

final class JournalRecordRejected implements Exception {
  final JournalRecordRejection reason;
  final String? field;

  const JournalRecordRejected(this.reason, [this.field]);

  @override
  String toString() =>
      'JournalRecordRejected(${reason.name}'
      '${field == null ? '' : ', $field'})';
}

final RegExp _sessionIdPattern = RegExp(r'^[a-z0-9][a-z0-9-]{7,63}$');
final RegExp _profileIdPattern = RegExp(r'^[a-z0-9_]{1,64}$');
final RegExp _wallTimePattern = RegExp(
  r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d{1,6})?Z$',
);

/// Whether [value] may name a session. Lowercase only, so a VIN (uppercase)
/// can never be used as one.
bool isProgrammingSessionId(String value) => _sessionIdPattern.hasMatch(value);

/// Digests identify the target and the two calibrations without storing
/// identifying text. The verification plan preserves the ordered intervals.
final class JournalTarget {
  final String unit,
      initialCalibration,
      finalCalibration,
      requirements,
      verificationPlan;
  JournalTarget(
    this.unit,
    this.initialCalibration,
    this.finalCalibration,
    this.requirements,
    this.verificationPlan,
  ) {
    if (!fields.every(isSha256Hex)) {
      throw const JournalRecordRejected(
        JournalRecordRejection.invalidValue,
        'target',
      );
    }
  }
  List<String> get fields => [
    unit,
    initialCalibration,
    finalCalibration,
    requirements,
    verificationPlan,
  ];
  bool matches(JournalTarget? other) =>
      other != null &&
      unit == other.unit &&
      initialCalibration == other.initialCalibration &&
      finalCalibration == other.finalCalibration &&
      requirements == other.requirements &&
      verificationPlan == other.verificationPlan;
}

String verificationPlanDigest(Iterable<AddressInterval> regions) => sha256Hex(
  utf8.encode(
    jsonEncode([
      for (final r in regions) [r.start, r.length],
    ]),
  ),
);

enum RecoveryResolution { observed, storeLoss }

/// One journal line.
final class JournalRecord {
  static const int schemaVersion = 2;

  /// Bounds one line.
  static const int maxLineLength = 2048;

  static const List<String> _keys = [
    'schema_version',
    'sequence',
    'session_id',
    'simulated',
    'backend_kind',
    'state',
    'monotonic_us',
    'wall_time',
    'image_sha256',
    'profile_id',
    'profile_revision',
    'profile_hash',
    'last_verified_region',
    'last_dispatch_certainty',
  ];

  /// Position of the record within its session, from 0.
  final JournalTarget? target;
  final RecoveryResolution? resolution;
  final InterruptionClass? interruption;
  final int sequence;
  final String sessionId;
  final BackendKind backendKind;
  final ProgrammingState state;

  /// Injected monotonic clock. Not comparable across processes.
  final Duration monotonic;

  /// Injected wall clock, UTC.
  final String wallTime;

  /// Null for an operation that writes no image.
  final String? imageSha256;
  final String profileId;
  final int profileRevision;
  final String profileHash;
  final AddressInterval? lastVerifiedRegion;
  final DispatchCertainty? lastDispatchCertainty;

  JournalRecord({
    this.target,
    this.resolution,
    this.interruption,
    required this.sequence,
    required this.sessionId,
    required this.backendKind,
    required this.state,
    required this.monotonic,
    required this.wallTime,
    required this.imageSha256,
    required this.profileId,
    required this.profileRevision,
    required this.profileHash,
    required this.lastVerifiedRegion,
    required this.lastDispatchCertainty,
  }) {
    const invalid = JournalRecordRejection.invalidValue;
    if (resolution == RecoveryResolution.storeLoss &&
        (sequence != 0 || state != ProgrammingState.recoveryRequired)) {
      throw const JournalRecordRejected(invalid, 'resolution');
    }
    if (resolution != null &&
        (target == null ||
            (state != ProgrammingState.recoveryRequired &&
                state != ProgrammingState.preflight))) {
      throw const JournalRecordRejected(invalid, 'resolution');
    }
    if (sequence < 0) throw const JournalRecordRejected(invalid, 'sequence');
    if (!isProgrammingSessionId(sessionId)) {
      throw const JournalRecordRejected(invalid, 'session_id');
    }
    if (monotonic.isNegative) {
      throw const JournalRecordRejected(invalid, 'monotonic_us');
    }
    if (!_wallTimePattern.hasMatch(wallTime)) {
      throw const JournalRecordRejected(invalid, 'wall_time');
    }
    if (imageSha256 != null && !isSha256Hex(imageSha256)) {
      throw const JournalRecordRejected(invalid, 'image_sha256');
    }
    if (!_profileIdPattern.hasMatch(profileId)) {
      throw const JournalRecordRejected(invalid, 'profile_id');
    }
    if (profileRevision < 0) {
      throw const JournalRecordRejected(invalid, 'profile_revision');
    }
    if (!isSha256Hex(profileHash)) {
      throw const JournalRecordRejected(invalid, 'profile_hash');
    }
    if (!_labelConsistent(simulated, backendKind, state)) {
      throw const JournalRecordRejected(
        JournalRecordRejection.inconsistentSimulationLabel,
        'state',
      );
    }
  }

  /// Derived from the backend kind, so a record of a simulated run cannot
  /// be created without the label.
  bool get simulated => isSimulatedBackend(backendKind);

  static bool _labelConsistent(
    bool simulated,
    BackendKind kind,
    ProgrammingState state,
  ) {
    if (simulated != isSimulatedBackend(kind)) return false;
    if (simulated && state == ProgrammingState.verified) return false;
    if (!simulated && state == ProgrammingState.completedSimulated) {
      return false;
    }
    return true;
  }

  Map<String, Object?> toJson() => {
    'schema_version': target == null ? 1 : schemaVersion,
    if (target != null) 'target': target!.fields,
    if (target != null) 'resolution': resolution?.name,
    if (target != null) 'interruption': interruption?.stableId,
    'sequence': sequence,
    'session_id': sessionId,
    'simulated': simulated,
    'backend_kind': backendKind.stableId,
    'state': state.stableId,
    'monotonic_us': monotonic.inMicroseconds,
    'wall_time': wallTime,
    'image_sha256': imageSha256,
    'profile_id': profileId,
    'profile_revision': profileRevision,
    'profile_hash': profileHash,
    'last_verified_region': lastVerifiedRegion == null
        ? null
        : {
            'start': lastVerifiedRegion!.start,
            'length': lastVerifiedRegion!.length,
          },
    'last_dispatch_certainty': lastDispatchCertainty?.stableId,
  };

  String encode() => jsonEncode(toJson());

  /// Parses one line. Every key must be present and no other key may be.
  /// Throws [JournalRecordRejected].
  static JournalRecord parse(String line) {
    if (line.length > maxLineLength) {
      throw const JournalRecordRejected(JournalRecordRejection.lineTooLong);
    }
    final Object? decoded;
    try {
      decoded = jsonDecode(line);
    } on FormatException {
      throw const JournalRecordRejected(JournalRecordRejection.notJson);
    }
    if (decoded is! Map<String, Object?>) {
      throw const JournalRecordRejected(JournalRecordRejection.notAnObject);
    }
    final Map<String, Object?> fields = decoded;
    for (final key in fields.keys) {
      if (!_keys.contains(key) &&
          !(fields['schema_version'] == schemaVersion &&
              (key == 'target' ||
                  key == 'resolution' ||
                  key == 'interruption'))) {
        throw JournalRecordRejected(JournalRecordRejection.unknownKey, key);
      }
    }
    for (final key in _keys) {
      if (!fields.containsKey(key)) {
        throw JournalRecordRejected(JournalRecordRejection.missingKey, key);
      }
    }

    T typed<T>(String key) {
      final value = fields[key];
      if (value is! T) {
        throw JournalRecordRejected(JournalRecordRejection.wrongType, key);
      }
      return value;
    }

    final version = typed<int>('schema_version');
    if (version != 1 && version != schemaVersion) {
      throw const JournalRecordRejected(
        JournalRecordRejection.unsupportedSchemaVersion,
        'schema_version',
      );
    }
    const invalid = JournalRecordRejection.invalidValue;
    JournalTarget? target;
    RecoveryResolution? resolution;
    InterruptionClass? interruption;
    if (version == schemaVersion) {
      final fields = typed<List<Object?>>('target');
      if (fields.length != 5 ||
          !fields.every((v) => v is String && isSha256Hex(v))) {
        throw const JournalRecordRejected(invalid, 'target');
      }
      final t = fields.cast<String>();
      target = JournalTarget(t[0], t[1], t[2], t[3], t[4]);
      if (!decoded.containsKey('resolution')) {
        throw const JournalRecordRejected(
          JournalRecordRejection.missingKey,
          'resolution',
        );
      }
      final label = typed<String?>('interruption');
      if (label != null) {
        interruption = InterruptionClass.values
            .where((v) => v.stableId == label)
            .firstOrNull;
        if (interruption == null) {
          throw const JournalRecordRejected(invalid, 'interruption');
        }
      }
      final name = typed<String?>('resolution');
      if (name != null) {
        resolution = RecoveryResolution.values
            .where((v) => v.name == name)
            .firstOrNull;
        if (resolution == null) {
          throw const JournalRecordRejected(invalid, 'resolution');
        }
      }
    }
    final kind = BackendKind.fromStableId(typed<String>('backend_kind'));
    if (kind == null) {
      throw const JournalRecordRejected(invalid, 'backend_kind');
    }
    final state = ProgrammingState.fromStableId(typed<String>('state'));
    if (state == null) throw const JournalRecordRejected(invalid, 'state');
    if (!_labelConsistent(typed<bool>('simulated'), kind, state)) {
      throw const JournalRecordRejected(
        JournalRecordRejection.inconsistentSimulationLabel,
        'simulated',
      );
    }
    final certaintyId = typed<String?>('last_dispatch_certainty');
    final certainty = DispatchCertainty.fromStableId(certaintyId);
    if (certaintyId != null && certainty == null) {
      throw const JournalRecordRejected(invalid, 'last_dispatch_certainty');
    }
    AddressInterval? region;
    final regionJson = typed<Map<String, Object?>?>('last_verified_region');
    if (regionJson != null) {
      final start = regionJson['start'];
      final length = regionJson['length'];
      if (regionJson.length != 2 || start is! int || length is! int) {
        throw const JournalRecordRejected(invalid, 'last_verified_region');
      }
      try {
        region = AddressInterval(start: start, length: length);
      } on ArgumentError {
        throw const JournalRecordRejected(invalid, 'last_verified_region');
      }
    }
    final monotonicUs = typed<int>('monotonic_us');
    if (monotonicUs < 0) {
      throw const JournalRecordRejected(invalid, 'monotonic_us');
    }
    return JournalRecord(
      sequence: typed<int>('sequence'),
      target: target,
      resolution: resolution,
      interruption: interruption,
      sessionId: typed<String>('session_id'),
      backendKind: kind,
      state: state,
      monotonic: Duration(microseconds: monotonicUs),
      wallTime: typed<String>('wall_time'),
      imageSha256: typed<String?>('image_sha256'),
      profileId: typed<String>('profile_id'),
      profileRevision: typed<int>('profile_revision'),
      profileHash: typed<String>('profile_hash'),
      lastVerifiedRegion: region,
      lastDispatchCertainty: certainty,
    );
  }
}

/// Whether results from [kind] are simulated.
///
/// No default branch: a second [BackendKind] stops compilation here until
/// someone decides, in review, what its results may be called.
bool isSimulatedBackend(BackendKind kind) {
  switch (kind) {
    case BackendKind.simulated:
      return true;
  }
}

/// Whether [record] may count as evidence of a completed programming
/// operation on a device.
///
/// A simulated record is never accepted, whatever state it names
/// (docs/architecture/ecu-studio-decision.md section 6).
bool acceptsAsLiveEvidence(JournalRecord record) =>
    !record.simulated &&
    !isSimulatedBackend(record.backendKind) &&
    record.state == ProgrammingState.verified;

/// What a restart found in the journal.
enum RestartKind {
  /// The store does not exist. This cannot prove that no session ran, so a
  /// new session is refused until the store is created again.
  journalMissing,

  /// The store exists and is empty.
  noPriorSession,

  /// The last session ended in a state that needs nothing further, or never
  /// held an authorization.
  priorSessionClosed,

  /// The last session held an authorization and did not end: a dispatch may
  /// have been in flight when the process stopped, or it was interrupted
  /// and never observed. Also the answer for a journal that cannot be read
  /// or whose last line is damaged.
  outcomeUnknown,

  /// The last session had already recorded that recovery is needed.
  recoveryRequired,
}

/// The most a restart may conclude. There is deliberately no field naming
/// a next step, a remaining region or anything else that could be executed.
final class RestartAssessment {
  final RestartKind kind;

  /// The last line that parsed, when there is one.
  final JournalRecord? lastRecord;

  /// False when the store threw, a line did not parse, or the store holds
  /// more than [ProgrammingJournal.maxLines] lines.
  final bool journalReadable;

  const RestartAssessment._(this.kind, this.lastRecord, this.journalReadable);

  /// Whether the last session must be re-entered and observed before a
  /// new one may start: it may have had a dispatch in flight, it was
  /// interrupted and nothing looked at the ECU afterwards, or the journal's
  /// last line is damaged. Only a distinct recovery resolution can close
  /// an interrupted history.
  bool get needsObservation =>
      kind == RestartKind.outcomeUnknown ||
      kind == RestartKind.recoveryRequired;

  /// The state a session rebuilt from this assessment starts in, or null
  /// when there is nothing to rebuild.
  ProgrammingState? get derivedState => switch (kind) {
    RestartKind.outcomeUnknown => ProgrammingState.outcomeUnknown,
    RestartKind.recoveryRequired => ProgrammingState.recoveryRequired,
    RestartKind.journalMissing ||
    RestartKind.noPriorSession ||
    RestartKind.priorSessionClosed => null,
  };
}

/// Appends records and reads them back for a restart.
final class ProgrammingJournal {
  /// Bounds what a restart reads.
  static const int maxLines = 4096;

  ProgrammingJournal(this._store);

  final JournalStore _store;
  Object get storageIdentity => _store.storageIdentity;
  bool _failed = false;

  /// False from the first failed append on. It never becomes true again:
  /// after one lost line the journal no longer describes the session.
  bool get healthy => !_failed;

  /// Stores [record]. Returns false when the store threw or stored fewer
  /// bytes than the line has.
  Future<bool> append(
    JournalRecord record, {
    SessionRecoveryEvidence? evidence,
  }) async {
    if (record.resolution != null && !identical(evidence?.record, record)) {
      return false;
    }
    if (_failed) return false;
    final line = record.encode();
    try {
      final stored = await _store.append(line);
      if (stored != line.length) _failed = true;
    } on Object {
      _failed = true;
    }
    return !_failed;
  }

  Future<RestartAssessment> assessRestart() async {
    try {
      final content = await _store.readAll();
      if (content.firstUse) {
        if (!await _store.replace(content, const [])) {
          return _assess(await _store.readAll());
        }
        return const RestartAssessment._(
          RestartKind.noPriorSession,
          null,
          true,
        );
      }
      final result = _assess(content);
      // Enough headroom for every verified region and phase in one job.
      if (content.lines.length >= maxLines - 96 &&
          result.journalReadable &&
          result.kind == RestartKind.priorSessionClosed) {
        final histories = <String, _History>{};
        final owners = <String?>[];
        String? owner;
        for (final line in content.lines) {
          try {
            final record = JournalRecord.parse(line);
            owner = record.sessionId;
            histories.putIfAbsent(owner, _History.new).add(record);
          } on JournalRecordRejected {
            if (owner != null) histories[owner]!.damaged = true;
          }
          owners.add(owner);
        }
        final removable = {
          for (final entry in histories.entries)
            if (!entry.value.assessment.needsObservation &&
                !ProgrammingSessionRegistry.isActiveInStore(
                  storageIdentity,
                  entry.key,
                ))
              entry.key,
        };
        // Retain the most recent audit when it leaves room for a full job.
        final recent = owners.last;
        if (owners.where((id) => id == recent).length < 96) {
          removable.remove(recent);
        }
        final keep = [
          for (var i = 0; i < owners.length; i++)
            if (!removable.contains(owners[i])) content.lines[i],
        ];
        if (keep.length < content.lines.length &&
            !await _store.replace(content, keep)) {
          return _assess(await _store.readAll());
        }
      }
      return result;
    } on Object {
      return const RestartAssessment._(RestartKind.outcomeUnknown, null, false);
    }
  }

  /// A new object cannot reuse an existing sequence or begin a job that
  /// cannot fit its phase and region receipts before the restart bound.
  Future<bool> admitsSequence(String sessionId, int sequence) async {
    try {
      final content = await _store.readAll();
      if (!content.exists || content.lines.length > maxLines - 80) return false;
      JournalRecord? last;
      for (final line in content.lines) {
        try {
          final record = JournalRecord.parse(line);
          if (record.sessionId == sessionId) last = record;
        } on JournalRecordRejected {
          // assessRestart has already required resolution for a torn line.
        }
      }
      return sequence == (last?.sequence ?? -1) + 1;
    } on Object {
      return false;
    }
  }

  /// A loss acknowledgement replaces only the exact damaged store that
  /// was observed. A recoverable session must use its own target stamp.
  bool canRecoverLoss(JournalStoreContent content) {
    final prior = _assess(content);
    return !content.firstUse &&
        (prior.kind == RestartKind.journalMissing ||
            (prior.needsObservation && prior.lastRecord?.target == null));
  }

  Future<bool> recordStoreRecovery(
    SessionRecoveryEvidence observed,
    JournalStoreContent expected,
  ) async {
    final evidence = observed.record;
    if (evidence.resolution != RecoveryResolution.storeLoss ||
        evidence.sequence != 0 ||
        expected.firstUse) {
      return false;
    }
    if (!canRecoverLoss(expected)) return false;
    try {
      final stored = await _store.replace(expected, [evidence.encode()]);
      if (stored) _failed = false;
      return stored;
    } on Object {
      return false;
    }
  }

  Future<JournalStoreContent> readForStoreRecovery() => _store.readAll();

  RestartAssessment _assess(JournalStoreContent content) {
    if (!content.exists) {
      return const RestartAssessment._(RestartKind.journalMissing, null, true);
    }
    if (content.lines.isEmpty) {
      return const RestartAssessment._(RestartKind.noPriorSession, null, true);
    }
    if (content.lines.length > maxLines) {
      return const RestartAssessment._(RestartKind.outcomeUnknown, null, false);
    }
    final histories = <String, _History>{};
    _History? last;
    var unattributedDamage = false;
    for (final line in content.lines) {
      try {
        final record = JournalRecord.parse(line);
        last = histories.putIfAbsent(record.sessionId, _History.new);
        last.add(record);
      } on JournalRecordRejected {
        if (last == null) {
          unattributedDamage = true;
        } else {
          last.damaged = true;
        }
      }
    }
    if (unattributedDamage || last == null) {
      return const RestartAssessment._(RestartKind.outcomeUnknown, null, false);
    }
    for (final history in histories.values) {
      final result = history.assessment;
      if (result.needsObservation) return result;
    }
    return last.assessment;
  }

  static RestartKind _kindFor(ProgrammingState state) {
    switch (state) {
      case ProgrammingState.unsupported:
      case ProgrammingState.refused:
      case ProgrammingState.verified:
      case ProgrammingState.completedSimulated:
      // Before an authorization is accepted nothing mutating can have been
      // sent, and the authorization itself did not survive the process.
      case ProgrammingState.preflight:
      case ProgrammingState.awaitingAuthorization:
        return RestartKind.priorSessionClosed;
      // From `prepared` on a dispatch may have been in flight when the
      // process stopped. `backupVerified` is included on purpose: the line
      // after it would have been the erase.
      case ProgrammingState.prepared:
      case ProgrammingState.backingUp:
      case ProgrammingState.backupVerified:
      case ProgrammingState.erasing:
      case ProgrammingState.writing:
      case ProgrammingState.verifying:
      case ProgrammingState.outcomeUnknown:
      // An interrupted session that nothing observed is rebuilt as
      // outcome-unknown, so that observing it makes a move and leaves a
      // line. Rebuilt as recovery-required it would observe without a
      // record, and the journal would end in `interrupted` for ever.
      case ProgrammingState.interrupted:
        return RestartKind.outcomeUnknown;
      case ProgrammingState.recoveryRequired:
        return RestartKind.recoveryRequired;
    }
  }
}

final class _History {
  JournalRecord? last;
  bool damaged = false;
  bool resolved = false;
  final verified = <AddressInterval>[];

  void add(JournalRecord record) {
    final before = last;
    if (before == null) {
      last = record;
      resolved =
          record.sequence == 0 &&
          record.resolution == RecoveryResolution.storeLoss;
      damaged =
          record.sequence != 0 ||
          record.resolution == RecoveryResolution.observed ||
          (!resolved &&
              record.state != ProgrammingState.awaitingAuthorization &&
              record.state != ProgrammingState.preflight);
      return;
    }
    // Once a target has been stamped, a different target cannot supply a
    // resolution for it, even in a syntactically correct continuation.
    if (before.profileId != record.profileId ||
        before.profileRevision != record.profileRevision ||
        before.profileHash != record.profileHash ||
        before.imageSha256 != record.imageSha256 ||
        !(before.target?.matches(record.target) ?? (record.target == null))) {
      damaged = true;
      return;
    }
    final consecutive = record.sequence == before.sequence + 1;
    final observation =
        record.resolution == RecoveryResolution.observed &&
        consecutive &&
        record.target != null &&
        (damaged ||
            before.state == ProgrammingState.recoveryRequired ||
            before.state == ProgrammingState.outcomeUnknown ||
            before.state == ProgrammingState.interrupted);
    if (observation) {
      damaged = false;
      resolved = true;
      last = record;
      verified.clear();
      return;
    }
    resolved = false;
    final repeatedVerify =
        before.state == ProgrammingState.verifying &&
        record.state == ProgrammingState.verifying &&
        record.lastVerifiedRegion != null;
    final legal = programmingTransitions.contains(
      ProgrammingTransition(before.state, record.state),
    );
    if (!consecutive ||
        record.resolution != null ||
        (!legal && !repeatedVerify)) {
      damaged = true;
    }
    if (repeatedVerify) verified.add(record.lastVerifiedRegion!);
    if (record.state == ProgrammingState.completedSimulated) {
      if (record.imageSha256 == null) {
        if (before.state != ProgrammingState.backupVerified) damaged = true;
      } else if (before.state != ProgrammingState.verifying ||
          verified.isEmpty ||
          record.target?.verificationPlan != verificationPlanDigest(verified)) {
        damaged = true;
      }
    }
    if (record.state == ProgrammingState.preflight) verified.clear();
    last = record;
  }

  RestartAssessment get assessment => RestartAssessment._(
    damaged
        ? RestartKind.outcomeUnknown
        : resolved
        ? RestartKind.priorSessionClosed
        : ProgrammingJournal._kindFor(last!.state),
    last,
    !damaged,
  );
}
