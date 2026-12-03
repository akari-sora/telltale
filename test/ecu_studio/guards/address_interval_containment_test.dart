import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/core/address_interval.dart';

void main() {
  test('an interval may end at its parent boundary but cannot straddle it', () {
    final parent = AddressInterval.fromBounds(16, 32);

    expect(parent.containsInterval(AddressInterval.fromBounds(31, 32)), isTrue);
    expect(
      parent.containsInterval(AddressInterval.fromBounds(31, 33)),
      isFalse,
    );
    expect(
      parent.containsInterval(AddressInterval.fromBounds(32, 33)),
      isFalse,
    );
  });
}
