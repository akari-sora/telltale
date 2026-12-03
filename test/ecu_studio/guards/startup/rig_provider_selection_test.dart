import 'package:flutter/services.dart' show MethodChannel, appFlavor;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:torque_obd/core/field_evidence/platform_metadata.dart';
import 'package:torque_obd/ecu_studio/platform/ecu_studio_usb.dart';
import 'package:torque_obd/ecu_studio/platform/openport_usb_platform.dart';
import 'package:torque_obd/main.dart' as app;
import 'package:torque_obd/state/ecu_studio/ecu_studio_session.dart';

import 'flutter_test_config.dart';

void main() {
  testWidgets('startup selects network USB only for the flagged rig flavor', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      platformMetadataCache.channel,
      (_) async => null,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('com.cbstudio.telltale/form_factor'),
      (_) async => appFlavor == 'wear',
    );
    await app.main();
    await tester.pump();
    final binding = TestWidgetsFlutterBinding.instance as StartupBinding;
    final scope = binding.appScope;
    expect(scope, isNotNull);
    final startup = ProviderContainer.test(overrides: scope!.overrides);
    final native = ProviderContainer.test().read(ecuStudioUsbPlatformProvider);
    const flag = bool.fromEnvironment('TELLTALE_TEST_RIG');
    if (appFlavor == 'rig' && flag) {
      final usb = startup.read(ecuStudioUsbPlatformProvider);
      final found = await usb.listCandidates();
      expect(
        found,
        isA<UsbCandidatesListed>().having(
          (result) => result.candidates,
          'candidates',
          [SimulatedAdapterPipe.candidate],
        ),
      );
    } else {
      // A wrongly installed override throws when Riverpod first invokes its
      // factory. Check both successful resolution and the actual native API.
      expect(() => startup.read(ecuStudioUsbPlatformProvider), returnsNormally);
      expect(startup.read(ecuStudioUsbPlatformProvider), native);
    }
  });
}
