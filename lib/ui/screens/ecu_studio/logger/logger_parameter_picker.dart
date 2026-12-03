library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../ecu_studio/ssm/logger_definition.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../../state/ecu_studio/logger_definition_controller.dart';
import '../../../../state/ecu_studio/logger_ecu_controller.dart';
import '../../../../state/ecu_studio/logger_selection_controller.dart';
import '../../../adaptive/adaptive_modal.dart';

Future<void> showLoggerParameterPicker(BuildContext context) =>
    showAdaptiveModal<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => const LoggerParameterPicker(),
    );

Future<void> showLoggerUnavailableList(
  BuildContext context, {
  required String reasonText,
  required List<String> ids,
}) => showAdaptiveModal<void>(
  context: context,
  isScrollControlled: true,
  builder: (context) => LoggerUnavailableList(reasonText: reasonText, ids: ids),
);

/// One scrolling list: the header, the entries and the close button scroll
/// together, so a tall header at a large text size never squeezes the list
/// out of the sheet.
class _ListFrame extends StatelessWidget {
  const _ListFrame({
    required this.header,
    required this.itemCount,
    required this.itemBuilder,
    this.empty,
  });

  final List<Widget> header;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  /// Shown instead of the entries when [itemCount] is zero.
  final Widget? empty;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final lead = [...header, const SizedBox(height: Spacing.sm)];
    final body = itemCount == 0 && empty != null ? 1 : itemCount;
    final close = Padding(
      padding: const EdgeInsets.only(top: Spacing.sm),
      child: OutlinedButton(
        key: const Key('ecu_studio_logger_list_close'),
        onPressed: () => Navigator.of(context).pop(),
        child: Text(l10n.ecuStudioLoggerListClose),
      ),
    );
    return ListView.builder(
      shrinkWrap: true,
      padding: const EdgeInsets.all(Spacing.lg),
      itemCount: lead.length + body + 1,
      itemBuilder: (context, index) {
        if (index < lead.length) return lead[index];
        final item = index - lead.length;
        if (item < body) {
          return itemCount == 0 ? empty! : itemBuilder(context, item);
        }
        return close;
      },
    );
  }
}

/// Search and multi-select over the entries the connected ECU supports.
class LoggerParameterPicker extends ConsumerStatefulWidget {
  const LoggerParameterPicker({super.key});

  @override
  ConsumerState<LoggerParameterPicker> createState() =>
      _LoggerParameterPickerState();
}

class _LoggerParameterPickerState extends ConsumerState<LoggerParameterPicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final available = ref.watch(
      ecuStudioLoggerEcuProvider.select((s) => s.available),
    );
    final selection = ref.watch(ecuStudioLoggerSelectionProvider);
    final needle = _query.trim().toLowerCase();
    final matches = needle.isEmpty
        ? available
        : [
            for (final p in available)
              if (p.name.toLowerCase().contains(needle) ||
                  p.id.toLowerCase().contains(needle))
                p,
          ];
    final selected = selection.ids.toSet();
    return _ListFrame(
      header: [
        TextField(
          key: const Key('ecu_studio_logger_picker_search'),
          decoration: InputDecoration(
            labelText: l10n.ecuStudioLoggerSelectionSearch,
            prefixIcon: const Icon(Icons.search),
          ),
          onChanged: (value) => setState(() => _query = value),
        ),
        const SizedBox(height: Spacing.sm),
        Text(
          l10n.ecuStudioLoggerSelectionCount(
            selection.ids.length,
            selection.cap,
          ),
          key: const Key('ecu_studio_logger_picker_count'),
        ),
        if (selection.isFull) ...[
          const SizedBox(height: Spacing.xs),
          Text(
            l10n.ecuStudioLoggerSelectionCapReached(selection.cap),
            key: const Key('ecu_studio_logger_picker_cap'),
            style: TextStyle(color: palette.warning),
          ),
        ],
      ],
      empty: Padding(
        padding: const EdgeInsets.symmetric(vertical: Spacing.lg),
        child: Text(l10n.ecuStudioLoggerSelectionNoMatch),
      ),
      itemCount: matches.length,
      itemBuilder: (context, index) {
        final SsmResolvedParameter parameter = matches[index];
        final isSelected = selected.contains(parameter.id);
        return CheckboxListTile(
          key: Key('ecu_studio_logger_pick_${parameter.id}'),
          contentPadding: EdgeInsets.zero,
          value: isSelected,
          // At the cap an unselected entry cannot be added; a selected one
          // can always be removed.
          enabled: isSelected || !selection.isFull,
          title: Text('${parameter.name} (${parameter.units})'),
          subtitle: Text(parameter.id),
          onChanged: (_) => ref
              .read(ecuStudioLoggerSelectionProvider.notifier)
              .toggle(parameter.id),
        );
      },
    );
  }
}

/// The entries that share one reason for being unavailable.
class LoggerUnavailableList extends ConsumerWidget {
  const LoggerUnavailableList({
    required this.reasonText,
    required this.ids,
    super.key,
  });

  final String reasonText;
  final List<String> ids;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final definition = ref.watch(
      ecuStudioLoggerDefinitionProvider.select((s) => s.loaded?.definition),
    );
    return _ListFrame(
      header: [Text(reasonText, style: context.texts.titleSmall)],
      itemCount: ids.length,
      itemBuilder: (context, index) {
        final id = ids[index];
        final name = definition?.entry(id)?.name ?? '';
        return ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(name.isEmpty ? id : name),
          subtitle: name.isEmpty ? null : Text(id),
        );
      },
    );
  }
}
