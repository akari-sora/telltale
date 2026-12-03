import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/flash/simulation/model_checkpoint.dart';
import 'package:torque_obd/ecu_studio/flash/simulation/in_memory_journal_store.dart';
import 'package:torque_obd/state/ecu_studio/simulator_controller.dart';
import 'package:torque_obd/state/ecu_studio/simulator_world.dart';

/// The simulator controller with every seam replaced: the profile is read
/// from the asset file, the clocks are fixed and the pacer returns at once
/// (calling [onLine] first, so a test can act between two phases).
final class SimulatorHarness {
  SimulatorHarness({SimulatorJournalStore? store}) {
    container = ProviderContainer(
      overrides: [
        simulatorJournalStoreProvider.overrideWithValue(
          () async => store ?? InMemoryJournalStore.unprovisioned(),
        ),
        simulatorProfileSourceProvider.overrideWithValue(
          () async => File(simulatorProfileAsset).readAsStringSync(),
        ),
        simulatorPacerProvider.overrideWithValue(() async {
          final hook = onLine;
          if (hook != null) await hook();
        }),
        simulatorMonotonicClockProvider.overrideWithValue(() => now),
        simulatorWallClockProvider.overrideWithValue(
          () => DateTime.utc(2026, 1, 1, 12),
        ),
      ],
    );
    _keepAlive = container.listen(simulatorProvider, (_, next) {
      seen.add(next);
      if (next.load != SimulatorLoad.loading && !_loaded.isCompleted) {
        _loaded.complete();
      }
    });
  }

  late final ProviderContainer container;
  late final ProviderSubscription<SimulatorState> _keepAlive;

  /// Every state the screen would have been shown, in order.
  final List<SimulatorState> seen = [];

  Duration now = const Duration(seconds: 100);

  /// Called after each journal line of a run, before the run goes on.
  Future<void> Function()? onLine;

  SimulatorController get controller =>
      container.read(simulatorProvider.notifier);

  SimulatorState get state => container.read(simulatorProvider);

  Future<void> ready() async {
    await _loaded.future;
    expect(state.load, SimulatorLoad.ready);
  }

  final _loaded = Completer<void>();

  /// Preflight, consent and run of one simulated session.
  Future<void> run(SimulatorRunKind kind) async {
    await controller.runPreflight(kind);
    await controller.giveConsent(
      granted: true,
      shownBinding: controller.consentBinding,
    );
    await controller.start();
  }

  /// A clean backup run, then the programming run.
  Future<void> backupThenProgram() async {
    await run(SimulatorRunKind.backup);
    await run(SimulatorRunKind.programming);
  }

  void dispose() {
    _keepAlive.close();
    container.dispose();
  }
}
