import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_access.dart';
import 'package:torque_obd/state/pid_registry.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'access defaults off and survives a successful preference write',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final c = ProviderContainer.test(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      expect(c.read(ecuStudioAccessProvider), isFalse);
      await c.read(ecuStudioAccessProvider.notifier).setEnabled(true);
      expect(c.read(ecuStudioAccessProvider), isTrue);
      expect(prefs.getBool('ecu_studio_enabled_v1'), isTrue);
      final next = ProviderContainer.test(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      expect(next.read(ecuStudioAccessProvider), isTrue);
    },
  );

  test('slow enable cannot reopen after disable and saves complete in request order', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final first = Completer<bool>();
    final writes = <bool>[];
    final c = ProviderContainer.test(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        ecuStudioAccessPersistenceProvider.overrideWithValue((enabled) async {
          writes.add(enabled);
          if (writes.length == 1) return first.future;
          return true;
        }),
      ],
    );
    final access = c.read(ecuStudioAccessProvider.notifier);
    final enable = access.setEnabled(true);
    await Future<void>.delayed(Duration.zero);
    expect(c.read(ecuStudioAccessProvider), isFalse);
    final disable = access.setEnabled(false);
    expect(c.read(ecuStudioAccessProvider), isFalse);
    expect(writes, [true]);
    first.complete(true);
    await Future.wait([enable, disable]);
    expect(c.read(ecuStudioAccessProvider), isFalse);
    expect(writes, [true, false]);
  });

  test(
    'disable is synchronous, and failed writes always leave access off',
    () async {
      SharedPreferences.setMockInitialValues({'ecu_studio_enabled_v1': true});
      final prefs = await SharedPreferences.getInstance();
      final c = ProviderContainer.test(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          ecuStudioAccessPersistenceProvider.overrideWithValue(
            (_) async => false,
          ),
        ],
      );
      final access = c.read(ecuStudioAccessProvider.notifier);
      expect(c.read(ecuStudioAccessProvider), isTrue);
      final disabling = access.setEnabled(false);
      expect(c.read(ecuStudioAccessProvider), isFalse);
      await expectLater(disabling, throwsStateError);
      await expectLater(access.setEnabled(true), throwsStateError);
      expect(c.read(ecuStudioAccessProvider), isFalse);
    },
  );
}
