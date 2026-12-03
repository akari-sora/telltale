library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../ecu_studio/core/ecu_operation.dart';
import '../../../../ecu_studio/flash/programming_backend.dart';
import '../../../../ecu_studio/flash/programming_preflight.dart';
import '../../../../ecu_studio/flash/programming_session.dart';
import '../../../../ecu_studio/flash/programming_state.dart';
import '../../../../ecu_studio/flash/simulation/simulated_backend.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../../state/ecu_studio/simulator_controller.dart';
import '../../../../state/ecu_studio/simulator_world.dart';
import '../../../widgets/panel.dart';
import 'simulator_copy.dart';

/// Walks the programming workflow against the SIMULATED ECU only.
///
/// Everything shown comes from the engine in lib/ecu_studio/flash driving
/// a model ECU in memory. The screen imports nothing that can reach an
/// adapter, and every state, step and result it shows is labelled as
/// simulated.
class EcuStudioSimulatorScreen extends ConsumerWidget {
  const EcuStudioSimulatorScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(simulatorProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.ecuStudioSimTitle)),
      body: SafeArea(
        bottom: false,
        child: ListView(
          key: _k('list'),
          padding: const EdgeInsets.fromLTRB(
            Spacing.lg,
            Spacing.md,
            Spacing.lg,
            Spacing.xxl,
          ),
          children: [
            const _Banner(),
            const SizedBox(height: Spacing.md),
            Text(l10n.ecuStudioSimNotAvailable, key: _k('not_available')),
            const SizedBox(height: Spacing.lg),
            ...switch (state.load) {
              SimulatorLoad.loading => [
                Text(l10n.ecuStudioSimLoading, key: _k('loading')),
              ],
              SimulatorLoad.failed => [
                StatusPill(
                  key: _k('load_failed'),
                  label: l10n.ecuStudioSimLoadFailed,
                  icon: Icons.error_outline,
                  tone: StatusTone.bad,
                ),
              ],
              SimulatorLoad.ready => [
                _SetupSection(state: state),
                const SizedBox(height: Spacing.lg),
                _InputsSection(state: state),
                const SizedBox(height: Spacing.lg),
                _FaultSection(state: state),
                const SizedBox(height: Spacing.lg),
                _RunSection(state: state),
                if (state.preflight != null) ...[
                  const SizedBox(height: Spacing.lg),
                  _ChecksSection(
                    report: state.preflight!,
                    operation: state.runKind == SimulatorRunKind.programming
                        ? EcuStudioOperation.simulatedProgram
                        : EcuStudioOperation.simulatedBackup,
                  ),
                ],
                const SizedBox(height: Spacing.lg),
                _StepsSection(state: state),
                const SizedBox(height: Spacing.lg),
                _ResultSection(state: state),
                const SizedBox(height: Spacing.lg),
                _JournalSection(state: state),
                if (state.oracle != null) ...[
                  const SizedBox(height: Spacing.lg),
                  _OracleSection(state: state),
                ],
              ],
            },
          ],
        ),
      ),
    );
  }
}

Key _k(String name) => Key('ecu_studio_sim_$name');

const ButtonStyle _tapTarget = ButtonStyle(
  minimumSize: WidgetStatePropertyAll(Size(48, 48)),
);

/// Part of the page on every state, announced to screen readers. It is not
/// a snackbar and cannot be dismissed.
class _Banner extends StatelessWidget {
  const _Banner();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    return Semantics(
      key: _k('banner'),
      container: true,
      liveRegion: true,
      label: l10n.ecuStudioSimBanner,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(Spacing.md),
        decoration: BoxDecoration(
          color: palette.warning.withValues(alpha: 0.12),
          borderRadius: Radii.cardRadius,
          border: Border.all(color: palette.warning.withValues(alpha: 0.5)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.science_outlined, color: palette.warning),
            const SizedBox(width: Spacing.sm),
            Expanded(child: Text(l10n.ecuStudioSimBanner)),
          ],
        ),
      ),
    );
  }
}

class _SetupSection extends StatelessWidget {
  const _SetupSection({required this.state});

  final SimulatorState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final backup = state.backup;
    final backupText = switch (backup) {
      null => l10n.ecuStudioSimBackupNone,
      VerifiedBackupRead() => l10n.ecuStudioSimBackupVerified(
        backup.manifest.imageSha256,
      ),
      UnverifiedBackupRead() => l10n.ecuStudioSimBackupUnverified,
      PartialBackupRead() => l10n.ecuStudioSimBackupPartial,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(l10n.ecuStudioSimSetupHeading),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.ecuStudioSimProfile, key: _k('profile')),
              const SizedBox(height: Spacing.sm),
              Text(
                l10n.ecuStudioSimImage(state.imageSha256 ?? ''),
                key: _k('image'),
              ),
              const SizedBox(height: Spacing.sm),
              Text(backupText, key: _k('backup')),
            ],
          ),
        ),
      ],
    );
  }
}

class _InputsSection extends ConsumerWidget {
  const _InputsSection({required this.state});

  final SimulatorState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(simulatorProvider.notifier);
    final editable = state.canEditSetup;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(l10n.ecuStudioSimInputsHeading),
        Panel(
          padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
          child: Column(
            children: [
              for (final input in SimulatorInput.values)
                SwitchListTile(
                  key: _k('input_${input.name}'),
                  title: Text(simulatorInputText(l10n, input)),
                  value: state.inputs.contains(input),
                  onChanged: editable
                      ? (failing) =>
                            controller.setInput(input, failing: failing)
                      : null,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A choice in a list of mutually exclusive choices, with a mark that is
/// not colour alone.
class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: ListTile(
        minTileHeight: 48,
        leading: Icon(
          selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
        ),
        title: Text(label),
        selected: selected,
        enabled: onTap != null,
        onTap: onTap,
      ),
    );
  }
}

class _FaultSection extends ConsumerWidget {
  const _FaultSection({required this.state});

  final SimulatorState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(simulatorProvider.notifier);
    final editable = state.canEditSetup;
    final kind = state.faultKind;
    final steps = kind == null
        ? const <BackendStep>[]
        : simulatorFaultSteps[kind]!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(l10n.ecuStudioSimFaultHeading),
        Panel(
          padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Spacing.lg),
                child: Text(l10n.ecuStudioSimFaultKindLabel),
              ),
              for (final option in <FaultKind?>[null, ...FaultKind.values])
                _ChoiceTile(
                  key: _k('fault_${option?.name ?? 'none'}'),
                  label: simulatorFaultText(l10n, option),
                  selected: option == kind,
                  onTap: editable ? () => controller.selectFault(option) : null,
                ),
              if (steps.isNotEmpty) ...[
                const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Spacing.lg),
                  child: Text(l10n.ecuStudioSimFaultStepLabel),
                ),
                for (final step in steps)
                  _ChoiceTile(
                    key: _k('fault_step_${step.name}'),
                    label: simulatorStepText(l10n, step),
                    selected: step == state.faultStep,
                    onTap: editable
                        ? () => controller.selectFaultStep(step)
                        : null,
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _RunSection extends ConsumerWidget {
  const _RunSection({required this.state});

  final SimulatorState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(simulatorProvider.notifier);
    final shown = state.displayState;
    final stopReason = state.snapshot?.stopReason;
    final cancelResult = state.cancelResult;
    final reentry = state.reentry;
    final secondTapRejected =
        state.confirmStatuses.length == 2 &&
        state.confirmStatuses[1] == ConfirmStatus.alreadyInFlight;

    Widget button(
      String name,
      String label,
      bool enabled,
      VoidCallback onPressed, {
      bool primary = false,
    }) {
      final action = enabled ? onPressed : null;
      return primary
          ? FilledButton(
              key: _k(name),
              style: _tapTarget,
              onPressed: action,
              child: Text(label),
            )
          : OutlinedButton(
              key: _k(name),
              style: _tapTarget,
              onPressed: action,
              child: Text(label),
            );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(l10n.ecuStudioSimRunHeading),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: StatusPill(
                  key: _k('state'),
                  label: _sessionLabel(l10n, shown, state.recovery),
                  icon: Icons.science_outlined,
                  tone: state.recovery?.resolved == true ? StatusTone.good : _toneOf(shown),
                ),
              ),
              if (stopReason != null) ...[
                const SizedBox(height: Spacing.sm),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _stopMessage(l10n, state, stopReason),
                    key: _k('stop_reason'),
                  ),
                ),
              ],
              if (state.running) ...[
                const SizedBox(height: Spacing.sm),
                Semantics(
                  liveRegion: true,
                  child: Text(l10n.ecuStudioSimRunning, key: _k('running')),
                ),
                const SizedBox(height: Spacing.xs),
                LinearProgressIndicator(
                  semanticsLabel: l10n.ecuStudioSimRunning,
                ),
              ],
              const SizedBox(height: Spacing.md),
              Wrap(
                spacing: Spacing.sm,
                runSpacing: Spacing.sm,
                children: [
                  button(
                    'preflight_backup',
                    l10n.ecuStudioSimPreflightBackup,
                    state.canRunPreflight,
                    () => unawaited(
                      controller.runPreflight(SimulatorRunKind.backup),
                    ),
                  ),
                  button(
                    'preflight_program',
                    l10n.ecuStudioSimPreflightProgram,
                    state.canRunPreflight,
                    () => unawaited(
                      controller.runPreflight(SimulatorRunKind.programming),
                    ),
                  ),
                  button(
                    'consent',
                    l10n.ecuStudioSimConsent,
                    state.canConsent,
                    () => unawaited(_askConsent(context, ref)),
                    primary: true,
                  ),
                  button(
                    'start',
                    l10n.ecuStudioSimStart,
                    state.canStart,
                    () => unawaited(controller.start()),
                    primary: true,
                  ),
                  button(
                    'cancel',
                    l10n.ecuStudioSimCancel,
                    state.canCancel,
                    () => unawaited(controller.cancel()),
                  ),
                  button(
                    'observe',
                    l10n.ecuStudioSimObserve,
                    state.canObserve,
                    () => unawaited(controller.observe()),
                  ),
                  if (state.canApplyRecipe)
                    button(
                      'apply_recipe',
                      l10n.ecuStudioSimApplyRecipe,
                      true,
                      () => unawaited(controller.applySimulatedRecipe()),
                    ),
                  if (state.archiveBoundary != null)
                    button(
                      'archive',
                      l10n.ecuStudioSimArchiveHistory,
                      true,
                      () => unawaited(_askArchive(context, ref, state)),
                    ),
                  button(
                    'restart',
                    l10n.ecuStudioSimRestart,
                    state.canRestart,
                    () => unawaited(controller.restartFromJournal()),
                  ),
                  if (state.canRecoverJournal)
                    button(
                      'recover_journal',
                      l10n.ecuStudioSimRecoverJournal,
                      true,
                      () => unawaited(controller.recoverJournal()),
                    ),
                  button(
                    'reset',
                    l10n.ecuStudioSimReset,
                    state.canReset,
                    controller.reset,
                  ),
                ],
              ),
              if (cancelResult != null) ...[
                const SizedBox(height: Spacing.sm),
                Text(
                  simulatorCancelText(l10n, cancelResult),
                  key: _k('cancel_result'),
                ),
              ],
              if (secondTapRejected) ...[
                const SizedBox(height: Spacing.sm),
                Text(l10n.ecuStudioSimSecondTapRejected, key: _k('second_tap')),
              ],
              if (state.processStopped) ...[
                const SizedBox(height: Spacing.sm),
                StatusPill(
                  key: _k('process_stopped'),
                  label: l10n.ecuStudioSimProcessStopped,
                  icon: Icons.power_settings_new,
                  tone: StatusTone.warn,
                ),
              ],
              if (reentry != null && state.journalProblem == null) ...[
                const SizedBox(height: Spacing.sm),
                Text(
                  simulatorReentryText(l10n, reentry.status),
                  key: _k('reentry'),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

String _sessionLabel(
  AppLocalizations l10n,
  ProgrammingState? phase,
  RecoveryReport? recovery,
) {
  if (recovery?.resolved == true) return l10n.ecuStudioSimRecoveryResolved;
  return phase == null ? l10n.ecuStudioSimNoSession : simulatorStateText(l10n, phase);
}

String _stopMessage(
  AppLocalizations l10n,
  SimulatorState state,
  SessionStopReason reason,
) {
  final text = simulatorStopReasonText(l10n, reason);
  if (state.canObserve && state.recovery == null) {
    return l10n.ecuStudioSimStopNextObserve(text);
  }
  if (state.canRunPreflight && (state.recovery?.resolved ?? true)) {
    return l10n.ecuStudioSimStopNextPreflight(text);
  }
  return l10n.ecuStudioSimStopNextReview(text);
}

StatusTone _toneOf(ProgrammingState? state) => switch (state) {
  null => StatusTone.neutral,
  ProgrammingState.completedSimulated => StatusTone.good,
  ProgrammingState.refused || ProgrammingState.unsupported => StatusTone.warn,
  ProgrammingState.interrupted ||
  ProgrammingState.outcomeUnknown ||
  ProgrammingState.recoveryRequired => StatusTone.bad,
  ProgrammingState.preflight ||
  ProgrammingState.awaitingAuthorization ||
  ProgrammingState.prepared ||
  ProgrammingState.backingUp ||
  ProgrammingState.backupVerified ||
  ProgrammingState.erasing ||
  ProgrammingState.writing ||
  ProgrammingState.verifying ||
  ProgrammingState.verified => StatusTone.accent,
};

Future<void> _askArchive(BuildContext context, WidgetRef ref, SimulatorState shown) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      key: _k('archive_dialog'),
      title: Text(l10n.ecuStudioSimArchiveHistory),
      content: SingleChildScrollView(child: Text(l10n.ecuStudioSimArchiveConfirmation)),
      actions: [
        TextButton(
          key: _k('archive_cancel'),
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(MaterialLocalizations.of(dialogContext).cancelButtonLabel),
        ),
        Consumer(builder: (context, dialogRef, _) {
          final valid = identical(dialogRef.watch(simulatorProvider), shown);
          return FilledButton(
            key: _k('archive_confirm'),
            onPressed: valid ? () => Navigator.of(dialogContext).pop(true) : null,
            child: Text(l10n.ecuStudioSimArchiveHistory),
          );
        }),
      ],
    ),
  );
  if (context.mounted && confirmed == true) {
    await ref.read(simulatorProvider.notifier).archiveSimulatedHistory(shown);
  }
}

/// Names what the simulated session would read, erase and write, and
/// answers the engine with the operator's choice.
Future<void> _askConsent(
  BuildContext context,
  WidgetRef ref,
) async {
  final l10n = AppLocalizations.of(context);
  final state = ref.read(simulatorProvider);
  if (!state.canConsent) return;
  final controller = ref.read(simulatorProvider.notifier);
  final shownBinding = controller.consentBinding;
  if (shownBinding == null) return;
  final body = shownBinding.operation == EcuStudioOperation.simulatedProgram
      ? l10n.ecuStudioSimConsentProgram(
          state.programmableRegions.map(simulatorIntervalText).join(', '),
          shownBinding.imageSha256!,
        )
      : l10n.ecuStudioSimConsentBackup;
  final granted = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      key: _k('consent_dialog'),
      title: Text(l10n.ecuStudioSimConsentTitle),
      content: SingleChildScrollView(child: Text(body)),
      actions: [
        TextButton(
          key: _k('consent_decline'),
          style: _tapTarget,
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.ecuStudioSimDecline),
        ),
        Consumer(
          builder: (dialogContext, dialogRef, _) {
            final current = dialogRef.watch(simulatorProvider);
            final valid = current.canConsent &&
                identical(dialogRef.read(simulatorProvider.notifier).consentBinding, shownBinding);
            return FilledButton(
              key: _k('consent_confirm'),
              style: _tapTarget,
              onPressed: valid ? () => Navigator.of(dialogContext).pop(true) : null,
              child: Text(l10n.ecuStudioSimConsent),
            );
          },
        ),
      ],
    ),
  );
  if (!context.mounted || granted == null) return;
  await ref.read(simulatorProvider.notifier).giveConsent(
    granted: granted,
    shownBinding: shownBinding,
  );
}

class _ChecksSection extends StatelessWidget {
  const _ChecksSection({required this.report, required this.operation});

  final PreflightReport report;
  final EcuStudioOperation operation;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(l10n.ecuStudioSimChecksHeading),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.ecuStudioSimChecksNote),
              for (final check in PreflightBlocker.values) ...[
                const SizedBox(height: Spacing.sm),
                _CheckRow(
                  key: _k('check_${check.name}'),
                  check: check,
                  status: report.confirms(check, operation)
                      ? SimulatorCheckStatus.passed
                      : report.blockers.contains(check)
                      ? SimulatorCheckStatus.blocked
                      : SimulatorCheckStatus.notConfirmed,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({required this.check, required this.status, super.key});

  final PreflightBlocker check;
  final SimulatorCheckStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(simulatorCheckText(l10n, check)),
        const SizedBox(height: Spacing.xs),
        StatusPill(
          dense: true,
          label: simulatorCheckStatusText(l10n, status),
          icon: switch (status) {
            SimulatorCheckStatus.passed => Icons.check_circle_outline,
            SimulatorCheckStatus.blocked => Icons.block,
            SimulatorCheckStatus.notConfirmed => Icons.help_outline,
          },
          tone: switch (status) {
            SimulatorCheckStatus.passed => StatusTone.good,
            SimulatorCheckStatus.blocked => StatusTone.bad,
            SimulatorCheckStatus.notConfirmed => StatusTone.neutral,
          },
        ),
      ],
    );
  }
}

class _StepsSection extends StatelessWidget {
  const _StepsSection({required this.state});

  final SimulatorState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(l10n.ecuStudioSimStepsHeading),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final row in state.steps) ...[
                Column(
                  key: _k('step_${row.step.name}'),
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      simulatorStepText(l10n, row.step),
                      style: context.texts.titleSmall,
                    ),
                    Text(l10n.ecuStudioSimBackendAttempts(row.requests)),
                    if (row.step.isMutating)
                      Text(simulatorCertaintyText(l10n, row.lastCertainty)),
                  ],
                ),
                const SizedBox(height: Spacing.sm),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ResultSection extends StatelessWidget {
  const _ResultSection({required this.state});

  final SimulatorState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final shown = state.sessionState;
    final recovery = state.recovery;
    final interruption = recovery?.interruption ?? state.snapshot?.interruption;
    final guidance = recovery?.guidance;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(l10n.ecuStudioSimResultHeading),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _sessionLabel(l10n, shown, recovery),
                key: _k('result_state'),
                style: context.texts.titleSmall,
              ),
              if (!state.modelAvailable) Text(l10n.ecuStudioSimModelUnavailable),
              if (state.recipeFailed) Text(l10n.ecuStudioSimRecipeFailed),
              if (state.archiveFailed) Text(l10n.ecuStudioSimArchiveFailed),
              if (interruption != null) ...[
                const SizedBox(height: Spacing.sm),
                Text(
                  simulatorInterruptionText(l10n, interruption),
                  key: _k('interruption'),
                ),
              ],
              if (guidance != null) ...[
                const SizedBox(height: Spacing.sm),
                Text(
                  simulatorGuidanceText(l10n, guidance),
                  key: _k('guidance'),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _JournalSection extends StatelessWidget {
  const _JournalSection({required this.state});

  final SimulatorState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(l10n.ecuStudioSimJournalHeading),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (state.journalProblem case final problem?)
                Text(simulatorJournalProblemText(l10n, problem), key: _k('journal_problem'))
              else if (state.journal.isEmpty)
                Text(l10n.ecuStudioSimJournalEmpty, key: _k('journal_empty')),
              if (state.recipeApplied)
                Text(l10n.ecuStudioSimRecipeApplied, key: _k('recipe_applied')),
              for (final entry in state.journal) ...[
                Column(
                  key: _k('journal_${entry.index}'),
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (entry.record case final record?) ...[
                      Text(
                        l10n.ecuStudioSimJournalLine(
                          record.resolution == null
                              ? simulatorStateText(l10n, record.state)
                              : l10n.ecuStudioSimRecoveryResolved,
                          record.wallTime,
                          record.sessionId,
                        ),
                      ),
                      if (record.simulated)
                        StatusPill(
                          dense: true,
                          label: l10n.ecuStudioSimJournalSimulatedFlag,
                          icon: Icons.science_outlined,
                        ),
                    ] else
                      Text(l10n.ecuStudioSimJournalDamaged),
                  ],
                ),
                const SizedBox(height: Spacing.sm),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _OracleSection extends StatelessWidget {
  const _OracleSection({required this.state});

  final SimulatorState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final oracle = state.oracle!;
    final counters = oracle.counters;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(l10n.ecuStudioSimOracleHeading),
        Panel(
          key: _k('oracle'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.ecuStudioSimCounterScope),
              Text(l10n.ecuStudioSimOracleErases(counters.erases)),
              Text(l10n.ecuStudioSimOracleWrites(counters.writes)),
              Text(l10n.ecuStudioSimOracleBytesWritten(counters.bytesWritten)),
              Text(l10n.ecuStudioSimOracleRefusals(counters.refusals)),
              Text(l10n.ecuStudioSimOracleWatchdog(counters.watchdogResets)),
              Text(
                oracle.inProgrammingMode
                    ? l10n.ecuStudioSimOracleInProgramming
                    : l10n.ecuStudioSimOracleNotInProgramming,
              ),
              Text(
                oracle.flashHoldsImage
                    ? l10n.ecuStudioSimOracleMemoryImage
                    : oracle.flashHoldsOriginal
                    ? l10n.ecuStudioSimOracleMemoryOriginal
                    : l10n.ecuStudioSimOracleMemoryNeither,
                key: _k('oracle_memory'),
              ),
              Text(
                l10n.ecuStudioSimOracleMemoryHash(oracle.flashSha256),
                key: _k('oracle_memory_hash'),
              ),
              const SizedBox(height: Spacing.sm),
              Text(
                l10n.ecuStudioSimSessionMutatingCalls(
                  state.snapshot?.mutatingDispatches ?? 0,
                ),
                key: _k('oracle_belief'),
              ),
              Text(
                l10n.ecuStudioSimBackendMutatingAttempts(oracle.backendMutatingCalls),
                key: _k('oracle_received'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
