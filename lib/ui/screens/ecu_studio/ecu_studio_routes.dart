library;

/// Route paths of the ECU Studio screens.
///
/// They live in one file so the hub can link to a sub-screen without
/// importing it, and so the router table in `lib/app.dart` and the screens
/// cannot drift apart.
abstract final class EcuStudioRoutes {
  /// Hub: adapter, identity, profile and entry points to the tools.
  static const String hub = '/ecu-studio';

  /// Offline ROM workspace. Needs no adapter.
  static const String rom = '/ecu-studio/rom';

  /// Enhanced read-only logger. Needs an open adapter session.
  static const String logger = '/ecu-studio/logger';

  /// Programming workflow against the simulated ECU. Never reaches a wire.
  static const String simulator = '/ecu-studio/simulator';
}
