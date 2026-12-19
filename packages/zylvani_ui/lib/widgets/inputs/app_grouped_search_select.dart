import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/tokens/motion.dart';
import '../../foundation/app_icons.dart';
import '../layout/zylvani_popover.dart';
import '../layout/v_gap.dart';
import '../typography/app_text.dart';

class AppSelectGroup<T> {
  const AppSelectGroup({
    required this.id,
    required this.label,
    required this.items,
    this.leading,
    this.subtitle,
    this.enabled = true,
  });

  final String id;
  final String label;
  final List<T> items;
  final Widget? leading;
  final String? subtitle;
  final bool enabled;
}

/// Searchable single-select with section headers (e.g. repos grouped by account).
class AppGroupedSearchSelect<T> extends StatefulWidget {
  const AppGroupedSearchSelect({
    super.key,
    required this.groups,
    required this.itemLabel,
    required this.onChanged,
    this.value,
    this.label,
    this.hint,
    this.itemLeading,
    this.enabled = true,
  });

  final List<AppSelectGroup<T>> groups;
  final T? value;
  final String Function(T) itemLabel;
  final Widget Function(T)? itemLeading;
  final ValueChanged<T?> onChanged;
  final String? label;
  final String? hint;
  final bool enabled;

  @override
  State<AppGroupedSearchSelect<T>> createState() =>
      _AppGroupedSearchSelectState<T>();
}

class _AppGroupedSearchSelectState<T> extends State<AppGroupedSearchSelect<T>> {
  final _overlay = OverlayPortalController();
  final _link = LayerLink();
  final _search = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _search.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _toggle() {
    if (!widget.enabled) return;
    if (_overlay.isShowing) {
      _close();
    } else {
      _search.clear();
      _overlay.show();
      _focus.requestFocus();
    }
  }

  void _close() {
    if (_overlay.isShowing) {
      _overlay.hide();
    }
  }

  bool _matches(T item, String query) {
    if (query.isEmpty) return true;
    return widget.itemLabel(item).toLowerCase().contains(query);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;
    final selectedLabel = widget.value == null
        ? null
        : widget.itemLabel(widget.value as T);

    return OverlayPortal(
      controller: _overlay,
      overlayChildBuilder: (overlayContext) {
        final fieldWidth = _link.leaderSize?.width ?? 360;
        return CompositedTransformFollower(
          link: _link,
          showWhenUnlinked: false,
          targetAnchor: Alignment.bottomLeft,
          followerAnchor: Alignment.topLeft,
          offset: const Offset(0, 4),
          child: TapRegion(
            onTapOutside: (_) => _close(),
            child: KeyboardListener(
              focusNode: FocusNode(),
              onKeyEvent: (event) {
                if (event is KeyDownEvent &&
                    event.logicalKey == LogicalKeyboardKey.escape) {
                  _close();
                }
              },
              // The standard popover (#328), not an elevation-8 Material.
              child: ZylvaniPopoverPanel(
                shadowRoom: false,
                padding: EdgeInsets.zero,
                child: SizedBox(
                  width: fieldWidth.clamp(280, 520),
                  height: 360,
                  child: Column(
                    children: [
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          spacing.s2,
                          spacing.s2,
                          spacing.s2,
                          spacing.s1,
                        ),
                        child: TextField(
                          controller: _search,
                          focusNode: _focus,
                          style: typography.body,
                          decoration: InputDecoration(
                            hintText: 'Search repositories…',
                            prefixIcon: Icon(
                              AppIcons.search,
                              size: 18,
                              color: colors.fgMuted,
                            ),
                            isDense: true,
                            filled: true,
                            fillColor: colors.bgMuted,
                            border: OutlineInputBorder(
                              borderRadius: radii.mdAll,
                              borderSide: BorderSide(color: colors.border),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: AnimatedBuilder(
                          animation: _search,
                          builder: (context, _) {
                            return _MenuBody<T>(
                              groups: widget.groups,
                              query: _search.text.trim().toLowerCase(),
                              matches: _matches,
                              itemLabel: widget.itemLabel,
                              itemLeading: widget.itemLeading,
                              value: widget.value,
                              onSelect: (item) {
                                widget.onChanged(item);
                                _close();
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.label != null) ...[
            Text(widget.label!, style: typography.labelSm),
            SizedBox(height: spacing.s1),
          ],
          CompositedTransformTarget(
            link: _link,
            child: Material(
              color: widget.enabled ? colors.bgMuted : colors.bgCanvas,
              borderRadius: radii.mdAll,
              child: InkWell(
                onTap: widget.enabled ? _toggle : null,
                borderRadius: radii.mdAll,
                child: AnimatedContainer(
                  duration: ZylvaniMotionTokens.fast,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: radii.mdAll,
                    border: Border.all(color: colors.border),
                  ),
                  child: Row(
                    children: [
                      if (widget.value != null &&
                          widget.itemLeading != null) ...[
                        widget.itemLeading!(widget.value as T),
                        SizedBox(width: spacing.s2),
                      ],
                      Expanded(
                        child: Text(
                          selectedLabel ?? widget.hint ?? 'Select',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.body.copyWith(
                            color: selectedLabel == null
                                ? colors.fgSubtle
                                : colors.fg,
                          ),
                        ),
                      ),
                      Icon(
                        AppIcons.expandMore,
                        size: 18,
                        color: colors.fgMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuBody<T> extends StatelessWidget {
  const _MenuBody({
    required this.groups,
    required this.query,
    required this.matches,
    required this.itemLabel,
    required this.itemLeading,
    required this.value,
    required this.onSelect,
  });

  final List<AppSelectGroup<T>> groups;
  final String query;
  final bool Function(T item, String query) matches;
  final String Function(T) itemLabel;
  final Widget Function(T)? itemLeading;
  final T? value;
  final ValueChanged<T> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final visible = <AppSelectGroup<T>>[];
    for (final group in groups) {
      final items = group.items.where((item) => matches(item, query)).toList();
      if (items.isEmpty && query.isNotEmpty) continue;
      visible.add(
        AppSelectGroup(
          id: group.id,
          label: group.label,
          leading: group.leading,
          subtitle: group.subtitle,
          enabled: group.enabled,
          items: items,
        ),
      );
    }

    if (visible.isEmpty) {
      return Padding(
        padding: EdgeInsets.all(spacing.s4),
        child: AppText.labelSm(
          'No repositories match',
          color: colors.fgMuted,
        ),
      );
    }

    return ListView(
      padding: EdgeInsets.only(bottom: spacing.s2),
      shrinkWrap: true,
      children: [
        for (final group in visible) ...[
          Padding(
            padding: EdgeInsets.fromLTRB(
              spacing.s3,
              spacing.s3,
              spacing.s3,
              spacing.s1,
            ),
            child: Row(
              children: [
                if (group.leading != null) ...[
                  Opacity(
                    opacity: group.enabled ? 1 : 0.5,
                    child: group.leading!,
                  ),
                  SizedBox(width: spacing.s2),
                ],
                Expanded(
                  child: AppText.labelSm(
                    group.label,
                    color: group.enabled ? colors.fgMuted : colors.fgSubtle,
                  ),
                ),
                if (group.subtitle != null)
                  AppText.labelSm(
                    group.subtitle!,
                    color: colors.warning,
                  ),
              ],
            ),
          ),
          if (!group.enabled && group.items.isEmpty)
            Padding(
              padding: EdgeInsets.fromLTRB(
                spacing.s3,
                0,
                spacing.s3,
                spacing.s2,
              ),
              child: AppText.labelSm(
                'Unavailable while this account is suspended',
                color: colors.fgSubtle,
              ),
            ),
          for (final item in group.items)
            InkWell(
              onTap: group.enabled ? () => onSelect(item) : null,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: spacing.s3,
                  vertical: spacing.s2,
                ),
                child: Opacity(
                  opacity: group.enabled ? 1 : 0.45,
                  child: Row(
                    children: [
                      if (itemLeading != null) ...[
                        itemLeading!(item),
                        SizedBox(width: spacing.s2),
                      ],
                      Expanded(
                        child: AppText.body(
                          itemLabel(item),
                          color: colors.fg,
                        ),
                      ),
                      if (value == item)
                        Icon(
                          AppIcons.check,
                          size: 16,
                          color: colors.accent,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          VGap.sm(),
        ],
      ],
    );
  }
}
