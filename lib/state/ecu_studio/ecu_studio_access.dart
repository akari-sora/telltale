import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../pid_registry.dart';

const _preference = 'ecu_studio_enabled_v1';

typedef EcuStudioAccessPersistence = Future<bool> Function(bool enabled);

final ecuStudioAccessPersistenceProvider = Provider<EcuStudioAccessPersistence>(
  (ref) {
    final prefs = ref.watch(sharedPreferencesProvider);
    return (enabled) => prefs.setBool(_preference, enabled);
  },
);

class EcuStudioAccess extends Notifier<bool> {
  int _generation = 0;
  Future<void> _writes = Future<void>.value();

  @override
  bool build() {
    try {
      return ref.watch(sharedPreferencesProvider).getBool(_preference) ?? false;
    } on Object {
      return false;
    }
  }

  Future<void> setEnabled(bool enabled) async {
    final generation = ++_generation;
    if (!enabled) state = false;
    final persist = ref.read(ecuStudioAccessPersistenceProvider);
    final write = _writes.then((_) async {
      if (!await persist(enabled)) throw StateError('ecu_studio_access_save');
    });
    // Keep durable writes in order even if the previous write failed.
    _writes = write.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    await write;
    if (enabled && generation == _generation && ref.mounted) state = true;
  }
}

final ecuStudioAccessProvider = NotifierProvider<EcuStudioAccess, bool>(
  EcuStudioAccess.new,
);
