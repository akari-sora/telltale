library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../diagnostics/diagnostic_link.dart';
import '../../ecu_studio/identity/ecu_identity_reader.dart' show IdentityOrigin;

/// The diagnostic link of the open ECU Studio adapter session, with the facts
/// a consumer must stamp on every request it sends through it.
///
/// A consumer never keeps this object past the frame in which it read it
/// without also watching [ecuStudioActiveLinkProvider]: when the adapter is
/// unplugged or the session is closed the provider goes back to null, and a
/// request sent with a stale [connectionGeneration] is refused by the link.
final class EcuStudioActiveLink {
  final DiagnosticLink link;

  /// Generation of the adapter pipe this link was built on.
  final int connectionGeneration;

  /// Ownership token the link's gate accepts for this session.
  final DiagnosticOwnership ownership;

  /// Whether the peer is a vehicle or something else. Supplied by whoever
  /// opened the session and never inferred, because it decides whether an
  /// identity read through this link may satisfy a live-vehicle rule.
  final IdentityOrigin origin;

  const EcuStudioActiveLink({
    required this.link,
    required this.connectionGeneration,
    required this.ownership,
    required this.origin,
  });
}

/// Holds the one active ECU Studio link, or null when no adapter is open.
///
/// Only the adapter session controller calls [publish] and [retire]. Tools
/// (identity, logger) read it and stop when it changes.
final class EcuStudioActiveLinkController
    extends Notifier<EcuStudioActiveLink?> {
  int? _latestGeneration;

  @override
  EcuStudioActiveLink? build() => null;

  void publish(EcuStudioActiveLink active) {
    final generation = active.connectionGeneration;
    if (generation != active.link.connectionGeneration) {
      throw ArgumentError.value(generation, 'connectionGeneration');
    }
    final latest = _latestGeneration;
    if (latest != null &&
        (generation < latest || (generation == latest && state == null))) {
      throw StateError('retired_generation');
    }
    _latestGeneration = generation;
    state = active;
  }

  /// Retires this generation and any earlier session it superseded.
  ///
  /// The generation check keeps a late teardown of an old session from
  /// retiring the link of a newer one.
  void retire(int connectionGeneration) {
    final latest = _latestGeneration;
    if (latest != null && connectionGeneration < latest) return;
    _latestGeneration = connectionGeneration;
    if (state != null) state = null;
  }
}

final ecuStudioActiveLinkProvider =
    NotifierProvider<EcuStudioActiveLinkController, EcuStudioActiveLink?>(
      EcuStudioActiveLinkController.new,
    );
