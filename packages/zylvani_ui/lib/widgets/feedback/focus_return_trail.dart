import 'dart:async';

import 'package:flutter/material.dart';

import '../../theme/zylvani_tokens.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Temporary 2px accent left bar after focus returns to a row from a detail.
///
/// Distinct from permanent selected/focus chrome and from [flashZylvaniFocus]
/// (full-border overlay). Hold is always 2s; fade uses [ZylvaniMotion.slow]
/// with the exit curve — reduced motion (via [zylvaniReduceMotionOf]
/// / [BuildContext.zylvaniMotion]) shortens the fade only.
class FocusReturnTrail extends StatefulWidget {
  const FocusReturnTrail({
    super.key,
    required this.active,
    required this.child,
    this.onExpired,
  });

  /// When true, shows the trail (hold then fade). Parent clears this via
  /// [onExpired] after the cue finishes.
  final bool active;

  final Widget child;

  /// Called once the fade completes so the parent can clear [active].
  final VoidCallback? onExpired;

  @override
  State<FocusReturnTrail> createState() => _FocusReturnTrailState();
}

class _FocusReturnTrailState extends State<FocusReturnTrail>
    with SingleTickerProviderStateMixin {
  static const _hold = Duration(seconds: 2);

  late final AnimationController _fade;
  Timer? _holdTimer;
  bool _showing = false;

  @override
  void initState() {
    super.initState();
    _fade = AnimationController(
      vsync: this,
      duration: ZylvaniMotion.standardMotion.slow,
      value: 0,
    );
    _fade.addStatusListener(_onFadeStatus);
    if (widget.active) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.active) _arm();
      });
    }
  }

  @override
  void didUpdateWidget(FocusReturnTrail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      _arm();
    } else if (!widget.active && oldWidget.active) {
      _disarm();
    }
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _fade.removeStatusListener(_onFadeStatus);
    _fade.dispose();
    super.dispose();
  }

  void _onFadeStatus(AnimationStatus status) {
    if (status != AnimationStatus.dismissed) return;
    if (!_showing) return;
    setState(() => _showing = false);
    widget.onExpired?.call();
  }

  void _arm() {
    _holdTimer?.cancel();
    final motion = context.zylvaniMotion;
    _fade.duration = motion.slow;
    _fade.value = 1;
    setState(() => _showing = true);
    _holdTimer = Timer(_hold, () {
      if (!mounted || !widget.active) return;
      _fade.animateBack(0, curve: motion.exit);
    });
  }

  void _disarm() {
    _holdTimer?.cancel();
    _holdTimer = null;
    final wasShowing = _showing;
    _showing = false;
    _fade.stop();
    _fade.value = 0;
    if (wasShowing) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (_showing)
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: ZylvaniStates.focusRingWidth,
            child: IgnorePointer(
              child: FadeTransition(
                opacity: _fade,
                child: ColoredBox(color: context.zylvaniColors.accent),
              ),
            ),
          ),
      ],
    );
  }
}
