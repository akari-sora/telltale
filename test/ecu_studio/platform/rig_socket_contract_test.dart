import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the production rig socket pipe passes its contract without a flavor or define', () async {
    // Dart privacy is library-scoped. Compile the original library with a
    // test main that supplies an already-connected loopback socket. The app
    // keeps its private pipe and its guarded adapter factory.
    const path = 'ecu_studio/platform/network_openport.dart';
    final packageUri = Uri.parse('package:torque_obd/$path');
    final source = await File('lib/$path').readAsString();
    final contract = File('test/ecu_studio/platform/support/rig_socket_contract.dart').absolute.uri;
    final imports = RegExp(r"^import '([^']+)'", multiLine: true);
    final relocated = source.replaceAllMapped(imports, (match) {
      final uri = packageUri.resolve(match[1]!);
      return "import '$uri'";
    });
    final temp = await Directory.systemTemp.createTemp('telltale-rig-pipe-');
    addTearDown(() => temp.delete(recursive: true));
    final entry = File.fromUri(temp.uri.resolve('socket_test.dart'));
    final library = relocated.replaceFirst(
      'library;', "library;\nimport '$contract' as contract;",
    );
    await entry.writeAsString(
      '$library\nvoid main() => contract.testRigSocketPipe(_NetworkPipe.new);\n',
    );
    final executable = Platform.isWindows ? 'flutter.bat' : 'flutter';
    final sdk = Platform.environment['FLUTTER_ROOT'];
    final result = await Process.run(
      sdk == null ? executable : '$sdk/bin/$executable',
      ['test', '--no-pub', '--reporter', 'expanded', entry.path],
      runInShell: Platform.isWindows,
    );
    expect(result.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
  }, timeout: const Timeout(Duration(minutes: 2)));
}
