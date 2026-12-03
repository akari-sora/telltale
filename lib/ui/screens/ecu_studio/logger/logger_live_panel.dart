library;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../ecu_studio/ssm/logger_definition.dart';
import '../../../../ecu_studio/ssm/ssm_csv.dart' show ssmFormatFixed;
import '../../../../ecu_studio/ssm/ssm_logger.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../../state/ecu_studio/logger_run_controller.dart';
import '../../../widgets/panel.dart';
import 'logger_copy.dart';

String _oneDecimal(num value) => value.toStringAsFixed(1);

String _clock(Duration elapsed) {
  final seconds = elapsed.inSeconds;
  String two(int n) => n.toString().padLeft(2, '0');
  final hours = seconds ~/ 3600;
  final rest = '${two(seconds % 3600 ~/ 60)}:${two(seconds % 60)}';
  return hours > 0 ? '$hours:$rest' : rest;
}

/// The live readings of a running logger, one stacked block per parameter so
/// nothing has to fit a fixed column width.
class LoggerLiveTable extends StatelessWidget {
  const LoggerLiveTable({required this.run, super.key});

  final LoggerRunState run;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final latest = run.latest;
    if (latest == null) {
      return Text(
        l10n.ecuStudioLoggerRunWaitingFirst,
        key: const Key('ecu_studio_logger_waiting_first'),
      );
    }
    return Column(
      key: const Key('ecu_studio_logger_live_table'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final parameter in run.parameters) ...[
          _LiveRow(
            parameter: parameter,
            value: latest.values[parameter.id],
            age: run.ageOf(parameter.id),
          ),
          const Divider(height: Spacing.lg),
        ],
      ],
    );
  }
}

class _LiveRow extends StatelessWidget {
  const _LiveRow({
    required this.parameter,
    required this.value,
    required this.age,
  });

  final SsmResolvedParameter parameter;
  final SsmValue? value;
  final Duration? age;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final status = value?.status ?? SsmValueStatus.stale;
    final scaled = value?.scaled;
    // A number is shown only for a reading taken in this cycle. A failed or
    // skipped reading never falls back to an earlier number.
    final reading = status == SsmValueStatus.ok && scaled != null
        ? '${ssmFormatFixed(scaled, parameter.decimals)} ${parameter.units}'
        : l10n.ecuStudioLoggerRunNoValue;
    final ageText = age == null
        ? l10n.ecuStudioLoggerRunAgeNever
        : l10n.ecuStudioLoggerRunAge(
            _oneDecimal(age!.inMicroseconds / Duration.microsecondsPerSecond),
          );
    final (IconData icon, StatusTone tone) = switch (status) {
      SsmValueStatus.ok => (Icons.check_circle_outline, StatusTone.good),
      SsmValueStatus.stale => (Icons.history, StatusTone.warn),
      SsmValueStatus.malformed => (Icons.error_outline, StatusTone.bad),
      SsmValueStatus.noAnswer => (Icons.portable_wifi_off, StatusTone.bad),
      SsmValueStatus.negative => (Icons.block, StatusTone.bad),
    };
    return MergeSemantics(
      child: Column(
        key: Key('ecu_studio_logger_row_${parameter.id}'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(parameter.name, style: context.texts.titleSmall),
          const SizedBox(height: Spacing.xs),
          Wrap(
            spacing: Spacing.md,
            runSpacing: Spacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                reading,
                key: Key('ecu_studio_logger_value_${parameter.id}'),
                style: context.texts.titleMedium,
              ),
              StatusPill(
                key: Key('ecu_studio_logger_status_${parameter.id}'),
                label: loggerValueStatusText(l10n, status),
                icon: icon,
                tone: tone,
                dense: true,
              ),
            ],
          ),
          const SizedBox(height: Spacing.xs),
          Text(
            ageText,
            style: context.texts.bodySmall?.copyWith(
              color: palette.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Figures the engine measured in the current or last run. Anything it could
/// not measure reads "unknown".
class LoggerStatsStrip extends StatelessWidget {
  const LoggerStatsStrip({required this.run, super.key});

  final LoggerRunState run;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final stats = run.stats;
    final unknown = l10n.ecuStudioLoggerUnknown;
    String millis(int? micros) =>
        micros == null ? unknown : _oneDecimal(micros / 1000);
    final rate = stats?.samplesPerSecond;
    final elapsed = run.elapsed;
    return Panel(
      key: const Key('ecu_studio_logger_stats'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeading(l10n.ecuStudioLoggerStatsHeading),
          Text(
            l10n.ecuStudioLoggerStatsRate(
              rate == null ? unknown : _oneDecimal(rate),
            ),
          ),
          const SizedBox(height: Spacing.xs),
          Text(
            l10n.ecuStudioLoggerStatsLatency(
              millis(stats?.latencyP50Micros),
              millis(stats?.latencyP95Micros),
            ),
          ),
          const SizedBox(height: Spacing.xs),
          Text(l10n.ecuStudioLoggerStatsErrors(stats?.errorCount ?? 0)),
          const SizedBox(height: Spacing.xs),
          Text(l10n.ecuStudioLoggerStatsSkipped(stats?.skippedCycles ?? 0)),
          const SizedBox(height: Spacing.xs),
          Text(
            l10n.ecuStudioLoggerStatsElapsed(
              elapsed == null ? unknown : _clock(elapsed),
            ),
          ),
        ],
      ),
    );
  }
}
