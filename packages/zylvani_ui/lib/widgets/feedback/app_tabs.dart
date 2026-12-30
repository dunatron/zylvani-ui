import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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

/// Single tab definition for [AppTabs] and [AppTabBar].
class AppTab {
  const AppTab({
    required this.label,
    this.child,
    this.badge,
    this.id,

    /// Stable walk locator for this tab, e.g. `settings-tab-general`.
    this.semanticsIdentifier,
  });

  final String label;
  final Widget? child;
  final Widget? badge;

  /// Stable slug for [AppTabBar.semanticsIdentifierPrefix] derivation.
  final String? id;

  /// Automation walk id (kebab-case).
  final String? semanticsIdentifier;
}

/// Borderless sliding-pill tab bar matching [AppSegmentedControl]'s exact
/// visual style and motion:
/// - Full-pill (`StadiumBorder`) active tonal indicator with zero borders,
///   strokes, underlines, or shadows
/// - Smooth `220ms` [ZylvaniPrimitiveMotion.emphasizedCurve] sliding transition
///   across variable-width tabs (re-measuring on resize)
/// - Subtle `180ms` translucent hover fill on inactive tabs only (no double
///   highlight on the active tab) and `100ms` press feedback
/// - Constant `FontWeight.w500` across states (zero horizontal shift)
/// - True `:focus-visible` ring via [KeyboardFocusRing] (no outline on click)
///
/// Use inside [SliverPinnedBar] when the bar must stay visible while tab
/// bodies scroll.
class AppTabBar extends StatelessWidget {
  const AppTabBar({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onChanged,
    this.semanticsIdentifierPrefix,
  });

  final List<AppTab> tabs;

  /// When set, tabs without [AppTab.semanticsIdentifier] use
  /// `$prefix-${AppTab.id}` when [AppTab.id] is set.
  final String? semanticsIdentifierPrefix;

  /// -1 leaves every tab unselected (for an unrepresented filter state).
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  /// Tabs never wrap. Overflow scrolls horizontally, and the selected tab
  /// stays visible.
  static const compactBelow = 600.0;

  static const slidingPillKey = ValueKey('zylvani-tab-bar-sliding-pill');

  @override
  Widget build(BuildContext context) {
    assert(tabs.isNotEmpty, 'AppTabBar requires at least one tab');
    return _SingleRowTabBar(
      tabs: tabs,
      selectedIndex: selectedIndex.clamp(-1, tabs.length - 1),
      onChanged: onChanged,
      semanticsIdentifierPrefix: semanticsIdentifierPrefix,
    );
  }
}

/// Sliding-pill tab bar paired with its active tab body. Prefer [AppTabBar]
/// when the bar must pin independently of the selected body.
class AppTabs extends StatelessWidget {
  const AppTabs({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onChanged,
    this.showBar = true,
    this.semanticsIdentifierPrefix,
  });

  final List<AppTab> tabs;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  /// False when [AppTabBar] is pinned above this body.
  final bool showBar;
  final String? semanticsIdentifierPrefix;

  @override
  Widget build(BuildContext context) {
    final spacing = context.zylvaniSpacing;

    assert(tabs.isNotEmpty, 'AppTabs requires at least one tab');
    final index = selectedIndex.clamp(0, tabs.length - 1);
    final child = tabs[index].child;
    assert(child != null, 'AppTabs requires each AppTab.child to be non-null');

    return LayoutBuilder(
      builder: (context, constraints) {
        final bar = showBar
            ? AppTabBar(
                tabs: tabs,
                selectedIndex: index,
                onChanged: onChanged,
                semanticsIdentifierPrefix: semanticsIdentifierPrefix,
              )
            : null;
        final gap = showBar
            ? SizedBox(height: spacing.s4)
            : const SizedBox.shrink();
        if (constraints.hasBoundedHeight && constraints.maxHeight.isFinite) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ?bar,
              gap,
              Expanded(child: child!),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [?bar, gap, child!],
        );
      },
    );
  }
}

class _SingleRowTabBar extends StatefulWidget {
  const _SingleRowTabBar({
    required this.tabs,
    required this.selectedIndex,
    required this.onChanged,
    this.semanticsIdentifierPrefix,
  });

  final List<AppTab> tabs;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final String? semanticsIdentifierPrefix;

  @override
  State<_SingleRowTabBar> createState() => _SingleRowTabBarState();
}

class _SingleRowTabBarState extends State<_SingleRowTabBar> {
  final GlobalKey _trackKey = GlobalKey();
  final ScrollController _scrollController = ScrollController();
  late List<GlobalKey> _tabKeys;
  late List<FocusNode> _nodes;

  double? _pillLeft;
  double? _pillWidth;
  BoxConstraints? _lastConstraints;
  bool _measureScheduled = false;

  @override
  void initState() {
    super.initState();
    _syncKeysAndNodes();
    _scheduleMeasure();
    // Deep links can open with a late tab already selected; bring it into
    // view on first layout without animating.
    _ensureSelectedVisible(animate: false);
  }

  @override
  void didUpdateWidget(covariant _SingleRowTabBar old) {
    super.didUpdateWidget(old);
    if (old.tabs.length != widget.tabs.length) {
      _disposeNodes();
      _syncKeysAndNodes();
      _pillLeft = null;
      _pillWidth = null;
      _scheduleMeasure();
      _ensureSelectedVisible();
    } else if (old.selectedIndex != widget.selectedIndex ||
        _labelsChanged(old.tabs, widget.tabs)) {
      _scheduleMeasure();
      _ensureSelectedVisible();
    }
  }

  bool _labelsChanged(List<AppTab> a, List<AppTab> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i].label != b[i].label || a[i].badge != b[i].badge) return true;
    }
    return false;
  }

  void _syncKeysAndNodes() {
    _tabKeys = [for (var i = 0; i < widget.tabs.length; i++) GlobalKey()];
    _nodes = [
      for (var i = 0; i < widget.tabs.length; i++)
        FocusNode(debugLabel: 'tab:${widget.tabs[i].label}'),
    ];
  }

  void _disposeNodes() {
    for (final n in _nodes) {
      n.dispose();
    }
  }

  @override
  void dispose() {
    _disposeNodes();
    _scrollController.dispose();
    super.dispose();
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
    final idx = widget.selectedIndex;
    if (idx < 0 || idx >= _tabKeys.length) {
      if (_pillLeft != null || _pillWidth != null) {
        setState(() {
          _pillLeft = null;
          _pillWidth = null;
        });
      }
      return;
    }
    final trackBox = _trackKey.currentContext?.findRenderObject() as RenderBox?;
    final tabBox =
        _tabKeys[idx].currentContext?.findRenderObject() as RenderBox?;
    if (trackBox == null ||
        tabBox == null ||
        !trackBox.attached ||
        !tabBox.attached ||
        !trackBox.hasSize ||
        !tabBox.hasSize) {
      return;
    }
    final origin = trackBox.globalToLocal(tabBox.localToGlobal(Offset.zero));
    final nextLeft = origin.dx;
    final nextWidth = tabBox.size.width;
    if (_pillLeft != nextLeft || _pillWidth != nextWidth) {
      setState(() {
        _pillLeft = nextLeft;
        _pillWidth = nextWidth;
      });
    }
  }

  bool _revealScheduled = false;
  bool _revealAnimate = true;

  /// Scrolls only this bar's own horizontal viewport so the selected tab is
  /// visible. Outer (vertical) scroll views are never moved.
  void _ensureSelectedVisible({bool animate = true}) {
    if (_revealScheduled) {
      _revealAnimate = _revealAnimate && animate;
      return;
    }
    _revealScheduled = true;
    _revealAnimate = animate;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _revealScheduled = false;
      final animateNow = _revealAnimate;
      _revealAnimate = true;
      if (!mounted) return;
      final idx = widget.selectedIndex;
      if (idx < 0 || idx >= _tabKeys.length) return;
      if (!_scrollController.hasClients) return;
      final position = _scrollController.position;
      if (!position.hasContentDimensions || !position.hasViewportDimension) {
        return;
      }
      // Not scrollable: nothing to do.
      if (position.maxScrollExtent <= position.minScrollExtent) return;
      final object = _tabKeys[idx].currentContext?.findRenderObject();
      if (object == null || !object.attached) return;
      final viewport = RenderAbstractViewport.maybeOf(object);
      if (viewport == null) return;
      final pixels = position.pixels;
      double reveal(double alignment) => viewport
          .getOffsetToReveal(object, alignment, axis: position.axis)
          .offset
          .clamp(position.minScrollExtent, position.maxScrollExtent);
      final startAligned = reveal(0.0);
      final endAligned = reveal(1.0);
      final double target;
      final objectExtent = object is RenderBox && object.hasSize
          ? (position.axis == Axis.horizontal
                ? object.size.width
                : object.size.height)
          : 0.0;
      if (objectExtent > position.viewportDimension) {
        // The tab is wider than the bar (large text): show its start.
        target = startAligned;
      } else if (pixels < endAligned) {
        // Selected tab ends after the visible area: align it to the end.
        target = endAligned;
      } else if (pixels > startAligned) {
        // Selected tab starts before the visible area: align it to the start.
        target = startAligned;
      } else {
        target = pixels;
      }
      if ((target - pixels).abs() < 0.5) return;
      if (!animateNow || zylvaniReduceMotionOf(context)) {
        position.jumpTo(target);
      } else {
        position.animateTo(
          target,
          duration: ZylvaniPrimitiveMotion.normal,
          curve: ZylvaniPrimitiveMotion.emphasizedCurve,
        );
      }
    });
  }

  void _move(int from, int delta) {
    final length = widget.tabs.length;
    var index = (from + delta) % length;
    if (index < 0) index += length;
    _nodes[index].requestFocus();
    widget.onChanged(index);
  }

  void _selectEdge({required bool last}) {
    final index = last ? widget.tabs.length - 1 : 0;
    _nodes[index].requestFocus();
    widget.onChanged(index);
  }

  String? _tabSemanticsId(AppTab tab) {
    if (tab.semanticsIdentifier != null) return tab.semanticsIdentifier;
    final prefix = widget.semanticsIdentifierPrefix;
    final slug = tab.id;
    if (prefix == null || slug == null) return null;
    return '$prefix-$slug';
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final radii = context.zylvaniRadii;
    final isDark = theme.brightness == Brightness.dark;
    final reducedMotion = zylvaniReduceMotionOf(context);
    final phone = context.zylvaniWindowLayout.isCompact;
    final minHeight = phone ? ZylvaniMeasure.hitTarget : null;

    // Exact same tonal sliding pill fill as AppSegmentedControl:
    // crisp warm lift with zero border, underline, or shadow.
    final activePillColor = Color.alphaBlend(
      colors.text.withValues(alpha: isDark ? 0.12 : 0.09),
      colors.bg,
    );
    final hasMeasuredPill =
        widget.selectedIndex >= 0 && _pillLeft != null && _pillWidth != null;
    final slideDuration = reducedMotion
        ? Duration.zero
        : ZylvaniPrimitiveMotion.normal;

    return SizedBox(
      key: const ValueKey('app-tab-bar-single-row'),
      child: NotificationListener<SizeChangedLayoutNotification>(
        onNotification: (_) {
          _scheduleMeasure();
          return false;
        },
        child: SizeChangedLayoutNotifier(
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (_lastConstraints != constraints) {
                final resized = _lastConstraints != null;
                _lastConstraints = constraints;
                _scheduleMeasure();
                // Keep the selected tab visible after a resize or text-scale
                // change alters tab widths.
                if (resized) _ensureSelectedVisible(animate: false);
              }
              return Semantics(
                container: true,
                explicitChildNodes: true,
                child: SingleChildScrollView(
                  key: const ValueKey('app-tab-bar-scroll'),
                  controller: _scrollController,
                  scrollDirection: Axis.horizontal,
                  child: Stack(
                    key: _trackKey,
                    children: [
                      if (hasMeasuredPill)
                        AnimatedPositioned(
                          key: AppTabBar.slidingPillKey,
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
                      Semantics(
                        role: SemanticsRole.tabBar,
                        explicitChildNodes: true,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < widget.tabs.length; i++) ...[
                              if (i > 0) const SizedBox(width: 4),
                              _PillTabItem(
                                key: _tabKeys[i],
                                tab: widget.tabs[i],
                                selected: i == widget.selectedIndex,
                                stop: widget.selectedIndex < 0
                                    ? i == 0
                                    : i == widget.selectedIndex,
                                node: _nodes[i],
                                onTap: () => widget.onChanged(i),
                                onArrow: (forward) =>
                                    _move(i, forward ? 1 : -1),
                                onHome: () => _selectEdge(last: false),
                                onEnd: () => _selectEdge(last: true),
                                radii: radii,
                                minHeight: minHeight,
                                paintFallbackSelectedFill:
                                    !hasMeasuredPill &&
                                    i == widget.selectedIndex,
                                activePillColor: activePillColor,
                                semanticsIdentifier: _tabSemanticsId(
                                  widget.tabs[i],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PillTabItem extends StatefulWidget {
  const _PillTabItem({
    super.key,
    required this.tab,
    required this.selected,
    required this.stop,
    required this.node,
    required this.onTap,
    required this.onArrow,
    required this.onHome,
    required this.onEnd,
    required this.radii,
    required this.minHeight,
    required this.paintFallbackSelectedFill,
    required this.activePillColor,
    required this.semanticsIdentifier,
  });

  final AppTab tab;
  final bool selected;
  final bool stop;
  final FocusNode node;
  final VoidCallback onTap;
  final ValueChanged<bool> onArrow;
  final VoidCallback onHome;
  final VoidCallback onEnd;
  final ZylvaniRadii radii;
  final double? minHeight;
  final bool paintFallbackSelectedFill;
  final Color activePillColor;
  final String? semanticsIdentifier;

  @override
  State<_PillTabItem> createState() => _PillTabItemState();
}

class _PillTabItemState extends State<_PillTabItem> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final isDark = theme.brightness == Brightness.dark;
    final reducedMotion = zylvaniReduceMotionOf(context);

    final stateDuration = reducedMotion
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast;
    final pressDuration = reducedMotion
        ? Duration.zero
        : ZylvaniPrimitiveMotion.instant;

    // Subtle hover fill on inactive tabs only; never stack a second highlight
    // on top of the active sliding pill.
    final hoverFill = colors.text.withValues(alpha: isDark ? 0.06 : 0.05);
    final Color bg;
    if (widget.paintFallbackSelectedFill) {
      bg = widget.activePillColor;
    } else if (_hovered && !widget.selected) {
      bg = hoverFill;
    } else {
      bg = Colors.transparent;
    }

    final fg = widget.selected ? colors.text : colors.textMuted;

    Widget content = AnimatedContainer(
      duration: stateDuration,
      curve: ZylvaniPrimitiveMotion.emphasizedCurve,
      constraints: BoxConstraints(minHeight: widget.minHeight ?? 32),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(color: bg, borderRadius: widget.radii.fullAll),
      alignment: Alignment.center,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedDefaultTextStyle(
            duration: stateDuration,
            curve: ZylvaniPrimitiveMotion.emphasizedCurve,
            style: type.labelSm.copyWith(
              color: fg,
              fontWeight: FontWeight.w500,
              height: 1.2,
            ),
            child: Text(widget.tab.label, softWrap: false, maxLines: 1),
          ),
          if (widget.tab.badge != null) ...[
            const SizedBox(width: 6),
            widget.tab.badge!,
          ],
        ],
      ),
    );

    if (widget.minHeight != null) {
      content = ZylvaniHitArea(child: content);
    }

    final body = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() {
        _hovered = false;
        _pressed = false;
      }),
      child: GestureDetector(
        key: widget.semanticsIdentifier != null
            ? ValueKey(widget.semanticsIdentifier!)
            : null,
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.98 : 1.0,
          duration: pressDuration,
          curve: ZylvaniPrimitiveMotion.emphasizedCurve,
          child: content,
        ),
      ),
    );

    return ListenableBuilder(
      listenable: widget.node,
      builder: (context, _) => Semantics(
        role: SemanticsRole.tab,
        selected: widget.selected,
        button: true,
        enabled: true,
        focusable: widget.stop,
        focused: widget.stop ? widget.node.hasFocus : null,
        label: widget.tab.label,
        identifier: widget.semanticsIdentifier,
        excludeSemantics: true,
        onTap: widget.onTap,
        onFocus: widget.stop ? widget.node.requestFocus : null,
        child: KeyboardFocusRing(
          radius: widget.radii.fullAll,
          child: Focus(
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
              if (key == LogicalKeyboardKey.enter ||
                  key == LogicalKeyboardKey.space) {
                widget.onTap();
                return KeyEventResult.handled;
              }
              return KeyEventResult.ignored;
            },
            child: body,
          ),
        ),
      ),
    );
  }
}
