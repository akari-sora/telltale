library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/flash/programming_backend.dart';
import 'package:torque_obd/ecu_studio/flash/programming_journal.dart';

final RegExp _directive = RegExp(
  r'''^\s*(?:import|export|part)\s+['"]([^'"]+)['"]''',
  multiLine: true,
);

/// The URIs in [source] that the flash directory must not depend on: the
/// adapter driver, the platform layer, the diagnostic link and everything
/// under lib/obd.
List<String> bannedImports(String source) => [
  for (final match in _directive.allMatches(source))
    if (_isBanned(match.group(1)!)) match.group(1)!,
];

bool _isBanned(String uri) {
  final segments = uri.split('/');
  if (segments.contains('openport') ||
      segments.contains('platform') ||
      segments.contains('obd')) {
    return true;
  }
  return uri.endsWith('diagnostics/diagnostic_link.dart') ||
      uri.endsWith('adapter_byte_pipe.dart');
}

/// A file's code without its comment lines: a comment in another module
/// may legitimately mention a name these scans look for.
String _codeOf(File file) => [
  for (final line in file.readAsLinesSync())
    if (!line.trimLeft().startsWith('//')) line,
].join('\n');

List<File> _dartFiles(String root) => [
  for (final entity in Directory(root).listSync(recursive: true))
    if (entity is File && entity.path.endsWith('.dart')) entity,
];

void main() {
  test('BackendKind has exactly one value: simulated', () {
    // Adding a value here means a real backend exists. That needs bench
    // evidence (GitLab #143, #144) and human approval (#22, #145), and this
    // test is where the change becomes visible.
    expect(BackendKind.values, [BackendKind.simulated]);
    expect(BackendKind.simulated.stableId, 'simulated');
    expect(BackendKind.fromStableId('simulated'), BackendKind.simulated);
    expect(BackendKind.fromStableId('live'), isNull);
    expect(isSimulatedBackend(BackendKind.simulated), isTrue);
  });

  test('dispatch certainty keeps five separate cases', () {
    expect(
      [for (final value in DispatchCertainty.values) value.stableId],
      [
        'proven_not_sent',
        'sent_and_acknowledged',
        'sent_no_answer',
        'partially_sent_or_unknown',
        'refused_by_ecu',
      ],
    );
    const lost = BackendLinkState.lost;
    expect(
      const BackendStepResult.provenNotSent(linkState: lost).certainty,
      DispatchCertainty.provenNotSent,
    );
    expect(
      const BackendStepResult.sentAndAcknowledged().certainty,
      DispatchCertainty.sentAndAcknowledged,
    );
    expect(
      const BackendStepResult.sentNoAnswer(linkState: lost).certainty,
      DispatchCertainty.sentNoAnswer,
    );
    expect(
      const BackendStepResult.partiallySentOrUnknown(linkState: lost).certainty,
      DispatchCertainty.partiallySentOrUnknown,
    );
    const refused = BackendStepResult.refusedByEcu(7);
    expect(refused.certainty, DispatchCertainty.refusedByEcu);
    expect(refused.refusalCode, 7);
    expect(const BackendStepResult.sentAndAcknowledged().refusalCode, isNull);
  });

  test('exactly the state-changing steps are marked mutating', () {
    expect(
      [
        for (final step in BackendStep.values)
          if (step.isMutating) step.name,
      ],
      ['enterProgramming', 'eraseRegion', 'writeBlock', 'leaveProgramming'],
    );
  });

  group('import ban', () {
    test('the scanner finds each banned form', () {
      expect(bannedImports("import '../openport/openport_wire.dart';"), [
        '../openport/openport_wire.dart',
      ]);
      expect(
        bannedImports(
          "import 'package:torque_obd/ecu_studio/openport/openport_adapter.dart';",
        ),
        hasLength(1),
      );
      expect(bannedImports("import '../platform/usb.dart';"), hasLength(1));
      expect(
        bannedImports(
          "import 'package:torque_obd/ecu_studio/platform/usb.dart' show A;",
        ),
        hasLength(1),
      );
      expect(
        bannedImports("import '../../diagnostics/diagnostic_link.dart';"),
        hasLength(1),
      );
      expect(
        bannedImports(
          "import 'package:torque_obd/diagnostics/diagnostic_link.dart';",
        ),
        hasLength(1),
      );
      expect(bannedImports("import '../../obd/pid.dart';"), hasLength(1));
      expect(
        bannedImports("export 'package:torque_obd/obd/elm327_client.dart';"),
        hasLength(1),
      );
      expect(
        bannedImports(
          "import 'dart:io';\n  import \"../../obd/polling_engine.dart\";\n",
        ),
        ['../../obd/polling_engine.dart'],
      );
    });

    test('the scanner leaves permitted imports alone', () {
      expect(
        bannedImports(
          "import 'dart:typed_data';\n"
          "import '../core/address_interval.dart';\n"
          "import '../identity/ecu_profile.dart';\n"
          "import '../rom/image/rom_image.dart';\n"
          "import '../../diagnostics/availability.dart';\n"
          "import 'package:crypto/crypto.dart';\n"
          "// import '../openport/openport_wire.dart';\n",
        ),
        isEmpty,
      );
    });

    test('no file under lib/ecu_studio/flash has a banned import', () {
      final files = _dartFiles('lib/ecu_studio/flash');
      // Nine library files exist; an empty scan would prove nothing.
      expect(files.length, greaterThanOrEqualTo(9));
      for (final file in files) {
        expect(
          bannedImports(file.readAsStringSync()),
          isEmpty,
          reason: file.path,
        );
      }
    });
  });

  test('the only ProgrammingBackend implementation is the simulated one', () {
    final implementers = [
      for (final file in _dartFiles('lib'))
        if (RegExp(r'(implements|extends|with)\s[^{]*\b_ProgrammingBackend\b')
            .hasMatch(_codeOf(file)))
          file.path.replaceAll(r'\', '/'),
    ];
    expect(implementers, [
      'lib/ecu_studio/flash/simulation/simulated_backend.dart',
    ]);
  });

  test(
    'F1 an outside implementation is rejected by both public factories',
    () async {
      final dir = Directory('test/ecu_studio/flash').createTempSync('.api-');
      try {
        final probe = File('${dir.path}/outside.dart')
          ..writeAsStringSync('''
import 'package:torque_obd/ecu_studio/flash/programming_session.dart';
import 'package:torque_obd/ecu_studio/flash/programming_backend.dart';
import 'package:torque_obd/ecu_studio/flash/simulation/simulated_backend.dart';

class Foreign implements ProgrammingBackend {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
class Pretend implements SimulatedBackend {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
Never get unused => throw StateError('type check only');
void typeCheck(Foreign foreign) {
  ProgrammingSession.open(sessionId: 'type-check', job: unused, backend: foreign,
      environment: unused, journal: unused, registry: unused);
  ProgrammingSession.reenter(backend: foreign, environment: unused, journal: unused, registry: unused);
}
''');
        final root = Platform.environment['FLUTTER_ROOT'];
        final result = await Process.run(
          root == null ? 'dart' : '$root/bin/dart',
          ['analyze', '--format=machine', probe.path],
        );
        final diagnostics = result.stdout.toString();
        expect(result.exitCode, isNot(0));
        expect(diagnostics, contains('IMPLEMENTS_NON_CLASS'));
        expect(diagnostics, contains('INVALID_USE_OF_TYPE_OUTSIDE_LIBRARY'));
        expect(
          RegExp('ARGUMENT_TYPE_NOT_ASSIGNABLE').allMatches(diagnostics),
          hasLength(2),
          reason: diagnostics,
        );
      } finally {
        dir.deleteSync(recursive: true);
      }
    },
  );

  test('no recovery advice of the forbidden kinds, comments included', () {
    // GitLab #142 and #144: no blanket ignition cycling, battery
    // disconnection or "keep trying". Recovery text comes from reviewed
    // recipe documents, never from this code. Hand-typed list.
    final advice = RegExp(
      r'power.?cycl|cycle (the )?(power|ignition)|ignition.?cycl|battery|'
      r'keep trying|try again|retry until|retry later|unplug and|'
      r'force.?flash|brick.?proof',
      caseSensitive: false,
    );
    expect(advice.hasMatch('Cycle the ignition and try again.'), isTrue);
    expect(advice.hasMatch('// Disconnect the battery.'), isTrue);
    expect(advice.hasMatch('no retry of anything uncertain'), isFalse);
    for (final file in _dartFiles('lib/ecu_studio/flash')) {
      final text = file.readAsStringSync();
      expect(advice.hasMatch(text), isFalse, reason: file.path);
    }
  });

  test('the flash directory names no wire sequence and no voltage', () {
    final wire = RegExp(
      r'seed|security.?access|request.?download|transfer.?data|'
      r'0x27|0x34|0x36|0x10\b|0x31\b',
      caseSensitive: false,
    );
    // The two figures GitLab #142 says must not become a built-in gate.
    final voltage = RegExp(r'\b(12000|13500|12\.0|13\.5)\b');
    // The guards fire on what they exist to stop.
    expect(wire.hasMatch('final key = seedToKey(seed);'), isTrue);
    expect(wire.hasMatch('const securityAccess = 0x27;'), isTrue);
    expect(voltage.hasMatch('if (millivolts < 12000) block();'), isTrue);
    for (final file in _dartFiles('lib/ecu_studio/flash')) {
      final code = [
        for (final line in file.readAsLinesSync())
          if (!line.trimLeft().startsWith('//')) line,
      ].join('\n');
      expect(wire.hasMatch(code), isFalse, reason: file.path);
      expect(voltage.hasMatch(code), isFalse, reason: file.path);
    }
  });
}
