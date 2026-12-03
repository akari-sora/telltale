import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/ssm/logger_definition.dart';
import 'package:torque_obd/state/ecu_studio/logger_definition_controller.dart';
import 'package:torque_obd/state/ecu_studio/logger_profile.dart';

import 'support/logger_harness.dart';

LoggerDefinitionPicker _file(String name, String text) =>
    (_) async => LoggerPickedFile(
      name: name,
      bytes: Uint8List.fromList(utf8.encode(text)),
    );

void main() {
  test('no definition is present until one is imported', () {
    final h = LoggerHarness();
    addTearDown(h.dispose);
    expect(h.definition.loaded, isNull);
    expect(h.definition.issue, isNull);
    expect(h.definition.loading, isFalse);
  });

  test('a valid file reports its name, hash prefix and counts', () async {
    final h = LoggerHarness();
    addTearDown(h.dispose);
    await h.importDefinition();
    final loaded = h.definition.loaded!;
    expect(loaded.fileName, 'logger.xml');
    expect(loaded.shortSha256, hasLength(12));
    expect(loaded.definition.sourceSha256, startsWith(loaded.shortSha256));
    // Counted by hand from the synthetic file: 25 <parameter> elements under
    // the SSM protocol (the one under OTHER is not counted), 3 switches,
    // 3 ecuparams.
    expect(loaded.parameterCount, 25);
    expect(loaded.switchCount, 3);
    expect(loaded.extendedCount, 3);
    expect(h.definition.issue, isNull);
  });

  test('a DOCTYPE that is not inert is rejected with that reason', () async {
    // A parameter-entity reference inside the internal subset.
    final h = LoggerHarness(
      picker: _file(
        'real.xml',
        '<?xml version="1.0"?><!DOCTYPE logger [ %p; ]><logger/>',
      ),
    );
    addTearDown(h.dispose);
    await h.importDefinition();
    expect(h.definition.loaded, isNull);
    final issue = h.definition.issue! as LoggerDefinitionRejected;
    expect(issue.fileName, 'real.xml');
    expect(issue.reason, SsmDefinitionFailure.doctypeForbidden);
  });

  test('an entity declaration is rejected with that reason', () async {
    final h = LoggerHarness(
      picker: _file(
        'entity.xml',
        '<?xml version="1.0"?><!DOCTYPE logger [<!ENTITY x "y">]><logger/>',
      ),
    );
    addTearDown(h.dispose);
    await h.importDefinition();
    final issue = h.definition.issue! as LoggerDefinitionRejected;
    expect(issue.reason, SsmDefinitionFailure.entityDeclarationForbidden);
  });

  test('a plain DOCTYPE line naming the DTD is accepted', () async {
    final text = utf8.decode(syntheticLoggerBytes());
    final body = text.startsWith('<?xml')
        ? text.substring(text.indexOf('?>') + 2)
        : text;
    final h = LoggerHarness(
      picker: _file(
        'logger.xml',
        '<?xml version="1.0"?><!DOCTYPE logger SYSTEM "logger.dtd">$body',
      ),
    );
    addTearDown(h.dispose);
    await h.importDefinition();
    expect(h.definition.issue, isNull);
    expect(h.definition.loaded!.parameterCount, 25);
  });

  test('a file without an SSM protocol is rejected with that reason', () async {
    final h = LoggerHarness(
      picker: _file('other.xml', '<logger><protocols/></logger>'),
    );
    addTearDown(h.dispose);
    await h.importDefinition();
    final issue = h.definition.issue! as LoggerDefinitionRejected;
    expect(issue.reason, SsmDefinitionFailure.noSsmProtocol);
  });

  test('a file over the size limit is rejected without being read', () async {
    final h = LoggerHarness(
      picker: (_) async =>
          const LoggerPickedFile(name: 'huge.xml', bytes: null),
    );
    addTearDown(h.dispose);
    await h.importDefinition();
    final issue = h.definition.issue! as LoggerDefinitionRejected;
    expect(issue.reason, SsmDefinitionFailure.tooLarge);
  });

  test('a picker failure is reported and is not a rejection', () async {
    final h = LoggerHarness(picker: (_) async => throw StateError('picker'));
    addTearDown(h.dispose);
    await h.importDefinition();
    expect(h.definition.issue, isA<LoggerDefinitionPickerFailed>());
    expect(h.definition.loading, isFalse);
  });

  test('cancelling the picker changes nothing', () async {
    final h = LoggerHarness(picker: (_) async => null);
    addTearDown(h.dispose);
    await h.importDefinition();
    expect(h.definition.loaded, isNull);
    expect(h.definition.issue, isNull);
    expect(h.definition.loading, isFalse);
  });

  test('a rejected second import keeps the first definition', () async {
    var call = 0;
    final h = LoggerHarness(
      picker: (_) async => call++ == 0
          ? LoggerPickedFile(
              name: 'good.xml',
              bytes: Uint8List.fromList(syntheticLoggerBytes()),
            )
          : LoggerPickedFile(
              name: 'bad.xml',
              bytes: Uint8List.fromList(utf8.encode('<nope/>')),
            ),
    );
    addTearDown(h.dispose);
    await h.importDefinition();
    await h.importDefinition();
    expect(h.definition.loaded!.fileName, 'good.xml');
    final issue = h.definition.issue! as LoggerDefinitionRejected;
    expect(issue.fileName, 'bad.xml');
    expect(issue.reason, SsmDefinitionFailure.wrongRootElement);
  });

  test('import is refused while a run is active', () async {
    final h = LoggerHarness();
    addTearDown(h.dispose);
    await h.ready();
    h.select(['P1']);
    await h.start();
    final before = h.definition.loaded;
    final accepted = await h.container
        .read(ecuStudioLoggerDefinitionProvider.notifier)
        .import('pick');
    expect(accepted, isFalse);
    expect(h.definition.loaded, same(before));
    h.runController.stop();
  });
}
