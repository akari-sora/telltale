library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../ecu_studio/core/ecu_operation.dart';
import '../../../../ecu_studio/identity/ecu_identity_reader.dart'
    show IdentityOrigin;
import '../../../../ecu_studio/ssm/logger_definition.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../../state/ecu_studio/ecu_studio_active_link.dart';
import '../../../../state/ecu_studio/ecu_studio_identity.dart';
import '../../../../state/ecu_studio/logger_definition_controller.dart';
import '../../../../state/ecu_studio/logger_ecu_controller.dart';
import '../../../../state/ecu_studio/logger_export_controller.dart';
import '../../../../state/ecu_studio/logger_profile.dart';
import '../../../../state/ecu_studio/logger_run_controller.dart';
import '../../../../state/ecu_studio/logger_selection_controller.dart';
import '../../../widgets/panel.dart';
import '../ecu_studio_copy.dart' show studioOperationBlockerText;
import '../ecu_studio_routes.dart';
import 'logger_copy.dart';
import 'logger_export_files_section.dart';
import 'logger_live_panel.dart';
import 'logger_parameter_picker.dart';

/// Read-only SSM telemetry through the open ECU Studio adapter session.
///
/// Logging lives and dies with this screen: there is no background service,
/// so the run is stopped when the screen is left or the app is hidden.
class EcuStudioLoggerScreen extends ConsumerStatefulWidget {
  const EcuStudioLoggerScreen({super.key});

  @override
  ConsumerState<EcuStudioLoggerScreen> createState() =>
      _EcuStudioLoggerScreenState();
}

class _EcuStudioLoggerScreenState extends ConsumerState<EcuStudioLoggerScreen> {
  late final LoggerRunController _run;
  late final LoggerEcuController _ecu;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _run = ref.read(ecuStudioLoggerRunProvider.notifier);
    _ecu = ref.read(ecuStudioLoggerEcuProvider.notifier);
    _lifecycle = AppLifecycleListener(onHide: _background, onPause: _background);
  }

  void _background() {
    _run.stop(LoggerStopCause.appBackgrounded);
    _ecu.cancelPendingProbe();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _run.screenRemoved();
    _ecu.cancelPendingProbe(screenRemoved: true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final active = ref.watch(ecuStudioActiveLinkProvider);
    final run = ref.watch(ecuStudioLoggerRunProvider);
    final hasSession = run.phase != LoggerRunPhase.idle;
    final bufferedRig = run.bufferedCount > 0 && run.origin == IdentityOrigin.rigNetwork;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.ecuStudioLoggerTitle)),
      body: SafeArea(
        bottom: false,
        child: ListView(
          key: const Key('ecu_studio_logger_list'),
          padding: const EdgeInsets.fromLTRB(
            Spacing.lg,
            Spacing.md,
            Spacing.lg,
            Spacing.xxl,
          ),
          children: [
            const _Notices(),
            const SizedBox(height: Spacing.lg),
            if (active == null) ...[
              const _NoLink(),
              if (hasSession) ...[
                const SizedBox(height: Spacing.lg),
                _RunSection(run: run, canStart: false),
              ],
            ] else ...[
              if (active.origin != IdentityOrigin.liveVehicle) ...[
                StatusPill(
                  key: const Key('ecu_studio_logger_origin_notice'),
                  label: active.origin == IdentityOrigin.rigNetwork
                      ? l10n.ecuStudioRigAdapter
                      : l10n.ecuStudioLoggerOriginNotVehicle,
                  icon: Icons.science_outlined,
                  tone: StatusTone.warn,
                ),
                const SizedBox(height: Spacing.lg),
              ],
              const _DefinitionSection(),
              const SizedBox(height: Spacing.lg),
              const _EcuSection(),
              const SizedBox(height: Spacing.lg),
              const _SelectionSection(),
              const SizedBox(height: Spacing.lg),
              _RunSection(run: run, canStart: true),
            ],
            if (active != null || run.bufferedCount > 0) ...[
              const SizedBox(height: Spacing.lg),
              if (bufferedRig && active?.origin != IdentityOrigin.rigNetwork)
                StatusPill(
                  key: const Key('ecu_studio_logger_buffer_origin'),
                  label: l10n.ecuStudioRigAdapter,
                  icon: Icons.science_outlined,
                  tone: StatusTone.warn,
                ),
              const _ExportSection(),
            ],
            const SizedBox(height: Spacing.lg),
            const LoggerExportFilesSection(),
          ],
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.text, super.key});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: palette.warning),
        const SizedBox(width: Spacing.sm),
        Expanded(child: Text(text)),
      ],
    );
  }
}

class _Notices extends StatelessWidget {
  const _Notices();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Panel(
      accent: context.palette.warning,
      isActive: true,
      child: Column(
        children: [
          _Notice(
            key: const Key('ecu_studio_logger_notice_stationary'),
            icon: Icons.warning_amber_rounded,
            text: l10n.ecuStudioLoggerNoticeStationary,
          ),
          const SizedBox(height: Spacing.sm),
          _Notice(
            key: const Key('ecu_studio_logger_notice_screen_only'),
            icon: Icons.info_outline,
            text: l10n.ecuStudioLoggerNoticeScreenOnly,
          ),
        ],
      ),
    );
  }
}

class _NoLink extends StatelessWidget {
  const _NoLink();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Panel(
      key: const Key('ecu_studio_logger_no_link'),
      padding: EdgeInsets.zero,
      child: EmptyState(
        icon: Icons.usb_off,
        title: l10n.ecuStudioLoggerNoLinkTitle,
        message: l10n.ecuStudioLoggerNoLinkBody,
        action: FilledButton(
          key: const Key('ecu_studio_logger_back_to_hub'),
          onPressed: () => context.go(EcuStudioRoutes.hub),
          child: Text(l10n.ecuStudioLoggerBackToHub),
        ),
      ),
    );
  }
}

class _Problem extends StatelessWidget {
  const _Problem(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.error_outline, size: 20, color: palette.danger),
        const SizedBox(width: Spacing.sm),
        Expanded(child: Text(text)),
      ],
    );
  }
}

class _DefinitionSection extends ConsumerWidget {
  const _DefinitionSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(ecuStudioLoggerDefinitionProvider);
    final runActive = ref.watch(
      ecuStudioLoggerRunProvider.select((s) => s.isActive),
    );
    final connecting = ref.watch(
      ecuStudioLoggerEcuProvider.select(
        (s) => s.phase == LoggerEcuPhase.connecting,
      ),
    );
    final loaded = state.loaded;
    final issue = state.issue;
    return Panel(
      key: const Key('ecu_studio_logger_definition'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeading(l10n.ecuStudioLoggerDefinitionHeading),
          if (loaded == null)
            Text(
              l10n.ecuStudioLoggerDefinitionEmpty,
              key: const Key('ecu_studio_logger_definition_empty'),
            )
          else ...[
            Text(l10n.ecuStudioLoggerDefinitionFile(loaded.fileName)),
            const SizedBox(height: Spacing.xs),
            Text(l10n.ecuStudioLoggerDefinitionSha(loaded.shortSha256)),
            const SizedBox(height: Spacing.xs),
            Text(
              l10n.ecuStudioLoggerDefinitionCounts(
                loaded.parameterCount,
                loaded.switchCount,
                loaded.extendedCount,
              ),
              key: const Key('ecu_studio_logger_definition_counts'),
            ),
          ],
          if (issue != null) ...[
            const SizedBox(height: Spacing.md),
            _Problem(switch (issue) {
              LoggerDefinitionRejected() =>
                l10n.ecuStudioLoggerDefinitionNotImported(
                  issue.fileName,
                  loggerDefinitionFailureText(l10n, issue.reason),
                ),
              LoggerDefinitionPickerFailed() =>
                l10n.ecuStudioLoggerDefinitionPickerFailed,
            }, key: const Key('ecu_studio_logger_definition_issue')),
          ],
          const SizedBox(height: Spacing.md),
          if (state.loading)
            Text(l10n.ecuStudioLoggerDefinitionLoading)
          else
            OutlinedButton.icon(
              key: const Key('ecu_studio_logger_import'),
              onPressed: runActive || connecting
                  ? null
                  : () => unawaited(
                      ref
                          .read(ecuStudioLoggerDefinitionProvider.notifier)
                          .import(l10n.ecuStudioLoggerDefinitionPickerTitle),
                    ),
              icon: const Icon(Icons.upload_file),
              label: Text(l10n.ecuStudioLoggerDefinitionImport),
            ),
        ],
      ),
    );
  }
}

class _EcuSection extends ConsumerWidget {
  const _EcuSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final target = ref.watch(ecuStudioLoggerProfileProvider).targets.first;
    final definition = ref.watch(
      ecuStudioLoggerDefinitionProvider.select((s) => s.loaded),
    );
    final ecu = ref.watch(ecuStudioLoggerEcuProvider);
    final runActive = ref.watch(
      ecuStudioLoggerRunProvider.select((s) => s.isActive),
    );
    final eligibility = ref.watch(ecuStudioIdentityProvider)
        .eligibility(EcuStudioOperation.enhancedLogging);
    final reasons = eligibility.blockers.map((reason) =>
        studioOperationBlockerText(l10n, EcuStudioOperation.enhancedLogging, reason),
    ).join('\n');
    final failure = ecu.failure;
    final total = definition?.definition.entries.length ?? 0;
    final groups = ecu.unavailableByReason;
    return Panel(
      key: const Key('ecu_studio_logger_ecu'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeading(l10n.ecuStudioLoggerEcuHeading),
          Text(
            l10n.ecuStudioLoggerEcuAddress(
              target.requestHex,
              target.responseHex,
            ),
            key: const Key('ecu_studio_logger_ecu_address'),
          ),
          const SizedBox(height: Spacing.xs),
          Text(
            l10n.ecuStudioLoggerEcuConnectHint,
            style: context.texts.bodySmall?.copyWith(
              color: palette.textSecondary,
            ),
          ),
          const SizedBox(height: Spacing.md),
          if (definition == null)
            Text(l10n.ecuStudioLoggerEcuNeedsDefinition)
          else if (ecu.phase == LoggerEcuPhase.connecting)
            Text(l10n.ecuStudioLoggerEcuConnecting)
          else
            FilledButton.icon(
              key: const Key('ecu_studio_logger_connect'),
              onPressed: runActive || total == 0 || !eligibility.allowed
                  ? null
                  : () => unawaited(
                      ref.read(ecuStudioLoggerEcuProvider.notifier).connect(),
                    ),
              icon: const Icon(Icons.memory),
              label: Text(l10n.ecuStudioLoggerEcuConnect),
            ),
          if (definition != null && !eligibility.allowed)
            _Problem(ecu.eligibilityBlockers.isEmpty
                ? reasons
                : l10n.ecuStudioLoggerRunNotStarted(reasons)),
          if (failure != null) ...[
            const SizedBox(height: Spacing.md),
            _Problem(
              l10n.ecuStudioLoggerEcuNotConnected(
                loggerStartFailureText(l10n, failure),
              ),
              key: const Key('ecu_studio_logger_ecu_failure'),
            ),
          ],
          if (ecu.isReady) ...[
            const SizedBox(height: Spacing.md),
            Text(
              ecu.ecuId == null
                  ? l10n.ecuStudioLoggerEcuIdUnknown
                  : l10n.ecuStudioLoggerEcuId(ecu.ecuId!),
              key: const Key('ecu_studio_logger_ecu_id'),
            ),
            const SizedBox(height: Spacing.xs),
            Text(
              l10n.ecuStudioLoggerEcuSupported(ecu.available.length, total),
              key: const Key('ecu_studio_logger_ecu_supported'),
            ),
            if (groups.isNotEmpty) ...[
              const SizedBox(height: Spacing.sm),
              // Collapsed at first: the reasons are one tap away, and the
              // way on to choosing parameters is not buried under them.
              ExpansionTile(
                key: const Key('ecu_studio_logger_unavailable'),
                tilePadding: EdgeInsets.zero,
                childrenPadding: EdgeInsets.zero,
                title: Text(
                  l10n.ecuStudioLoggerEcuUnavailableHeading,
                  style: context.texts.titleSmall,
                ),
                children: [
                  for (final reason in SsmUnavailableReason.values)
                    if (groups[reason] case final ids?)
                      _UnavailableGroup(reason: reason, ids: ids),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _UnavailableGroup extends StatelessWidget {
  const _UnavailableGroup({required this.reason, required this.ids});

  final SsmUnavailableReason reason;
  final List<String> ids;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = loggerUnavailableReasonText(l10n, reason);
    return ListTile(
      key: Key('ecu_studio_logger_unavailable_${reason.name}'),
      contentPadding: EdgeInsets.zero,
      title: Text(text),
      subtitle: Text(l10n.ecuStudioLoggerEcuUnavailableCount(ids.length)),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => unawaited(
        showLoggerUnavailableList(context, reasonText: text, ids: ids),
      ),
    );
  }
}

class _SelectionSection extends ConsumerWidget {
  const _SelectionSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final ecu = ref.watch(ecuStudioLoggerEcuProvider);
    final selection = ref.watch(ecuStudioLoggerSelectionProvider);
    final runActive = ref.watch(
      ecuStudioLoggerRunProvider.select((s) => s.isActive),
    );
    final requests = selection.requestsPerCycle;
    final names = {for (final p in ecu.available) p.id: p.name};
    return Panel(
      key: const Key('ecu_studio_logger_selection'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeading(l10n.ecuStudioLoggerSelectionHeading),
          if (!ecu.isReady || ecu.available.isEmpty)
            Text(l10n.ecuStudioLoggerSelectionNeedsEcu)
          else ...[
            Text(
              l10n.ecuStudioLoggerSelectionCount(
                selection.ids.length,
                selection.cap,
              ),
              key: const Key('ecu_studio_logger_selection_count'),
            ),
            if (requests != null) ...[
              const SizedBox(height: Spacing.xs),
              Text(
                l10n.ecuStudioLoggerSelectionRequests(requests),
                key: const Key('ecu_studio_logger_selection_requests'),
              ),
            ],
            if (selection.ids.isNotEmpty) ...[
              const SizedBox(height: Spacing.sm),
              Wrap(
                spacing: Spacing.sm,
                runSpacing: Spacing.xs,
                children: [
                  for (final id in selection.ids)
                    StatusPill(label: names[id] ?? id, dense: true),
                ],
              ),
            ],
            const SizedBox(height: Spacing.md),
            if (runActive)
              Text(l10n.ecuStudioLoggerSelectionLocked)
            else
              OutlinedButton.icon(
                key: const Key('ecu_studio_logger_choose'),
                onPressed: () => unawaited(showLoggerParameterPicker(context)),
                icon: const Icon(Icons.checklist),
                label: Text(l10n.ecuStudioLoggerSelectionChoose),
              ),
          ],
        ],
      ),
    );
  }
}

class _RunSection extends ConsumerWidget {
  const _RunSection({required this.run, required this.canStart});

  final LoggerRunState run;

  /// False when no adapter session is open and only the last run is shown.
  final bool canStart;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final ecuReady = ref.watch(
      ecuStudioLoggerEcuProvider.select((s) => s.isReady),
    );
    final hasSelection = ref.watch(
      ecuStudioLoggerSelectionProvider.select((s) => s.ids.isNotEmpty),
    );
    final startFailure = run.startFailure;
    final stopCause = run.stopCause;
    final controller = ref.read(ecuStudioLoggerRunProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Panel(
          key: const Key('ecu_studio_logger_run'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeading(l10n.ecuStudioLoggerRunHeading),
              if (run.phase == LoggerRunPhase.starting)
                Text(l10n.ecuStudioLoggerRunStarting),
              if (startFailure != null)
                _Problem(
                  l10n.ecuStudioLoggerRunNotStarted(
                    loggerStartFailureText(l10n, startFailure),
                  ),
                  key: const Key('ecu_studio_logger_start_failure'),
                ),
              if (run.eligibilityBlockers.isNotEmpty)
                _Problem(
                  l10n.ecuStudioLoggerRunNotStarted(
                    run.eligibilityBlockers
                        .map(
                          (reason) => studioOperationBlockerText(
                            l10n,
                            EcuStudioOperation.enhancedLogging,
                            reason,
                          ),
                        )
                        .join('\n'),
                  ),
                  key: const Key('ecu_studio_logger_eligibility_refusal'),
                ),
              if (run.phase == LoggerRunPhase.stopped && stopCause != null)
                _Notice(
                  key: const Key('ecu_studio_logger_stop_message'),
                  // A stop the user asked for is not a fault.
                  icon: stopCause == LoggerStopCause.requested
                      ? Icons.info_outline
                      : Icons.report_problem_outlined,
                  text: l10n.ecuStudioLoggerRunStopped(
                    loggerStopCauseText(l10n, stopCause),
                  ),
                ),
              if (run.phase == LoggerRunPhase.running)
                LoggerLiveTable(run: run),
              const SizedBox(height: Spacing.md),
              if (run.isActive)
                FilledButton.icon(
                  key: const Key('ecu_studio_logger_stop'),
                  onPressed: controller.stop,
                  icon: const Icon(Icons.stop),
                  label: Text(l10n.ecuStudioLoggerRunStop),
                )
              else if (canStart)
                FilledButton.icon(
                  key: const Key('ecu_studio_logger_start'),
                  onPressed: ecuReady && hasSelection
                      ? () => unawaited(controller.start())
                      : null,
                  icon: const Icon(Icons.play_arrow),
                  label: Text(l10n.ecuStudioLoggerRunStart),
                ),
            ],
          ),
        ),
        if (run.phase == LoggerRunPhase.running ||
            run.phase == LoggerRunPhase.stopped) ...[
          const SizedBox(height: Spacing.lg),
          LoggerStatsStrip(run: run),
        ],
      ],
    );
  }
}

class _ExportSection extends ConsumerWidget {
  const _ExportSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final run = ref.watch(ecuStudioLoggerRunProvider);
    final export = ref.watch(ecuStudioLoggerExportProvider);
    final cap = ref.watch(ecuStudioLoggerProfileProvider).sampleBufferCap;
    final controller = ref.read(ecuStudioLoggerExportProvider.notifier);
    final failure = export.failure;
    final path = export.path;
    return Panel(
      key: const Key('ecu_studio_logger_export'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeading(l10n.ecuStudioLoggerExportHeading),
          Text(
            l10n.ecuStudioLoggerExportNotPersisted,
            style: context.texts.bodySmall?.copyWith(
              color: palette.textSecondary,
            ),
          ),
          const SizedBox(height: Spacing.sm),
          Text(
            l10n.ecuStudioLoggerExportBuffered(run.bufferedCount),
            key: const Key('ecu_studio_logger_export_buffered'),
          ),
          if (run.droppedCount > 0) ...[
            const SizedBox(height: Spacing.xs),
            _Notice(
              key: const Key('ecu_studio_logger_export_dropped'),
              icon: Icons.warning_amber_rounded,
              text: l10n.ecuStudioLoggerExportDropped(run.droppedCount, cap),
            ),
          ],
          CheckboxListTile(
            key: const Key('ecu_studio_logger_export_include_ecu_id'),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: export.includeEcuId,
            onChanged: export.writing
                ? null
                : (value) => controller.setIncludeEcuId(value ?? false),
            title: Text(l10n.ecuStudioLoggerExportIncludeEcuId),
          ),
          if (export.writing)
            Text(l10n.ecuStudioLoggerExportWriting)
          else
            OutlinedButton.icon(
              key: const Key('ecu_studio_logger_export_button'),
              onPressed: run.bufferedCount == 0
                  ? null
                  : () => unawaited(controller.export()),
              icon: const Icon(Icons.save_alt),
              label: Text(l10n.ecuStudioLoggerExportButton),
            ),
          if (path != null && loggerExportStillListed(ref, path)) ...[
            const SizedBox(height: Spacing.md),
            SelectableText(
              l10n.ecuStudioLoggerExportDone(export.rowCount ?? 0, path),
              key: const Key('ecu_studio_logger_export_done'),
            ),
          ],
          if (failure != null) ...[
            const SizedBox(height: Spacing.md),
            _Problem(
              loggerExportFailureText(l10n, failure),
              key: const Key('ecu_studio_logger_export_failure'),
            ),
          ],
        ],
      ),
    );
  }
}
