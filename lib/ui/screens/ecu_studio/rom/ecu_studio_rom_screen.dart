/// The offline ROM workspace: open a ROM file, state its ECU profile, import
/// definition files, browse and edit tables, review the changes, export them
/// to new files and compare two files.
///
/// Everything here works on files on the phone. Nothing is sent to a vehicle,
/// an adapter or the network, and nothing here programs an ECU.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../ecu_studio/core/ecu_operation.dart';
import '../../../../ecu_studio/identity/ecu_profile.dart';
import '../../../../ecu_studio/identity/ecu_profile_registry.dart';
import '../../../../ecu_studio/rom/image/rom_backup_manifest.dart';
import '../../../../ecu_studio/rom/workspace/rom_workspace.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../../state/ecu_studio/ecu_studio_access.dart';
import '../../../../state/ecu_studio/rom_studio_compare.dart';
import '../../../../state/ecu_studio/rom_studio_definition.dart';
import '../../../../state/ecu_studio/rom_studio_exports.dart';
import '../../../../state/ecu_studio/rom_studio_image.dart';
import '../../../../state/ecu_studio/rom_studio_seams.dart';
import '../../../../state/ecu_studio/rom_studio_workspace.dart';
import '../../../adaptive/adaptive_modal.dart';
import '../../../widgets/panel.dart';
import 'rom_export_files_panel.dart';
import 'rom_review_page.dart';
import 'rom_studio_copy.dart';
import 'rom_studio_widgets.dart';
import 'rom_table_page.dart';

Key _k(String name) => Key('ecu_studio_rom_$name');

class EcuStudioRomScreen extends ConsumerStatefulWidget {
  const EcuStudioRomScreen({super.key});

  @override
  ConsumerState<EcuStudioRomScreen> createState() => _EcuStudioRomScreenState();
}

class _EcuStudioRomScreenState extends ConsumerState<EcuStudioRomScreen> {
  ModalRoute<Object?>? _route;

  @override
  void initState() {
    super.initState();
    // The route's own Settings switch replaces only this screen. The table
    // and review pages, sheets and dialogs pushed from here sit above it and
    // must go too. A listener, not a watch: a page pushed over this screen
    // pauses its watches, a listener keeps running.
    ref.listenManual(ecuStudioAccessProvider, (_, enabled) {
      if (!enabled) _closeEverythingAbove();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
  }

  /// Pops every route above this screen: its table and review pages and
  /// any sheet or dialog still waiting for an answer. A dismissed question
  /// answers null, which every caller here reads as "no".
  void _closeEverythingAbove() {
    final route = _route;
    // After the notification that switched the studio off has finished, so
    // no listener is torn down while it is still being notified.
    scheduleMicrotask(() {
      final navigator = route?.navigator;
      if (route == null || navigator == null || !route.isActive) return;
      navigator.popUntil((other) => other == route);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Watched here so every controller lives exactly as long as the screen.
    final image = ref.watch(romStudioImageProvider);
    ref.watch(romStudioDefinitionProvider);
    ref.watch(romStudioWorkspaceProvider);
    ref.watch(romStudioCompareProvider);
    final open = image.image != null;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.ecuStudioRomTitle)),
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
            RomNotice(l10n.ecuStudioRomIntro),
            const SizedBox(height: Spacing.lg),
            const _FileSection(),
            if (open) ...[
              const SizedBox(height: Spacing.lg),
              const _ProfileSection(),
              const SizedBox(height: Spacing.lg),
              const _DefinitionSection(),
              const SizedBox(height: Spacing.lg),
              const _TablesSection(),
              const SizedBox(height: Spacing.lg),
              const _ChangesSection(),
              const SizedBox(height: Spacing.lg),
              const _CompareSection(),
            ],
            // Shown with or without an open file: files exported on another
            // day are reachable only from here.
            const SizedBox(height: Spacing.lg),
            const _ExportFilesSection(),
          ],
        ),
      ),
    );
  }
}

class _ExportFilesSection extends StatelessWidget {
  const _ExportFilesSection();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return EcuStudioExportFilesPanel(
      files: romStudioExportFilesProvider,
      heading: l10n.ecuStudioRomExportFilesHeading,
      notice: l10n.ecuStudioRomExportFilesNotice,
    );
  }
}

/// Asks before a step that reopens the workspace and so drops the edits.
/// True when there is nothing to lose or the operator agreed.
Future<bool> confirmRomDiscard(BuildContext context, WidgetRef ref) async {
  if (!ref.read(romStudioWorkspaceProvider).hasChanges) return true;
  final l10n = AppLocalizations.of(context);
  final agreed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      key: _k('discard_dialog'),
      title: Text(l10n.ecuStudioRomDiscardTitle),
      content: SingleChildScrollView(child: Text(l10n.ecuStudioRomDiscardBody)),
      actions: [
        TextButton(
          key: _k('discard_cancel'),
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.ecuStudioRomCancel),
        ),
        TextButton(
          key: _k('discard_confirm'),
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.ecuStudioRomDiscardConfirm),
        ),
      ],
    ),
  );
  return agreed ?? false;
}

class _FileSection extends ConsumerWidget {
  const _FileSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(romStudioImageProvider);
    final compatibility = ref.watch(
      romStudioWorkspaceProvider.select((s) => s.compatibility),
    );
    final controller = ref.read(romStudioImageProvider.notifier);
    final image = state.image;

    Future<void> openImage() async {
      if (!await confirmRomDiscard(context, ref)) return;
      // The answer may come after this screen left; its step goes with it.
      if (!context.mounted) return;
      await controller.openImage();
    }

    final imageProblem = state.imageProblem;
    final problem = imageProblem == null
        ? null
        : RomNotice(key: _k('image_problem'), switch (imageProblem) {
            RomStudioImageProblem(rejection: final reason?) =>
              romImageRejectionText(l10n, reason),
            RomStudioImageProblem(failure: final failure?) =>
              romFileFailureText(l10n, failure),
            _ => l10n.ecuStudioRomReadFailed,
          }, tone: RomNoticeTone.bad);

    if (image == null) {
      return Panel(
        key: _k('file_empty'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            EmptyState(
              icon: Icons.memory_outlined,
              title: l10n.ecuStudioRomFileEmptyTitle,
              message: l10n.ecuStudioRomFileEmptyBody,
            ),
            ?problem,
            if (state.busy) RomBusy(l10n.ecuStudioRomWorking),
            RomActionButton(
              key: _k('open_file'),
              label: l10n.ecuStudioRomOpenFile,
              icon: Icons.file_open_outlined,
              primary: true,
              onPressed: state.busy ? null : () => unawaited(openImage()),
            ),
          ],
        ),
      );
    }

    final manifest = state.manifest;
    final manifestVerdict = compatibility?.manifest;
    final validated = manifestVerdict == ManifestCompatibility.validated;
    return Panel(
      key: _k('file_summary'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeading(l10n.ecuStudioRomFileSection),
          RomField(
            label: l10n.ecuStudioRomFileNameLabel,
            value: state.fileName ?? '',
          ),
          RomField(
            label: l10n.ecuStudioRomFileLengthLabel,
            value: '${image.length}',
          ),
          RomField(
            label: l10n.ecuStudioRomHashLabel,
            value: romShortHash(image.sha256),
            mono: true,
            trailing: IconButton(
              key: _k('copy_hash'),
              tooltip: l10n.ecuStudioRomCopyHash,
              icon: const Icon(Icons.copy_outlined),
              onPressed: () => unawaited(_copyHash(context, image.sha256)),
            ),
          ),
          RomNotice(
            key: _k('provenance'),
            validated && manifest != null
                ? l10n.ecuStudioRomProvenanceManifest(
                    manifest.byteCountOfKind(RomCoverageKind.readFromEcu),
                    image.length,
                  )
                : l10n.ecuStudioRomProvenanceImported,
            tone: RomNoticeTone.warn,
          ),
          if (state.sourceExport != null)
            RomNotice(
              key: _k('continued_export'),
              l10n.ecuStudioRomContinuedExport,
            ),
          ?problem,
          RomActionButton(
            key: _k('open_another_file'),
            label: l10n.ecuStudioRomOpenAnotherFile,
            icon: Icons.file_open_outlined,
            onPressed: state.busy ? null : () => unawaited(openImage()),
          ),
          const Divider(height: Spacing.xl),
          if (manifest == null)
            RomNotice(key: _k('manifest_none'), l10n.ecuStudioRomManifestNone)
          else ...[
            RomField(
              label: l10n.ecuStudioRomManifestFileLabel,
              value: state.manifestFileName ?? '',
            ),
            if (manifestVerdict != null)
              RomNotice(
                key: _k('manifest_verdict'),
                romManifestCompatibilityText(l10n, manifestVerdict),
                tone: validated ? RomNoticeTone.good : RomNoticeTone.bad,
              ),
            // The engine reports a saved ECU-readback claim as an import, so
            // the claim and the treatment are said together here.
            RomNotice(
              key: _k('manifest_origin'),
              state.manifestRecordsEcuReadback
                  ? l10n.ecuStudioRomOriginRecordedReadback
                  : romImageOriginText(l10n, manifest.origin),
            ),
          ],
          if (state.manifestProblem case final problem?)
            _ManifestProblem(problem),
          if (state.busy) RomBusy(l10n.ecuStudioRomWorking),
          RomActionButton(
            key: _k('open_manifest'),
            label: l10n.ecuStudioRomOpenManifest,
            icon: Icons.description_outlined,
            onPressed: state.busy
                ? null
                : () async {
                    if (!await confirmRomDiscard(context, ref)) return;
                    if (!context.mounted) return;
                    await controller.openManifest();
                  },
          ),
          if (manifest != null)
            RomActionButton(
              key: _k('remove_manifest'),
              label: l10n.ecuStudioRomRemoveManifest,
              icon: Icons.remove_circle_outline,
              onPressed: state.busy
                  ? null
                  : () async {
                      if (!await confirmRomDiscard(context, ref)) return;
                      if (!context.mounted) return;
                      controller.removeManifest();
                    },
            ),
        ],
      ),
    );
  }
}

/// Puts [sha256] on the clipboard and says it is there only once the
/// platform accepted it; a refused write is said in words.
Future<void> _copyHash(BuildContext context, String sha256) async {
  final l10n = AppLocalizations.of(context);
  var copied = true;
  try {
    await Clipboard.setData(ClipboardData(text: sha256));
  } on Object {
    copied = false;
  }
  if (!context.mounted) return;
  ScaffoldMessenger.maybeOf(context)?.showSnackBar(
    SnackBar(
      content: Text(
        copied ? l10n.ecuStudioRomHashCopied : l10n.ecuStudioRomHashCopyFailed,
      ),
    ),
  );
}

class _ManifestProblem extends StatelessWidget {
  const _ManifestProblem(this.problem);

  final RomStudioManifestProblem problem;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final rejection = problem.rejection;
    final failure = problem.failure;
    final field = problem.field;
    return Column(
      key: _k('manifest_problem'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RomNotice(
          rejection != null
              ? romManifestRejectionText(l10n, rejection)
              : failure != null
              ? romFileFailureText(l10n, failure)
              : l10n.ecuStudioRomReadFailed,
          tone: RomNoticeTone.bad,
        ),
        if (rejection != null)
          RomNotice(l10n.ecuStudioRomDetailCode(rejection.name)),
        if (field != null) RomNotice(l10n.ecuStudioRomDetailField(field)),
      ],
    );
  }
}

class _ProfileSection extends ConsumerWidget {
  const _ProfileSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(romStudioImageProvider);
    final profiles = ref.watch(romStudioProfilesProvider);
    final workspace = ref.watch(romStudioWorkspaceProvider);
    final profile = state.profile;
    final image = state.image;
    final registry = profiles.value;
    final choices = registry?.matchableProfiles ?? const <EcuProfile>[];
    final compatibility = workspace.compatibility?.profile;
    final tier = profile?.qualificationFor(EcuStudioOperation.offlineEdit);

    return Panel(
      key: _k('profile'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeading(l10n.ecuStudioRomProfileSection),
          RomNotice(l10n.ecuStudioRomProfileIntro),
          if (profiles.isLoading)
            RomBusy(l10n.ecuStudioRomProfilesLoading)
          else if (profiles.hasError)
            RomNotice(
              key: _k('profiles_error'),
              l10n.ecuStudioRomProfilesError,
              tone: RomNoticeTone.bad,
            )
          else if (choices.isEmpty)
            RomNotice(
              key: _k('profiles_empty'),
              l10n.ecuStudioRomProfilesEmpty,
              tone: RomNoticeTone.warn,
            ),
          if (profile != null) ...[
            RomNotice(
              key: _k('profile_statement'),
              l10n.ecuStudioRomProfileStatement(
                profile.profileId,
                profile.revision,
              ),
            ),
            RomNotice(
              l10n.ecuStudioRomProfileRowDetail(
                profile.hardware.mcu,
                profile.romGeometry.totalSize,
              ),
            ),
            if (profile.isSynthetic)
              RomNotice(
                key: _k('profile_synthetic'),
                l10n.ecuStudioRomProfileSynthetic,
                tone: RomNoticeTone.warn,
              ),
            if (image != null)
              RomNotice(
                l10n.ecuStudioRomProfileSizes(
                  profile.romGeometry.totalSize,
                  image.length,
                ),
              ),
            if (tier != null) RomNotice(romEvidenceTierText(l10n, tier)),
          ],
          if (compatibility != null)
            RomNotice(
              key: _k('profile_compat'),
              romProfileCompatibilityText(l10n, compatibility),
              // A matching manifest reference unlocks nothing that the size
              // check does not: tables are judged the same way, so the tone is
              // the same. Its sentence says it is a statement, not a reading.
              tone: switch (compatibility) {
                ProfileCompatibility.lengthMatchesGeometry ||
                ProfileCompatibility.referenceMatches => RomNoticeTone.good,
                ProfileCompatibility.lengthMismatch ||
                ProfileCompatibility.referenceMismatch => RomNoticeTone.bad,
                ProfileCompatibility.noProfile => RomNoticeTone.warn,
              },
            ),
          for (final (index, block) in workspace.editBlocks.indexed)
            RomNotice(
              key: _k('edit_block_$index'),
              romEditBlockText(l10n, block),
              tone: RomNoticeTone.bad,
            ),
          RomActionButton(
            key: _k('choose_profile'),
            label: l10n.ecuStudioRomChooseProfile,
            icon: Icons.developer_board_outlined,
            onPressed: registry == null || choices.isEmpty || state.busy
                ? null
                : () => unawaited(_chooseProfile(context, ref, registry)),
          ),
        ],
      ),
    );
  }

  static Future<void> _chooseProfile(
    BuildContext context,
    WidgetRef ref,
    EcuProfileRegistry registry,
  ) async {
    final current = ref.read(romStudioImageProvider).profile;
    final picked = await showAdaptiveModal<_ProfileChoice>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _ProfilePicker(
        profiles: registry.matchableProfiles,
        current: current,
      ),
    );
    if (picked == null || identical(picked.profile, current)) return;
    if (!context.mounted || !await confirmRomDiscard(context, ref)) return;
    // The answer may come after this screen left: its ref is then gone.
    if (!context.mounted) return;
    ref
        .read(romStudioImageProvider.notifier)
        .chooseProfile(picked.profile, registry: registry);
  }
}

/// The picker's answer; [profile] null means "no profile".
final class _ProfileChoice {
  const _ProfileChoice(this.profile);
  final EcuProfile? profile;
}

class _ProfilePicker extends StatelessWidget {
  const _ProfilePicker({required this.profiles, required this.current});

  final List<EcuProfile> profiles;
  final EcuProfile? current;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget option({
      required Key key,
      required String title,
      required String? subtitle,
      required bool selected,
      required EcuProfile? value,
    }) => ListTile(
      key: key,
      minTileHeight: 48,
      selected: selected,
      leading: Icon(
        selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
      ),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle),
      onTap: () => Navigator.of(context).pop(_ProfileChoice(value)),
    );

    return ListView(
      key: _k('profile_picker'),
      shrinkWrap: true,
      padding: const EdgeInsets.all(Spacing.lg),
      children: [
        Text(
          l10n.ecuStudioRomProfilePickerTitle,
          style: context.texts.titleMedium,
        ),
        const SizedBox(height: Spacing.sm),
        option(
          key: _k('profile_option_none'),
          title: l10n.ecuStudioRomProfileNoneOption,
          subtitle: null,
          selected: current == null,
          value: null,
        ),
        for (final (index, profile) in profiles.indexed)
          option(
            key: _k('profile_option_$index'),
            title: l10n.ecuStudioRomProfileStatement(
              profile.profileId,
              profile.revision,
            ),
            subtitle: [
              l10n.ecuStudioRomProfileRowDetail(
                profile.hardware.mcu,
                profile.romGeometry.totalSize,
              ),
              if (profile.isSynthetic) l10n.ecuStudioRomProfileSynthetic,
            ].join('\n'),
            selected: identical(profile, current),
            value: profile,
          ),
        const SizedBox(height: Spacing.sm),
        OutlinedButton(
          key: _k('profile_picker_close'),
          style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.ecuStudioRomClose),
        ),
      ],
    );
  }
}

class _DefinitionSection extends ConsumerWidget {
  const _DefinitionSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(romStudioDefinitionProvider);
    final verdict = ref.watch(
      romStudioWorkspaceProvider.select((s) => s.compatibility?.definition),
    );
    final controller = ref.read(romStudioDefinitionProvider.notifier);
    final resolved = state.resolved;
    final problem = state.problem;

    return Panel(
      key: _k('definition'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeading(l10n.ecuStudioRomDefinitionSection),
          RomNotice(l10n.ecuStudioRomDefinitionIntro),
          if (state.files.isEmpty)
            RomNotice(
              key: _k('definition_none'),
              l10n.ecuStudioRomDefinitionNone,
            )
          else
            for (final (index, file) in state.files.indexed)
              RomField(
                key: _k('definition_file_$index'),
                label: file.name,
                value: romShortHash(file.sha256),
                mono: true,
              ),
          if (state.romIds.isNotEmpty)
            RomNotice(l10n.ecuStudioRomDefinitionIdsFound(state.romIds.length)),
          if (state.romIds.length > 1) ...[
            if (state.selectedId == null)
              RomNotice(l10n.ecuStudioRomDefinitionChoose),
            // A combined community file can hold hundreds of ids, so they
            // are listed in a searchable sheet, not inline.
            RomActionButton(
              key: _k('choose_definition'),
              label: l10n.ecuStudioRomChooseDefinition,
              icon: Icons.list_alt_outlined,
              onPressed: state.busy
                  ? null
                  : () => unawaited(_chooseDefinition(context, ref)),
            ),
          ],
          if (state.selectedId case final id?)
            RomNotice(
              key: _k('definition_chosen'),
              l10n.ecuStudioRomDefinitionChosen(id),
            ),
          if (resolved != null)
            RomNotice(
              key: _k('definition_chain'),
              l10n.ecuStudioRomDefinitionChain(
                resolved.inheritanceChain.join(' > '),
              ),
            ),
          if (verdict != null && state.files.isNotEmpty)
            RomNotice(
              key: _k('definition_verdict'),
              romDefinitionCompatibilityText(l10n, verdict),
              tone: verdict == DefinitionCompatibility.match
                  ? RomNoticeTone.good
                  : RomNoticeTone.warn,
            ),
          if (problem != null) _DefinitionProblem(problem),
          if (state.busy) RomBusy(l10n.ecuStudioRomWorking),
          RomActionButton(
            key: _k('import_definitions'),
            label: l10n.ecuStudioRomImportDefinitions,
            icon: Icons.upload_file_outlined,
            onPressed: state.busy
                ? null
                : () async {
                    if (!await confirmRomDiscard(context, ref)) return;
                    if (!context.mounted) return;
                    await controller.importFiles();
                  },
          ),
          if (state.files.isNotEmpty)
            RomActionButton(
              key: _k('clear_definitions'),
              label: l10n.ecuStudioRomClearDefinitions,
              icon: Icons.delete_outline,
              onPressed: state.busy
                  ? null
                  : () async {
                      if (!await confirmRomDiscard(context, ref)) return;
                      if (!context.mounted) return;
                      controller.clear();
                    },
            ),
        ],
      ),
    );
  }
}

Future<void> _chooseDefinition(BuildContext context, WidgetRef ref) async {
  final state = ref.read(romStudioDefinitionProvider);
  final picked = await showAdaptiveModal<String>(
    context: context,
    isScrollControlled: true,
    builder: (_) =>
        _DefinitionPicker(ids: state.romIds, current: state.selectedId),
  );
  if (picked == null || picked == state.selectedId) return;
  if (!context.mounted || !await confirmRomDiscard(context, ref)) return;
  // The answer may come after this screen left: its ref is then gone.
  if (!context.mounted) return;
  await ref.read(romStudioDefinitionProvider.notifier).select(picked);
}

class _DefinitionPicker extends StatefulWidget {
  const _DefinitionPicker({required this.ids, required this.current});

  final List<String> ids;
  final String? current;

  @override
  State<_DefinitionPicker> createState() => _DefinitionPickerState();
}

class _DefinitionPickerState extends State<_DefinitionPicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final needle = _query.trim().toLowerCase();
    // Positions in the full list, so a key never carries an id.
    final matches = [
      for (final (index, id) in widget.ids.indexed)
        if (needle.isEmpty || id.toLowerCase().contains(needle)) (index, id),
    ];
    final lead = <Widget>[
      TextField(
        key: _k('definition_search'),
        decoration: InputDecoration(
          labelText: l10n.ecuStudioRomSearchDefinitions,
          prefixIcon: const Icon(Icons.search),
        ),
        onChanged: (value) => setState(() => _query = value),
      ),
      const SizedBox(height: Spacing.sm),
      if (matches.isEmpty) RomNotice(l10n.ecuStudioRomNoDefinitionMatches),
    ];
    final close = Padding(
      padding: const EdgeInsets.only(top: Spacing.sm),
      child: OutlinedButton(
        key: _k('definition_picker_close'),
        style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
        onPressed: () => Navigator.of(context).pop(),
        child: Text(l10n.ecuStudioRomClose),
      ),
    );
    return ListView.builder(
      key: _k('definition_picker'),
      shrinkWrap: true,
      padding: const EdgeInsets.all(Spacing.lg),
      itemCount: lead.length + matches.length + 1,
      itemBuilder: (context, index) {
        if (index < lead.length) return lead[index];
        final item = index - lead.length;
        if (item == matches.length) return close;
        final (position, id) = matches[item];
        final selected = id == widget.current;
        return ListTile(
          key: _k('definition_id_$position'),
          minTileHeight: 48,
          contentPadding: EdgeInsets.zero,
          selected: selected,
          leading: Icon(
            selected
                ? Icons.radio_button_checked
                : Icons.radio_button_unchecked,
          ),
          title: Text(id),
          onTap: () => Navigator.of(context).pop(id),
        );
      },
    );
  }
}

class _DefinitionProblem extends StatelessWidget {
  const _DefinitionProblem(this.problem);

  final RomStudioDefinitionProblem problem;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final rejection = problem.rejection;
    final failure = problem.failure;
    return Column(
      key: _k('definition_problem'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RomNotice(
          rejection != null
              ? romDefinitionFailureText(l10n, rejection)
              : failure != null
              ? romFileFailureText(l10n, failure)
              : l10n.ecuStudioRomReadFailed,
          tone: RomNoticeTone.bad,
        ),
        if (rejection != null)
          RomNotice(l10n.ecuStudioRomDetailCode(rejection.name)),
        if (problem.file case final file?)
          RomNotice(l10n.ecuStudioRomDetailFile(file)),
        if (problem.subject case final subject?)
          RomNotice(l10n.ecuStudioRomDetailSubject(subject)),
      ],
    );
  }
}

class _TablesSection extends ConsumerStatefulWidget {
  const _TablesSection();

  @override
  ConsumerState<_TablesSection> createState() => _TablesSectionState();
}

class _TablesSectionState extends ConsumerState<_TablesSection> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final workspace = ref.watch(romStudioWorkspaceProvider);
    final hasDefinition = ref.watch(
      romStudioDefinitionProvider.select((s) => s.resolved != null),
    );
    final needle = _query.trim().toLowerCase();

    // A stable position per table, so keys never carry a table name.
    final positions = <String, int>{};
    for (final group in workspace.groups) {
      for (final table in group.tables) {
        positions.putIfAbsent(table.name, () => positions.length);
      }
    }
    final groups = [
      for (final group in workspace.groups)
        (
          group.category,
          [
            for (final table in group.tables)
              if (needle.isEmpty || table.name.toLowerCase().contains(needle))
                table,
          ],
        ),
    ].where((group) => group.$2.isNotEmpty).toList();

    return Panel(
      key: _k('tables'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeading(l10n.ecuStudioRomTablesSection),
          if (!hasDefinition)
            RomNotice(
              key: _k('tables_need_definition'),
              l10n.ecuStudioRomTablesNeedDefinition,
            )
          else ...[
            Wrap(
              key: _k('tier_counts'),
              spacing: Spacing.sm,
              runSpacing: Spacing.sm,
              children: [
                StatusPill(
                  label: l10n.ecuStudioRomCountEditable(
                    workspace.tierCounts[TableAccessTier.editable] ?? 0,
                  ),
                  icon: Icons.edit_outlined,
                  tone: StatusTone.good,
                ),
                StatusPill(
                  label: l10n.ecuStudioRomCountViewOnly(
                    workspace.tierCounts[TableAccessTier.viewOnly] ?? 0,
                  ),
                  icon: Icons.visibility_outlined,
                  tone: StatusTone.warn,
                ),
                StatusPill(
                  label: l10n.ecuStudioRomCountUnavailable(
                    workspace.tierCounts[TableAccessTier.unavailable] ?? 0,
                  ),
                  icon: Icons.block_outlined,
                ),
              ],
            ),
            const SizedBox(height: Spacing.md),
            TextField(
              key: _k('table_search'),
              decoration: InputDecoration(
                labelText: l10n.ecuStudioRomSearchTables,
                prefixIcon: const Icon(Icons.search),
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
            if (groups.isEmpty)
              RomNotice(l10n.ecuStudioRomNoTableMatches)
            else
              for (final (category, tables) in groups) ...[
                Padding(
                  padding: const EdgeInsets.only(top: Spacing.lg),
                  child: Text(
                    category ?? l10n.ecuStudioRomUncategorized,
                    style: context.texts.titleSmall?.copyWith(
                      color: palette.textPrimary,
                    ),
                  ),
                ),
                for (final table in tables)
                  _TableRow(
                    key: _k('table_${positions[table.name]}'),
                    table: table,
                  ),
              ],
          ],
        ],
      ),
    );
  }
}

class _TableRow extends StatelessWidget {
  const _TableRow({required this.table, super.key});

  final WorkspaceTable table;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final canOpen = table.access.tier != TableAccessTier.unavailable;
    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(table.name, style: context.texts.bodyLarge),
                  const SizedBox(height: Spacing.xs),
                  RomTierPill(table.access.tier),
                  if (!table.access.isEditable)
                    RomReasonList(table.access.reasons),
                ],
              ),
            ),
            if (canOpen)
              const ExcludeSemantics(child: Icon(Icons.chevron_right)),
          ],
        ),
      ),
    );
    if (!canOpen) return MergeSemantics(child: content);
    return Semantics(
      button: true,
      onTapHint: l10n.ecuStudioRomOpenTable,
      child: InkWell(
        onTap: () => unawaited(
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => RomTablePage(table: table.name),
            ),
          ),
        ),
        child: content,
      ),
    );
  }
}

/// Text for the feedback of the last edit, undo or redo.
String? romFeedbackText(
  AppLocalizations l10n,
  RomStudioEditFeedback? feedback,
) {
  if (feedback == null) return null;
  final edit = feedback.edit;
  final history = feedback.history;
  if (edit != null) {
    return switch (edit) {
      CellEditApplied() => l10n.ecuStudioRomEditStored(
        edit.valueStored == null
            ? romFormatRaw(edit.rawStored)
            : romFormatValue(edit.valueStored!, null),
        romFormatValue(edit.requestedValue, null),
      ),
      CellEditRejected() => romCellEditRejectionText(l10n, edit.reason),
    };
  }
  if (history != null) return romHistoryOutcomeText(l10n, history.outcome);
  return [for (final block in feedback.blocks) romEditBlockText(l10n, block)]
      .join(' ');
}

/// Whether [feedback] reports something that did not happen as asked.
bool romFeedbackIsProblem(RomStudioEditFeedback? feedback) {
  if (feedback == null) return false;
  final edit = feedback.edit;
  final history = feedback.history;
  if (edit != null) return edit is CellEditRejected;
  if (history != null) return history.outcome != HistoryStepOutcome.applied;
  return feedback.blocks.isNotEmpty;
}

/// Undo and redo, enabled from the workspace.
class RomHistoryButtons extends ConsumerWidget {
  const RomHistoryButtons({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final canUndo = ref.watch(
      romStudioWorkspaceProvider.select((s) => s.canUndo),
    );
    final canRedo = ref.watch(
      romStudioWorkspaceProvider.select((s) => s.canRedo),
    );
    final controller = ref.read(romStudioWorkspaceProvider.notifier);
    final style = OutlinedButton.styleFrom(minimumSize: const Size(48, 48));
    return Padding(
      padding: const EdgeInsets.only(top: Spacing.sm),
      child: Wrap(
        spacing: Spacing.sm,
        runSpacing: Spacing.sm,
        children: [
          OutlinedButton.icon(
            key: _k('undo'),
            style: style,
            onPressed: canUndo ? controller.undo : null,
            icon: const Icon(Icons.undo),
            label: Text(l10n.ecuStudioRomUndo),
          ),
          OutlinedButton.icon(
            key: _k('redo'),
            style: style,
            onPressed: canRedo ? controller.redo : null,
            icon: const Icon(Icons.redo),
            label: Text(l10n.ecuStudioRomRedo),
          ),
        ],
      ),
    );
  }
}

class _ChangesSection extends ConsumerWidget {
  const _ChangesSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final workspace = ref.watch(romStudioWorkspaceProvider);
    final diff = workspace.diff;
    final feedback = romFeedbackText(l10n, workspace.feedback);
    return Panel(
      key: _k('changes'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeading(l10n.ecuStudioRomChangesSection),
          if (diff == null || diff.isEmpty)
            RomNotice(key: _k('no_changes'), l10n.ecuStudioRomNoChanges)
          else
            RomNotice(
              key: _k('changes_summary'),
              romChangesSummaryText(
                l10n,
                cells: diff.cellChanges.length,
                cellsCut: diff.cellChangesTruncated,
                tables: diff.changedTables.length,
                bytes: diff.differingByteCount,
              ),
            ),
          if (feedback != null)
            RomNotice(
              key: _k('feedback'),
              feedback,
              tone: romFeedbackIsProblem(workspace.feedback)
                  ? RomNoticeTone.bad
                  : RomNoticeTone.info,
            ),
          const RomHistoryButtons(),
          RomActionButton(
            key: _k('review'),
            label: l10n.ecuStudioRomReviewChanges,
            icon: Icons.fact_check_outlined,
            primary: true,
            onPressed: workspace.hasChanges
                ? () => unawaited(
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const RomReviewPage(),
                      ),
                    ),
                  )
                : null,
          ),
        ],
      ),
    );
  }
}

class _CompareSection extends ConsumerWidget {
  const _CompareSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(romStudioCompareProvider);
    final comparison = state.comparison;
    final rejection = state.rejection;
    final failure = state.failure;
    return Panel(
      key: _k('compare_panel'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeading(l10n.ecuStudioRomCompareTitle),
          RomNotice(l10n.ecuStudioRomCompareNote),
          if (state.otherFileName case final name?)
            RomField(label: l10n.ecuStudioRomCompareSecondFile, value: name),
          if (state.otherLength case final length?)
            RomField(label: l10n.ecuStudioRomFileLengthLabel, value: '$length'),
          if (state.otherSha256 case final sha?)
            RomField(
              label: l10n.ecuStudioRomHashLabel,
              value: romShortHash(sha),
              mono: true,
            ),
          if (rejection != null)
            RomNotice(
              key: _k('compare_problem'),
              romImageRejectionText(l10n, rejection),
              tone: RomNoticeTone.bad,
            ),
          if (failure != null)
            RomNotice(
              key: _k('compare_problem'),
              romFileFailureText(l10n, failure),
              tone: RomNoticeTone.bad,
            ),
          if (comparison != null) ...[
            RomNotice(
              key: _k('compare_verdict'),
              romCompareVerdictText(l10n, comparison.verdict),
              tone: RomNoticeTone.info,
            ),
            if (comparison.notComparableReason case final reason?)
              RomNotice(romNotComparableReasonText(l10n, reason)),
            if (comparison.notComparableReason == null)
              RomNotice(
                l10n.ecuStudioRomCompareCounts(
                  comparison.differingByteCount,
                  comparison.comparedByteCount,
                ),
              ),
            if (state.listed.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.only(top: Spacing.md),
                child: Text(
                  l10n.ecuStudioRomCompareRangesHeading,
                  style: context.texts.titleSmall,
                ),
              ),
              if (state.listed.length < comparison.differingIntervals.length)
                RomNotice(
                  l10n.ecuStudioRomListFirstOf(
                    state.listed.length,
                    comparison.differingIntervals.length,
                  ),
                ),
              if (comparison.differingIntervalsTruncated)
                RomNotice(l10n.ecuStudioRomListCut),
              if (!state.definitionLoaded)
                RomNotice(l10n.ecuStudioRomCompareNoDefinition),
              for (final (index, difference) in state.listed.indexed)
                Padding(
                  key: _k('compare_range_$index'),
                  padding: const EdgeInsets.only(top: Spacing.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.ecuStudioRomByteRange(
                          romHex(difference.interval.start),
                          romHex(difference.interval.end),
                          difference.interval.length,
                        ),
                        style: context.texts.bodyMedium,
                      ),
                      if (state.definitionLoaded)
                        Text(
                          difference.tables.isEmpty
                              ? l10n.ecuStudioRomCompareNoTable
                              : l10n.ecuStudioRomCompareTables(
                                  difference.tables.join(', '),
                                ),
                          style: context.texts.bodySmall,
                        ),
                    ],
                  ),
                ),
            ],
          ],
          if (state.busy) RomBusy(l10n.ecuStudioRomWorking),
          RomActionButton(
            key: _k('compare'),
            label: l10n.ecuStudioRomCompare,
            icon: Icons.compare_arrows,
            onPressed: state.busy
                ? null
                : () => unawaited(
                    ref
                        .read(romStudioCompareProvider.notifier)
                        .pickAndCompare(),
                  ),
          ),
        ],
      ),
    );
  }
}
