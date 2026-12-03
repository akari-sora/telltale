/// Small widgets and formatters shared by the ROM workspace screens.
library;

import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../ecu_studio/rom/workspace/rom_workspace.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../widgets/panel.dart';
import 'rom_studio_copy.dart';

/// `0x` plus upper-case hexadecimal digits.
String romHex(int value) => '0x${value.toRadixString(16).toUpperCase()}';

/// Bytes as two-digit upper-case hexadecimal pairs separated by spaces.
String romHexBytes(Uint8List bytes) => [
  for (final byte in bytes)
    byte.toRadixString(16).toUpperCase().padLeft(2, '0'),
].join(' ');

/// First twelve and last six digits of a SHA-256, enough to tell files apart
/// on a narrow screen. The full value is available through the copy button.
String romShortHash(String sha256) => sha256.length <= 20
    ? sha256
    : '${sha256.substring(0, 12)}...${sha256.substring(sha256.length - 6)}';

final RegExp _printfFormat = RegExp(r'^%[0-9]*(?:\.([0-9]+))?([dfF])$');
final RegExp _patternFormat = RegExp(r'^[#0,]+(?:\.([0#]+))?$');

/// Most decimal places shown, whatever a definition's `format` asks for.
const int _maxDecimals = 10;

/// Decimal places a definition's `format` asks for, at most [_maxDecimals],
/// or null when it states none this app understands.
int? romFormatDecimals(String? format) {
  if (format == null) return null;
  final text = format.trim();
  final printf = _printfFormat.firstMatch(text);
  if (printf != null) {
    if (printf.group(2) == 'd') return 0;
    final digits = printf.group(1);
    if (digits == null) return null;
    return _boundedDecimals(digits);
  }
  final pattern = _patternFormat.firstMatch(text);
  if (pattern != null) {
    final count = pattern.group(1)?.length ?? 0;
    return count > _maxDecimals ? _maxDecimals : count;
  }
  return null;
}

/// [digits] as a number of decimal places, at most [_maxDecimals]. Bounded
/// before it is parsed: an accepted definition may state any number of
/// digits, and one too long for an int would throw while a table is built.
int _boundedDecimals(String digits) {
  final significant = digits.replaceFirst(RegExp('^0+'), '');
  if (significant.length > 2) return _maxDecimals;
  final count = significant.isEmpty ? 0 : int.parse(significant);
  return count > _maxDecimals ? _maxDecimals : count;
}

/// A scaled value as the definition's `format` asks, or with up to four
/// decimals and no trailing zeros when it asks for nothing.
String romFormatValue(double value, String? format) {
  final decimals = romFormatDecimals(format);
  if (decimals != null) return value.toStringAsFixed(decimals);
  var text = value.toStringAsFixed(4);
  if (text.contains('.')) {
    text = text.replaceFirst(RegExp(r'0+$'), '');
    if (text.endsWith('.')) text = text.substring(0, text.length - 1);
  }
  return text == '-0' ? '0' : text;
}

/// A stored raw value: integers without a decimal point.
String romFormatRaw(num raw) =>
    raw is int || raw == raw.roundToDouble() && raw.abs() < 1e15
    ? raw.toInt().toString()
    : raw.toString();

enum RomNoticeTone { info, good, warn, bad }

/// A sentence with an icon in front. The icon and the words carry the
/// meaning; the colour only repeats it.
class RomNotice extends StatelessWidget {
  const RomNotice(this.text, {this.tone = RomNoticeTone.info, super.key});

  final String text;
  final RomNoticeTone tone;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final (icon, colour) = switch (tone) {
      RomNoticeTone.info => (Icons.info_outline, palette.textSecondary),
      RomNoticeTone.good => (Icons.check_circle_outline, palette.success),
      RomNoticeTone.warn => (Icons.warning_amber_rounded, palette.warning),
      RomNoticeTone.bad => (Icons.error_outline, palette.danger),
    };
    return Padding(
      padding: const EdgeInsets.only(top: Spacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(child: Icon(icon, size: 18, color: colour)),
          const SizedBox(width: Spacing.sm),
          Expanded(
            child: Text(
              text,
              style: context.texts.bodySmall?.copyWith(
                color: palette.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A label above its value; stacked so neither can overflow sideways.
class RomField extends StatelessWidget {
  const RomField({
    required this.label,
    required this.value,
    this.mono = false,
    this.trailing,
    super.key,
  });

  final String label;
  final String value;
  final bool mono;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.only(top: Spacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: context.texts.labelSmall?.copyWith(
                    color: palette.textTertiary,
                  ),
                ),
                Text(
                  value,
                  style: context.texts.bodyMedium?.copyWith(
                    color: palette.textPrimary,
                    fontFamily: mono ? AppTypography.mono : null,
                  ),
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// A full-width button whose label wraps instead of overflowing.
class RomActionButton extends StatelessWidget {
  const RomActionButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.primary = false,
    super.key,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final style = ButtonStyle(
      minimumSize: WidgetStateProperty.all(const Size(48, 48)),
    );
    final text = Text(label, textAlign: TextAlign.center);
    return Padding(
      padding: const EdgeInsets.only(top: Spacing.sm),
      child: SizedBox(
        width: double.infinity,
        child: primary
            ? FilledButton.icon(
                onPressed: onPressed,
                style: style,
                icon: Icon(icon, size: 18),
                label: text,
              )
            : OutlinedButton.icon(
                onPressed: onPressed,
                style: style,
                icon: Icon(icon, size: 18),
                label: text,
              ),
      ),
    );
  }
}

/// Access tier as an icon and words.
class RomTierPill extends StatelessWidget {
  const RomTierPill(this.tier, {super.key});

  final TableAccessTier tier;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (icon, tone) = switch (tier) {
      TableAccessTier.editable => (Icons.edit_outlined, StatusTone.good),
      TableAccessTier.viewOnly => (Icons.visibility_outlined, StatusTone.warn),
      TableAccessTier.unavailable => (Icons.block_outlined, StatusTone.neutral),
    };
    return StatusPill(
      label: romTableTierText(l10n, tier),
      icon: icon,
      tone: tone,
      dense: true,
    );
  }
}

/// Every reason of a table's tier, one sentence each.
class RomReasonList extends StatelessWidget {
  const RomReasonList(this.reasons, {super.key});

  final List<TableAccessReason> reasons;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final reason in reasons)
          Padding(
            padding: const EdgeInsets.only(top: Spacing.xs),
            child: Text(
              romTableAccessReasonText(l10n, reason),
              style: context.texts.bodySmall?.copyWith(
                color: palette.textSecondary,
              ),
            ),
          ),
      ],
    );
  }
}

/// Stands in for a page the ROM workspace pushed while ECU Studio is
/// switched off in Settings, until the workspace closes it.
class RomStudioLockedPage extends StatelessWidget {
  const RomStudioLockedPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.ecuStudioAccessTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Spacing.lg),
          children: [
            Panel(
              key: const Key('ecu_studio_rom_locked'),
              child: Text(l10n.ecuStudioAccessDisabled),
            ),
          ],
        ),
      ),
    );
  }
}

/// A progress indicator with a spoken label.
class RomBusy extends StatelessWidget {
  const RomBusy(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Spacing.md),
    child: Semantics(label: label, child: const LinearProgressIndicator()),
  );
}
