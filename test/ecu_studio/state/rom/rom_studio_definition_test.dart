import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/core/content_hash.dart';
import 'package:torque_obd/ecu_studio/rom/definition/definition_xml.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_seams.dart';

import 'support/rom_studio_harness.dart';

/// A RomRaider definition with id [id] inheriting from [base].
List<int> _child(String id, String base) => utf8.encode(
  '<roms><rom base="$base"><romid><xmlid>$id</xmlid>$matchingRomId</romid>'
  '</rom></roms>',
);

void main() {
  late RomHarness h;

  setUp(() => h = RomHarness());
  tearDown(() {
    expect(h.picker.answers, isEmpty, reason: 'unused dialog answers');
    h.dispose();
  });

  test('one definition id is chosen and resolved by itself', () async {
    await h.importDefinition();
    final state = h.definition;
    expect(h.picker.asked, [RomStudioPickKind.definition]);
    expect(state.files.single.name, 'fixture.xml');
    expect(
      state.files.single.sha256,
      sha256Hex(Uint8List.fromList(definitionBytes())),
    );
    expect(state.romIds, ['TTWS1']);
    expect(state.selectedId, 'TTWS1');
    expect(state.resolved!.inheritanceChain, ['TTWS1']);
    expect(state.problem, isNull);
    expect(state.busy, isFalse);
  });

  test('with several ids nothing is chosen until the operator picks', () async {
    h.picker.willReturnMany([
      pickedFile('base.xml', definitionBytes()),
      pickedFile('child.xml', _child('TTWS2', 'TTWS1')),
    ]);
    await h.definitionController.importFiles();
    expect(h.definition.romIds, ['TTWS1', 'TTWS2']);
    expect(h.definition.selectedId, isNull);
    expect(h.definition.resolved, isNull);

    await h.definitionController.select('TTWS2');
    expect(h.definition.selectedId, 'TTWS2');
    expect(h.definition.resolved!.inheritanceChain, ['TTWS1', 'TTWS2']);
  });

  test('a missing base names the file set and the missing id', () async {
    h.picker.willReturnMany([pickedFile('child.xml', _child('TTWS2', 'NOPE'))]);
    await h.definitionController.importFiles();
    // The set parses; resolving its only id fails.
    final problem = h.definition.problem!;
    expect(problem.rejection, DefinitionFailure.missingBase);
    expect(problem.subject, 'NOPE');
    expect(h.definition.resolved, isNull);
    expect(h.definition.selectedId, 'TTWS2');
  });

  test('an entity declaration is refused and names the file', () async {
    h.picker.willReturnMany([
      pickedFile(
        'evil.xml',
        utf8.encode(
          '<?xml version="1.0"?><!DOCTYPE roms [<!ENTITY x "y">]><roms/>',
        ),
      ),
    ]);
    await h.definitionController.importFiles();
    final problem = h.definition.problem!;
    expect(problem.rejection, DefinitionFailure.entityDeclarationForbidden);
    expect(problem.file, 'evil.xml');
    expect(h.definition.files, isEmpty);
  });

  test('a plain DOCTYPE line is accepted', () async {
    h.picker.willReturnMany([
      pickedFile(
        'doc.xml',
        utf8.encode(
          '<?xml version="1.0"?><!DOCTYPE roms SYSTEM "ecu_defs.dtd">'
          '${utf8.decode(definitionBytes())}',
        ),
      ),
    ]);
    await h.definitionController.importFiles();
    expect(h.definition.problem, isNull);
    expect(h.definition.resolved, isNotNull);
  });

  test('a refused import leaves the earlier set in place', () async {
    await h.importDefinition();
    final before = h.definition.resolved;
    h.picker.willReturnMany([pickedFile('empty.xml', const [])]);
    await h.definitionController.importFiles();
    expect(h.definition.problem!.rejection, DefinitionFailure.fileEmpty);
    expect(identical(h.definition.resolved, before), isTrue);
    expect(h.definition.files.single.name, 'fixture.xml');
  });

  test('two files with one name are refused', () async {
    await h.importDefinition();
    h.picker.willReturnMany([pickedFile('fixture.xml', definitionBytes())]);
    await h.definitionController.importFiles();
    expect(
      h.definition.problem!.failure,
      RomStudioFileFailure.duplicateFileName,
    );
  });

  test('a file declared above the cap is refused unread', () async {
    h.picker.willReturnMany([
      unreadableFile('big.xml', declaredLength: maxDefinitionFileBytes + 1),
    ]);
    await h.definitionController.importFiles();
    final problem = h.definition.problem!;
    expect(problem.rejection, DefinitionFailure.fileTooLarge);
    expect(problem.file, 'big.xml');
  });

  test('more files than the cap are refused unread', () async {
    h.picker.willReturnMany([
      for (var i = 0; i <= maxDefinitionFiles; i++)
        unreadableFile('f$i.xml', declaredLength: 10),
    ]);
    await h.definitionController.importFiles();
    expect(h.definition.problem!.rejection, DefinitionFailure.tooManyFiles);
  });

  test('a set declared above the total cap is refused unread', () async {
    const perFile = maxDefinitionFileBytes;
    const count = maxDefinitionSetBytes ~/ perFile + 1;
    h.picker.willReturnMany([
      for (var i = 0; i < count; i++)
        unreadableFile('f$i.xml', declaredLength: perFile),
    ]);
    await h.definitionController.importFiles();
    expect(h.definition.problem!.rejection, DefinitionFailure.setTooLarge);
  });

  test('a read failure and a dialog failure are reported', () async {
    h.picker.willReturnMany([unreadableFile('gone.xml')]);
    await h.definitionController.importFiles();
    expect(h.definition.problem!.failure, RomStudioFileFailure.readFailed);
    h.picker.willThrow();
    await h.definitionController.importFiles();
    expect(h.definition.problem!.failure, RomStudioFileFailure.pickerFailed);
  });

  test('a dismissed dialog changes nothing', () async {
    h.picker.willReturnMany(const []);
    await h.definitionController.importFiles();
    expect(h.definition.files, isEmpty);
    expect(h.definition.problem, isNull);
  });

  test('clearing forgets every file', () async {
    await h.importDefinition();
    h.definitionController.clear();
    expect(h.definition.files, isEmpty);
    expect(h.definition.resolved, isNull);
  });

  test('parsing and resolving really run in another isolate', () async {
    // The production runner, not the inline one: the task and its result
    // must be sendable between isolates.
    final real = RomHarness(inlineBackground: false);
    addTearDown(real.dispose);
    real.picker.willReturnMany([pickedFile('fixture.xml', definitionBytes())]);
    await real.definitionController.importFiles();
    expect(real.definition.problem, isNull);
    expect(real.definition.resolved!.id, 'TTWS1');
    expect(real.definition.resolved!.table('Fuel Map'), isNotNull);
  });
}
