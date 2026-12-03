import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/ssm/ssm_codec.dart';

void main() {
  test('two requested addresses reject both truncated and surplus E8 data', () {
    for (final bytes in [
      [0xe8, 0x11],
      [0xe8, 0x11, 0x22, 0x33],
    ]) {
      expect(
        ssmDecodeReadAddressResponse(bytes, 2),
        isA<SsmReadMalformed>().having(
          (reply) => reply.reason,
          'reason',
          SsmMalformedReason.wrongLength,
        ),
        reason: 'reply length ${bytes.length}',
      );
    }
  });
}
