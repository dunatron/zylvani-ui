import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show OverflowBoxFit;

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/tokens/breakpoints.dart';
import '../../theme/tokens/measure.dart';
import '../../theme/tokens/motion.dart';

/// One-line horizontal scroll that bleeds to the screen edge on phone.
///
/// Sit inside the page inset. [inset] pads the first item back to that edge
/// while [OverflowBox] lets the viewport reach the screen. A 24 px
/// [ShaderMask] fade (content → transparent) is built in on overflowing
/// edges at every width; pages must not wrap this with their own fade.
/// Pass [selectedIndex] to keep that child in view (jump on first layout,
/// animate after).
class AppScrollRow extends StatefulWidget {
  const AppScrollRow({
    super.key,
    required this.children,
    this.spacing = 0,
    this.selectedIndex,
    this.inset,
    this.semanticsRole,
  });

  final List<Widget> children;

  /// Role for the node that directly holds [children] (e.g.
  /// [SemanticsRole.tabBar]); it sits inside the scroll view.
  final SemanticsRole? semanticsRole;

  /// Gap between children. Zero when omitted.
  final double spacing;

  /// When set and in range, that child stays in view.
  final int? selectedIndex;

  /// Leading/trailing content pad. Defaults to [ZylvaniSpace.md] below 600,
  /// else 0 (no bleed on desktop).
  final double? inset;

  @override
  State<AppScrollRow> createState() => _AppScrollRowState();
}

class _AppScrollRowState extends State<AppScrollRow> {
  final _controller = ScrollController();
  final _keys = <GlobalKey>[];
  final _rowKey = GlobalKey();
  final _clipped = ValueNotifier<(bool, bool)>((false, false));
  var _didInitialReveal = false;
  var _inset = 0.0;
  var _visibleWidth = 0.0;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_syncClipped);
    _revealSelected(animate: false);
  }

  @override
  void didUpdateWidget(AppScrollRow old) {
    super.didUpdateWidget(old);
    if (old.selectedIndex != widget.selectedIndex) {
      _revealSelected(animate: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _clipped.dispose();
    super.dispose();
  }

  void _syncClipped() {
    if (!_controller.hasClients) return;
    final p = _controller.position;
    final visible = _visibleWidth;
    final contentWidth = _rowKey.currentContext?.size?.width;
    // OverflowBox can make the scroll viewport wider than the visible
    // row (phone bleed). Compare content to the visible width, not the
    // bloated viewport, or a sliver clip hides the fade.
    final content = contentWidth != null
        ? contentWidth + 2 * _inset
        : p.maxScrollExtent + p.viewportDimension;
    final overflowsVisible = visible > 0 && content > visible + 0.5;
    final canScroll = p.maxScrollExtent > 0.5;
    final start = canScroll ? p.pixels > p.minScrollExtent + 0.5 : false;
    final end = canScroll
        ? p.pixels < p.maxScrollExtent - 0.5
        : overflowsVisible;
    final next = (start, end);
    if (_clipped.value != next) _clipped.value = next;
  }

  void _revealSelected({required bool animate}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncClipped();
      final i = widget.selectedIndex;
      if (i == null || i < 0 || i >= _keys.length || !_controller.hasClients) {
        return;
      }
      final target = _keys[i].currentContext;
      if (target == null) return;
      final box = target.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) return;
      final position = _controller.position;
      final viewport = _visibleWidth > 0
          ? _visibleWidth
          : position.viewportDimension;
      if (viewport <= 0) return;

      final scrollContext = position.context.notificationContext;
      final scrollBox = scrollContext?.findRenderObject() as RenderBox?;
      if (scrollBox == null || !scrollBox.hasSize) return;
      final itemGlobal = box.localToGlobal(Offset.zero);
      final scrollGlobal = scrollBox.localToGlobal(Offset.zero);
      final itemLeftInViewport = itemGlobal.dx - scrollGlobal.dx;
      final itemRightInViewport = itemLeftInViewport + box.size.width;
      final edge = _inset;

      var offset = position.pixels;
      if (itemLeftInViewport < edge) {
        offset = position.pixels + itemLeftInViewport - edge;
      } else if (itemRightInViewport > viewport - edge) {
        offset = position.pixels + itemRightInViewport - (viewport - edge);
      }
      offset = offset.clamp(position.minScrollExtent, position.maxScrollExtent);

      if ((offset - position.pixels).abs() < 0.5) {
        _syncClipped();
        _didInitialReveal = true;
        return;
      }

      if (!animate || !_didInitialReveal) {
        _controller.jumpTo(offset);
        _syncClipped();
        _didInitialReveal = true;
        return;
      }
      _controller
          .animateTo(
            offset,
            duration: ZylvaniMotionTokens.normal,
            curve: ZylvaniMotionTokens.easeOut,
          )
          .then((_) {
            if (mounted) _syncClipped();
          });
      _didInitialReveal = true;
    });
  }

  void _onMetrics(ScrollMetricsNotification notification) {
    _syncClipped();
    if (!_didInitialReveal) {
      _revealSelected(animate: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    while (_keys.length < widget.children.length) {
      _keys.add(GlobalKey());
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final inset =
            widget.inset ??
            (width < ZylvaniBreakpoints.navigationPhoneMax
                ? ZylvaniSpace.pageGutter
                : 0.0);
        _inset = inset;
        _visibleWidth = width;
        final bleedWidth = width + 2 * inset;
        // Content can change width without new constraints (web fonts
        // arriving, a badge count). Re-check the fade on every size change
        // so a row that starts to overflow on desktop never hard-cuts.
        final row = NotificationListener<SizeChangedLayoutNotification>(
          onNotification: (_) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _syncClipped();
            });
            return true;
          },
          child: SizeChangedLayoutNotifier(
            child: KeyedSubtree(
              key: _rowKey,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < widget.children.length; i++) ...[
                    if (i > 0 && widget.spacing > 0)
                      SizedBox(width: widget.spacing),
                    KeyedSubtree(key: _keys[i], child: widget.children[i]),
                  ],
                ],
              ),
            ),
          ),
        );
        // Re-check overflow after this layout; web often skips an
        // initial ScrollMetricsNotification, which hid the fade on prod.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _syncClipped();
        });
        final view = NotificationListener<ScrollMetricsNotification>(
          onNotification: (notification) {
            _onMetrics(notification);
            return false;
          },
          child: SingleChildScrollView(
            key: const ValueKey('app-scroll-row'),
            controller: _controller,
            scrollDirection: Axis.horizontal,
            primary: false,
            clipBehavior: Clip.hardEdge,
            padding: EdgeInsets.symmetric(horizontal: inset),
            child: widget.semanticsRole == null
                ? row
                : Semantics(
                    container: true,
                    explicitChildNodes: true,
                    role: widget.semanticsRole,
                    child: row,
                  ),
          ),
        );
        Widget scroller = view;
        if (inset > 0) {
          // deferToChild: take the row's own height. The default (max) fit
          // asks for infinite height inside slivers and unbounded columns.
          scroller = OverflowBox(
            fit: OverflowBoxFit.deferToChild,
            minWidth: bleedWidth,
            maxWidth: bleedWidth,
            alignment: Alignment.center,
            child: SizedBox(width: bleedWidth, child: view),
          );
        }
        return SizedBox(
          width: width,
          child: ValueListenableBuilder<(bool, bool)>(
            valueListenable: _clipped,
            builder: (context, clipped, _) {
              // Clip to the visible width so a sliver cannot hide a fade
              // that lived on the OverflowBox bleed, and so the mask is
              // driven by the edges the user actually sees.
              final clippedChild = ClipRect(child: scroller);
              if (!clipped.$1 && !clipped.$2) return clippedChild;
              final mask = context.zylvaniColors.fg;
              return ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (rect) {
                  final f = (ZylvaniSpace.lg / rect.width).clamp(0.0, 0.5);
                  return LinearGradient(
                    colors: [
                      clipped.$1 ? mask.withValues(alpha: 0) : mask,
                      mask,
                      mask,
                      clipped.$2 ? mask.withValues(alpha: 0) : mask,
                    ],
                    stops: [0, f, 1 - f, 1],
                  ).createShader(rect);
                },
                child: clippedChild,
              );
            },
          ),
        );
      },
    );
  }
}
