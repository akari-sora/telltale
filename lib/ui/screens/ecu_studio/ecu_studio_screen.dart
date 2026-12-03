import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../ecu_studio/identity/ecu_profile.dart';
import '../../../ecu_studio/identity/ecu_profile_registry.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../state/ecu_studio/ecu_studio_access.dart';
import '../../../state/ecu_studio/ecu_studio_identity.dart';
import '../../../state/ecu_studio/ecu_studio_session.dart';
import '../../adaptive/adaptive_layout.dart';
import '../../widgets/panel.dart';
import '../settings/settings_screen.dart';
import 'ecu_studio_adapter_panel.dart';
import 'ecu_studio_copy.dart';
import 'ecu_studio_identity_panel.dart';
import 'ecu_studio_routes.dart';
import 'logger/ecu_studio_logger_screen.dart';

class EcuStudioScreen extends ConsumerWidget {
  const EcuStudioScreen({super.key, this.tool});

  /// A direct link to a tool uses the same Settings opt-in as the hub.
  final Widget? tool;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final enabled = ref.watch(ecuStudioAccessProvider);
    final screen = tool;
    final host = ref.watch(ecuStudioHostPlatformProvider);
    if (enabled &&
        screen != null &&
        (host || screen is! EcuStudioLoggerScreen)) {
      return screen;
    }
    return Scaffold(
      appBar: AppBar(title: Text(l.ecuStudioAccessTitle)),
      body: SafeArea(
        child: enabled
            ? const _Hub()
            : ListView(
                padding: const EdgeInsets.all(Spacing.lg),
                children: [
                  Panel(
                    key: const Key('ecu_studio_locked'),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.ecuStudioAccessDisabled),
                        if (!host) Text(l.ecuStudioOfflineToolsNotice),
                        TextButton(
                          style: TextButton.styleFrom(
                            minimumSize: const Size(48, 48),
                          ),
                          onPressed: () {
                            if (context.canPop()) {
                              context.pop();
                            } else {
                              context.go(SettingsScreen.path);
                            }
                          },
                          child: Text(
                            MaterialLocalizations.of(context).backButtonTooltip,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _Hub extends ConsumerStatefulWidget {
  const _Hub();
  @override
  ConsumerState<_Hub> createState() => _HubState();
}

class _HubState extends ConsumerState<_Hub> {
  EcuStudioSession? _session;
  @override
  void initState() {
    super.initState();
    if (!ref.read(ecuStudioHostPlatformProvider)) return;
    // A pushed tool covers this route and pauses its widget watches. Keep
    // the ELM/access listeners live until the hub itself leaves the stack.
    ref.listenManual(ecuStudioSessionProvider, (_, _) {});
    _session = ref.read(ecuStudioSessionProvider.notifier);
  }

  @override
  void dispose() {
    _session?.hubRemoved();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final host = ref.watch(ecuStudioHostPlatformProvider);
    final session = host ? ref.watch(ecuStudioSessionProvider) : null;
    final identity = host ? ref.watch(ecuStudioIdentityProvider) : null;
    final connected = session?.stage == StudioSessionStage.channelOpen;
    final panels = [
      Panel(
        key: const Key('ecu_studio_notice'),
        accent: context.palette.warning,
        child: Text(
          host ? l.ecuStudioHubNotice : l.ecuStudioOfflineToolsNotice,
        ),
      ),
      if (session != null && identity != null) ...[
        EcuStudioAdapterPanel(session: session),
        EcuStudioIdentityPanel(identity: identity, channelOpen: connected),
        _ProfilePanel(match: identity.match),
        _OperationsPanel(identity: identity),
      ],
      Panel(
        key: const Key('ecu_studio_tools'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeading(l.ecuStudioHubTools),
            for (final (path, label, enabled) in [
              (EcuStudioRoutes.rom, l.ecuStudioHubRomTool, true),
              if (host)
                (EcuStudioRoutes.logger, l.ecuStudioHubLoggerTool, connected),
              (EcuStudioRoutes.simulator, l.ecuStudioHubSimTool, true),
            ])
              ListTile(
                key: ValueKey(path),
                minTileHeight: 48,
                contentPadding: EdgeInsets.zero,
                title: Text(label),
                trailing: const Icon(Icons.chevron_right),
                enabled: enabled,
                onTap: enabled ? () => context.push(path) : null,
              ),
          ],
        ),
      ),
    ];
    final wide = AdaptiveLayout.of(context).isExpanded;
    return SingleChildScrollView(
      key: const Key('ecu_studio_hub'),
      padding: const EdgeInsets.all(Spacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < panels.length; i += wide ? 2 : 1)
            Padding(
              padding: const EdgeInsets.only(bottom: Spacing.md),
              child: wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: panels[i]),
                        const SizedBox(width: Spacing.md),
                        Expanded(child: panels[i + 1]),
                      ],
                    )
                  : panels[i],
            ),
        ],
      ),
    );
  }
}

class _ProfilePanel extends StatelessWidget {
  const _ProfilePanel({required this.match});
  final ProfileMatch match;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final profiles = switch (match) {
      ProfileUnknown() => const <EcuProfile>[],
      ProfileAmbiguous(:final candidates) => candidates,
      ProfileExact(:final profile) ||
      ProfileCandidate(:final profile) => [profile],
    };
    return Panel(
      key: const Key('ecu_studio_profile'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeading(l.ecuStudioHubProfile),
          Text(studioProfileText(l, match)),
          if (match case ProfileCandidate(:final unresolved))
            for (final fact in unresolved) Text(studioFactText(l, fact.kind)),
          for (final profile in profiles) ...[
            const SizedBox(height: Spacing.sm),
            Text(profile.profileId, style: context.texts.titleSmall),
            if (profile.isSynthetic) Text(l.ecuStudioHubSynthetic),
            Text(_evidence(l, profile)),
          ],
        ],
      ),
    );
  }

  String _evidence(AppLocalizations l, EcuProfile profile) {
    final claims = profile.operations.values
        .expand((grant) => grant.evidence)
        .toSet();
    int count(EvidenceStatus status) =>
        claims.where((claim) => claim.status == status).length;
    return l.ecuStudioHubEvidence(
      count(EvidenceStatus.confirmed),
      count(EvidenceStatus.inferred),
      count(EvidenceStatus.unverified),
    );
  }
}

class _OperationsPanel extends StatelessWidget {
  const _OperationsPanel({required this.identity});
  final EcuStudioIdentityState identity;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Panel(
      key: const Key('ecu_studio_operations'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeading(l.ecuStudioHubOperations),
          Table(
            border: TableBorder(
              horizontalInside: BorderSide(color: context.palette.hairline),
            ),
            columnWidths: const {0: FlexColumnWidth(2), 1: FlexColumnWidth(3)},
            children: [
              for (final entry in identity.operations.entries)
                TableRow(
                  children: [
                    Padding(
                      key: ValueKey('ecu_operation_${entry.key.stableId}'),
                      padding: const EdgeInsets.fromLTRB(
                        0,
                        Spacing.sm,
                        Spacing.sm,
                        Spacing.sm,
                      ),
                      child: Text(
                        studioOperationText(l, entry.key),
                        style: context.texts.titleSmall,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.value.allowed
                                ? l.ecuStudioHubAllowed
                                : l.ecuStudioHubBlocked,
                          ),
                          for (final blocker in entry.value.blockers)
                            Text(
                              studioOperationBlockerText(l, entry.key, blocker),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}
