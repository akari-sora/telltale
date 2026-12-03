// "Hash copied" is a claim about the clipboard: it may appear only after the
// platform accepted the write, and a refusal is said in words.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../state/rom/support/rom_studio_harness.dart';
import 'support/rom_screen_pump.dart';

void main() {
  late RomHarness h;

  setUp(() => h = RomHarness());
  tearDown(() {
    expect(h.picker.answers, isEmpty, reason: 'unused dialog answers');
    h.dispose();
  });

  void clipboard(WidgetTester tester, Future<Object?> Function(MethodCall) on) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      on,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
  }

  testWidgets('the whole hash is copied before "Hash copied" shows', (
    tester,
  ) async {
    final written = <Object?>[];
    clipboard(tester, (call) async {
      if (call.method == 'Clipboard.setData') {
        written.add((call.arguments as Map<Object?, Object?>)['text']);
      }
      return null;
    });
    await h.openImage();
    await pumpRomRoute(tester, h);
    await tapVisible(tester, find.byKey(romKey('copy_hash')));
    expect(written, [baselineImage().sha256]);
    expect(find.text('Hash copied.'), findsOneWidget);
    expect(find.text('The hash could not be copied.'), findsNothing);
  });

  testWidgets('a refused clipboard write is reported, never as copied', (
    tester,
  ) async {
    clipboard(tester, (call) async {
      if (call.method == 'Clipboard.setData') {
        throw PlatformException(code: 'clipboard_refused');
      }
      return null;
    });
    await h.openImage();
    await pumpRomRoute(tester, h);
    await tapVisible(tester, find.byKey(romKey('copy_hash')));
    expect(find.text('Hash copied.'), findsNothing);
    expect(find.text('The hash could not be copied.'), findsOneWidget);
  });
}
