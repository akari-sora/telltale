library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/ecu_studio/core/adapter_byte_pipe.dart';
import 'package:torque_obd/ecu_studio/platform/openport_usb_platform.dart';

/// Wire codes are typed here by hand from the Kotlin sources
/// (`MatchRefusal`, `PermissionOutcome`, `OpenAuthorization`,
/// `OpenPortUsbProcess`, `AndroidUsbHost.open`); they are not read from the
/// Dart enum under test.
const Map<String, UsbRefusalReason> nativeStatusCodes =
    <String, UsbRefusalReason>{
      'usbHostUnavailable': UsbRefusalReason.usbHostUnavailable,
      'deviceNotFound': UsbRefusalReason.deviceNotFound,
      'identityMismatch': UsbRefusalReason.identityMismatch,
      'notOpenPort': UsbRefusalReason.notOpenPort,
      'bootloaderMode': UsbRefusalReason.bootloaderMode,
      'storageModeRemoveSdCard': UsbRefusalReason.storageModeRemoveSdCard,
      'dataInterfaceMissing': UsbRefusalReason.dataInterfaceMissing,
      'endpointsUnexpected': UsbRefusalReason.endpointsUnexpected,
      'permissionDenied': UsbRefusalReason.permissionDenied,
      'permissionNotGranted': UsbRefusalReason.permissionNotGranted,
      'permissionRevoked': UsbRefusalReason.permissionRevoked,
      'permissionRequestPending': UsbRefusalReason.permissionRequestPending,
      'permissionRequestFailed': UsbRefusalReason.permissionRequestFailed,
      'permissionTimedOut': UsbRefusalReason.permissionTimedOut,
      'detached': UsbRefusalReason.detached,
      'alreadyOpen': UsbRefusalReason.alreadyOpen,
      'releaseInProgress': UsbRefusalReason.releaseInProgress,
      'eventStreamNotListening': UsbRefusalReason.eventStreamNotListening,
      'openFailed': UsbRefusalReason.openFailed,
      'claimFailed': UsbRefusalReason.claimFailed,
      'deviceChanged': UsbRefusalReason.deviceChanged,
      'openCancelled': UsbRefusalReason.openCancelled,
    };

const String methodName = 'test.telltale/openport_usb';
const String eventName = 'test.telltale/openport_usb/events';
const MethodChannel methodChannel = MethodChannel(methodName);

const UsbCandidate cable = UsbCandidate(
  deviceName: 'usb-test-device-A',
  vendorId: 0x0403,
  productId: 0xCC4D,
  verdict: UsbCandidateVerdict.openPort,
);

const Map<String, Object?> cableIdentity = <String, Object?>{
  'deviceName': 'usb-test-device-A',
  'vendorId': 1027, // 0x0403
  'productId': 52301, // 0xCC4D
};

/// A scripted native side: answers method calls and records them.
final class FakeNative {
  FakeNative(this.messenger, {bool withEvents = true}) {
    messenger.setMockMethodCallHandler(methodChannel, _onCall);
    if (withEvents) {
      messenger.setMockStreamHandler(
        const EventChannel(eventName),
        MockStreamHandler.inline(
          onListen: (Object? arguments, MockStreamHandlerEventSink events) {
            log.add('listen');
            sink = events;
          },
          onCancel: (Object? arguments) {
            log.add('cancel');
            sink = null;
          },
        ),
      );
    }
  }

  final TestDefaultBinaryMessenger messenger;
  final List<String> log = <String>[];
  final List<MethodCall> calls = <MethodCall>[];
  final Map<String, FutureOr<Object?> Function(MethodCall call)> answers =
      <String, FutureOr<Object?> Function(MethodCall call)>{};
  MockStreamHandlerEventSink? sink;

  Future<Object?> _onCall(MethodCall call) async {
    log.add(call.method);
    calls.add(call);
    final answer = answers[call.method];
    if (answer == null) throw MissingPluginException();
    return answer(call);
  }

  void opened({int generation = 1}) {
    answers['open'] = (_) => <String, Object?>{
      'status': 'opened',
      'generation': generation,
      'maxPacketSize': 64,
    };
    answers['close'] = (_) => <String, Object?>{'status': 'closed'};
  }

  void bytes(int generation, List<int> data) => sink!.success(<String, Object?>{
    'event': 'bytes',
    'generation': generation,
    'data': Uint8List.fromList(data),
  });

  void closed(int generation, String cause, [String? detail]) =>
      sink!.success(<String, Object?>{
        'event': 'closed',
        'generation': generation,
        'cause': cause,
        'detail': detail,
      });

  void dispose() {
    messenger.setMockMethodCallHandler(methodChannel, null);
    messenger.setMockStreamHandler(const EventChannel(eventName), null);
  }
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = binding.defaultBinaryMessenger;
  late FakeNative native;

  OpenPortUsbPlatform platform({int maxBuffered = 1024}) => OpenPortUsbPlatform(
    channel: methodChannel,
    eventChannelName: eventName,
    maxBufferedIncomingBytes: maxBuffered,
  );

  Future<UsbOpenRefused> refusedOpen(
    OpenPortUsbPlatform platform, [
    UsbCandidate candidate = cable,
  ]) async {
    try {
      await platform.open(candidate);
    } on UsbOpenRefused catch (refusal) {
      return refusal;
    }
    fail('open did not refuse');
  }

  setUp(() => native = FakeNative(messenger));
  tearDown(() => native.dispose());

  group('listCandidates', () {
    test('maps every listed device and its verdict', () async {
      native.answers['listCandidates'] = (_) => <String, Object?>{
        'status': 'ok',
        'candidates': <Object?>[
          <String, Object?>{...cableIdentity, 'verdict': 'openPort'},
          <String, Object?>{
            'deviceName': 'usb-test-device-B',
            'vendorId': 1027,
            'productId': 52299, // 0xCC4B
            'verdict': 'bootloaderMode',
          },
          <String, Object?>{
            'deviceName': 'usb-test-device-C',
            'vendorId': 1027,
            'productId': 52300, // 0xCC4C
            'verdict': 'storageModeRemoveSdCard',
          },
          <String, Object?>{
            ...cableIdentity,
            'verdict': 'dataInterfaceMissing',
          },
          <String, Object?>{...cableIdentity, 'verdict': 'endpointsUnexpected'},
          <String, Object?>{...cableIdentity, 'verdict': 'notOpenPort'},
        ],
      };
      final result = await platform().listCandidates();
      final listed = (result as UsbCandidatesListed).candidates;
      expect(native.calls.single.arguments, isNull);
      expect(listed.map((c) => c.verdict), <UsbCandidateVerdict>[
        UsbCandidateVerdict.openPort,
        UsbCandidateVerdict.bootloaderMode,
        UsbCandidateVerdict.storageModeRemoveSdCard,
        UsbCandidateVerdict.dataInterfaceMissing,
        UsbCandidateVerdict.endpointsUnexpected,
        UsbCandidateVerdict.notOpenPort,
      ]);
      expect(listed[0].deviceName, 'usb-test-device-A');
      expect(listed[0].vendorId, 0x0403);
      expect(listed[0].productId, 0xCC4D);
      expect(listed[0].isClaimable, isTrue);
      expect(listed[1].productId, 0xCC4B);
      expect(listed.skip(1).any((c) => c.isClaimable), isFalse);
    });

    test('a missing plugin is usbHostUnavailable, not an exception', () async {
      final result = await platform().listCandidates();
      expect(
        (result as UsbCandidatesRefused).reason,
        UsbRefusalReason.usbHostUnavailable,
      );
    });

    test('a typed native refusal keeps its reason', () async {
      native.answers['listCandidates'] = (_) => <String, Object?>{
        'status': 'usbHostUnavailable',
      };
      final result = await platform().listCandidates();
      expect(
        (result as UsbCandidatesRefused).reason,
        UsbRefusalReason.usbHostUnavailable,
      );
    });

    test('a platform error carries its code as detail', () async {
      native.answers['listCandidates'] = (_) =>
          throw PlatformException(code: 'internal_error', message: 'x');
      final result = await platform().listCandidates() as UsbCandidatesRefused;
      expect(result.reason, UsbRefusalReason.platformError);
      expect(result.detail, 'internal_error');
    });

    test(
      'anything not understood is malformedReply, never a partial list',
      () async {
        final malformed = <Object?>[
          'ok',
          <String, Object?>{'status': 'ok'},
          <String, Object?>{'status': 'ok', 'candidates': 'none'},
          <String, Object?>{'status': 'somethingNew'},
          <String, Object?>{'candidates': <Object?>[]},
          for (final entry in <Object?>[
            'usb-test-device-A',
            <String, Object?>{...cableIdentity, 'verdict': 'looksFine'},
            <String, Object?>{...cableIdentity},
            <String, Object?>{
              ...cableIdentity,
              'verdict': 'openPort',
              'deviceName': '',
            },
            <String, Object?>{
              ...cableIdentity,
              'verdict': 'openPort',
              'deviceName': 5,
            },
            <String, Object?>{
              ...cableIdentity,
              'verdict': 'openPort',
              'vendorId': '1027',
            },
            <String, Object?>{
              ...cableIdentity,
              'verdict': 'openPort',
              'vendorId': 65536,
            },
            <String, Object?>{
              ...cableIdentity,
              'verdict': 'openPort',
              'productId': -1,
            },
          ])
            <String, Object?>{
              'status': 'ok',
              'candidates': <Object?>[
                <String, Object?>{...cableIdentity, 'verdict': 'openPort'},
                entry,
              ],
            },
        ];
        for (final reply in malformed) {
          native.answers['listCandidates'] = (_) => reply;
          final result = await platform().listCandidates();
          expect(
            result,
            isA<UsbCandidatesRefused>().having(
              (r) => r.reason,
              'reason',
              UsbRefusalReason.malformedReply,
            ),
            reason: '$reply',
          );
        }
      },
    );

    testWidgets('a native side that never answers times out', (tester) async {
      native.answers['listCandidates'] = (_) => Completer<Object?>().future;
      final pending = OpenPortUsbPlatform(
        channel: methodChannel,
        eventChannelName: eventName,
        callTimeout: const Duration(seconds: 3),
      ).listCandidates();
      await tester.pump(const Duration(seconds: 3));
      expect(
        (await pending as UsbCandidatesRefused).reason,
        UsbRefusalReason.timedOut,
      );
    });
  });

  group('requestPermission', () {
    test('sends the identity and maps granted', () async {
      native.answers['requestPermission'] = (_) => <String, Object?>{
        'status': 'granted',
      };
      expect(
        await platform().requestPermission(cable),
        isA<UsbPermissionGranted>(),
      );
      expect(native.calls.single.arguments, cableIdentity);
    });

    test('every native refusal code maps to its own reason', () async {
      for (final entry in nativeStatusCodes.entries) {
        native.answers['requestPermission'] = (_) => <String, Object?>{
          'status': entry.key,
        };
        final result = await platform().requestPermission(cable);
        expect(
          (result as UsbPermissionRefused).reason,
          entry.value,
          reason: entry.key,
        );
      }
      // The table above covers every reason that has a native origin.
      expect(
        UsbRefusalReason.values.toSet().difference(
          nativeStatusCodes.values.toSet(),
        ),
        <UsbRefusalReason>{
          UsbRefusalReason.platformError,
          UsbRefusalReason.malformedReply,
          UsbRefusalReason.timedOut,
        },
      );
    });

    test('an unknown status is not mapped to a neighbour', () async {
      native.answers['requestPermission'] = (_) => <String, Object?>{
        'status': 'grantedMaybe',
      };
      final result = await platform().requestPermission(cable);
      expect(
        (result as UsbPermissionRefused).reason,
        UsbRefusalReason.malformedReply,
      );
    });

    test('a device that is not claimable is refused without asking', () async {
      const bootloader = UsbCandidate(
        deviceName: 'usb-test-device-B',
        vendorId: 0x0403,
        productId: 0xCC4B,
        verdict: UsbCandidateVerdict.bootloaderMode,
      );
      final result = await platform().requestPermission(bootloader);
      expect(
        (result as UsbPermissionRefused).reason,
        UsbRefusalReason.bootloaderMode,
      );
      expect(native.calls, isEmpty);
    });

    test('a missing plugin is usbHostUnavailable', () async {
      final result = await platform().requestPermission(cable);
      expect(
        (result as UsbPermissionRefused).reason,
        UsbRefusalReason.usbHostUnavailable,
      );
    });
  });

  group('open', () {
    test('listens first, then opens, and returns the pipe', () async {
      native.opened(generation: 7);
      final pipe = await platform().open(cable);
      expect(native.log, <String>['listen', 'open']);
      expect(native.calls.single.arguments, cableIdentity);
      expect(pipe.generation, 7);
      expect(pipe.isOpen, isTrue);
    });

    test('every native refusal code is thrown as its own reason', () async {
      for (final entry in nativeStatusCodes.entries) {
        native.answers['open'] = (_) => <String, Object?>{'status': entry.key};
        expect(
          (await refusedOpen(platform())).reason,
          entry.value,
          reason: entry.key,
        );
      }
    });

    test('a refused open stops listening', () async {
      native.answers['open'] = (_) => <String, Object?>{
        'status': 'permissionNotGranted',
      };
      await refusedOpen(platform());
      expect(native.log, <String>['listen', 'open', 'cancel']);
    });

    test(
      'no event channel means usbHostUnavailable and no open call',
      () async {
        native.dispose();
        native = FakeNative(messenger, withEvents: false)..opened();
        expect(
          (await refusedOpen(platform())).reason,
          UsbRefusalReason.usbHostUnavailable,
        );
        expect(native.log, isEmpty);
      },
    );

    test('a missing method handler is usbHostUnavailable', () async {
      expect(
        (await refusedOpen(platform())).reason,
        UsbRefusalReason.usbHostUnavailable,
      );
    });

    test('a second open on the same platform is refused locally', () async {
      native.opened();
      final usb = platform();
      await usb.open(cable);
      expect((await refusedOpen(usb)).reason, UsbRefusalReason.alreadyOpen);
      expect(native.log, <String>['listen', 'open']);
    });

    test('a reply without a usable generation is malformed', () async {
      for (final generation in <Object?>[null, 0, -3, '1', 1.5]) {
        native.answers['open'] = (_) => <String, Object?>{
          'status': 'opened',
          'generation': generation,
        };
        expect(
          (await refusedOpen(platform())).reason,
          UsbRefusalReason.malformedReply,
          reason: '$generation',
        );
      }
    });

    test(
      'a device that is not claimable is refused without any call',
      () async {
        const storage = UsbCandidate(
          deviceName: 'usb-test-device-C',
          vendorId: 0x0403,
          productId: 0xCC4C,
          verdict: UsbCandidateVerdict.storageModeRemoveSdCard,
        );
        expect(
          (await refusedOpen(platform(), storage)).reason,
          UsbRefusalReason.storageModeRemoveSdCard,
        );
        expect(native.log, isEmpty);
      },
    );

    test('after a pipe closes the platform can open again', () async {
      native.opened(generation: 1);
      final usb = platform();
      final first = await usb.open(cable);
      await first.close();
      native.opened(generation: 2);
      final second = await usb.open(cable);
      expect(second.generation, 2);
      expect(native.log, <String>[
        'listen', 'open', 'close', 'cancel', 'listen', 'open', //
      ]);
    });
  });

  group('incoming', () {
    test('bytes that arrive before anyone listens are kept in order', () async {
      native.opened();
      final pipe = await platform().open(cable);
      native.bytes(1, <int>[0x61, 0x72]);
      native.bytes(1, <int>[0x6F]);
      await pumpEventQueue();
      final received = <List<int>>[];
      pipe.incoming.listen(received.add);
      await pumpEventQueue();
      native.bytes(1, <int>[0x0D, 0x0A]);
      await pumpEventQueue();
      expect(received, <List<int>>[
        <int>[0x61, 0x72],
        <int>[0x6F],
        <int>[0x0D, 0x0A],
      ]);
    });

    test('incoming is single-subscription', () async {
      native.opened();
      final pipe = await platform().open(cable);
      pipe.incoming.listen((_) {});
      expect(() => pipe.incoming.listen((_) {}), throwsStateError);
    });

    test(
      'chunks and closures of another generation are dropped and counted',
      () async {
        native.opened(generation: 5);
        final usb = platform();
        final pipe = await usb.open(cable);
        final received = <List<int>>[];
        pipe.incoming.listen(received.add);
        native.bytes(4, <int>[1]);
        native.bytes(6, <int>[2]);
        native.closed(4, 'detached');
        native.bytes(5, <int>[3]);
        await pumpEventQueue();
        expect(received, <List<int>>[
          <int>[3],
        ]);
        expect(usb.droppedForeignEvents, 3);
        expect(pipe.isOpen, isTrue);
      },
    );

    test(
      'events that arrive while open is still pending are held, then routed',
      () async {
        native.answers['close'] = (_) => <String, Object?>{'status': 'closed'};
        native.answers['open'] = (_) async {
          native.bytes(9, <int>[0x41]);
          native.bytes(8, <int>[0x42]); // an older opening's straggler
          await pumpEventQueue();
          return <String, Object?>{'status': 'opened', 'generation': 9};
        };
        final usb = platform();
        final pipe = await usb.open(cable);
        final received = <List<int>>[];
        pipe.incoming.listen(received.add);
        await pumpEventQueue();
        expect(received, <List<int>>[
          <int>[0x41],
        ]);
        expect(usb.droppedForeignEvents, 1);
      },
    );

    test(
      'unreadable events are counted and a broken bytes event ends the pipe',
      () async {
        native.opened();
        final usb = platform();
        final pipe = await usb.open(cable);
        native.sink!.success('bytes');
        native.sink!.success(<String, Object?>{'event': 'bytes'});
        native.sink!.success(<String, Object?>{
          'event': 'novel',
          'generation': 1,
        });
        await pumpEventQueue();
        expect(usb.malformedEvents, 3);
        expect(pipe.isOpen, isTrue);
        native.sink!.success(<String, Object?>{
          'event': 'bytes',
          'generation': 1,
          'data': <int>[1, 2],
        });
        await pumpEventQueue();
        final closure = await pipe.closed;
        expect(closure.cause, PipeClosureCause.ioFailure);
        expect(closure.detail, 'malformed_bytes_event');
        expect(native.log, containsAllInOrder(<String>['close', 'cancel']));
      },
    );

    test(
      'unread bytes beyond the bound close the pipe instead of growing',
      () async {
        native.opened();
        final pipe = await platform(maxBuffered: 4).open(cable);
        native.bytes(1, <int>[1, 2, 3, 4]); // exactly at the bound: kept
        await pumpEventQueue();
        expect(pipe.isOpen, isTrue);
        native.bytes(1, <int>[5]);
        await pumpEventQueue();
        final closure = await pipe.closed;
        expect(closure.cause, PipeClosureCause.ioFailure);
        expect(closure.detail, 'incoming_buffer_overflow');
        expect(native.calls.last.method, 'close');
        expect(native.calls.last.arguments, <String, Object?>{'generation': 1});
      },
    );

    test('bytes read by a listener do not count against the bound', () async {
      native.opened();
      final pipe = await platform(maxBuffered: 4).open(cable);
      var total = 0;
      pipe.incoming.listen((chunk) => total += chunk.length);
      for (var i = 0; i < 5; i++) {
        native.bytes(1, <int>[1, 2, 3]);
        await pumpEventQueue();
      }
      expect(total, 15);
      expect(pipe.isOpen, isTrue);
    });
  });

  group('closure', () {
    const causes = <String, PipeClosureCause>{
      'closedByOwner': PipeClosureCause.closedByOwner,
      'detached': PipeClosureCause.detached,
      'permissionRevoked': PipeClosureCause.permissionRevoked,
      'ioFailure': PipeClosureCause.ioFailure,
      // Not a cause this side knows: reported as a failure, not guessed.
      'somethingNew': PipeClosureCause.ioFailure,
    };

    for (final entry in causes.entries) {
      test('native cause ${entry.key}', () async {
        native.opened();
        final pipe = await platform().open(cable);
        final done = Completer<void>();
        pipe.incoming.listen((_) {}, onDone: done.complete);
        native.closed(1, entry.key, 'rx_wait_failed');
        final closure = await pipe.closed;
        expect(closure.cause, entry.value);
        expect(closure.detail, 'rx_wait_failed');
        expect(pipe.isOpen, isFalse);
        await done.future;
        await pumpEventQueue();
        expect(native.log.last, 'cancel');
      });
    }

    test('a closed pipe refuses writes without calling native', () async {
      native.opened();
      final pipe = await platform().open(cable);
      native.closed(1, 'detached');
      await pipe.closed;
      final before = native.calls.length;
      final result = await pipe.write(
        Uint8List.fromList(<int>[1]),
        timeout: const Duration(milliseconds: 100),
      );
      expect(result.disposition, PipeWriteDisposition.provenNotWritten);
      expect(result.reason, 'closed');
      expect(native.calls.length, before);
    });

    test('nothing is delivered after the closure', () async {
      native.opened();
      final usb = platform();
      final pipe = await usb.open(cable);
      final received = <List<int>>[];
      pipe.incoming.listen(received.add);
      final sink = native.sink!;
      native.closed(1, 'detached');
      sink.success(<String, Object?>{
        'event': 'bytes',
        'generation': 1,
        'data': Uint8List.fromList(<int>[9]),
      });
      await pumpEventQueue();
      expect(received, isEmpty);
    });

    test('close is idempotent and completes closed as closedByOwner', () async {
      native.opened();
      final pipe = await platform().open(cable);
      await Future.wait(<Future<void>>[pipe.close(), pipe.close()]);
      await pipe.close();
      expect((await pipe.closed).cause, PipeClosureCause.closedByOwner);
      expect(native.log.where((m) => m == 'close').length, 1);
      expect(native.calls.last.arguments, <String, Object?>{'generation': 1});
    });

    test('close still completes when the native side cannot answer', () async {
      native.opened();
      final pipe = await platform().open(cable);
      native.answers['close'] = (_) =>
          throw PlatformException(code: 'internal_error');
      await pipe.close();
      expect((await pipe.closed).cause, PipeClosureCause.closedByOwner);
    });

    test(
      'the native closure wins over the local one when it arrives first',
      () async {
        native.opened();
        final pipe = await platform().open(cable);
        native.answers['close'] = (_) async {
          native.closed(1, 'detached');
          await pumpEventQueue();
          return <String, Object?>{'status': 'notOpen'};
        };
        await pipe.close();
        expect((await pipe.closed).cause, PipeClosureCause.detached);
      },
    );
  });

  group('write', () {
    final payload = Uint8List.fromList(<int>[0x61, 0x74, 0x69, 0x0D, 0x0A]);
    const timeout = Duration(milliseconds: 250);

    Future<AdapterBytePipe> openPipe() async {
      native.opened(generation: 3);
      return platform().open(cable);
    }

    test('sends generation, bytes and timeout, and maps written', () async {
      final pipe = await openPipe();
      native.answers['write'] = (_) => <String, Object?>{
        'disposition': 'written',
        'bytesAccepted': 5,
        'reason': null,
      };
      final result = await pipe.write(payload, timeout: timeout);
      expect(result.disposition, PipeWriteDisposition.written);
      expect(result.bytesAccepted, 5);
      expect(result.reason, isNull);
      final arguments = native.calls.last.arguments as Map<Object?, Object?>;
      expect(arguments['generation'], 3);
      expect(arguments['timeoutMs'], 250);
      expect(arguments['data'], <int>[0x61, 0x74, 0x69, 0x0D, 0x0A]);
      expect(arguments.length, 3);
    });

    test('maps provenNotWritten with its reason', () async {
      final pipe = await openPipe();
      native.answers['write'] = (_) => <String, Object?>{
        'disposition': 'provenNotWritten',
        'bytesAccepted': 0,
        'reason': 'write_queue_full',
      };
      final result = await pipe.write(payload, timeout: timeout);
      expect(result.disposition, PipeWriteDisposition.provenNotWritten);
      expect(result.reason, 'write_queue_full');
    });

    test('maps partialOrUnknown with the accepted lower bound', () async {
      final pipe = await openPipe();
      native.answers['write'] = (_) => <String, Object?>{
        'disposition': 'partialOrUnknown',
        'bytesAccepted': 2,
        'reason': 'transfer_error',
      };
      final result = await pipe.write(payload, timeout: timeout);
      expect(result.disposition, PipeWriteDisposition.partialOrUnknown);
      expect(result.bytesAccepted, 2);
      expect(result.reason, 'transfer_error');
    });

    test('refuses empty, oversize and out-of-range timeouts locally', () async {
      final pipe = await openPipe();
      final before = native.calls.length;
      Future<String?> reason(Uint8List bytes, Duration timeout) async {
        final result = await pipe.write(bytes, timeout: timeout);
        expect(result.disposition, PipeWriteDisposition.provenNotWritten);
        expect(result.bytesAccepted, 0);
        return result.reason;
      }

      expect(await reason(Uint8List(0), timeout), 'empty');
      expect(await reason(Uint8List(4401), timeout), 'oversize');
      expect(await reason(payload, Duration.zero), 'timeout_out_of_range');
      expect(
        await reason(payload, const Duration(seconds: 30, milliseconds: 1)),
        'timeout_out_of_range',
      );
      expect(native.calls.length, before);
    });

    test('the 4400-byte cap itself crosses the channel', () async {
      final pipe = await openPipe();
      native.answers['write'] = (_) => <String, Object?>{
        'disposition': 'written',
        'bytesAccepted': 4400,
        'reason': null,
      };
      final result = await pipe.write(
        Uint8List(4400),
        timeout: const Duration(seconds: 30),
      );
      expect(result.isWritten, isTrue);
    });

    test(
      'a contradictory or unreadable reply is unknown, never written',
      () async {
        final pipe = await openPipe();
        final replies = <Object?>[
          null,
          'written',
          <String, Object?>{'disposition': 'written', 'bytesAccepted': 4},
          <String, Object?>{'disposition': 'written', 'bytesAccepted': 6},
          <String, Object?>{'disposition': 'written', 'bytesAccepted': '5'},
          <String, Object?>{'disposition': 'written'},
          <String, Object?>{'disposition': 'sent', 'bytesAccepted': 5},
          <String, Object?>{
            'disposition': 'provenNotWritten',
            'bytesAccepted': 1,
          },
          <String, Object?>{
            'disposition': 'partialOrUnknown',
            'bytesAccepted': -1,
          },
          <String, Object?>{
            'disposition': 'written',
            'bytesAccepted': 5,
            'reason': 7,
          },
        ];
        for (final reply in replies) {
          native.answers['write'] = (_) => reply;
          final result = await pipe.write(payload, timeout: timeout);
          expect(
            result.disposition,
            PipeWriteDisposition.partialOrUnknown,
            reason: '$reply',
          );
          expect(result.reason, 'malformed_reply', reason: '$reply');
          expect(result.bytesAccepted, 0, reason: '$reply');
        }
      },
    );

    test(
      'bad_arguments is proven unwritten, any other error is unknown',
      () async {
        final pipe = await openPipe();
        native.answers['write'] = (_) =>
            throw PlatformException(code: 'bad_arguments');
        var result = await pipe.write(payload, timeout: timeout);
        expect(result.disposition, PipeWriteDisposition.provenNotWritten);
        expect(result.reason, 'bad_arguments');

        native.answers['write'] = (_) =>
            throw PlatformException(code: 'internal_error');
        result = await pipe.write(payload, timeout: timeout);
        expect(result.disposition, PipeWriteDisposition.partialOrUnknown);
        expect(result.reason, 'platform_error');
      },
    );

    test('a handler that vanished is proven unwritten', () async {
      final pipe = await openPipe();
      native.answers.remove('write');
      final result = await pipe.write(payload, timeout: timeout);
      expect(result.disposition, PipeWriteDisposition.provenNotWritten);
      expect(result.reason, 'channel_unavailable');
    });

    testWidgets(
      'a reply that never comes is unknown after timeout plus margin',
      (tester) async {
        native.opened(generation: 3);
        final pipe = await OpenPortUsbPlatform(
          channel: methodChannel,
          eventChannelName: eventName,
          writeReplyMargin: const Duration(milliseconds: 500),
        ).open(cable);
        native.answers['write'] = (_) => Completer<Object?>().future;
        PipeWriteResult? result;
        unawaited(
          pipe.write(payload, timeout: timeout).then((r) => result = r),
        );
        await tester.pump(const Duration(milliseconds: 749));
        expect(result, isNull);
        await tester.pump(const Duration(milliseconds: 1));
        expect(result!.disposition, PipeWriteDisposition.partialOrUnknown);
        expect(result!.reason, 'channel_timeout');
      },
    );
  });

  test('the default channel names are the ones the Kotlin side registers', () {
    final usb = OpenPortUsbPlatform();
    expect(usb.channel.name, 'com.cbstudio.telltale/openport_usb');
    expect(usb.eventChannelName, 'com.cbstudio.telltale/openport_usb/events');
  });
}
