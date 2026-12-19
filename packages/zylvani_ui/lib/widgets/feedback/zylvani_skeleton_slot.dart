import 'dart:async';

import 'package:flutter/material.dart';

import '../../theme/zylvani_tokens.dart';

/// Shows [skeleton] only after [ZylvaniMotion.skeletonDelay], then keeps it
/// for at least [ZylvaniMotion.skeletonMinShow].
class ZylvaniSkeletonSlot extends StatefulWidget {
  const ZylvaniSkeletonSlot({
    super.key,
    required this.loading,
    required this.skeleton,
    required this.child,
    this.sliver = false,
  });

  final bool loading;
  final Widget skeleton;
  final Widget child;
  final bool sliver;

  @override
  State<ZylvaniSkeletonSlot> createState() => _ZylvaniSkeletonSlotState();
}

class _ZylvaniSkeletonSlotState extends State<ZylvaniSkeletonSlot> {
  Timer? _timer;
  var _visible = false;
  DateTime? _shownAt;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.loading && !_visible && _timer == null) _scheduleShow();
  }

  @override
  void didUpdateWidget(ZylvaniSkeletonSlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.loading && !_visible) {
      _scheduleShow();
    } else if (!widget.loading && _visible) {
      _scheduleHide();
    } else if (!widget.loading) {
      _timer?.cancel();
      _timer = null;
      _visible = false;
      _shownAt = null;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _scheduleShow() {
    if (_timer != null || _visible) return;
    final delay = context.zylvaniMotion.skeletonDelay;
    if (delay == Duration.zero) {
      _visible = true;
      _shownAt = DateTime.now();
      return;
    }
    _timer = Timer(delay, () {
      _timer = null;
      if (!mounted || !widget.loading) return;
      setState(() {
        _visible = true;
        _shownAt = DateTime.now();
      });
    });
  }

  void _scheduleHide() {
    _timer?.cancel();
    _timer = null;
    final minShow = context.zylvaniMotion.skeletonMinShow;
    final shownAt = _shownAt;
    final elapsed = shownAt == null
        ? minShow
        : DateTime.now().difference(shownAt);
    final remaining = minShow - elapsed;
    if (remaining <= Duration.zero) {
      setState(() {
        _visible = false;
        _shownAt = null;
      });
      return;
    }
    _timer = Timer(remaining, () {
      _timer = null;
      if (!mounted || widget.loading) return;
      setState(() {
        _visible = false;
        _shownAt = null;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.loading && !_visible) {
      return widget.sliver
          ? const SliverToBoxAdapter(child: SizedBox.shrink())
          : const SizedBox.shrink();
    }
    if (_visible) return widget.skeleton;
    return widget.child;
  }
}
