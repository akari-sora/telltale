import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:torque_obd/core/form_factor.dart';
import 'package:torque_obd/diagnostics/diagnostic_link.dart';
import 'package:torque_obd/ecu_studio/core/adapter_byte_pipe.dart';
import 'package:torque_obd/ecu_studio/identity/ecu_identity_reader.dart';
import 'package:torque_obd/ecu_studio/openport/openport_adapter.dart';
import 'package:torque_obd/ecu_studio/platform/openport_usb_platform.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_access.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_active_link.dart';
import 'package:torque_obd/state/ecu_studio/ecu_studio_session.dart';

import '../../openport/support/openport_test_support.dart';
import 'hub_fakes.dart';

DiagnosticRequest request(
  EcuStudioActiveLink link, {
  DiagnosticOwnership? ownership,
  int? generation,
}) => DiagnosticRequest(
  id: const DiagnosticRequestId('test-read'),
  pdu: ApplicationPdu([0x09, 0]),
  target: DiagnosticTarget.wholeVehicleObd,
  requiredCapabilities: const {DiagnosticCapability.applicationPdu},
  connectionGeneration: generation ?? link.connectionGeneration,
  ownership: ownership ?? link.ownership,
  responseTimeout: const Duration(milliseconds: 500),
);

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  Future<HubRig> rig({bool host = true, bool enabled = true}) async {
    final r = await HubRig.create(host: host, enabled: enabled);
    addTearDown(r.container.dispose);
    r.listen();
    return r;
  }

  test('the platform gate admits Android phones and tablets, and excludes watches and other platforms', () {
    final previous = debugDefaultTargetPlatformOverride;
    final wasWatch = FormFactor.isWatch;
    try {
      for (final (platform, watch, expected) in [
        (TargetPlatform.android, false, true),
        (TargetPlatform.android, true, false),
        (TargetPlatform.iOS, false, false),
        (TargetPlatform.macOS, false, false),
      ]) {
        debugDefaultTargetPlatformOverride = platform;
        FormFactor.debugIsWatch = watch;
        expect(
          ProviderContainer.test().read(ecuStudioHostPlatformProvider),
          expected,
        );
      }
    } finally {
      FormFactor.debugIsWatch = wasWatch;
      debugDefaultTargetPlatformOverride = previous;
    }
  });

  test('unsupported platform and locked access cannot start USB', () async {
    final unsupported = await rig(host: false);
    await unsupported.session.listCandidates();
    expect(unsupported.state.stage, StudioSessionStage.unavailable);
    final locked = await rig(enabled: false);
    await locked.session.listCandidates();
    expect(locked.state.stage, StudioSessionStage.idle);
    expect(locked.usb.opens, isEmpty);
  });

  test('zero, one, multiple and refused descriptors stay listed until an explicit choice', () async {
    final r = await rig();
    final refused = [
      for (final verdict in UsbCandidateVerdict.values.where(
        (v) => v.refusal != null,
      ))
        UsbCandidate(
          deviceName: verdict.code,
          vendorId: 0x403,
          productId: 0xcc4d,
          verdict: verdict,
        ),
    ];
    for (final candidates in [
      <UsbCandidate>[],
      [deviceOne],
      [deviceOne, deviceTwo, ...refused],
    ]) {
      r.usb.listed = UsbCandidatesListed(candidates);
      await r.session.listCandidates();
      expect(r.state.devices, candidates);
      expect(r.state.stage, StudioSessionStage.candidates);
    }
    for (final unsuitable in refused) {
      await r.session.selectDevice(unsuitable);
      expect(r.state.devices, contains(unsuitable));
    }
    await r.session.selectDevice(
      const UsbCandidate(
        deviceName: 'foreign',
        vendorId: 0x403,
        productId: 0xcc4d,
        verdict: UsbCandidateVerdict.openPort,
      ),
    );
    expect(r.usb.grantedRequests, isEmpty);
    expect(r.usb.opens, isEmpty);
  });

  test(
    'all USB refusals stay typed; no denied permission opens the pipe',
    () async {
      final r = await rig();
      for (final reason in UsbRefusalReason.values.where(
        (v) => v != UsbRefusalReason.usbHostUnavailable,
      )) {
        r.usb.permission = UsbPermissionRefused(
          reason,
          detail: 'private detail',
        );
        await r.identify();
        expect(r.state.usbReason, reason);
        expect(
          r.state.stage,
          reason == UsbRefusalReason.permissionDenied
              ? StudioSessionStage.permissionDenied
              : StudioSessionStage.closed,
        );
      }
      r.usb.listed = const UsbCandidatesRefused(
        UsbRefusalReason.usbHostUnavailable,
      );
      await r.session.listCandidates();
      expect(r.state.stage, StudioSessionStage.unavailable);
      expect(r.usb.opens, isEmpty);
    },
  );

  test('chosen device, firmware, eight physical pairs, no automatic reads or second session', () async {
    final r = await rig();
    await r.identify();
    expect(r.state.firmware, '1.17.4877');
    expect(r.usb.grantedRequests, [deviceTwo]);
    expect(r.usb.opens, [deviceTwo]);
    expect(r.container.read(ecuStudioActiveLinkProvider), isNull);
    await r.session.openChannel();
    await r.session.openChannel();
    await r.session.selectDevice(deviceOne);
    await r.session.listCandidates();
    expect(r.stages, [
      StudioSessionStage.idle,
      StudioSessionStage.listing,
      StudioSessionStage.candidates,
      StudioSessionStage.requestingPermission,
      StudioSessionStage.opening,
      StudioSessionStage.adapterIdentified,
      StudioSessionStage.openingChannel,
      StudioSessionStage.channelOpen,
    ]);
    final p = r.usb.pipes.single;
    expect(p.lines.where((l) => l.startsWith('ato')), hasLength(1));
    expect(p.lines.singleWhere((l) => l.startsWith('ato')), contains('500000'));
    final filters = [
      for (final (i, line) in p.lines.indexed)
        if (line.startsWith('atf')) p.writes[i],
    ];
    expect(filters, hasLength(8));
    for (var i = 0; i < filters.length; i++) {
      expect(filters[i].sublist(filters[i].length - 12), [
        255,
        255,
        255,
        255,
        0,
        0,
        7,
        0xe8 + i,
        0,
        0,
        7,
        0xe0 + i,
      ]);
    }
    final active = r.container.read(ecuStudioActiveLinkProvider)!;
    expect(active.origin, IdentityOrigin.liveVehicle);
    expect(active.connectionGeneration, p.generation);
    expect(r.usb.cables.single.transmits, isEmpty);
    expect(r.state.pin16, isNull);
    await r.session.readBatteryMillivolts();
    expect(r.state.pin16!.millivolts, 12480);
    expect(r.state.pin16!.observedAt, HubRig.now);
    expect(r.usb.opens, [deviceTwo]);
  });

  test(
    'token and generation are checked; old closes cannot retire a new link',
    () async {
      final r = await rig();
      await r.connect();
      final first = r.container.read(ecuStudioActiveLinkProvider)!;
      for (final invalid in [
        request(
          first,
          ownership: const DiagnosticOwnership(
            mode: DiagnosticOwnershipMode.oneShot,
            token: 'other',
          ),
        ),
        request(first, generation: 999),
      ]) {
        await expectLater(
          first.link.send(invalid),
          throwsA(isA<DiagnosticLinkException>()),
        );
      }
      expect(r.usb.cables.single.transmits, isEmpty);
      await r.session.close();
      expect(r.state.cause, StudioCloseCause.owner);
      expect(r.container.read(ecuStudioActiveLinkProvider), isNull);
      await r.connect();
      final second = r.container.read(ecuStudioActiveLinkProvider)!;
      r.container
          .read(ecuStudioActiveLinkProvider.notifier)
          .retire(first.connectionGeneration);
      expect(r.container.read(ecuStudioActiveLinkProvider), same(second));
      expect(first.ownership.token, isNot(same(second.ownership.token)));
      await expectLater(
        first.link.send(request(first)),
        throwsA(isA<DiagnosticLinkException>()),
      );
      expect(r.usb.cables.last.transmits, isEmpty);
    },
  );

  test(
    'link users and pin 16 serialize; every functional responder can answer',
    () async {
      final r = await rig();
      await r.connect();
      final cable = r.usb.cables.single;
      cable.onTransmit = (_) => cat([
        for (var id = 0x7e8; id <= 0x7ef; id++)
          canFrame(6, 0x40, 1, [...canId(id), 0x49, 0x00, 0, 0, 0, 0]),
      ]);
      final active = r.container.read(ecuStudioActiveLinkProvider)!;
      final first = active.link.send(request(active));
      final adc = r.session.readBatteryMillivolts();
      final next = active.link.send(request(active));
      await settle();
      expect(cable.transmits, hasLength(1));
      expect(cable.transmits.single.canId, 0x7df);
      expect(
        r.usb.pipes.single.lines.where((l) => l.startsWith('atr')),
        isEmpty,
      );
      r.clock.elapse(const Duration(milliseconds: 500));
      expect((await first).messages.map((m) => m.sourceAddress!.value), [
        '7E8',
        '7E9',
        '7EA',
        '7EB',
        '7EC',
        '7ED',
        '7EE',
        '7EF',
      ]);
      await adc;
      await settle();
      expect(cable.transmits, hasLength(2));
      r.clock.elapse(const Duration(milliseconds: 500));
      await next;
      expect(r.state.pin16!.millivolts, 12480);
    },
  );

  test(
    'unplug while listing, requesting permission or awaiting native open',
    () async {
      final r = await rig();
      r.usb.listed = const UsbCandidatesRefused(UsbRefusalReason.detached);
      await r.session.listCandidates();
      expect(r.state.cause, StudioCloseCause.detached);
      r.usb.listed = const UsbCandidatesListed([deviceTwo]);
      r.usb.permission = const UsbPermissionRefused(UsbRefusalReason.detached);
      await r.identify();
      expect(r.state.cause, StudioCloseCause.detached);
      expect(r.usb.opens, isEmpty);
      r.usb.permission = const UsbPermissionGranted();
      r.usb.openRefusal = UsbRefusalReason.detached;
      await r.identify();
      expect(r.state.cause, StudioCloseCause.detached);
      expect(r.usb.pipes, isEmpty);
    },
  );

  for (final stage in [
    StudioSessionStage.opening,
    StudioSessionStage.adapterIdentified,
    StudioSessionStage.openingChannel,
    StudioSessionStage.channelOpen,
  ]) {
    test(
      'detach during ${stage.name} retires the link without automatic reopen',
      () async {
        final r = await rig();
        r.usb.setupCable = (c) {
          if (stage == StudioSessionStage.opening) c.silent.add('i');
          if (stage == StudioSessionStage.openingChannel) c.silent.add('o');
        };
        final work = () async {
          await r.identify();
          if (stage == StudioSessionStage.openingChannel ||
              stage == StudioSessionStage.channelOpen) {
            await r.session.openChannel();
          }
        }();
        await settle();
        expect(r.state.stage, stage);
        r.usb.pipes.single.closeWith(PipeClosureCause.detached);
        await work;
        await settle();
        expect(r.state.cause, StudioCloseCause.detached);
        expect(r.container.read(ecuStudioActiveLinkProvider), isNull);
        expect(r.usb.opens, hasLength(1));
        r.usb.setupCable = null;
        await r.connect();
        // N1: the first connection's unanswered ati ended with it. The new
        // connection's numbered atz and ata answered first, so its own ati
        // is sent once and the reconnect succeeds.
        expect(r.state.stage, StudioSessionStage.channelOpen);
        expect(r.state.adapterReason, isNull);
        expect(
          r.usb.pipes.last.lines.where((line) => line.startsWith('ati')),
          hasLength(1),
        );
        expect(r.container.read(ecuStudioActiveLinkProvider), isNotNull);
      },
    );
  }

  test(
    'ELM excludes initial selection and retires open or pending sessions',
    () async {
      final r = await rig();
      r.elm.connected(true);
      await r.identify();
      expect(r.state.cause, StudioCloseCause.elmConnected);
      expect(r.usb.grantedRequests, isEmpty);
      r.elm.connected(false);
      await r.connect();
      r.elm.connected(true);
      expect(r.container.read(ecuStudioActiveLinkProvider), isNull);
      expect(r.state.cause, StudioCloseCause.elmConnected);
      await settle();
      expect(r.usb.pipes.single.isOpen, isFalse);
      r.elm.connected(false);
      r.usb.granting = Completer();
      final pending = r.identify();
      await settle();
      r.elm.connected(true);
      r.usb.granting!.complete(const UsbPermissionGranted());
      await pending;
      expect(r.state.cause, StudioCloseCause.elmConnected);
      expect(r.usb.opens, hasLength(1));
    },
  );

  test(
    'a late pipe after owner cancellation is closed without a handshake',
    () async {
      final r = await rig();
      r.usb.opening = Completer();
      final opening = r.identify();
      await settle();
      final p = FakeAdapterBytePipe();
      await r.session.close();
      final relist = r.session.listCandidates();
      r.usb.opening!.complete(p);
      await opening;
      await relist;
      expect(p.isOpen, isFalse);
      expect(p.writes, isEmpty);
      expect(r.usb.opens, hasLength(1));
      expect(r.state.stage, StudioSessionStage.candidates);
    },
  );

  for (final (closure, cause) in [
    (PipeClosureCause.permissionRevoked, StudioCloseCause.permissionRevoked),
    (PipeClosureCause.ioFailure, StudioCloseCause.ioFailure),
  ]) {
    test('native ${closure.name} retires the active generation', () async {
      final r = await rig();
      await r.connect();
      r.usb.pipes.single.closeWith(closure);
      await settle();
      expect(r.state.cause, cause);
      expect(r.container.read(ecuStudioActiveLinkProvider), isNull);
      expect(r.usb.opens, hasLength(1));
    });
  }

  for (final partial in [true, false]) {
    test(
      'uncertain transmit (partial=$partial) retires queued work and sends no cleanup commands',
      () async {
        final r = await rig();
        await r.connect();
        final p = r.usb.pipes.single;
        final before = p.lines.length;
        if (partial) {
          p.dispositionFor = (_, _) => PipeWriteDisposition.partialOrUnknown;
        } else {
          r.usb.cables.single.silent.add('t');
        }
        final active = r.container.read(ecuStudioActiveLinkProvider)!;
        final first = expectLater(
          active.link.send(request(active)),
          throwsA(isA<DiagnosticLinkException>()),
        );
        final queued = expectLater(
          active.link.send(request(active)),
          throwsA(isA<DiagnosticLinkException>()),
        );
        await settle();
        r.clock.elapse(const Duration(seconds: 3));
        await Future.wait([first, queued]);
        expect(r.state.cause, StudioCloseCause.writeOutcomeUnknown);
        expect(r.container.read(ecuStudioActiveLinkProvider), isNull);
        expect(p.isOpen, isFalse);
        expect(p.lines.skip(before), hasLength(1));
      },
    );
  }

  test(
    'handshake failure reports an adapter reason and releases USB',
    () async {
      final r = await rig();
      r.usb.setupCable = (c) => c.identity = 'invalid';
      await r.identify();
      expect(r.state.cause, StudioCloseCause.adapterError);
      expect(r.state.adapterReason, OpenPortFailureKind.adapterDidNotIdentify);
      expect(r.usb.pipes.single.isOpen, isFalse);
    },
  );

  test(
    'disabling access withdraws the active link before persistence completes',
    () async {
      final r = await rig();
      await r.connect();
      final save = r.container
          .read(ecuStudioAccessProvider.notifier)
          .setEnabled(false);
      expect(r.container.read(ecuStudioActiveLinkProvider), isNull);
      await save;
      expect(r.state.cause, StudioCloseCause.owner);
    },
  );

  test(
    'resume revalidates, background sends nothing, app detach releases',
    () async {
      final r = await rig();
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await r.connect();
      final p = r.usb.pipes.single;
      final before = p.lines.length;
      for (final phase in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        binding.handleAppLifecycleStateChanged(phase);
      }
      expect(r.state.stage, StudioSessionStage.channelOpen);
      expect(p.lines, hasLength(before));
      for (final phase in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.detached,
      ]) {
        binding.handleAppLifecycleStateChanged(phase);
      }
      await settle();
      expect(p.isOpen, isFalse);
      expect(r.container.read(ecuStudioActiveLinkProvider), isNull);
      expect(r.state.cause, StudioCloseCause.owner);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      expect(r.usb.opens, hasLength(1));
    },
  );

  test('disposing the route subscription releases its generation', () async {
    final r = await HubRig.create();
    addTearDown(r.container.dispose);
    final sub = r.listen();
    await r.connect();
    sub.close();
    await r.container.pump();
    await settle();
    expect(r.usb.pipes.single.isOpen, isFalse);
    expect(r.container.read(ecuStudioActiveLinkProvider), isNull);
  });

  test(
    'a request held behind slow inbound slicing times out and keeps the session',
    () async {
      // P1: a wait past the exchange limit is a response timeout. It is not
      // a transport failure, so the hub does not close.
      final r = await rig();
      await r.connect();
      final active = r.container.read(ecuStudioActiveLinkProvider)!;
      r.usb.pipes.single.inject(
        cat([for (var i = 0; i < 1000; i++) ascii('aro 300\r\n')]),
      );
      final failed = expectLater(
        active.link.send(request(active)),
        throwsA(
          isA<DiagnosticLinkException>().having(
            (e) => e.kind,
            'kind',
            DiagnosticFailureKind.responseTimeout,
          ),
        ),
      );
      // Only microtasks: the slicer's next turn has not run yet.
      for (var i = 0; i < 40; i++) {
        await null;
      }
      // OpenPortLimits.maxExchangeDuration.
      r.clock.elapse(const Duration(seconds: 30));
      await failed;
      await settle();
      expect(r.state.stage, StudioSessionStage.channelOpen);
      expect(r.container.read(ecuStudioActiveLinkProvider), same(active));
      expect(r.usb.cables.single.transmits, isEmpty);
    },
  );
}
