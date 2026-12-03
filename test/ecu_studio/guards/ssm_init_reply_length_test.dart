import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/ssm/ssm_codec.dart';

void main() {
  test(
    'the EA header does not count toward the eight fixed identity bytes',
    () {
      final short = ssmDecodeEcuInitResponse([0xea, 0, 1, 2, 3, 4, 5, 6]);

      expect(
        short,
        isA<SsmEcuInitMalformed>().having(
          (reply) => reply.reason,
          'reason',
          SsmMalformedReason.wrongLength,
        ),
      );
      expect(
        ssmDecodeEcuInitResponse([0xea, 0, 1, 2, 3, 4, 5, 6, 7]),
        isA<SsmEcuInitOk>(),
      );
    },
  );
}
