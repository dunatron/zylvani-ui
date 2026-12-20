import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';

/// Shows [tooltip] in the nearest [Overlay], anchored to [anchor] (in the
/// coordinate space of [child]), so hover readouts never take part in layout.
///
/// When [anchor] is null or [tooltip] is null the overlay is hidden. The
/// tooltip prefers to sit above the anchor, flips below when there is no room,
/// and is clamped inside the overlay so it never leaves the viewport.
class ChartHoverOverlay extends StatefulWidget {
  const ChartHoverOverlay({
    super.key,
    required this.child,
    required this.anchor,
    required this.tooltip,
    this.gap = 12,
  });

  final Widget child;
  final Offset? anchor;
  final Widget? tooltip;
  final double gap;

  @override
  State<ChartHoverOverlay> createState() => _ChartHoverOverlayState();
}

class _ChartHoverOverlayState extends State<ChartHoverOverlay> {
  final OverlayPortalController _portal = OverlayPortalController();
  final LayerLink _link = LayerLink();
  final GlobalKey _targetKey = GlobalKey();
  ScrollNotificationObserverState? _scrollObserver;
  bool _targetVisible = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final observer = ScrollNotificationObserver.maybeOf(context);
    if (observer != _scrollObserver) {
      _scrollObserver?.removeListener(_onScroll);
      _scrollObserver = observer;
      _scrollObserver?.addListener(_onScroll);
    }
  }

  @override
  void dispose() {
    _scrollObserver?.removeListener(_onScroll);
    super.dispose();
  }

  /// The readout lives in the root overlay, outside any scroll viewport's
  /// clip, so it must hide itself once its chart is scrolled out of view.
  void _onScroll(ScrollNotification notification) {
    final visible = _computeVisible();
    if (visible != _targetVisible && mounted) {
      setState(() => _targetVisible = visible);
    }
  }

  bool _computeVisible() {
    final target = _targetKey.currentContext?.findRenderObject();
    if (target is! RenderBox || !target.attached || !target.hasSize) {
      return true;
    }
    final rect = target.localToGlobal(Offset.zero) & target.size;
    Rect clip = Offset.zero & MediaQuery.sizeOf(context);
    RenderObject? node = target.parent;
    while (node != null) {
      if (node is RenderAbstractViewport ||
          (node is RenderBox && node.hasSize && _clips(node))) {
        final box = node as RenderBox;
        final r = box.localToGlobal(Offset.zero) & box.size;
        clip = clip.intersect(r);
      }
      node = node.parent;
    }
    return rect.overlaps(clip);
  }

  static bool _clips(RenderBox box) =>
      box is RenderClipRect ||
      box is RenderClipRRect ||
      box is RenderClipPath ||
      box is RenderPhysicalModel ||
      box is RenderPhysicalShape;

  /// The portal is shown once, after the first frame, and stays shown for the
  /// lifetime of this state. Showing or hiding an [OverlayPortal] marks the
  /// overlay dirty, which is illegal during build, so visibility of the
  /// readout is controlled by what the overlay child renders instead: it
  /// paints nothing while [ChartHoverOverlay.anchor] or
  /// [ChartHoverOverlay.tooltip] is null. Hover changes therefore never touch
  /// the portal lifecycle and cannot schedule repeated frames.
  bool _showScheduled = false;

  void _scheduleShow() {
    if (_showScheduled) return;
    _showScheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _showScheduled = false;
      if (!mounted || _portal.isShowing) return;
      _portal.show();
    });
  }

  @override
  void initState() {
    super.initState();
    _scheduleShow();
  }

  Widget _buildOverlay(BuildContext overlayContext) {
    final anchor = widget.anchor;
    final tooltip = widget.tooltip;
    if (anchor == null || tooltip == null) return const SizedBox.shrink();
    if (!_targetVisible) return const SizedBox.shrink();
    return Positioned.fill(
      child: IgnorePointer(
        child: CompositedTransformFollower(
          link: _link,
          showWhenUnlinked: false,
          targetAnchor: Alignment.topLeft,
          followerAnchor: Alignment.topLeft,
          child: CustomSingleChildLayout(
            delegate: _ChartTooltipLayout(anchor: anchor, gap: widget.gap),
            child: Material(type: MaterialType.transparency, child: tooltip),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return OverlayPortal(
      controller: _portal,
      overlayChildBuilder: _buildOverlay,
      child: KeyedSubtree(
        key: _targetKey,
        child: CompositedTransformTarget(link: _link, child: widget.child),
      ),
    );
  }
}

class _ChartTooltipLayout extends SingleChildLayoutDelegate {
  _ChartTooltipLayout({required this.anchor, required this.gap});

  final Offset anchor;
  final double gap;

  static const double _margin = 8;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final maxX = math.max(_margin, size.width - childSize.width - _margin);
    final x = (anchor.dx - childSize.width / 2).clamp(_margin, maxX).toDouble();
    var y = anchor.dy - childSize.height - gap;
    if (y < _margin) y = anchor.dy + gap;
    final maxY = math.max(_margin, size.height - childSize.height - _margin);
    y = y.clamp(_margin, maxY).toDouble();
    return Offset(x, y);
  }

  @override
  bool shouldRelayout(covariant _ChartTooltipLayout oldDelegate) =>
      oldDelegate.anchor != anchor || oldDelegate.gap != gap;
}

/// Standard Warm Obsidian readout bubble used by chart hover overlays.
class ChartTooltipBubble extends StatelessWidget {
  const ChartTooltipBubble({
    super.key,
    this.title,
    this.rows = const [],
    this.child,
    this.maxWidth = 320,
  });

  final String? title;
  final List<ChartTooltipRow> rows;
  final Widget? child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final isDark = theme.brightness == Brightness.dark;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: colors.raised,
          borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.md),
          border: Border.all(color: colors.border),
          boxShadow: [
            BoxShadow(
              color: colors.bg.withValues(alpha: isDark ? 0.55 : 0.14),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child:
            child ??
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null)
                  Text(
                    title!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: type.labelSm.copyWith(
                      color: colors.text,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                for (final row in rows)
                  Padding(
                    padding: EdgeInsets.only(top: title != null ? 3 : 0),
                    child: Text.rich(
                      TextSpan(
                        children: [
                          if (row.color != null)
                            WidgetSpan(
                              alignment: PlaceholderAlignment.middle,
                              child: Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: row.color,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ),
                            ),
                          TextSpan(
                            text: row.label,
                            style: type.caption.copyWith(
                              color: colors.textMuted,
                            ),
                          ),
                          const WidgetSpan(child: SizedBox(width: 10)),
                          TextSpan(
                            text: row.value,
                            style: type.monoSm.copyWith(
                              color: row.valueColor ?? colors.text,
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
      ),
    );
  }
}

/// One label/value line inside a [ChartTooltipBubble].
@immutable
class ChartTooltipRow {
  const ChartTooltipRow({
    required this.label,
    required this.value,
    this.color,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? color;
  final Color? valueColor;
}
