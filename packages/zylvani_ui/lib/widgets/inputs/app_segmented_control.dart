import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/tokens/measure.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../layout/zylvani_hit_area.dart';
import '../layout/zylvani_layout.dart';
import '../../foundation/zylvani_reduce_motion.dart';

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

/// Borderless sliding-pill segmented control for two or more related choices.
///
/// Features a smooth sliding tonal pill behind the active segment, subtle
/// translucent hover fills on inactive segments, zero borders/shadows, and
/// constant typography weight so segments never shift horizontally.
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

  static const slidingPillKey = ValueKey('zylvani-segmented-sliding-pill');

  @override
  State<AppSegmentedControl<T>> createState() => _AppSegmentedControlState<T>();
}

class _AppSegmentedControlState<T> extends State<AppSegmentedControl<T>> {
  final GlobalKey _trackKey = GlobalKey();
  late List<FocusNode> _nodes;
  late List<GlobalKey> _segmentKeys;

  double? _pillLeft;
  double? _pillWidth;
  BoxConstraints? _lastConstraints;
  bool _measureScheduled = false;

  @override
  void initState() {
    super.initState();
    _syncNodesAndKeys();
    _scheduleMeasure();
  }

  @override
  void didUpdateWidget(covariant AppSegmentedControl<T> old) {
    super.didUpdateWidget(old);
    if (old.options.length != widget.options.length) {
      _disposeNodes();
      _syncNodesAndKeys();
      _pillLeft = null;
      _pillWidth = null;
      _scheduleMeasure();
    } else if (old.selected != widget.selected ||
        old.expanded != widget.expanded ||
        old.minHeight != widget.minHeight ||
        _labelsChanged(old.options, widget.options)) {
      _scheduleMeasure();
    }
  }

  bool _labelsChanged(
    List<AppSegmentedOption<T>> a,
    List<AppSegmentedOption<T>> b,
  ) {
    for (var i = 0; i < a.length; i++) {
      if (a[i].label != b[i].label || a[i].count != b[i].count) return true;
    }
    return false;
  }

  @override
  void dispose() {
    _disposeNodes();
    super.dispose();
  }

  void _syncNodesAndKeys() {
    _nodes = [
      for (var i = 0; i < widget.options.length; i++)
        FocusNode(debugLabel: 'segment-$i'),
    ];
    _segmentKeys = [
      for (var i = 0; i < widget.options.length; i++) GlobalKey(),
    ];
  }

  void _disposeNodes() {
    for (final node in _nodes) {
      node.dispose();
    }
  }

  void _scheduleMeasure() {
    if (_measureScheduled) return;
    _measureScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measureScheduled = false;
      if (!mounted) return;
      _measureSelectedPill();
    });
  }

  void _measureSelectedPill() {
    final idx = _selectedIndex;
    if (idx < 0 || idx >= _segmentKeys.length) return;
    final trackBox = _trackKey.currentContext?.findRenderObject() as RenderBox?;
    final segBox =
        _segmentKeys[idx].currentContext?.findRenderObject() as RenderBox?;
    if (trackBox == null ||
        segBox == null ||
        !trackBox.attached ||
        !segBox.attached ||
        !segBox.hasSize) {
      return;
    }
    final offset = segBox.localToGlobal(Offset.zero, ancestor: trackBox);
    final left = offset.dx;
    final width = segBox.size.width;
    if (_pillLeft != left || _pillWidth != width) {
      setState(() {
        _pillLeft = left;
        _pillWidth = width;
      });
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
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;
    final isDark = theme.brightness == Brightness.dark;
    final reducedMotion = zylvaniReduceMotionOf(context);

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

    // Tonal sliding pill fill: crisp warm lift with zero border or shadow.
    final activePillColor = Color.alphaBlend(
      colors.text.withValues(alpha: isDark ? 0.12 : 0.09),
      colors.bg,
    );
    final hasMeasuredPill = _pillLeft != null && _pillWidth != null;

    Widget segment(int index, {required bool expand}) {
      final option = widget.options[index];
      final isSelected =
          option.value == widget.selected ||
          (forceSelected && index == selected);
      final child = _Segment<T>(
        key: _segmentKeys[index],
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
        paintFallbackSelectedFill: !hasMeasuredPill && isSelected,
        activePillColor: activePillColor,
        semanticsIdentifier: isSelected ? widget.semanticsIdentifier : null,
      );
      if (!expand) return child;
      return Expanded(child: child);
    }

    final slideDuration = reducedMotion
        ? Duration.zero
        : ZylvaniPrimitiveMotion.normal;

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
        child: NotificationListener<SizeChangedLayoutNotification>(
          onNotification: (_) {
            _scheduleMeasure();
            return false;
          },
          child: SizeChangedLayoutNotifier(
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (_lastConstraints != constraints) {
                  _lastConstraints = constraints;
                  _scheduleMeasure();
                }
                final bounded =
                    widget.expanded && constraints.maxWidth.isFinite;
                // A non-expanded control keeps its intrinsic width, but when
                // the options are wider than the space available (narrow
                // screens, large text) it scrolls horizontally instead of
                // overflowing.
                final scrollWhenTight =
                    !widget.expanded && constraints.maxWidth.isFinite;
                final track = Stack(
                  key: _trackKey,
                  clipBehavior: Clip.none,
                  children: [
                    if (hasMeasuredPill)
                      AnimatedPositioned(
                        key: AppSegmentedControl.slidingPillKey,
                        duration: slideDuration,
                        curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                        left: _pillLeft,
                        width: _pillWidth,
                        top: 0,
                        bottom: 0,
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: activePillColor,
                              borderRadius: radii.fullAll,
                            ),
                          ),
                        ),
                      ),
                    Row(
                      mainAxisSize: bounded
                          ? MainAxisSize.max
                          : MainAxisSize.min,
                      children: [
                        for (var i = 0; i < widget.options.length; i++)
                          segment(i, expand: bounded),
                      ],
                    ),
                  ],
                );
                if (!scrollWhenTight) return track;
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: track,
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Segment<T> extends StatefulWidget {
  const _Segment({
    super.key,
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
    required this.paintFallbackSelectedFill,
    required this.activePillColor,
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
  final bool paintFallbackSelectedFill;
  final Color activePillColor;
  final bool forcedHover;
  final bool forcedFocus;
  final String? semanticsIdentifier;

  @override
  State<_Segment<T>> createState() => _SegmentState<T>();
}

class _SegmentState<T> extends State<_Segment<T>> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final typography = theme.typography;
    final isDark = theme.brightness == Brightness.dark;
    final reducedMotion = zylvaniReduceMotionOf(context);
    final enabled = widget.onTap != null;
    final hovered = enabled && (_hovered || widget.forcedHover);

    final Color fg;
    if (!enabled) {
      fg = colors.textSubtle;
    } else if (widget.selected) {
      fg = colors.text;
    } else if (hovered) {
      fg = colors.text.withValues(alpha: 0.88);
    } else {
      fg = colors.textMuted;
    }

    final spoken = widget.option.count == null
        ? widget.option.label
        : '${widget.option.label}, ${widget.option.count}';

    final Color bg;
    if (widget.paintFallbackSelectedFill) {
      bg = widget.activePillColor;
    } else if (!widget.selected && hovered) {
      bg = colors.text.withValues(alpha: isDark ? 0.06 : 0.05);
    } else {
      bg = Colors.transparent;
    }

    final duration = reducedMotion
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast;
    final pressDuration = reducedMotion
        ? Duration.zero
        : ZylvaniPrimitiveMotion.instant;

    // Recreate the semantics node when tab-stop status changes so Flutter
    // web does not leave a stale tabindex=0 on a now-unfocusable segment.
    return ListenableBuilder(
      listenable: widget.node,
      builder: (context, _) => Semantics(
        key: ValueKey(
          'segment-semantics-${widget.option.label}-${widget.stop}',
        ),
        inMutuallyExclusiveGroup: true,
        checked: widget.selected,
        enabled: enabled,
        button: true,
        selected: widget.selected,
        focusable: widget.stop,
        focused: widget.stop ? widget.node.hasFocus : null,
        label: spoken,
        identifier: widget.semanticsIdentifier,
        excludeSemantics: true,
        onTap: widget.onTap,
        onFocus: widget.stop ? widget.node.requestFocus : null,
        child: KeyboardFocusRing(
          radius: widget.radii.fullAll,
          forced: widget.forcedFocus,
          child: Focus(
            key: ValueKey('segment-${widget.option.label}'),
            focusNode: widget.node,
            skipTraversal: !widget.stop,
            canRequestFocus: widget.stop,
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
                widget.onArrow(true);
                return KeyEventResult.handled;
              }
              if (key == LogicalKeyboardKey.arrowLeft ||
                  key == LogicalKeyboardKey.arrowUp) {
                widget.onArrow(false);
                return KeyEventResult.handled;
              }
              if (key == LogicalKeyboardKey.home) {
                widget.onHome();
                return KeyEventResult.handled;
              }
              if (key == LogicalKeyboardKey.end) {
                widget.onEnd();
                return KeyEventResult.handled;
              }
              if (key == LogicalKeyboardKey.space ||
                  key == LogicalKeyboardKey.enter) {
                widget.onTap?.call();
                return KeyEventResult.handled;
              }
              return KeyEventResult.ignored;
            },
            child: MouseRegion(
              cursor: enabled
                  ? SystemMouseCursors.click
                  : SystemMouseCursors.forbidden,
              onEnter: (_) {
                if (!_hovered) setState(() => _hovered = true);
              },
              onExit: (_) {
                if (_hovered || _pressed) {
                  setState(() {
                    _hovered = false;
                    _pressed = false;
                  });
                }
              },
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.onTap,
                onTapDown: enabled
                    ? (_) => setState(() => _pressed = true)
                    : null,
                onTapUp: enabled
                    ? (_) => setState(() => _pressed = false)
                    : null,
                onTapCancel: enabled
                    ? () => setState(() => _pressed = false)
                    : null,
                child: ZylvaniHitArea(
                  min: widget.minHeight,
                  child: AnimatedScale(
                    scale: (_pressed && !reducedMotion) ? 0.98 : 1.0,
                    duration: pressDuration,
                    curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                    child: AnimatedContainer(
                      duration: duration,
                      curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                      constraints: BoxConstraints(
                        minHeight: widget.minHeight ?? 0,
                      ),
                      padding: EdgeInsets.symmetric(
                        horizontal: widget.spacing.s3 + 2,
                        vertical: widget.spacing.s2,
                      ),
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: widget.radii.fullAll,
                      ),
                      alignment: Alignment.center,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedDefaultTextStyle(
                            duration: duration,
                            curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                            style: typography.label.copyWith(
                              color: fg,
                              fontWeight: FontWeight.w500,
                              letterSpacing: -0.2,
                            ),
                            child: Text(
                              widget.option.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (widget.option.count != null) ...[
                            const SizedBox(width: 6),
                            AnimatedDefaultTextStyle(
                              duration: duration,
                              curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                              style: typography.caption.copyWith(
                                color: widget.selected
                                    ? colors.textMuted
                                    : colors.textSubtle,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                              child: Text('${widget.option.count}'),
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
      ),
    );
  }
}
