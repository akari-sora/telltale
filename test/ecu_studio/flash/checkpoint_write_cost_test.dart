import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/flash/programming_journal.dart';
import 'package:torque_obd/ecu_studio/flash/simulation/file_journal_store.dart';
import 'package:torque_obd/ecu_studio/flash/simulation/model_checkpoint.dart';
import 'package:torque_obd/state/ecu_studio/simulator_controller.dart' show simulatorProfileAsset;
import 'package:torque_obd/state/ecu_studio/simulator_world.dart';

void main() {
  test('time 300 durable writes of the full synthetic checkpoint', () async {
    final support = await Directory.systemTemp.createTemp('checkpoint-cost-');
    addTearDown(() => support.delete(recursive: true));
    final store = FileJournalStore(support);
    await ProgrammingJournal(store).assessRestart();
    final world = SimulatorWorld.fromProfileJson(await File(simulatorProfileAsset).readAsString());
    final ecu = world.newEcu();
    final first = ModelCheckpoint.capture('sim-cost-test', ecu, recipeApplied: false);
    ecu.supplyMillivolts++;
    final second = ModelCheckpoint.capture('sim-cost-test', ecu, recipeApplied: false);
    await store.saveModel(null, first);

    const writes = 300;
    var previous = first;
    final clock = Stopwatch()..start();
    for (var i = 0; i < writes; i++) {
      final next = i.isEven ? second : first;
      await store.saveModel(previous, next);
      previous = next;
    }
    clock.stop();
    expect(await store.readModel(), previous);
    final mean = clock.elapsedMicroseconds / writes / 1000;
    stdout.writeln('Checkpoint: $writes writes x ${first.length} bytes, '
        '${clock.elapsedMilliseconds} ms total, ${mean.toStringAsFixed(3)} ms/write');
  });
}
