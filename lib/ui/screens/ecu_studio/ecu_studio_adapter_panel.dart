import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../state/ecu_studio/ecu_studio_session.dart';
import '../../widgets/panel.dart';
import 'ecu_studio_copy.dart';

class EcuStudioAdapterPanel extends ConsumerWidget {
  const EcuStudioAdapterPanel({required this.session, super.key});
  final EcuStudioSessionState session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final controller = ref.read(ecuStudioSessionProvider.notifier);
    final stage = session.stage;
    final identified = stage == StudioSessionStage.adapterIdentified;
    final hasChannel = stage == StudioSessionStage.channelOpen;
    final controls = <Widget>[];
    void button(String key, String label, VoidCallback? action) {
      controls.add(
        OutlinedButton(
          key: ValueKey(key),
          onPressed: action,
          style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
          child: Text(label),
        ),
      );
    }

    switch (stage) {
      case StudioSessionStage.candidates:
        for (final device in session.devices) {
          if (device.verdict.refusal case final reason?) {
            controls.add(Text(device.deviceName));
            controls.add(Text(studioUsbText(l, reason)));
          } else {
            button(
              'ecu_select_${device.deviceName}',
              l.ecuStudioHubSelect(
                session.simulated ? l.ecuStudioRigCandidate : device.deviceName,
              ),
              () => controller.selectDevice(device),
            );
          }
        }
        continue list;
      list:
      case StudioSessionStage.idle:
      case StudioSessionStage.closed:
      case StudioSessionStage.permissionDenied:
        button('ecu_list', l.ecuStudioHubList, controller.listCandidates);
      case StudioSessionStage.adapterIdentified:
        button(
          'ecu_channel',
          l.ecuStudioHubOpenChannel,
          session.measuring ? null : controller.openChannel,
        );
        continue measure;
      measure:
      case StudioSessionStage.channelOpen:
        button(
          'ecu_pin16',
          l.ecuStudioHubMeasure,
          session.measuring ? null : controller.readBatteryMillivolts,
        );
        continue close;
      close:
      case StudioSessionStage.opening:
      case StudioSessionStage.openingChannel:
      case StudioSessionStage.requestingPermission:
      case StudioSessionStage.listing:
        button('ecu_close', l.ecuStudioHubClose, controller.close);
      case StudioSessionStage.unavailable:
        break;
    }

    final String? detail;
    if (stage != StudioSessionStage.closed) {
      detail = null;
    } else if (session.usbReason case final reason?) {
      detail = studioUsbText(l, reason);
    } else if (session.cause == StudioCloseCause.adapterError &&
        session.adapterReason != null) {
      detail = studioAdapterText(l, session.adapterReason!);
    } else {
      detail = studioCloseText(l, session.cause!);
    }

    return Panel(
      key: const Key('ecu_studio_adapter'),
      accent: session.simulated ? context.palette.warning : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeading(l.ecuStudioHubAdapter),
          if (session.simulated)
            Text(l.ecuStudioRigAdapter, style: context.texts.titleMedium),
          Text(
            stage == StudioSessionStage.candidates && session.devices.isEmpty
                ? l.ecuStudioHubEmpty
                : studioStageText(l, stage),
            style: context.texts.titleSmall,
          ),
          if (detail != null) Text(detail),
          if (session.device case final device?)
            Text(
              session.simulated ? l.ecuStudioRigCandidate : device.deviceName,
            ),
          if (session.firmware case final firmware?)
            Text(l.ecuStudioHubFirmware(firmware)),
          Text(l.ecuStudioHubConfig),
          if (session.pin16 case final reading?)
            _Pin16Age(observation: reading)
          else if (identified || hasChannel)
            Text(l.ecuStudioHubPinUnknown),
          for (final control in controls)
            Padding(
              padding: const EdgeInsets.only(top: Spacing.sm),
              child: control,
            ),
          const SizedBox(height: Spacing.sm),
          Text(l.ecuStudioHubBackground, style: context.texts.bodySmall),
        ],
      ),
    );
  }
}

/// Updates the age of the last observation without reading the cable again.
class _Pin16Age extends ConsumerStatefulWidget {
  const _Pin16Age({required this.observation});
  final Pin16Observation observation;
  @override
  ConsumerState<_Pin16Age> createState() => _Pin16AgeState();
}

class _Pin16AgeState extends ConsumerState<_Pin16Age> {
  late final Timer _timer;
  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final observation = widget.observation;
    final age = ref
        .read(ecuStudioClockProvider)()
        .difference(observation.observedAt);
    final time = observation.observedAt.toLocal();
    final material = MaterialLocalizations.of(context);
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.ecuStudioHubReading(
            observation.millivolts,
            material.formatMediumDate(time),
            material.formatTimeOfDay(
              TimeOfDay.fromDateTime(time),
              alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(
                context,
              ),
            ),
          ),
        ),
        if (!age.isNegative) Text(l.ecuStudioHubObservedAge(age.inSeconds)),
      ],
    );
  }
}
