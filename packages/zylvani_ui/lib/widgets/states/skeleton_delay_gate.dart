import 'dart:async';

import 'package:flutter/widgets.dart';

/// Holds [child] off-screen until [delay] elapses so fast loads never flash.
///
/// Loading skeletons appear after 150 ms by default (no flash for quick
/// responses). Cancels the timer on dispose.
class SkeletonDelayGate extends StatefulWidget {
  const SkeletonDelayGate({
    super.key,
    required this.child,
    this.delay = const Duration(milliseconds: 150),
  });

  /// Content to reveal after [delay].
  final Widget child;

  /// Time to wait before showing [child]. Defaults to 150 ms.
  final Duration delay;

  @override
  State<SkeletonDelayGate> createState() => _SkeletonDelayGateState();
}

class _SkeletonDelayGateState extends State<SkeletonDelayGate> {
  Timer? _timer;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.delay, () {
      if (!mounted) return;
      setState(() => _visible = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();
    return widget.child;
  }
}
