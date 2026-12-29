/// What was read while nobody was looking.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/background_monitoring.dart';
import 'panel.dart';

/// Shown on the dashboard after the phone was locked, or the app was away,
/// and the session went on reading.
///
/// The gauges only ever show now. Without this, a drive read from start to
/// finish and one that stopped the moment the screen went dark look the same
/// to whoever unlocks the phone. It stays until dismissed or until the next
/// such stretch replaces it.
class BackgroundMonitoringNotice extends ConsumerWidget {
  const BackgroundMonitoringNotice({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final report = ref.watch(backgroundMonitoringReportProvider);
    if (report == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final stop = switch (report.stop) {
      null => null,
      BackgroundMonitoringStop.noVehicleData =>
        l10n.backgroundMonitoringNoVehicleData(
          BackgroundMonitoringLimits.noVehicleData.inMinutes,
        ),
      BackgroundMonitoringStop.connectionNotRestored =>
        l10n.backgroundMonitoringNotRestored,
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(Spacing.lg, 0, Spacing.lg, Spacing.md),
      child: Panel(
        key: const Key('background_monitoring_notice'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.backgroundMonitoringTitle(
                backgroundMonitoringClock(report.duration),
              ),
              style: context.texts.titleMedium,
            ),
            const SizedBox(height: Spacing.xs),
            Text(
              l10n.backgroundMonitoringReadings(
                report.readings,
                (report.longestGap.inMilliseconds / 1000).toStringAsFixed(1),
              ),
              style: context.texts.bodyMedium,
            ),
            if (report.drops > 0)
              Text(
                l10n.backgroundMonitoringLinks(report.drops, report.returns),
                style: context.texts.bodyMedium,
              ),
            if (stop != null) Text(stop, style: context.texts.bodySmall),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                key: const Key('background_monitoring_dismiss'),
                onPressed: ref
                    .read(backgroundMonitoringReportProvider.notifier)
                    .dismiss,
                child: Text(l10n.telemetryDismissNotice),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// `m:ss`, or `h:mm:ss` from an hour up.
String backgroundMonitoringClock(Duration duration) {
  String two(int value) => value.toString().padLeft(2, '0');
  final minutes = duration.inMinutes.remainder(60);
  final seconds = two(duration.inSeconds.remainder(60));
  return duration.inHours > 0
      ? '${duration.inHours}:${two(minutes)}:$seconds'
      : '$minutes:$seconds';
}
