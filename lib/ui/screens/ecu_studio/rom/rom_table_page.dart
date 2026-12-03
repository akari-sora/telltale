/// One table of the workspace: the grid with its axes, the selected cell and,
/// for an editable table, the edit field with undo and redo.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../ecu_studio/rom/definition/rom_definition.dart';
import '../../../../ecu_studio/rom/definition/rom_table.dart';
import '../../../../ecu_studio/rom/workspace/rom_workspace.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../../state/ecu_studio/ecu_studio_access.dart';
import '../../../../state/ecu_studio/rom_studio_workspace.dart';
import '../../../widgets/panel.dart';
import 'ecu_studio_rom_screen.dart';
import 'rom_studio_copy.dart';
import 'rom_studio_widgets.dart';

Key _k(String name) => Key('ecu_studio_rom_$name');

/// Rows and columns the grid builds at once. A table may hold 262,144 cells
/// (the definition module's maxTableCells); building every one of them at
/// once stalls the page or runs it out of memory, so the grid shows one
/// window of the table and the operator moves it.
const int romGridWindowRows = 32;
const int romGridWindowColumns = 32;

/// [start] moved onto a window boundary inside a table of [size].
int _windowStart(int start, int size, int window) {
  if (start <= 0 || size <= window) return 0;
  final last = (size - 1) ~/ window * window;
  final aligned = start ~/ window * window;
  return aligned > last ? last : aligned;
}

/// Shows the table named [table] of the open workspace.
class RomTablePage extends ConsumerStatefulWidget {
  const RomTablePage({required this.table, super.key});

  final String table;

  @override
  ConsumerState<RomTablePage> createState() => _RomTablePageState();
}

class _RomTablePageState extends ConsumerState<RomTablePage> {
  final TextEditingController _entry = TextEditingController();
  (int, int)? _selected;
  bool _advanced = false;
  bool _notANumber = false;
  int _rowStart = 0;
  int _columnStart = 0;

  @override
  void dispose() {
    _entry.dispose();
    super.dispose();
  }

  void _apply((int, int) cell) {
    final value = double.tryParse(_entry.text.trim().replaceAll(',', '.'));
    if (value == null) {
      setState(() => _notANumber = true);
      return;
    }
    setState(() => _notANumber = false);
    ref
        .read(romStudioWorkspaceProvider.notifier)
        .editCell(
          table: widget.table,
          row: cell.$1,
          column: cell.$2,
          value: value,
        );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Pushed above the route's own Settings switch, so it keeps one too.
    if (!ref.watch(ecuStudioAccessProvider)) return const RomStudioLockedPage();
    final workspace = ref.watch(romStudioWorkspaceProvider);
    final controller = ref.read(romStudioWorkspaceProvider.notifier);
    final entry = controller.table(widget.table);
    final view = controller.viewTable(widget.table);
    final decoded = view?.table;
    final access = entry?.access ?? view?.access;
    final changed = workspace.changedCellsOf(widget.table);
    var selected = _selected;
    if (selected != null &&
        (decoded == null ||
            selected.$1 >= decoded.sizeY ||
            selected.$2 >= decoded.sizeX)) {
      selected = null;
    }
    final editable =
        (access?.isEditable ?? false) && workspace.editBlocks.isEmpty;
    final feedback = romFeedbackText(l10n, workspace.feedback);
    final rowStart = decoded == null
        ? 0
        : _windowStart(_rowStart, decoded.sizeY, romGridWindowRows);
    final columnStart = decoded == null
        ? 0
        : _windowStart(_columnStart, decoded.sizeX, romGridWindowColumns);

    return Scaffold(
      appBar: AppBar(title: Text(widget.table)),
      body: SafeArea(
        bottom: false,
        child: ListView(
          key: _k('table_view'),
          padding: const EdgeInsets.fromLTRB(
            Spacing.lg,
            Spacing.md,
            Spacing.lg,
            Spacing.xxl,
          ),
          children: [
            if (access != null) ...[
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: RomTierPill(access.tier),
              ),
              if (!access.isEditable) RomReasonList(access.reasons),
            ],
            for (final (index, block) in workspace.editBlocks.indexed)
              RomNotice(
                key: _k('table_edit_block_$index'),
                romEditBlockText(l10n, block),
                tone: RomNoticeTone.bad,
              ),
            if (view != null)
              RomNotice(
                key: _k('view_status'),
                romTableViewStatusText(l10n, view.status),
                tone: view.status == TableViewStatus.ok
                    ? RomNoticeTone.info
                    : RomNoticeTone.bad,
              ),
            if (decoded != null) ...[
              _TableFacts(decoded),
              const SizedBox(height: Spacing.md),
              if (decoded.sizeY > romGridWindowRows ||
                  decoded.sizeX > romGridWindowColumns) ...[
                _GridWindow(
                  rowStart: rowStart,
                  rows: decoded.sizeY,
                  columnStart: columnStart,
                  columns: decoded.sizeX,
                  onRows: (start) => setState(() => _rowStart = start),
                  onColumns: (start) => setState(() => _columnStart = start),
                ),
                const SizedBox(height: Spacing.md),
              ],
              _Grid(
                table: decoded,
                rowStart: rowStart,
                columnStart: columnStart,
                changed: changed,
                selected: selected,
                onSelect: (cell) => setState(() {
                  _selected = cell;
                  _notANumber = false;
                }),
              ),
              const SizedBox(height: Spacing.md),
              if (selected == null)
                RomNotice(l10n.ecuStudioRomSelectCellHint)
              else
                _CellDetail(
                  table: decoded,
                  cell: selected,
                  advanced: _advanced,
                  onAdvanced: (value) => setState(() => _advanced = value),
                ),
              if (editable && selected != null) ...[
                const SizedBox(height: Spacing.md),
                TextField(
                  key: _k('edit_field'),
                  controller: _entry,
                  keyboardType: const TextInputType.numberWithOptions(
                    signed: true,
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.ecuStudioRomEditFieldLabel(
                      _units(l10n, decoded.definition),
                    ),
                    errorText: _notANumber
                        ? l10n.ecuStudioRomEditNotANumber
                        : null,
                  ),
                  onSubmitted: (_) => _apply(selected!),
                ),
                RomActionButton(
                  key: _k('edit_apply'),
                  label: l10n.ecuStudioRomEditApply,
                  icon: Icons.save_as_outlined,
                  primary: true,
                  onPressed: () => _apply(selected!),
                ),
              ],
            ],
            if (feedback != null)
              RomNotice(
                key: _k('edit_feedback'),
                feedback,
                tone: romFeedbackIsProblem(workspace.feedback)
                    ? RomNoticeTone.bad
                    : RomNoticeTone.good,
              ),
            if (access?.isEditable ?? false) const RomHistoryButtons(),
          ],
        ),
      ),
    );
  }
}

String _units(AppLocalizations l10n, TableDefinition table) {
  final units = table.scaling?.units?.trim();
  return units == null || units.isEmpty
      ? l10n.ecuStudioRomUnitNotStated
      : units;
}

String _cellText(AppLocalizations l10n, CellValue cell, TableDefinition table) {
  final value = cell.value;
  return value == null
      ? l10n.ecuStudioRomNoScaledValue
      : romFormatValue(value, table.scaling?.format);
}

class _TableFacts extends StatelessWidget {
  const _TableFacts(this.table);

  final DecodedTable table;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final x = table.xAxis;
    final y = table.yAxis;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RomNotice(
          key: _k('table_size'),
          l10n.ecuStudioRomTableSize(table.sizeX, table.sizeY),
        ),
        RomNotice(l10n.ecuStudioRomTableUnits(_units(l10n, table.definition))),
        if (x != null)
          RomNotice(
            l10n.ecuStudioRomAxisColumns(
              x.definition.name,
              _units(l10n, x.definition),
            ),
          ),
        if (y != null)
          RomNotice(
            l10n.ecuStudioRomAxisRows(
              y.definition.name,
              _units(l10n, y.definition),
            ),
          ),
      ],
    );
  }
}

/// Where the grid's window is in the table, and the buttons that move it.
class _GridWindow extends StatelessWidget {
  const _GridWindow({
    required this.rowStart,
    required this.rows,
    required this.columnStart,
    required this.columns,
    required this.onRows,
    required this.onColumns,
  });

  final int rowStart;
  final int rows;
  final int columnStart;
  final int columns;
  final ValueChanged<int> onRows;
  final ValueChanged<int> onColumns;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = OutlinedButton.styleFrom(minimumSize: const Size(48, 48));
    final rowEnd = rowStart + romGridWindowRows > rows
        ? rows
        : rowStart + romGridWindowRows;
    final columnEnd = columnStart + romGridWindowColumns > columns
        ? columns
        : columnStart + romGridWindowColumns;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RomNotice(
          key: _k('grid_window'),
          // Counted from one on screen, like the rows and columns.
          l10n.ecuStudioRomGridWindow(
            rowStart + 1,
            rowEnd,
            rows,
            columnStart + 1,
            columnEnd,
            columns,
          ),
        ),
        const SizedBox(height: Spacing.sm),
        Wrap(
          spacing: Spacing.sm,
          runSpacing: Spacing.sm,
          children: [
            if (rows > romGridWindowRows) ...[
              OutlinedButton.icon(
                key: _k('grid_previous_rows'),
                style: style,
                onPressed: rowStart > 0
                    ? () => onRows(rowStart - romGridWindowRows)
                    : null,
                icon: const Icon(Icons.keyboard_arrow_up),
                label: Text(l10n.ecuStudioRomGridPreviousRows),
              ),
              OutlinedButton.icon(
                key: _k('grid_next_rows'),
                style: style,
                onPressed: rowEnd < rows
                    ? () => onRows(rowStart + romGridWindowRows)
                    : null,
                icon: const Icon(Icons.keyboard_arrow_down),
                label: Text(l10n.ecuStudioRomGridNextRows),
              ),
            ],
            if (columns > romGridWindowColumns) ...[
              OutlinedButton.icon(
                key: _k('grid_previous_columns'),
                style: style,
                onPressed: columnStart > 0
                    ? () => onColumns(columnStart - romGridWindowColumns)
                    : null,
                icon: const Icon(Icons.keyboard_arrow_left),
                label: Text(l10n.ecuStudioRomGridPreviousColumns),
              ),
              OutlinedButton.icon(
                key: _k('grid_next_columns'),
                style: style,
                onPressed: columnEnd < columns
                    ? () => onColumns(columnStart + romGridWindowColumns)
                    : null,
                icon: const Icon(Icons.keyboard_arrow_right),
                label: Text(l10n.ecuStudioRomGridNextColumns),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// Rows are the Y index and columns the X index, as the definition orders
/// the cells (`y * sizeX + x`). Scrolls sideways; the page scrolls down.
/// Builds only the window that starts at [rowStart] and [columnStart].
class _Grid extends StatelessWidget {
  const _Grid({
    required this.table,
    required this.rowStart,
    required this.columnStart,
    required this.changed,
    required this.selected,
    required this.onSelect,
  });

  final DecodedTable table;
  final int rowStart;
  final int columnStart;
  final Set<(int, int)> changed;
  final (int, int)? selected;
  final ValueChanged<(int, int)> onSelect;

  String _axisText(AppLocalizations l10n, DecodedAxis axis, int index) {
    if (axis.definition.isStatic) {
      return index < axis.labels.length ? axis.labels[index] : '';
    }
    if (index >= axis.values.length) return '';
    return _cellText(l10n, axis.values[index], axis.definition);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final x = table.xAxis;
    final y = table.yAxis;
    final headerStyle = context.texts.labelMedium?.copyWith(
      color: palette.textTertiary,
    );

    Widget header(String text) => ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.all(Spacing.sm),
        child: Center(child: Text(text, style: headerStyle)),
      ),
    );
    final rowEnd = rowStart + romGridWindowRows > table.sizeY
        ? table.sizeY
        : rowStart + romGridWindowRows;
    final columnEnd = columnStart + romGridWindowColumns > table.sizeX
        ? table.sizeX
        : columnStart + romGridWindowColumns;

    return SingleChildScrollView(
      key: _k('grid'),
      scrollDirection: Axis.horizontal,
      child: Table(
        defaultColumnWidth: const IntrinsicColumnWidth(),
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        border: TableBorder.all(color: palette.hairline),
        children: [
          if (x != null)
            TableRow(
              children: [
                if (y != null) header(''),
                for (var column = columnStart; column < columnEnd; column++)
                  header(_axisText(l10n, x, column)),
              ],
            ),
          for (var row = rowStart; row < rowEnd; row++)
            TableRow(
              children: [
                if (y != null) header(_axisText(l10n, y, row)),
                for (var column = columnStart; column < columnEnd; column++)
                  _Cell(
                    key: _k('cell_${row}_$column'),
                    text: _cellText(
                      l10n,
                      table.cellAt(column, row),
                      table.definition,
                    ),
                    row: row,
                    column: column,
                    changed: changed.contains((row, column)),
                    selected: selected == (row, column),
                    onTap: () => onSelect((row, column)),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.text,
    required this.row,
    required this.column,
    required this.changed,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String text;
  final int row;
  final int column;
  final bool changed;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    // Rows and columns are counted from one on screen.
    final label = changed
        ? l10n.ecuStudioRomCellLabelChanged(row + 1, column + 1)
        : l10n.ecuStudioRomCellLabel(row + 1, column + 1);
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: label,
      value: text,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minWidth: 56, minHeight: 48),
          color: selected ? palette.surfaceHigh : null,
          padding: const EdgeInsets.symmetric(
            horizontal: Spacing.sm,
            vertical: Spacing.xs,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (changed) ...[
                // The mark is a shape and a heavier weight, not only a colour.
                Icon(Icons.edit, size: 12, color: palette.warning),
                const SizedBox(width: Spacing.xs),
              ],
              Text(
                text,
                style: context.texts.bodyMedium?.copyWith(
                  color: palette.textPrimary,
                  fontFamily: AppTypography.mono,
                  fontWeight: changed ? FontWeight.w700 : null,
                  decoration: selected ? TextDecoration.underline : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CellDetail extends ConsumerWidget {
  const _CellDetail({
    required this.table,
    required this.cell,
    required this.advanced,
    required this.onAdvanced,
  });

  final DecodedTable table;
  final (int, int) cell;
  final bool advanced;
  final ValueChanged<bool> onAdvanced;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final (row, column) = cell;
    final definition = table.definition;
    final value = table.cellAt(column, row);
    final scaled = value.value;
    final units = _units(l10n, definition);
    final address = definition.storageAddress;
    final type = definition.storageType;
    final offset = address == null || type == null
        ? null
        : address + (row * table.sizeX + column) * type.byteSize;
    final original = offset == null || type == null
        ? null
        : ref
              .read(romStudioWorkspaceProvider.notifier)
              .originalBytes(offset, type.byteSize);
    return Panel(
      key: _k('cell_detail'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.ecuStudioRomSelectedCell(row + 1, column + 1),
            style: context.texts.titleSmall,
          ),
          RomNotice(
            key: _k('cell_scaled'),
            scaled == null
                ? l10n.ecuStudioRomScaledValueUnavailable
                : l10n.ecuStudioRomScaledValue(
                    '${romFormatValue(scaled, definition.scaling?.format)} '
                    '$units',
                  ),
          ),
          RomNotice(
            key: _k('cell_raw'),
            l10n.ecuStudioRomRawValue(romFormatRaw(value.raw)),
          ),
          SwitchListTile(
            key: _k('advanced'),
            contentPadding: EdgeInsets.zero,
            value: advanced,
            onChanged: onAdvanced,
            title: Text(l10n.ecuStudioRomAdvancedToggle),
          ),
          if (advanced && offset != null) ...[
            RomNotice(
              key: _k('cell_address'),
              l10n.ecuStudioRomCellAddress(romHex(offset)),
            ),
            if (original != null)
              RomNotice(
                key: _k('cell_bytes'),
                l10n.ecuStudioRomCellOriginalBytes(romHexBytes(original)),
              ),
          ],
        ],
      ),
    );
  }
}
