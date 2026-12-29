/// A few more seconds of running time from iOS, asked for by name.
///
/// `UIApplication.beginBackgroundTask`, and nothing else. An unregistered
/// channel (every other host, and tests) answers nothing and changes nothing:
/// this only ever adds time, so there is no failure to report.
library;

import 'package:flutter/services.dart';

abstract final class BackgroundExecutionPlatform {
  static const MethodChannel channel = MethodChannel(
    'com.cbstudio.telltale/background_execution',
  );

  static const String beginMethod = 'begin';
  static const String endMethod = 'end';

  /// Asks for time. Asking again while it is still held does nothing.
  static Future<void> begin() => _invoke(beginMethod);

  /// Gives it back. iOS terminates an app that keeps it past the end, so the
  /// native side also lets go by itself when iOS says time is up.
  static Future<void> end() => _invoke(endMethod);

  static Future<void> _invoke(String method) async {
    try {
      await channel.invokeMethod<Object?>(method);
    } on Object {
      // Nothing was granted, which is where the caller already was.
    }
  }
}
