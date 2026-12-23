import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/zylvani_tokens.dart';
import '../../theme/tokens/breakpoints.dart';
import '../../theme/tokens/measure.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../inputs/app_radio.dart';
import '../layout/zylvani_layout.dart';
import 'form_models.dart';

/// Radio cards for monitor type / routing: title, caption, optional trailing
/// hint or control on a third line below the caption (left-aligned).
///
/// Selected cards use [ZylvaniColors.borderStrong] and a filled [AppRadio].
/// Desktop lays out [columns] (default 3 for type cards); below
/// [ZylvaniBreakpoints.navigationPhoneMax] always one column. Multi-column
/// desktop rows use equal height within each row (tallest card’s height).
/// Compose [AppRadio] inside [RadioGroup] — no Material ripples.
class FormRadioCardGroup extends StatelessWidget {
  const FormRadioCardGroup({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.columns = 3,
    this.trailingBuilder,
    this.disabledIds = const <String>{},
    this.disabledTooltips = const <String, String>{},
    this.enabled = true,
    this.forcedStates,
    this.forcedOptionId,
    this.expandHeight = false,
  });

  final List<FormRadioCardOption> options;

  /// Selected option [FormRadioCardOption.id], or null when empty.
  final String? value;

  final ValueChanged<String>? onChanged;

  /// Desktop cross-axis count (type cards use 3; routing often 1).
  final int columns;

  /// Optional inline control for a card (e.g. escalation policy select).
  final Widget? Function(FormRadioCardOption option)? trailingBuilder;

  /// Option ids that cannot be selected.
  final Set<String> disabledIds;

  /// Tooltip per disabled id (falls back to a generic message).
  final Map<String, String> disabledTooltips;

  final bool enabled;

  /// Catalogue-only: hover, focused, disabled, selected on [forcedOptionId]
  /// (or the selected card when that id is null).
  final Set<WidgetState>? forcedStates;

  /// Which card receives [forcedStates] in catalogue demos.
  final String? forcedOptionId;

  /// When true, each card stretches to the group's max height (bounded parent).
  final bool expandHeight;

  @override
  Widget build(BuildContext context) {
    final phone =
        MediaQuery.sizeOf(context).width <
        ZylvaniBreakpoints.navigationPhoneMax;
    final cols = phone ? 1 : columns.clamp(1, 6);
    final gap = ZylvaniSpace.sm;

    return RadioGroup<String>(
      groupValue: value,
      onChanged: (next) {
        if (next == null || onChanged == null) return;
        if (!_canSelect(next)) return;
        onChanged!(next);
      },
      child: cols > 1 ? _buildMultiColumn(cols, gap) : _buildSingleColumn(gap),
    );
  }

  Widget _buildMultiColumn(int cols, double gap) {
    final rows = <List<FormRadioCardOption>>[];
    for (var i = 0; i < options.length; i += cols) {
      final end = i + cols;
      rows.add(
        options.sublist(i, end > options.length ? options.length : end),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var r = 0; r < rows.length; r++) ...[
          if (r > 0) SizedBox(height: gap),
          _RadioCardRow(
            gap: gap,
            children: [
              for (final option in rows[r])
                _buildCard(option, expandHeight: true),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildSingleColumn(double gap) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final option in options)
              SizedBox(
                width: width,
                height: expandHeight && constraints.hasBoundedHeight
                    ? constraints.maxHeight
                    : null,
                child: _buildCard(
                  option,
                  expandHeight: expandHeight,
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildCard(FormRadioCardOption option, {required bool expandHeight}) {
    return _RadioCard(
      option: option,
      selected: value == option.id,
      enabled: _canSelect(option.id),
      disabledTooltip: _tooltipFor(option.id),
      forcedStates: _forcedFor(option.id),
      trailing: _trailingFor(option),
      expandHeight: expandHeight,
      onSelect: onChanged == null
          ? null
          : () {
              if (!_canSelect(option.id)) return;
              onChanged!(option.id);
            },
    );
  }

  bool _canSelect(String id) {
    if (!enabled) return false;
    if (disabledIds.contains(id)) return false;
    final forced = forcedStates ?? const <WidgetState>{};
    if (forced.contains(WidgetState.disabled) &&
        (forcedOptionId == null || forcedOptionId == id)) {
      return false;
    }
    return true;
  }

  String? _tooltipFor(String id) {
    if (!disabledIds.contains(id) && enabled) {
      final forced = forcedStates ?? const <WidgetState>{};
      if (forced.contains(WidgetState.disabled) &&
          (forcedOptionId == null || forcedOptionId == id)) {
        return disabledTooltips[id] ?? 'Unavailable';
      }
      return null;
    }
    return disabledTooltips[id] ?? 'Unavailable';
  }

  Set<WidgetState>? _forcedFor(String id) {
    final forced = forcedStates;
    if (forced == null || forced.isEmpty) return null;
    final target = forcedOptionId ?? value ?? options.firstOrNull?.id;
    if (target != id) return null;
    return forced;
  }

  Widget? _trailingFor(FormRadioCardOption option) {
    final built = trailingBuilder?.call(option);
    if (built != null) return built;
    final hint = option.trailingHint;
    if (hint == null || hint.isEmpty) return null;
    // Fixture / catalogue: show the hint until a live control is passed.
    return _TrailingHint(label: hint);
  }
}

class _TrailingHint extends StatelessWidget {
  const _TrailingHint({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final typography = context.zylvaniTypography;
    return Text(
      label,
      style: typography.labelSm.copyWith(color: colors.fgMuted),
    );
  }
}

class _RadioCard extends StatelessWidget {
  const _RadioCard({
    required this.option,
    required this.selected,
    required this.enabled,
    required this.onSelect,
    this.disabledTooltip,
    this.forcedStates,
    this.trailing,
    this.expandHeight = false,
  });

  final FormRadioCardOption option;
  final bool selected;
  final bool enabled;
  final VoidCallback? onSelect;
  final String? disabledTooltip;
  final Set<WidgetState>? forcedStates;
  final Widget? trailing;
  final bool expandHeight;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;
    final forced = forcedStates ?? const <WidgetState>{};

    final isSelected = selected || forced.contains(WidgetState.selected);
    final disabled = !enabled || forced.contains(WidgetState.disabled);
    final hovered = forced.contains(WidgetState.hovered) && !disabled;
    final showFocus = forced.contains(WidgetState.focused);

    final Color fill;
    if (disabled) {
      fill = colors.bgSurface;
    } else if (hovered) {
      fill = colors.stateHover;
    } else {
      fill = colors.bgSurface;
    }

    final borderColor = disabled
        ? colors.border
        : isSelected
        ? colors.borderStrong
        : colors.border;

    final titleColor = disabled ? colors.fgDisabled : colors.fg;
    final captionColor = disabled ? colors.fgDisabled : colors.fgMuted;

    final radius = radii.smAll;

    final textColumn = Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            option.title,
            style: typography.bodyStrong.copyWith(color: titleColor),
          ),
          const SizedBox(height: ZylvaniSpace.xxs),
          Text(
            option.caption,
            style: typography.caption.copyWith(color: captionColor),
          ),
          if (trailing != null) ...[
            const SizedBox(height: ZylvaniSpace.xxs),
            Align(
              alignment: Alignment.centerLeft,
              child: trailing!,
            ),
          ],
        ],
      ),
    );

    final body = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppRadio<String>(
          value: option.id,
          enabled: !disabled,
          forcedStates: {
            if (isSelected) WidgetState.selected,
            if (disabled) WidgetState.disabled,
            if (hovered) WidgetState.hovered,
            if (showFocus) WidgetState.focused,
          },
        ),
        SizedBox(width: spacing.s2),
        textColumn,
      ],
    );

    Widget card = Material(
      color: fill,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: borderColor),
      ),
      child: InkWell(
        onTap: disabled ? null : onSelect,
        borderRadius: radius,
        splashFactory: NoSplash.splashFactory,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        focusColor: Colors.transparent,
        hoverColor: context.zylvaniHoverEnabled ? null : Colors.transparent,
        overlayColor: ZylvaniStates.overlay(colors),
        child: KeyboardFocusRing(
          radius: radius,
          forced: showFocus,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: spacing.s2,
              vertical: ZylvaniSpace.sm,
            ),
            child: expandHeight
                ? Align(
                    alignment: Alignment.topLeft,
                    child: body,
                  )
                : body,
          ),
        ),
      ),
    );

    if (disabled && disabledTooltip != null) {
      card = Tooltip(message: disabledTooltip!, child: card);
    }

    if (expandHeight) {
      card = SizedBox(
        width: double.infinity,
        height: double.infinity,
        child: card,
      );
    }

    return Semantics(
      button: true,
      selected: isSelected,
      enabled: !disabled,
      label: '${option.title}. ${option.caption}',
      child: card,
    );
  }
}

/// Equal-width, equal-height row of radio cards — same pattern as
/// [PlanCardGrid] `_PlanCardRow` (IntrinsicHeight → Row stretch → Expanded).
class _RadioCardRow extends StatelessWidget {
  const _RadioCardRow({required this.gap, required this.children});

  final double gap;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) SizedBox(width: gap),
            Expanded(child: children[i]),
          ],
        ],
      ),
    );
  }
}
