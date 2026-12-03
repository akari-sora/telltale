import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/ssm/ssm_codec.dart';

void main() {
  test('a negative reply belongs only to the service it echoes', () {
    expect(
      ssmDecodeEcuInitResponse([0x7f, 0xa8, 0x13]),
      isA<SsmEcuInitMalformed>().having(
        (reply) => reply.reason,
        'reason',
        SsmMalformedReason.negativeForOtherService,
      ),
    );
    expect(
      ssmDecodeReadAddressResponse([0x7f, 0xaa, 0x13], 1),
      isA<SsmReadMalformed>().having(
        (reply) => reply.reason,
        'reason',
        SsmMalformedReason.negativeForOtherService,
      ),
    );
  });

  test('an EA service byte cannot identify an E8 read reply', () {
    expect(
      ssmDecodeReadAddressResponse([0xea, 0x42], 1),
      isA<SsmReadMalformed>().having(
        (reply) => reply.reason,
        'reason',
        SsmMalformedReason.unexpectedServiceId,
      ),
    );
  });
}
