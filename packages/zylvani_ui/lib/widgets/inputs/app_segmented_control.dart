import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/tokens/measure.dart';
import '../../theme/tokens/motion.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../layout/zylvani_hit_area.dart';
import '../layout/zylvani_layout.dart';

class AppSegmentedOption<T> {
  const AppSegmentedOption({
    required this.value,
    required this.label,
    this.count,
    this.enabled = true,
  });

  final T value;
  final String label;

  /// Optional tally drawn after the label, such as unresolved issues.
  final int? count;

  /// Disabled options stay visible. They are not hidden.
  final bool enabled;
}

/// Segmented control for two or more related choices.
///
/// Segments share the width when the parent is bounded. In a row that
/// shrink-wraps, each segment sizes to its label.
///
/// One tab stop for the group (the selected segment, or the first enabled
/// if none is selected). Arrow keys, Home, and End move the choice.
class AppSegmentedControl<T> extends StatefulWidget {
  const AppSegmentedControl({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.expanded = false,
    this.label,
    this.minHeight,
    this.forcedStates,

    /// Stable walk locator on the selected segment, e.g. `explorer-view-toggle`.
    this.semanticsIdentifier,
  });

  final List<AppSegmentedOption<T>> options;
  final T selected;
  final ValueChanged<T>? onChanged;

  /// When true, segments share a bounded parent's width. Otherwise each
  /// segment sizes to its label, which is what a filter bar needs.
  final bool expanded;

  /// Accessible name for the group, such as "Event or Page".
  final String? label;

  /// Floor for each segment. The report chart toggle sets the 48px touch
  /// size. Null keeps the padding-sized segment.
  final double? minHeight;

  /// Catalogue-only states applied to the selected segment (hover, focused,
  /// disabled, selected).
  final Set<WidgetState>? forcedStates;

  /// Playwright walk id on the selected segment (kebab-case).
  final String? semanticsIdentifier;

  @override
  State<AppSegmentedControl<T>> createState() => _AppSegmentedControlState<T>();
}

class _AppSegmentedControlState<T> extends State<AppSegmentedControl<T>> {
  late List<FocusNode> _nodes;

  @override
  void initState() {
    super.initState();
    _syncNodes();
  }

  @override
  void didUpdateWidget(covariant AppSegmentedControl<T> old) {
    super.didUpdateWidget(old);
    if (old.options.length != widget.options.length) {
      _disposeNodes();
      _syncNodes();
    }
  }

  @override
  void dispose() {
    _disposeNodes();
    super.dispose();
  }

  void _syncNodes() {
    _nodes = [
      for (var i = 0; i < widget.options.length; i++)
        FocusNode(debugLabel: 'segment-$i'),
    ];
  }

  void _disposeNodes() {
    for (final node in _nodes) {
      node.dispose();
    }
  }

  int get _selectedIndex {
    final index = widget.options.indexWhere((o) => o.value == widget.selected);
    if (index >= 0) return index;
    final first = widget.options.indexWhere((o) => o.enabled);
    return first < 0 ? 0 : first;
  }

  void _select(int index) {
    if (index < 0 || index >= widget.options.length) return;
    final option = widget.options[index];
    if (!option.enabled || widget.onChanged == null) return;
    if (option.value != widget.selected) widget.onChanged!(option.value);
    // canRequestFocus is only true on the tab-stop segment, so wait for
    // that to rebuild before moving focus (arrows / Home / End).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && index < _nodes.length) _nodes[index].requestFocus();
    });
  }

  void _move(int from, int delta) {
    final length = widget.options.length;
    var index = from;
    for (var step = 0; step < length; step++) {
      index = (index + delta) % length;
      if (index < 0) index += length;
      if (widget.options[index].enabled) {
        _select(index);
        return;
      }
    }
  }

  void _selectEdge({required bool last}) {
    final indices = [
      for (var i = 0; i < widget.options.length; i++)
        if (widget.options[i].enabled) i,
    ];
    if (indices.isEmpty) return;
    _select(last ? indices.last : indices.first);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;
    final selected = _selectedIndex;
    final forced = widget.forcedStates ?? const <WidgetState>{};
    final disabled =
        widget.onChanged == null || forced.contains(WidgetState.disabled);
    final forceHover = forced.contains(WidgetState.hovered) && !disabled;
    final forceFocus = forced.contains(WidgetState.focused);
    final forceSelected = forced.contains(WidgetState.selected);

    assert(widget.options.isNotEmpty, 'AppSegmentedControl requires options');

    final phone = context.zylvaniWindowLayout.isCompact;
    final segmentMinHeight =
        widget.minHeight ?? (phone ? ZylvaniMeasure.hitTarget : null);

    Widget segment(int index, {required bool expand}) {
      final option = widget.options[index];
      final isSelected =
          option.value == widget.selected ||
          (forceSelected && index == selected);
      final child = _Segment<T>(
        option: option,
        selected: isSelected,
        stop: index == selected,
        node: _nodes[index],
        onTap: disabled || !option.enabled ? null : () => _select(index),
        onArrow: (forward) => _move(index, forward ? 1 : -1),
        onHome: () => _selectEdge(last: false),
        onEnd: () => _selectEdge(last: true),
        radii: radii,
        spacing: spacing,
        minHeight: segmentMinHeight,
        forcedHover: forceHover && isSelected,
        forcedFocus: forceFocus && isSelected,
        semanticsIdentifier: isSelected ? widget.semanticsIdentifier : null,
      );
      if (!expand) return child;
      return Expanded(child: child);
    }

    return Semantics(
      container: true,
      focusable: false,
      role: SemanticsRole.radioGroup,
      label: widget.label,
      explicitChildNodes: true,
      child: Align(
        alignment: Alignment.center,
        widthFactor: 1,
        heightFactor: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.bgMuted,
            borderRadius: radii.fullAll,
            border: Border.all(color: colors.border),
          ),
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final bounded =
                    widget.expanded && constraints.maxWidth.isFinite;
                return Row(
                  mainAxisSize: bounded ? MainAxisSize.max : MainAxisSize.min,
                  children: [
                    for (var i = 0; i < widget.options.length; i++)
                      segment(i, expand: bounded),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Segment<T> extends StatelessWidget {
  const _Segment({
    required this.option,
    required this.selected,
    required this.stop,
    required this.node,
    required this.onTap,
    required this.onArrow,
    required this.onHome,
    required this.onEnd,
    required this.radii,
    required this.spacing,
    required this.minHeight,
    this.forcedHover = false,
    this.forcedFocus = false,
    this.semanticsIdentifier,
  });

  final AppSegmentedOption<T> option;
  final bool selected;
  final bool stop;
  final FocusNode node;
  final VoidCallback? onTap;
  final ValueChanged<bool> onArrow;
  final VoidCallback onHome;
  final VoidCallback onEnd;
  final ZylvaniRadii radii;
  final ZylvaniSpacing spacing;
  final double? minHeight;
  final bool forcedHover;
  final bool forcedFocus;
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final typography = context.zylvaniTypography;
    final fg = onTap == null
        ? colors.fgDisabled
        : selected
        ? colors.fg
        : colors.fgMuted;

    final spoken = option.count == null
        ? option.label
        : '${option.label}, ${option.count}';
    // Hover fill on Material color — never foregroundDecoration.
    final Color materialColor;
    if (forcedHover) {
      materialColor = selected
          ? Color.alphaBlend(colors.stateHover, colors.bgSurface)
          : colors.stateHover;
    } else if (selected) {
      materialColor = colors.bgSurface;
    } else {
      materialColor = Colors.transparent;
    }
    // Recreate the semantics node when tab-stop status changes so Flutter
    // web does not leave a stale tabindex=0 on a now-unfocusable segment.
    return ListenableBuilder(
      listenable: node,
      builder: (context, _) => Semantics(
        key: ValueKey('segment-semantics-${option.label}-$stop'),
        inMutuallyExclusiveGroup: true,
        checked: selected,
        enabled: onTap != null,
        button: true,
        selected: selected,
        focusable: stop,
        focused: stop ? node.hasFocus : null,
        label: spoken,
        identifier: semanticsIdentifier,
        excludeSemantics: true,
        onTap: onTap,
        onFocus: stop ? node.requestFocus : null,
        child: KeyboardFocusRing(
          radius: radii.fullAll,
          forced: forcedFocus,
          child: Focus(
            key: ValueKey('segment-${option.label}'),
            focusNode: node,
            skipTraversal: !stop,
            canRequestFocus: stop,
            includeSemantics: false,
            onKeyEvent: (_, event) {
              if (event is! KeyDownEvent) return KeyEventResult.ignored;
              final keys = HardwareKeyboard.instance;
              if (keys.isAltPressed ||
                  keys.isMetaPressed ||
                  keys.isControlPressed) {
                return KeyEventResult.ignored;
              }
              final key = event.logicalKey;
              if (key == LogicalKeyboardKey.arrowRight ||
                  key == LogicalKeyboardKey.arrowDown) {
                onArrow(true);
                return KeyEventResult.handled;
              }
              if (key == LogicalKeyboardKey.arrowLeft ||
                  key == LogicalKeyboardKey.arrowUp) {
                onArrow(false);
                return KeyEventResult.handled;
              }
              if (key == LogicalKeyboardKey.home) {
                onHome();
                return KeyEventResult.handled;
              }
              if (key == LogicalKeyboardKey.end) {
                onEnd();
                return KeyEventResult.handled;
              }
              if (key == LogicalKeyboardKey.space ||
                  key == LogicalKeyboardKey.enter) {
                onTap?.call();
                return KeyEventResult.handled;
              }
              return KeyEventResult.ignored;
            },
            child: Material(
              color: materialColor,
              borderRadius: radii.fullAll,
              child: InkWell(
                onTap: onTap,
                canRequestFocus: false,
                borderRadius: radii.fullAll,
                child: ZylvaniHitArea(
                  min: minHeight,
                  child: AnimatedContainer(
                    duration: ZylvaniMotionTokens.fast,
                    curve: ZylvaniMotionTokens.easeOut,
                    constraints: BoxConstraints(minHeight: minHeight ?? 0),
                    padding: EdgeInsets.symmetric(
                      horizontal: spacing.s3,
                      vertical: spacing.s2,
                    ),
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          option.label,
                          style: typography.bodyStrong.copyWith(color: fg),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (option.count != null) ...[
                          const SizedBox(width: 6),
                          Text(
                            '${option.count}',
                            style: typography.caption.copyWith(
                              color: selected
                                  ? colors.fgMuted
                                  : colors.fgSubtle,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
