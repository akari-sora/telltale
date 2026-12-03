// The exported-files panel offers "Save a copy" only on Android and iOS, and
// says why not elsewhere: macOS builds may only read the operator's files,
// and on Windows and Linux the exports already sit in the Documents folder.
// The review page writes only the export its summary showed: a confirmation
// that arrives after the working copy changed writes nothing and says why.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/state/ecu_studio/rom_studio_seams.dart';

import '../../state/rom/support/rom_studio_harness.dart';
import 'support/rom_screen_pump.dart';

void main() {
  testWidgets('without a writable build there is no save button, and why', (
    tester,
  ) async {
    final h = RomHarness(
      extraOverrides: [
        ecuStudioSaveCopyAvailabilityProvider.overrideWithValue(
          EcuStudioSaveCopyAvailability.readOnlyBuild,
        ),
      ],
    );
    addTearDown(h.dispose);
    h.exportStore.add('stock-edited-0123abcd.bin', [1, 2]);
    await pumpRomRoute(tester, h);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ecu_studio_export_file_0')), findsOneWidget);
    expect(find.byKey(const Key('ecu_studio_export_save_0')), findsNothing);
    expect(find.byKey(const Key('ecu_studio_export_delete_0')), findsOneWidget);
    expect(
      find.text(
        'Saving a copy outside the app is not available in this build on '
        "this computer. The files stay in the app's storage until you delete "
        'them.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Save a copy hands one file'), findsNothing);
  });

  testWidgets('on Windows and Linux the panel points to the Documents folder', (
    tester,
  ) async {
    final h = RomHarness(
      extraOverrides: [
        ecuStudioSaveCopyAvailabilityProvider.overrideWithValue(
          EcuStudioSaveCopyAvailability.exportsInDocuments,
        ),
      ],
    );
    addTearDown(h.dispose);
    h.exportStore.add('stock-edited-0123abcd.bin', [1, 2]);
    await pumpRomRoute(tester, h);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ecu_studio_export_save_0')), findsNothing);
    expect(find.byKey(const Key('ecu_studio_export_delete_0')), findsOneWidget);
    expect(
      find.text(
        'Save a copy is not offered on this computer: your exports are '
        'already in your Documents folder, under ecu_studio. Copy them from '
        'there.',
      ),
      findsOneWidget,
    );
    // The phone wording (private storage, Save a copy, "leaves this phone")
    // is false where the export folder is the user's own Documents folder.
    expect(find.textContaining("this app's private storage"), findsNothing);
    expect(
      ecuStudioSaveCopyAvailability(TargetPlatform.windows),
      EcuStudioSaveCopyAvailability.exportsInDocuments,
    );
    expect(
      ecuStudioSaveCopyAvailability(TargetPlatform.linux),
      EcuStudioSaveCopyAvailability.exportsInDocuments,
    );
  });

  testWidgets('a folder holding what no complete export explains says so', (
    tester,
  ) async {
    final h = RomHarness();
    addTearDown(h.dispose);
    h.exportStore.withheld = 1;
    await pumpRomRoute(tester, h);
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Some items in this folder are not listed: they are not part of a '
        'complete export this app could check. They are left as they are.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('where it can write, each file offers a copy', (tester) async {
    final h = RomHarness();
    addTearDown(h.dispose);
    h.exportStore.add('stock-edited-0123abcd.bin', [1, 2]);
    await pumpRomRoute(tester, h);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ecu_studio_export_save_0')), findsOneWidget);
    expect(
      find.byKey(const Key('ecu_studio_export_save_unavailable')),
      findsNothing,
    );
  });

  testWidgets('a summary confirmed after the edits changed writes nothing', (
    tester,
  ) async {
    final h = RomHarness();
    addTearDown(h.dispose);
    await h.ready();
    h.workspaceController.editCell(
      table: 'Fuel Map',
      row: 0,
      column: 0,
      value: 9,
    );
    h.workspaceController.editCell(
      table: 'Fuel Map',
      row: 0,
      column: 1,
      value: 10,
    );
    await pumpRomRoute(tester, h);
    await tapVisible(tester, find.byKey(romKey('review')));
    await tapVisible(tester, find.byKey(romKey('export')));
    expect(find.byKey(romKey('export_summary')), findsOneWidget);
    // The working copy changes while the summary is still open.
    h.workspaceController.undo();
    await tester.pump();
    await tapVisible(tester, find.byKey(romKey('export_confirm')));
    expect((h.sink as FakeExportSink).saves, isEmpty);
    expect(
      find.text(
        'Nothing was written: the edits changed after the summary was shown. '
        'Review the changes and export again.',
      ),
      findsOneWidget,
    );
  });
}
