import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/zylvani_tokens.dart';
import 'copy_field_tooltip.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../feedback/app_help_content.dart';
import '../feedback/app_help_tip.dart';
import '../layout/side_split_geometry.dart';
import '../layout/zylvani_layout.dart';
import '../typography/app_text.dart';
import 'copy_icon_button.dart';
import '../overlays/app_tooltip.dart';

@Deprecated('Use AppKeyValueList instead; will be removed in v1.0.0.')
class KeyValueTable extends StatelessWidget {
  const KeyValueTable({
    super.key,
    required this.entries,
    this.dense = true,
    this.copyable = true,
    this.copyableKeys,
    this.copyTexts,
    this.tooltips,
    this.helps,
    this.onValueTap,
    this.maxValueLines,
    this.monospaceValues = false,
    this.responsive = false,
    this.responsiveInset = 0,
    this.labelWidth,
    this.stacked,
    this.copyOnHover = false,
  });

  final Map<String, String> entries;
  final bool dense;
  final bool monospaceValues;

  /// When [copyableKeys] is null, every row is copyable iff [copyable] is true.
  /// When set, only listed keys show a copy control (empty set = none).
  final bool copyable;
  final Set<String>? copyableKeys;

  /// Optional override for clipboard text (e.g. ISO timestamp while UI shows relative).
  final Map<String, String>? copyTexts;

  /// Optional tooltip per key (e.g. absolute time on a relative display value).
  final Map<String, String>? tooltips;

  /// Optional info-icon copy per display key.
  final Map<String, AppHelpContent>? helps;

  /// Optional tap handlers keyed by the display key (e.g. Trace / Replay).
  final Map<String, VoidCallback>? onValueTap;

  /// When set, values stop at this many lines and ellipsize. A truncated
  /// value keeps the full string in a tooltip unless [tooltips] already
  /// explains that row.
  final int? maxValueLines;

  /// When true, label width / stacking follow the table's own width via
  /// [SideSplitGeometry.detailBand] (96 ≥480, 80 at 360–479, stacked <360).
  final bool responsive;

  /// Width the host pane adds around this table (its padding), so the
  /// [responsive] band follows the pane's width rather than the table's.
  final double responsiveInset;

  /// Fixed label column width. Overrides [responsive] when set.
  final double? labelWidth;

  /// Force stacked labels over values. Overrides [responsive] when set.
  final bool? stacked;

  /// When true, the copy control appears only while the row is hovered or
  /// focused (attribute tables). Default keeps the control always visible.
  final bool copyOnHover;

  /// Info icon slot: 4px leading padding plus the 20px glyph.
  static const double _helpSlot = 24;

  /// Longest key may use this share of the row. The rest stays with the value.
  static const double _maxKeyFraction = 0.42;

  /// Detail-pane label widths from the Trace view split SPEC.
  static const double _label96 = 96;
  static const double _label80 = 80;

  bool _showCopy(String key) {
    if (copyableKeys != null) return copyableKeys!.contains(key);
    return copyable;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;
    final phoneStack = context.zylvaniLayout.preferPhoneLayout;

    if (entries.isEmpty) {
      return AppText.labelSm('No data', color: colors.fgSubtle);
    }

    final items = entries.entries.toList();
    final keyStyle = typography.labelSm.copyWith(color: colors.fgMuted);

    return LayoutBuilder(
      builder: (context, constraints) {
        final double? keyWidth;
        final bool stackRows;

        if (stacked != null || labelWidth != null) {
          stackRows = stacked ?? false;
          keyWidth = stackRows ? 0.0 : (labelWidth ?? 0.0);
        } else if (responsive) {
          final band = SideSplitGeometry.detailBand(
            constraints.maxWidth + responsiveInset,
          );
          switch (band) {
            case DetailLabelBand.label96:
              stackRows = false;
              keyWidth = _label96;
            case DetailLabelBand.label80:
              stackRows = false;
              keyWidth = _label80;
            case DetailLabelBand.stacked:
              stackRows = true;
              keyWidth = 0.0;
          }
        } else {
          final column = phoneStack
              ? null
              : _keyColumnWidth(
                  context: context,
                  style: keyStyle,
                  maxWidth: constraints.maxWidth,
                  gap: spacing.s3,
                  padding: spacing.s3,
                );
          // A label that can't fit the key column goes above its value rather
          // than being cut ("Resolved in", "Last login", QA N8).
          keyWidth = column ?? 0.0;
          stackRows = phoneStack || column == null;
        }

        return Container(
          decoration: BoxDecoration(
            border: Border.all(color: colors.border),
            borderRadius: context.zylvaniRadii.mdAll,
          ),
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++)
                _KeyValueRow(
                  entry: items[i],
                  keyStyle: keyStyle,
                  keyWidth: keyWidth,
                  stack: stackRows,
                  showDivider: i < items.length - 1,
                  dense: dense,
                  responsive: responsive,
                  copyOnHover: copyOnHover,
                  showCopy: _showCopy(items[i].key),
                  copyText: copyTexts?[items[i].key],
                  help: helps?[items[i].key],
                  tooltip: tooltips?[items[i].key],
                  onValueTap: onValueTap?[items[i].key],
                  maxValueLines: maxValueLines,
                  monospaceValues: monospaceValues,
                ),
            ],
          ),
        );
      },
    );
  }

  /// Width of the shared key column: the longest label, capped so values
  /// keep most of a narrow rail.
  /// Null when the longest label is wider than the cap.
  double? _keyColumnWidth({
    required BuildContext context,
    required TextStyle style,
    required double maxWidth,
    required double gap,
    required double padding,
  }) {
    final direction = Directionality.of(context);
    final resolved = DefaultTextStyle.of(context).style.merge(style);
    final scaler = MediaQuery.textScalerOf(context);
    var longest = 0.0;
    for (final key in entries.keys) {
      final painter = TextPainter(
        // The same style Text resolves (DefaultTextStyle merged in), or the
        // web build measured a different font and cut "Resolved in" (N8).
        text: TextSpan(text: key, style: resolved),
        textDirection: direction,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      var width = painter.width;
      painter.dispose();
      if (helps?[key] != null) width += _helpSlot;
      if (width > longest) longest = width;
    }

    // Slack so the longest label is not ellipsized by rounding or by web
    // font metrics differing slightly from the painter's.
    final measured = longest.ceilToDouble() + 8;
    if (!maxWidth.isFinite) return measured;

    final inner = math.max(0.0, maxWidth - padding * 2);
    final cap = math.max(48.0, (inner - gap) * _maxKeyFraction);
    return measured <= cap ? measured : null;
  }
}

class _KeyValueRow extends StatefulWidget {
  const _KeyValueRow({
    required this.entry,
    required this.keyStyle,
    required this.keyWidth,
    required this.stack,
    required this.showDivider,
    required this.dense,
    required this.responsive,
    required this.copyOnHover,
    required this.showCopy,
    required this.copyText,
    required this.help,
    required this.tooltip,
    required this.onValueTap,
    required this.maxValueLines,
    required this.monospaceValues,
  });

  final MapEntry<String, String> entry;
  final TextStyle keyStyle;
  final double keyWidth;
  final bool stack;
  final bool showDivider;
  final bool dense;
  final bool responsive;
  final bool copyOnHover;
  final bool showCopy;
  final String? copyText;
  final AppHelpContent? help;
  final String? tooltip;
  final VoidCallback? onValueTap;
  final int? maxValueLines;
  final bool monospaceValues;

  @override
  State<_KeyValueRow> createState() => _KeyValueRowState();
}

class _KeyValueRowState extends State<_KeyValueRow> {
  bool _hovered = false;
  bool _focused = false;

  bool get _copyVisible =>
      widget.showCopy && (!widget.copyOnHover || _hovered || _focused);

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;
    final entry = widget.entry;

    final copy = !widget.showCopy
        ? null
        : Opacity(
            opacity: _copyVisible ? 1 : 0,
            child: IgnorePointer(
              ignoring: !_copyVisible,
              child: CopyIconButton(
                text: widget.copyText ?? entry.value,
                tooltip: copyFieldTooltip(entry.key),
              ),
            ),
          );
    final help = widget.help;

    // Never cut a label: if metrics still differ, it wraps to a second line.
    final keyLabel = Text(
      widget.monospaceValues ? entry.key.replaceAll('.', '.\u200b') : entry.key,
      semanticsLabel: widget.monospaceValues ? entry.key : null,
      style: widget.keyStyle,
      softWrap: true,
    );

    final row = Container(
      width: double.infinity,
      constraints: widget.responsive
          ? const BoxConstraints(minHeight: ZylvaniDataViz.waterfallRow)
          : null,
      padding: EdgeInsets.symmetric(
        horizontal: spacing.s3,
        vertical: widget.dense ? spacing.s2 : spacing.s3,
      ),
      decoration: BoxDecoration(
        color: widget.copyOnHover && (_hovered || _focused)
            ? colors.stateHover
            : null,
        border: widget.showDivider
            ? Border(bottom: BorderSide(color: colors.border))
            : null,
      ),
      child: widget.stack
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: keyLabel),
                    if (help != null) AppHelpTip.fromContent(help),
                    ?copy,
                  ],
                ),
                SizedBox(height: spacing.s1),
                _valueText(context, typography),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(
                  width: widget.keyWidth,
                  child: Row(
                    children: [
                      Flexible(child: keyLabel),
                      if (help != null) AppHelpTip.fromContent(help),
                    ],
                  ),
                ),
                SizedBox(width: spacing.s3),
                Expanded(child: _valueText(context, typography)),
                ?copy,
              ],
            ),
    );

    Widget child = row;
    if (widget.copyOnHover && widget.showCopy) {
      child = MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: Focus(
          onFocusChange: (v) => setState(() => _focused = v),
          child: KeyboardFocusRing(
            radius: context.zylvaniRadii.smAll,
            child: child,
          ),
        ),
      );
    }
    return child;
  }

  Widget _valueText(BuildContext context, ZylvaniTypography typography) {
    final tip = widget.tooltip;
    final onTap = widget.onValueTap;
    final value = widget.entry.value;
    final style = widget.monospaceValues
        ? typography.monoSm
        : _valueStyle(typography, value);
    final lines = widget.maxValueLines;
    final Widget text;
    if (onTap != null) {
      text = MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: onTap,
          child: Text(
            value,
            maxLines: lines,
            overflow: lines == null ? null : TextOverflow.ellipsis,
            style: style.copyWith(
              color: context.zylvaniColors.accent,
              decoration: TextDecoration.underline,
              decorationColor: context.zylvaniColors.accent,
            ),
          ),
        ),
      );
    } else if (lines != null) {
      text = Text(
        value,
        maxLines: lines,
        overflow: TextOverflow.ellipsis,
        style: style,
      );
    } else {
      text = SelectableText(value, style: style);
    }
    final tooltip = (tip != null && tip.isNotEmpty)
        ? tip
        : (lines != null && value.length > 24)
        ? value
        : null;
    if (tooltip == null) return text;
    return AppTooltip(message: tooltip, child: text);
  }

  /// Identifiers and URLs are monospaced so a long token wraps in even runs.
  /// Short labels stay in the body face.
  TextStyle _valueStyle(ZylvaniTypography typography, String value) {
    final opaque = value.length >= 16 && !value.contains(RegExp(r'\s'));
    return opaque ? typography.mono : typography.body;
  }
}
