import 'dart:async';

import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import 'app_kbd.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Crisp Warm Obsidian floating tooltip with optional [shortcutKeys] pill,
/// smooth fade + subtle scale entry on motion tokens, and zero Material visual noise.
/// Imperative handle for [AppTooltip], used when a parent gesture (for
/// example a breadcrumb long-press) owns the trigger instead of the tooltip.
class AppTooltipController {
  _AppTooltipState? _state;

  /// Shows the tooltip immediately. No-op when the tooltip is not mounted.
  void show() => _state?._showNow();

  /// Hides the tooltip.
  void hide() => _state?._hide();

  /// Whether the tooltip overlay is currently visible.
  bool get isShowing => _state?._portal.isShowing ?? false;

  /// Whether this controller is attached to a mounted [AppTooltip].
  bool get isAttached => _state != null;
}

class AppTooltip extends StatefulWidget {
  const AppTooltip({
    super.key,
    required this.message,
    required this.child,
    this.shortcutKeys,
    this.waitDuration = const Duration(milliseconds: 400),
    this.preferBelow = true,
    this.verticalOffset = 8.0,
    this.semanticsIdentifier,
    this.controller,
    this.maxWidth = 360,
  });

  final String message;
  final Widget child;
  final List<String>? shortcutKeys;
  final Duration waitDuration;
  final bool preferBelow;
  final double verticalOffset;
  final String? semanticsIdentifier;

  /// Optional imperative handle so a parent can show or hide this tooltip.
  final AppTooltipController? controller;

  /// Upper bound on the bubble width, before the viewport clamp.
  final double maxWidth;

  @override
  State<AppTooltip> createState() => _AppTooltipState();
}

class _AppTooltipState extends State<AppTooltip>
    with SingleTickerProviderStateMixin {
  final OverlayPortalController _portal = OverlayPortalController();
  static const double _viewportMargin = 8.0;
  late final AnimationController _anim;
  Timer? _delayTimer;

  @override
  void initState() {
    super.initState();
    widget.controller?._state = this;
    _anim = AnimationController(
      vsync: this,
      duration: ZylvaniPrimitiveMotion.fast,
    );
  }

  @override
  void didUpdateWidget(AppTooltip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      if (oldWidget.controller?._state == this) {
        oldWidget.controller?._state = null;
      }
      widget.controller?._state = this;
    }
  }

  @override
  void dispose() {
    if (widget.controller?._state == this) {
      widget.controller?._state = null;
    }
    _delayTimer?.cancel();
    _anim.dispose();
    super.dispose();
  }

  void _scheduleShow() {
    _delayTimer?.cancel();
    if (widget.waitDuration == Duration.zero) {
      _showNow();
      return;
    }
    _delayTimer = Timer(widget.waitDuration, _showNow);
  }

  void _showNow() {
    if (!mounted) return;
    final reduceMotion = zylvaniReduceMotionOf(context);
    if (!_portal.isShowing) {
      _portal.show();
    }
    if (reduceMotion) {
      _anim.value = 1.0;
    } else {
      _anim.forward();
    }
  }

  void _hide() {
    _delayTimer?.cancel();
    if (!_portal.isShowing) return;
    final reduceMotion = mounted && zylvaniReduceMotionOf(context);
    if (reduceMotion) {
      _anim.value = 0.0;
      _portal.hide();
      return;
    }
    _anim.reverse().then((_) {
      if (mounted &&
          _anim.status == AnimationStatus.dismissed &&
          _portal.isShowing) {
        _portal.hide();
      }
    });
  }

  Widget _buildOverlay(BuildContext context, OverlayChildLayoutInfo info) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final isDark = theme.isDark;
    final curved = CurvedAnimation(
      parent: _anim,
      curve: ZylvaniPrimitiveMotion.emphasizedCurve,
    );

    final viewportCap = info.overlaySize.width - _viewportMargin * 2;
    final maxWidth = viewportCap < widget.maxWidth
        ? viewportCap
        : widget.maxWidth;
    final targetRect = MatrixUtils.transformRect(
      info.childPaintTransform,
      Offset.zero & info.childSize,
    );
    return CustomSingleChildLayout(
      delegate: _AppTooltipPositionDelegate(
        target: targetRect,
        preferBelow: widget.preferBelow,
        verticalOffset: widget.verticalOffset,
        margin: _viewportMargin,
      ),
      child: IgnorePointer(
        child: FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
            alignment: widget.preferBelow
                ? Alignment.topCenter
                : Alignment.bottomCenter,
            child: Material(
              type: MaterialType.transparency,
              child: ZylvaniTestSemantics(
                identifier: widget.semanticsIdentifier != null
                    ? '${widget.semanticsIdentifier}-overlay'
                    : null,
                tooltip: widget.message,
                child: Container(
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: colors.raised,
                    borderRadius: BorderRadius.circular(
                      ZylvaniPrimitiveRadius.md,
                    ),
                    border: Border.all(color: colors.borderSubtle),
                    boxShadow: [
                      BoxShadow(
                        color: colors.bg.withValues(
                          alpha: isDark ? 0.55 : 0.14,
                        ),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          widget.message,
                          style: theme.typography.caption.copyWith(
                            color: colors.text,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      if (widget.shortcutKeys != null &&
                          widget.shortcutKeys!.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        AppShortcutHint(keys: widget.shortcutKeys!),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return OverlayPortal.overlayChildLayoutBuilder(
      controller: _portal,
      overlayChildBuilder: _buildOverlay,
      child: ZylvaniTestSemantics(
        identifier: widget.semanticsIdentifier,
        tooltip: widget.message,
        child: MouseRegion(
          onEnter: (_) => _scheduleShow(),
          onExit: (_) => _hide(),
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onLongPress: _showNow,
            onLongPressUp: _hide,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Positions the tooltip centred on its target, flipping to the other side
/// when the preferred side does not fit, and clamping it inside the overlay
/// with a small viewport margin so it never spills
/// past the viewport edges.
class _AppTooltipPositionDelegate extends SingleChildLayoutDelegate {
  const _AppTooltipPositionDelegate({
    required this.target,
    required this.preferBelow,
    required this.verticalOffset,
    required this.margin,
  });

  final Rect target;
  final bool preferBelow;
  final double verticalOffset;
  final double margin;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    return BoxConstraints.loose(
      constraints.biggest,
    ).deflate(EdgeInsets.all(margin));
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final maxX = size.width - margin - childSize.width;
    final x = (target.center.dx - childSize.width / 2).clamp(
      margin,
      maxX < margin ? margin : maxX,
    );

    final below = target.bottom + verticalOffset;
    final above = target.top - verticalOffset - childSize.height;
    final fitsBelow = below + childSize.height <= size.height - margin;
    final fitsAbove = above >= margin;
    double y;
    if (preferBelow) {
      y = fitsBelow || !fitsAbove ? below : above;
    } else {
      y = fitsAbove || !fitsBelow ? above : below;
    }
    final maxY = size.height - margin - childSize.height;
    y = y.clamp(margin, maxY < margin ? margin : maxY);
    return Offset(x.toDouble(), y);
  }

  @override
  bool shouldRelayout(_AppTooltipPositionDelegate oldDelegate) {
    return target != oldDelegate.target ||
        preferBelow != oldDelegate.preferBelow ||
        verticalOffset != oldDelegate.verticalOffset ||
        margin != oldDelegate.margin;
  }
}
