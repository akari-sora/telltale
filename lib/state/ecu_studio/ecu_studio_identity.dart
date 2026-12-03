import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../diagnostics/diagnostic_link.dart';
import '../../ecu_studio/core/ecu_operation.dart';
import '../../ecu_studio/identity/ecu_identity_reader.dart';
import '../../ecu_studio/identity/ecu_profile_registry.dart';
import '../../ecu_studio/identity/operation_eligibility.dart';
import 'ecu_studio_active_link.dart';

final ecuStudioProfilesProvider =
    Provider<Future<EcuProfileRegistry> Function()>((ref) => _loadProfiles);

final ecuStudioIdentityClockProvider = Provider<Duration Function()>((ref) {
  final clock = Stopwatch()..start();
  ref.onDispose(clock.stop);
  return () => clock.elapsed;
});

Future<EcuProfileRegistry> _loadProfiles() async {
  final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
  final paths =
      manifest
          .listAssets()
          .where(
            (path) =>
                path.startsWith('assets/ecu_studio/profiles/') &&
                path.endsWith('.json'),
          )
          .toList()
        ..sort();
  if (paths.isEmpty) throw StateError('ecu_studio_profiles_missing');
  return EcuProfileRegistry.fromJsonStrings(
    await Future.wait(paths.map(rootBundle.loadString)),
  );
}

/// Keep revocations and revision history from the loaded registry. A fixture
/// cannot acquire trust by being selected into this smaller registry.
EcuProfileRegistry _rigProfiles(EcuProfileRegistry loaded) {
  final reference = loaded.profiles.where(
    (p) => p.profileId == 'synthetic_reference_ecu',
  );
  if (reference.any((p) => !p.isSynthetic && !p.isRevoked)) {
    throw StateError('invalid_simulator_reference');
  }
  final scoped = EcuProfileRegistry.fromJsonStrings(
    [for (final p in reference) jsonEncode(p.toJson())],
    trustedHashes: {
      for (final p in reference)
        if (loaded.isTrusted(p) || loaded.supersededProfiles.contains(p))
          p.canonicalHash,
    },
  );
  // A successor under a different id must never resurrect its predecessor.
  final current = loaded.matchableProfiles.map((p) => p.ref).toSet();
  if (scoped.matchableProfiles.any((p) => !current.contains(p.ref))) {
    throw StateError('superseded_simulator_reference');
  }
  return scoped;
}

enum StudioIdentityFailure { readFailed, profilesUnavailable }

final _emptyRegistry = EcuProfileRegistry.fromJsonStrings(const []);

final class EcuStudioIdentityState {
  EcuStudioIdentityState({
    this.reading = false,
    this.snapshot,
    ProfileMatch? match,
    this.failure,
  }) : match = match ?? ProfileMatch.notEvaluated,
       _registry = _emptyRegistry,
       _activeLink = null;

  EcuStudioIdentityState._observed(
    VehicleIdentitySnapshot identity,
    EcuProfileRegistry? registry,
    this._activeLink,
  ) : snapshot = identity,
      match = registry?.match(identity) ?? ProfileMatch.notEvaluated,
      _registry = registry ?? _emptyRegistry,
      reading = false,
      failure = registry == null
          ? StudioIdentityFailure.profilesUnavailable
          : null;

  final bool reading;
  final VehicleIdentitySnapshot? snapshot;
  final ProfileMatch match;
  final StudioIdentityFailure? failure;
  final EcuProfileRegistry _registry;
  final EcuStudioActiveLink? Function()? _activeLink;

  OperationEligibility eligibility(EcuStudioOperation operation) {
    final active = _activeLink?.call();
    final generation = active?.link.connectionGeneration;
    final registry = active == null ? _emptyRegistry : _registry;
    return evaluateOperation(
      operation: operation,
      match: match,
      identity: snapshot,
      registry: registry,
      liveConnectionGeneration: generation,
    );
  }

  Map<EcuStudioOperation, OperationEligibility> get operations =>
      Map.unmodifiable({
        for (final op in EcuStudioOperation.realOperations) op: eligibility(op),
      });
}

final ecuStudioIdentityProvider =
    NotifierProvider.autoDispose<EcuStudioIdentity, EcuStudioIdentityState>(
      EcuStudioIdentity.new,
    );

class EcuStudioIdentity extends Notifier<EcuStudioIdentityState> {
  // The completed observation also expires when the link or registry changes.
  DiagnosticCancellationTokenSource? _readToken;

  @override
  EcuStudioIdentityState build() {
    // Invalidate the observation in the same notification that changes its
    // authority, before a queued logger poll can use the old address grant.
    void forget({bool readCut = false}) {
      _readToken?.cancel();
      _readToken = null;
      // A read the link took down with it is reported, not forgotten: the
      // panel says the read was interrupted (DEV-1).
      state = EcuStudioIdentityState(
        failure: readCut ? StudioIdentityFailure.readFailed : null,
      );
    }

    ref.listen(
      ecuStudioActiveLinkProvider,
      (_, _) => forget(readCut: state.reading),
    );
    ref.listen(ecuStudioProfilesProvider, (_, _) => forget());
    ref.onDispose(() {
      _readToken?.cancel();
      _readToken = null;
    });
    return EcuStudioIdentityState();
  }

  Future<void> read() async {
    final active = ref.read(ecuStudioActiveLinkProvider);
    if (active == null ||
        state.reading ||
        active.link.connectionGeneration != active.connectionGeneration) {
      return;
    }
    final loadProfiles = ref.read(ecuStudioProfilesProvider);
    _readToken?.cancel();
    final token = _readToken = DiagnosticCancellationTokenSource();
    bool current() =>
        !token.isCancelled &&
        ref.mounted &&
        identical(ref.read(ecuStudioActiveLinkProvider), active) &&
        identical(ref.read(ecuStudioProfilesProvider), loadProfiles);
    EcuStudioActiveLink? currentLink() => current() ? active : null;
    state = EcuStudioIdentityState(reading: true);
    try {
      final snapshot = await EcuIdentityReader(
        link: active.link,
        ownership: active.ownership,
        monotonicClock: ref.read(ecuStudioIdentityClockProvider),
        requestTimeout: const Duration(milliseconds: 500),
      ).read(origin: active.origin, cancellation: token.token);
      if (!current()) return;
      try {
        final registry = await loadProfiles();
        if (current()) {
          state = EcuStudioIdentityState._observed(
            snapshot,
            active.origin == IdentityOrigin.rigNetwork
                ? _rigProfiles(registry)
                : registry,
            currentLink,
          );
        }
      } on Object {
        if (current()) {
          state = EcuStudioIdentityState._observed(snapshot, null, currentLink);
        }
      }
    } on Object {
      if (current()) {
        state = EcuStudioIdentityState(
          failure: StudioIdentityFailure.readFailed,
        );
      }
    }
  }
}
