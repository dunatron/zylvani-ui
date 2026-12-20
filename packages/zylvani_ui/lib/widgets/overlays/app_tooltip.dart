import 'dart:async';

import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import 'app_kbd.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Crisp Warm Obsidian floating tooltip with optional [shortcutKeys] pill,
/// smooth fade + subtle scale entry on motion tokens, and zero Material visual noise.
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
  });

  final String message;
  final Widget child;
  final List<String>? shortcutKeys;
  final Duration waitDuration;
  final bool preferBelow;
  final double verticalOffset;
  final String? semanticsIdentifier;

  @override
  State<AppTooltip> createState() => _AppTooltipState();
}

class _AppTooltipState extends State<AppTooltip>
    with SingleTickerProviderStateMixin {
  final OverlayPortalController _portal = OverlayPortalController();
  final LayerLink _link = LayerLink();
  late final AnimationController _anim;
  Timer? _delayTimer;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: ZylvaniPrimitiveMotion.fast,
    );
  }

  @override
  void dispose() {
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

  Widget _buildOverlay(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final isDark = theme.isDark;
    final curved = CurvedAnimation(
      parent: _anim,
      curve: ZylvaniPrimitiveMotion.emphasizedCurve,
    );

    final targetAnchor = widget.preferBelow
        ? Alignment.bottomCenter
        : Alignment.topCenter;
    final followerAnchor = widget.preferBelow
        ? Alignment.topCenter
        : Alignment.bottomCenter;
    final dy = widget.preferBelow
        ? widget.verticalOffset
        : -widget.verticalOffset;

    return CompositedTransformFollower(
      link: _link,
      showWhenUnlinked: false,
      targetAnchor: targetAnchor,
      followerAnchor: followerAnchor,
      offset: Offset(0, dy),
      child: IgnorePointer(
        child: FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
            alignment: followerAnchor,
            child: Material(
              type: MaterialType.transparency,
              child: ZylvaniTestSemantics(
                identifier: widget.semanticsIdentifier != null
                    ? '${widget.semanticsIdentifier}-overlay'
                    : null,
                label: widget.message,
                child: Container(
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
                      Text(
                        widget.message,
                        style: theme.typography.caption.copyWith(
                          color: colors.text,
                          fontWeight: FontWeight.w500,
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
    return OverlayPortal(
      controller: _portal,
      overlayChildBuilder: _buildOverlay,
      child: CompositedTransformTarget(
        link: _link,
        child: ZylvaniTestSemantics(
          identifier: widget.semanticsIdentifier,
          label: widget.message,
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
      ),
    );
  }
}
