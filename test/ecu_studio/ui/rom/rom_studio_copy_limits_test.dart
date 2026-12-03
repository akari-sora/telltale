import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/rom/definition/rom_definition.dart';
import 'package:torque_obd/ecu_studio/rom/image/rom_image.dart';

// Two limits are written as numbers in the screen copy ("larger than the
// 8 MiB this workspace accepts", "deeper than 8 levels"). If the engine
// changes either, this fails so the copy is changed with it.
void main() {
  test('the limits the copy states are the engine limits', () {
    expect(RomImage.maxLength, 8 * 1024 * 1024);
    expect(maxInheritanceDepth, 8);
  });
}
