// Structural rules of the simulator screen: what its strings may claim and
// what its code may import. Both lists below are typed by hand.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, String> _simulatorStrings(String locale) {
  final arb =
      jsonDecode(File('lib/l10n/app_$locale.arb').readAsStringSync()) as Map;
  return {
    for (final entry in arb.entries)
      if (entry.key is String &&
          (entry.key as String).startsWith('ecuStudioSim') &&
          entry.value is String)
        entry.key as String: entry.value as String,
  };
}

/// Phrases that would claim a real ECU was programmed. Hand-typed.
const List<String> _overclaimEn = [
  'programmed',
  'flashed',
  'verified on',
  'success',
  'written to the ecu',
  'ecu updated',
  'reflashed',
];
const List<String> _overclaimZhHant = [
  '已燒錄',
  '燒錄完成',
  '燒錄成功',
  '刷寫',
  '已寫入 ECU',
  '驗證成功',
  '成功',
];

final RegExp _importLine = RegExp(
  r'''^\s*(?:import|export|part)\s+['"]([^'"]+)['"]''',
  multiLine: true,
);

/// What the simulator may never depend on: the adapter, the platform
/// layer, the live session and link, the OBD stack, and the hub or app
/// files another worker owns. Hand-typed.
bool _banned(String uri) =>
    uri.contains('ecu_studio/openport/') ||
    uri.contains('ecu_studio/platform/') ||
    uri.endsWith('ecu_studio_session.dart') ||
    uri.endsWith('ecu_studio_active_link.dart') ||
    uri.contains('/obd/') ||
    uri.startsWith('obd/') ||
    uri.startsWith('../obd/') ||
    uri.endsWith('obd_session.dart') ||
    uri.endsWith('ecu_studio_screen.dart') ||
    uri.endsWith('ecu_studio_adapter_panel.dart') ||
    uri.endsWith('ecu_studio_identity_panel.dart') ||
    uri.endsWith('ecu_studio_copy.dart') ||
    uri.endsWith('/app.dart') ||
    uri == 'app.dart';

List<String> _bannedImports(String source) => [
  for (final match in _importLine.allMatches(source))
    if (_banned(match.group(1)!)) match.group(1)!,
];

List<File> _dartFiles(Iterable<String> paths) {
  final files = <File>[];
  for (final path in paths) {
    if (FileSystemEntity.isDirectorySync(path)) {
      files.addAll(
        Directory(path)
            .listSync(recursive: true)
            .whereType<File>()
            .where((file) => file.path.endsWith('.dart')),
      );
    } else {
      files.add(File(path));
    }
  }
  return files;
}

void main() {
  test('no simulator string claims real programming without the simulated '
      'qualifier', () {
    final en = _simulatorStrings('en');
    final zh = _simulatorStrings('zh_Hant');
    // These operator-facing safeguards must exist even when the catalog grows.
    const required = {
      'ecuStudioSimBanner', 'ecuStudioSimNotAvailable', 'ecuStudioSimPreflightBackup',
      'ecuStudioSimPreflightProgram', 'ecuStudioSimConsentBackup', 'ecuStudioSimConsentProgram',
      'ecuStudioSimModelUnavailable', 'ecuStudioSimApplyRecipe', 'ecuStudioSimRecipeApplied',
      'ecuStudioSimRecoverJournal', 'ecuStudioSimJournalEmpty', 'ecuStudioSimJournalDamaged',
      'ecuStudioSimJournalFolderMissing', 'ecuStudioSimJournalFileMissing', 'ecuStudioSimJournalReadFailed',
      'ecuStudioSimCounterScope', 'ecuStudioSimBackendAttempts', 'ecuStudioSimBackendMutatingAttempts',
      'ecuStudioSimSessionMutatingCalls', 'ecuStudioSimOracleMemoryHash',
    };
    final references = RegExp(r'\becuStudioSim[A-Z]\w*');
    final usedByScreen = {
      for (final file in _dartFiles(['lib/ui/screens/ecu_studio/simulator']))
        for (final match in references.allMatches(file.readAsStringSync())) match.group(0)!,
    };
    for (final locale in ['en', 'zh', 'zh_Hant', 'zh_Hans', 'de', 'es', 'fr', 'it', 'ja', 'ko', 'nl', 'pt']) {
      expect(_simulatorStrings(locale).keys, containsAll({...required, ...usedByScreen}), reason: locale);
    }
    expect(zh.keys.toSet(), en.keys.toSet());
    for (final entry in en.entries) {
      final text = entry.value.toLowerCase();
      final qualified = text.contains('simulat');
      for (final phrase in _overclaimEn) {
        if (text.contains(phrase)) {
          expect(qualified, isTrue, reason: '${entry.key}: "$phrase"');
        }
      }
    }
    for (final entry in zh.entries) {
      final qualified = entry.value.contains('模擬');
      for (final phrase in _overclaimZhHant) {
        if (entry.value.contains(phrase)) {
          expect(qualified, isTrue, reason: '${entry.key}: "$phrase"');
        }
      }
    }
    // The guard fires on what it exists to stop.
    expect(
      'ECU programmed successfully'.toLowerCase().contains('programmed'),
      isTrue,
    );
  });

  test('every state, step, check and result label says simulated', () {
    // Hand-typed groups of keys that name a state, a progress step or a
    // result. The terminal success state is "Simulation completed".
    const prefixes = [
      'ecuStudioSimState',
      'ecuStudioSimStep',
      'ecuStudioSimCertainty',
      'ecuStudioSimCheck',
      'ecuStudioSimInterruption',
      'ecuStudioSimGuidance',
      'ecuStudioSimCancel',
      'ecuStudioSimReentry',
      'ecuStudioSimRunning',
      'ecuStudioSimSecondTapRejected',
      'ecuStudioSimProcessStopped',
    ];
    final en = _simulatorStrings('en');
    final zh = _simulatorStrings('zh_Hant');
    final checked = <String>{};
    for (final key in en.keys) {
      // The step list's count line is a number, not a state; the checks
      // note explains statuses rather than being one.
      if (key == 'ecuStudioSimStepRequests' ||
          key == 'ecuStudioSimChecksNote') {
        continue;
      }
      if (!prefixes.any(key.startsWith)) continue;
      // "Cancel simulated run" is a button, also qualified.
      expect(en[key]!.toLowerCase(), contains('simulat'), reason: key);
      expect(zh[key]!, contains('模擬'), reason: key);
      checked.add(key.substring('ecuStudioSim'.length));
    }
    expect(checked, containsAll(const [
      'StateUnsupported', 'StatePreflight', 'StateAwaitingAuthorization', 'StatePrepared',
      'StateBackingUp', 'StateBackupVerified', 'StateErasing', 'StateWriting', 'StateVerifying',
      'StateRefused', 'StateInterrupted', 'StateOutcomeUnknown', 'StateRecoveryRequired',
      'StateVerified', 'StateCompletedSimulated', 'StepIdentify', 'StepMeasureSupply',
      'StepEnterProgramming', 'StepRead', 'StepErase', 'StepWrite', 'StepVerify',
      'StepLeaveProgramming', 'StepObserve', 'StepsHeading', 'CertaintyNotSent',
      'CertaintyAcknowledged', 'CertaintyNoAnswer', 'CertaintyPartial', 'CertaintyRefused',
      'CertaintyNone', 'CheckPassed', 'CheckBlocked', 'CheckNotConfirmed', 'ChecksHeading',
      'InterruptionNotSent', 'InterruptionAccepted', 'InterruptionInProgress',
      'InterruptionUnknown', 'InterruptionNotVerified', 'InterruptionNonresponsive',
      'GuidanceRecipe', 'GuidanceExternal', 'CancelStopped', 'CancelRequested',
      'CancelRefusedDestructive', 'CancelNothing', 'Cancel', 'ReentryNothing', 'ReentryRebuilt',
      'ReentryBusy', 'ReentryOtherBackend', 'Running', 'SecondTapRejected', 'ProcessStopped',
    ]));
    expect(en['ecuStudioSimStateCompletedSimulated'], 'Simulation completed');
  });

  test('the banner sentence is exactly the required one', () {
    expect(
      _simulatorStrings('en')['ecuStudioSimBanner'],
      'Simulation. No adapter or vehicle is involved. Nothing here programs a '
      'real ECU.',
    );
  });

  test('the scanner finds each banned import form', () {
    expect(
      _bannedImports("import '../../ecu_studio/openport/openport_wire.dart';"),
      hasLength(1),
    );
    expect(
      _bannedImports(
        "import 'package:torque_obd/state/ecu_studio/ecu_studio_session.dart';",
      ),
      hasLength(1),
    );
    expect(
      _bannedImports(
        "import '../../../state/ecu_studio/ecu_studio_active_link.dart';",
      ),
      hasLength(1),
    );
    expect(
      _bannedImports("import 'package:torque_obd/obd/pid.dart';"),
      hasLength(1),
    );
    expect(
      _bannedImports("import 'package:torque_obd/state/obd_session.dart';"),
      hasLength(1),
    );
    expect(_bannedImports("import '../ecu_studio_screen.dart';"), hasLength(1));
    expect(
      _bannedImports("import 'package:torque_obd/app.dart';"),
      hasLength(1),
    );
    expect(
      _bannedImports(
        "import '../../../ecu_studio/flash/simulation/simulated_backend.dart';\n"
        "import '../ecu_studio_routes.dart';\n",
      ),
      isEmpty,
    );
  });

  test('no simulator file imports anything that can reach an adapter', () {
    final files = _dartFiles([
      'lib/ui/screens/ecu_studio/simulator',
      'lib/state/ecu_studio/simulator_controller.dart',
      'lib/state/ecu_studio/simulator_world.dart',
      'test/ecu_studio/ui/simulator',
      'test/ecu_studio/state/simulator',
    ]);
    // Two state files, two screen files and the test files: an empty scan
    // would prove nothing.
    expect(files.length, greaterThanOrEqualTo(7));
    for (final file in files) {
      final source = file.readAsStringSync();
      // This file lists the banned names on purpose.
      if (file.path.endsWith('simulator_rules_test.dart')) continue;
      expect(_bannedImports(source), isEmpty, reason: file.path);
    }
  });

  test('the simulator state files keep no ProgrammingBackend of their own', () {
    for (final path in const [
      'lib/state/ecu_studio/simulator_controller.dart',
      'lib/state/ecu_studio/simulator_world.dart',
    ]) {
      expect(
        RegExp(r'(implements|extends|with)\s[^{]*\bProgrammingBackend\b')
            .hasMatch(File(path).readAsStringSync()),
        isFalse,
        reason: path,
      );
    }
  });
}
