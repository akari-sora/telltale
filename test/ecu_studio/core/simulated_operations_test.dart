library;

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/diagnostics/availability.dart';
import 'package:torque_obd/ecu_studio/core/ecu_operation.dart';

void main() {
  for (final id in ['simulated_backup', 'simulated_program']) {
    test('$id has only in-memory authority', () {
      final op = EcuStudioOperation.fromStableId(id);
      expect(op, isNotNull);
      expect(op!.risk, OperationRisk.display);
      expect(op.touchesWire, isFalse);
      expect(op.writesFlash, isFalse);
    });
  }
}
