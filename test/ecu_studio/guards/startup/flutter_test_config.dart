import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../flutter_test_config.dart' as project;

// Capture the ProviderScope supplied by the production entry point before
// mounting any screens or starting their background services.
class StartupBinding extends AutomatedTestWidgetsFlutterBinding {
  ProviderScope? appScope;

  @override
  Widget wrapWithDefaultView(Widget rootWidget) {
    if (rootWidget is ProviderScope) appScope = rootWidget;
    return super.wrapWithDefaultView(const SizedBox.shrink());
  }
}

Future<void> testExecutable(FutureOr<void> Function() testMain) {
  StartupBinding();
  return project.testExecutable(testMain);
}
