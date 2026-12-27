import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../../foundation/zylvani_reduce_motion.dart';
import '../overlays/app_tooltip.dart';

/// Controls which edge of a pane stays anchored when the pane shrinks below
/// [AppSplitPaneItem.minContentExtent] and stops resizing its inner content.
enum AppSplitPaneSlideAnchor {
  /// Smart default: the first pane anchors leading (left/top), the last pane
  /// anchors trailing (right/bottom), and middle panes anchor leading so
  /// content never shifts sideways while an adjacent pane slides over it.
  auto,

  /// Anchors content to the leading edge (left for horizontal, top for vertical)
  /// so the trailing neighbor slides over the trailing edge of this pane.
  leading,

  /// Anchors content to the trailing edge (right for horizontal, bottom for
  /// vertical) so the leading neighbor slides over the leading edge of this pane.
  trailing,
}

/// Configuration for a single pane in [AppSplitPane.multi].
class AppSplitPaneItem {
  const AppSplitPaneItem({
    required this.child,
    this.id,
    this.title,
    this.icon,
    this.initialFraction,
    this.minContentExtent,
    this.collapsible = true,
    this.slideAnchor = AppSplitPaneSlideAnchor.auto,
  }) : assert(
         initialFraction == null || initialFraction >= 0,
         'initialFraction must be non-negative',
       ),
       assert(
         minContentExtent == null || minContentExtent > 0,
         'minContentExtent must be positive',
       );

  /// Pane content widget.
  final Widget child;

  /// Optional stable identifier for semantics and debugging.
  final String? id;

  /// Optional human-readable title shown in collapsed-pane restore tooltips.
  final String? title;

  /// Optional icon associated with the pane.
  final IconData? icon;

  /// Optional starting fraction/weight. Normalized across all panes to sum to 1.0.
  /// When omitted, remaining weight is distributed equally across unspecified panes.
  final double? initialFraction;

  /// Exact extent (width for horizontal, height for vertical) at which this
  /// pane stops resizing its [child] and instead locks content size while the
  /// adjacent pane slides smoothly over top of it.
  ///
  /// Defaults to 220.0 for horizontal splits and 140.0 for vertical splits.
  final double? minContentExtent;

  /// Whether this pane can be dragged all the way to 0px (fully hidden).
  final bool collapsible;

  /// Edge anchor used while the pane is being covered below [minContentExtent].
  final AppSplitPaneSlideAnchor slideAnchor;
}

/// Imperative controller for reading and animating pane fractions in
/// [AppSplitPane.multi].
class AppSplitPaneController extends ChangeNotifier {
  AppSplitPaneController({List<double>? initialFractions})
    : _initialFractions = initialFractions == null
          ? const []
          : List<double>.unmodifiable(_normalizeStatic(initialFractions)),
      _fractions = initialFractions == null
          ? const []
          : List<double>.from(_normalizeStatic(initialFractions));

  List<double> _initialFractions;
  List<double> _fractions;
  final Map<int, double> _savedOpenFractions = <int, double>{};
  bool _animateNext = true;

  /// Current normalized fractions (one per pane, summing to 1.0).
  List<double> get fractions => List<double>.unmodifiable(_fractions);

  /// Whether the next state transition should animate smoothly.
  bool get shouldAnimateNext => _animateNext;

  /// Returns true if pane [index] is currently collapsed (extent ~0).
  bool isCollapsed(int index) {
    if (index < 0 || index >= _fractions.length) return false;
    return _fractions[index] <= 1e-4;
  }

  /// Internal binding called by [AppSplitPane] when initializing or updating
  /// pane count.
  void _attach(List<double> normalizedInitial) {
    _initialFractions = List<double>.unmodifiable(normalizedInitial);
    if (_fractions.length != normalizedInitial.length) {
      _fractions = List<double>.from(normalizedInitial);
      _savedOpenFractions.clear();
    }
  }

  /// Internal direct update used during live pointer drags (no animation).
  void _setLiveFractions(List<double> next) {
    _fractions = List<double>.from(next);
    _animateNext = false;
    notifyListeners();
  }

  /// Sets custom pane fractions (automatically normalized to sum to 1.0).
  void setFractions(List<double> next, {bool animate = true}) {
    if (next.length != _fractions.length || next.isEmpty) return;
    _fractions = _normalizeStatic(next);
    _animateNext = animate;
    notifyListeners();
  }

  /// Collapses pane [index] smoothly to 0.0, remembering its previous open
  /// fraction for [expand] and transferring its space to an adjacent pane.
  void collapse(int index, {bool animate = true}) {
    if (index < 0 || index >= _fractions.length || _fractions.length < 2) {
      return;
    }
    final current = _fractions[index];
    if (current <= 1e-4) return;

    _savedOpenFractions[index] = current;
    final next = List<double>.from(_fractions);
    next[index] = 0.0;

    final recipient = index < _fractions.length - 1 ? index + 1 : index - 1;
    next[recipient] += current;

    _fractions = _normalizeStatic(next);
    _animateNext = animate;
    notifyListeners();
  }

  /// Restores a collapsed pane [index] to [targetFraction], its last open
  /// fraction, or its initial fraction, borrowing proportionally from open panes.
  void expand(int index, {double? targetFraction, bool animate = true}) {
    if (index < 0 || index >= _fractions.length || _fractions.length < 2) {
      return;
    }
    final desired =
        (targetFraction ??
                _savedOpenFractions[index] ??
                (_initialFractions.length == _fractions.length
                    ? _initialFractions[index]
                    : 1.0 / _fractions.length))
            .clamp(0.12, 0.75);

    if (_fractions[index] >= desired - 1e-3) return;

    final delta = desired - _fractions[index];
    final next = List<double>.from(_fractions);
    final otherSum = next.asMap().entries.fold<double>(
      0.0,
      (sum, e) => e.key == index ? sum : sum + e.value,
    );

    if (otherSum <= 1e-4) {
      next[index] = 1.0;
    } else {
      final scale = ((otherSum - delta).clamp(0.0, otherSum)) / otherSum;
      for (var i = 0; i < next.length; i++) {
        if (i == index) {
          next[i] = desired;
        } else {
          next[i] *= scale;
        }
      }
    }

    _fractions = _normalizeStatic(next);
    _animateNext = animate;
    notifyListeners();
  }

  /// Toggles pane [index] between collapsed and expanded.
  void toggle(int index, {bool animate = true}) {
    if (isCollapsed(index)) {
      expand(index, animate: animate);
    } else {
      collapse(index, animate: animate);
    }
  }

  /// Restores all panes to their normalized initial fractions.
  void reset({bool animate = true}) {
    if (_initialFractions.isEmpty) return;
    _fractions = List<double>.from(_initialFractions);
    _animateNext = animate;
    notifyListeners();
  }

  void _rememberOpenFraction(int index, double fraction) {
    if (fraction > 0.05) {
      _savedOpenFractions[index] = fraction;
    }
  }

  static List<double> _normalizeStatic(List<double> raw) {
    if (raw.isEmpty) return const [];
    final clamped = raw.map((v) => v.isFinite && v > 0 ? v : 0.0).toList();
    final sum = clamped.fold<double>(0.0, (a, b) => a + b);
    if (sum <= 1e-6) {
      final eq = 1.0 / raw.length;
      return List<double>.filled(raw.length, eq);
    }
    return clamped.map((v) => v / sum).toList();
  }
}

/// Resizable Warm Obsidian split layout supporting both classic two-pane
/// splits ([AppSplitPane]) and N-pane IDE-grade workbenches
/// ([AppSplitPane.multi]) with stop-resizing slide-over-top physics, full
/// collapse to zero, progressive occlusion scrims & edge shadows, and
/// double-click collapse/restore.
class AppSplitPane extends StatefulWidget {
  /// Backwards-compatible two-pane horizontal split layout.
  AppSplitPane({
    super.key,
    required Widget left,
    required Widget right,
    double initialRatio = 0.45,
    double minRatio = 0.2,
    double maxRatio = 0.8,
    ValueChanged<double>? onRatioChanged,
    this.semanticsIdentifier,
  }) : assert(minRatio > 0 && maxRatio < 1 && minRatio < maxRatio),
       panes = [
         AppSplitPaneItem(
           id: 'left',
           child: left,
           initialFraction: initialRatio.clamp(minRatio, maxRatio),
           collapsible: false,
         ),
         AppSplitPaneItem(
           id: 'right',
           child: right,
           initialFraction: 1.0 - initialRatio.clamp(minRatio, maxRatio),
           collapsible: false,
         ),
       ],
       axis = Axis.horizontal,
       initialFractions = [
         initialRatio.clamp(minRatio, maxRatio),
         1.0 - initialRatio.clamp(minRatio, maxRatio),
       ],
       controller = null,
       collapseSnapThreshold = 0.0,
       onFractionsChanged = onRatioChanged == null
           ? null
           : ((fractions) => onRatioChanged(fractions.first)),
       _legacyTwoPane = true,
       _legacyMinRatio = minRatio,
       _legacyMaxRatio = maxRatio;

  /// Multi-pane workbench split layout supporting arbitrary pane counts,
  /// starting values with sensible defaults, stop-resizing slide-over-top
  /// physics below [AppSplitPaneItem.minContentExtent], full collapse to 0px,
  /// pushing across multiple panes, and controller-driven animations.
  const AppSplitPane.multi({
    super.key,
    required this.panes,
    this.axis = Axis.horizontal,
    this.initialFractions,
    this.controller,
    this.collapseSnapThreshold = 28.0,
    this.onFractionsChanged,
    this.semanticsIdentifier,
  }) : assert(
         panes.length >= 2,
         'AppSplitPane.multi requires at least 2 panes',
       ),
       _legacyTwoPane = false,
       _legacyMinRatio = 0.0,
       _legacyMaxRatio = 1.0;

  final List<AppSplitPaneItem> panes;
  final Axis axis;
  final List<double>? initialFractions;
  final AppSplitPaneController? controller;
  final double collapseSnapThreshold;
  final ValueChanged<List<double>>? onFractionsChanged;
  final String? semanticsIdentifier;

  final bool _legacyTwoPane;
  final double _legacyMinRatio;
  final double _legacyMaxRatio;

  @override
  State<AppSplitPane> createState() => _AppSplitPaneState();
}

class _AppSplitPaneState extends State<AppSplitPane>
    with SingleTickerProviderStateMixin {
  static const double _dividerHitExtent = 14.0;

  late AppSplitPaneController _controller;
  bool _ownsController = false;

  late final AnimationController _animController;
  List<double> _animFrom = const [];
  List<double> _animTo = const [];
  late List<double> _displayedFractions;

  int? _hoveredDivider;
  int? _draggingDivider;
  List<double>? _preDragFractions;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: ZylvaniPrimitiveMotion.normal,
    )..addListener(_onAnimTick);

    _bindController(widget.controller);
    _displayedFractions = List<double>.from(_controller.fractions);
  }

  List<double> _computeInitialFractions() {
    final count = widget.panes.length;
    if (widget.initialFractions != null &&
        widget.initialFractions!.length == count) {
      return AppSplitPaneController._normalizeStatic(widget.initialFractions!);
    }

    final specified = <int, double>{};
    var specifiedSum = 0.0;
    for (var i = 0; i < count; i++) {
      final f = widget.panes[i].initialFraction;
      if (f != null) {
        specified[i] = f;
        specifiedSum += f;
      }
    }

    if (specified.isEmpty) {
      return List<double>.filled(count, 1.0 / count);
    }

    final unspecifiedCount = count - specified.length;
    final remaining = unspecifiedCount > 0
        ? math.max(0.0, 1.0 - specifiedSum)
        : 0.0;
    final fillValue = unspecifiedCount > 0
        ? (remaining > 1e-4 ? remaining / unspecifiedCount : 1.0 / count)
        : 0.0;

    final raw = List<double>.generate(count, (i) => specified[i] ?? fillValue);
    return AppSplitPaneController._normalizeStatic(raw);
  }

  void _bindController(AppSplitPaneController? external) {
    final initial = _computeInitialFractions();
    if (external != null) {
      _controller = external;
      _ownsController = false;
    } else {
      _controller = AppSplitPaneController(initialFractions: initial);
      _ownsController = true;
    }
    _controller._attach(initial);
    _controller.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(covariant AppSplitPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _controller.removeListener(_onControllerChanged);
      if (_ownsController) {
        _controller.dispose();
      }
      _bindController(widget.controller);
      _displayedFractions = List<double>.from(_controller.fractions);
    } else if (oldWidget.panes.length != widget.panes.length) {
      _controller._attach(_computeInitialFractions());
      _displayedFractions = List<double>.from(_controller.fractions);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    if (_ownsController) {
      _controller.dispose();
    }
    _animController.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    final target = _controller.fractions;
    final reduceMotion = mounted && zylvaniReduceMotionOf(context);

    if (!_controller.shouldAnimateNext ||
        reduceMotion ||
        _displayedFractions.length != target.length) {
      _animController.stop();
      setState(() {
        _displayedFractions = List<double>.from(target);
      });
    } else {
      _animFrom = List<double>.from(_displayedFractions);
      _animTo = List<double>.from(target);
      _animController.forward(from: 0.0);
    }
    widget.onFractionsChanged?.call(List<double>.unmodifiable(target));
  }

  void _onAnimTick() {
    if (_animFrom.length != _animTo.length) return;
    final t = ZylvaniPrimitiveMotion.emphasizedCurve.transform(
      _animController.value,
    );
    setState(() {
      _displayedFractions = List<double>.generate(
        _animTo.length,
        (i) => _animFrom[i] + (_animTo[i] - _animFrom[i]) * t,
      );
    });
  }

  double _defaultMinContentExtent(int index) {
    return widget.panes[index].minContentExtent ??
        (widget.axis == Axis.horizontal ? 220.0 : 140.0);
  }

  double _minAllowedFraction(int index, double availableExtent) {
    if (widget._legacyTwoPane) {
      return index == 0
          ? widget._legacyMinRatio
          : (1.0 - widget._legacyMaxRatio);
    }
    final pane = widget.panes[index];
    if (pane.collapsible) return 0.0;
    if (availableExtent <= 0) return 0.0;
    final minPx = _defaultMinContentExtent(index);
    return (minPx / availableExtent).clamp(0.0, 0.85);
  }

  void _handleDragStart(int dividerIndex) {
    _animController.stop();
    _preDragFractions = List<double>.from(_displayedFractions);
    setState(() => _draggingDivider = dividerIndex);
  }

  void _handleDragUpdate(
    int dividerIndex,
    double deltaPx,
    double availableExtent,
  ) {
    if (availableExtent <= 0 || deltaPx.abs() < 1e-4) return;
    final deltaFrac = deltaPx / availableExtent;
    final next = List<double>.from(_displayedFractions);

    if (widget._legacyTwoPane) {
      final updated = (next[0] + deltaFrac).clamp(
        widget._legacyMinRatio,
        widget._legacyMaxRatio,
      );
      if ((updated - next[0]).abs() > 1e-5) {
        next[0] = updated;
        next[1] = 1.0 - updated;
        _controller._setLiveFractions(next);
      }
      return;
    }

    if (deltaFrac > 0) {
      var remaining = deltaFrac;
      var gained = 0.0;
      for (var j = dividerIndex + 1; j < next.length && remaining > 1e-6; j++) {
        final minF = _minAllowedFraction(j, availableExtent);
        final availableToGive = math.max(0.0, next[j] - minF);
        final taken = math.min(remaining, availableToGive);
        next[j] -= taken;
        remaining -= taken;
        gained += taken;
      }
      if (gained > 1e-6) {
        next[dividerIndex] += gained;
        _controller._setLiveFractions(next);
      }
    } else {
      var remaining = -deltaFrac;
      var gained = 0.0;
      for (var j = dividerIndex; j >= 0 && remaining > 1e-6; j--) {
        final minF = _minAllowedFraction(j, availableExtent);
        final availableToGive = math.max(0.0, next[j] - minF);
        final taken = math.min(remaining, availableToGive);
        next[j] -= taken;
        remaining -= taken;
        gained += taken;
      }
      if (gained > 1e-6) {
        next[dividerIndex + 1] += gained;
        _controller._setLiveFractions(next);
      }
    }
  }

  void _handleDragEnd(int dividerIndex, double availableExtent) {
    final pre = _preDragFractions;
    _preDragFractions = null;
    setState(() => _draggingDivider = null);

    if (widget._legacyTwoPane ||
        availableExtent <= 0 ||
        widget.collapseSnapThreshold <= 0) {
      return;
    }

    final next = List<double>.from(_displayedFractions);
    var snapped = false;

    for (var i = 0; i < next.length; i++) {
      if (!widget.panes[i].collapsible) continue;
      final extent = next[i] * availableExtent;
      if (extent > 0.5 && extent < widget.collapseSnapThreshold) {
        if (pre != null && i < pre.length) {
          _controller._rememberOpenFraction(i, pre[i]);
        }
        final freed = next[i];
        next[i] = 0.0;
        final recipient = i <= dividerIndex
            ? math.min(next.length - 1, i + 1)
            : math.max(0, i - 1);
        next[recipient] += freed;
        snapped = true;
      }
    }

    if (snapped) {
      _controller.setFractions(next, animate: true);
    }
  }

  void _handleDoubleTapDivider(int dividerIndex) {
    if (widget._legacyTwoPane) {
      _controller.reset(animate: true);
      return;
    }

    final leftIdx = dividerIndex;
    final rightIdx = dividerIndex + 1;

    if (_controller.isCollapsed(leftIdx)) {
      _controller.expand(leftIdx, animate: true);
      return;
    }
    if (_controller.isCollapsed(rightIdx)) {
      _controller.expand(rightIdx, animate: true);
      return;
    }

    if (leftIdx == 0 && widget.panes[0].collapsible) {
      _controller.collapse(0, animate: true);
    } else if (rightIdx == widget.panes.length - 1 &&
        widget.panes[rightIdx].collapsible) {
      _controller.collapse(rightIdx, animate: true);
    } else {
      _controller.reset(animate: true);
    }
  }

  void _handleKeyboardNudge(
    int dividerIndex,
    double deltaPx,
    double availableExtent,
  ) {
    if (availableExtent <= 0) return;
    final leftIdx = dividerIndex;
    final rightIdx = dividerIndex + 1;
    // If nudging to expand a collapsed adjacent pane, restore it cleanly.
    if (!widget._legacyTwoPane) {
      if (deltaPx > 0 && _displayedFractions[leftIdx] <= 1e-4) {
        _controller.expand(leftIdx, animate: true);
        return;
      }
      if (deltaPx < 0 && _displayedFractions[rightIdx] <= 1e-4) {
        _controller.expand(rightIdx, animate: true);
        return;
      }
    }
    _handleDragStart(dividerIndex);
    _handleDragUpdate(dividerIndex, deltaPx, availableExtent);
    _preDragFractions = null;
    if (_draggingDivider != null) {
      setState(() => _draggingDivider = null);
    }
  }

  AppSplitPaneSlideAnchor _resolveAnchor(int index) {
    final configured = widget.panes[index].slideAnchor;
    if (configured != AppSplitPaneSlideAnchor.auto) return configured;
    if (index == widget.panes.length - 1) {
      return AppSplitPaneSlideAnchor.trailing;
    }
    return AppSplitPaneSlideAnchor.leading;
  }

  Widget _buildPane({
    required BuildContext context,
    required int index,
    required double slotExtent,
    required bool isHorizontal,
  }) {
    final item = widget.panes[index];
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;

    if (slotExtent <= 0.5) {
      return KeyedSubtree(
        key: ValueKey('split-pane-$index'),
        child: const SizedBox.shrink(),
      );
    }

    if (widget._legacyTwoPane) {
      return KeyedSubtree(
        key: ValueKey('split-pane-$index'),
        child: RepaintBoundary(
          child: SizedBox(
            width: isHorizontal ? slotExtent : null,
            height: isHorizontal ? null : slotExtent,
            child: item.child,
          ),
        ),
      );
    }

    final minContent = _defaultMinContentExtent(index);
    if (slotExtent >= minContent - 0.5) {
      return KeyedSubtree(
        key: ValueKey('split-pane-$index'),
        child: RepaintBoundary(
          child: SizedBox(
            width: isHorizontal ? slotExtent : null,
            height: isHorizontal ? null : slotExtent,
            child: item.child,
          ),
        ),
      );
    }

    final anchor = _resolveAnchor(index);
    final isLeadingAnchor = anchor == AppSplitPaneSlideAnchor.leading;
    final alignment = isHorizontal
        ? (isLeadingAnchor ? Alignment.centerLeft : Alignment.centerRight)
        : (isLeadingAnchor ? Alignment.topCenter : Alignment.bottomCenter);

    final occlusion = (1.0 - (slotExtent / minContent)).clamp(0.0, 1.0);
    final shadowExtent = math.min(24.0, slotExtent);

    final shadowGradient = isHorizontal
        ? LinearGradient(
            begin: isLeadingAnchor
                ? Alignment.centerRight
                : Alignment.centerLeft,
            end: isLeadingAnchor ? Alignment.centerLeft : Alignment.centerRight,
            colors: [
              colors.bg.withValues(alpha: occlusion * 0.58),
              colors.bg.withValues(alpha: 0.0),
            ],
          )
        : LinearGradient(
            begin: isLeadingAnchor
                ? Alignment.bottomCenter
                : Alignment.topCenter,
            end: isLeadingAnchor ? Alignment.topCenter : Alignment.bottomCenter,
            colors: [
              colors.bg.withValues(alpha: occlusion * 0.58),
              colors.bg.withValues(alpha: 0.0),
            ],
          );

    return KeyedSubtree(
      key: ValueKey('split-pane-$index'),
      child: SizedBox(
        width: isHorizontal ? slotExtent : null,
        height: isHorizontal ? null : slotExtent,
        child: ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(
                child: OverflowBox(
                  alignment: alignment,
                  minWidth: isHorizontal ? minContent : null,
                  maxWidth: isHorizontal ? minContent : null,
                  minHeight: isHorizontal ? null : minContent,
                  maxHeight: isHorizontal ? null : minContent,
                  child: item.child,
                ),
              ),
              IgnorePointer(
                child: ColoredBox(
                  color: colors.bg.withValues(alpha: occlusion * 0.36),
                ),
              ),
              Positioned(
                left: isHorizontal && !isLeadingAnchor ? 0 : null,
                right: isHorizontal && isLeadingAnchor ? 0 : null,
                top: !isHorizontal && !isLeadingAnchor ? 0 : null,
                bottom: !isHorizontal && isLeadingAnchor ? 0 : null,
                width: isHorizontal ? shadowExtent : null,
                height: isHorizontal ? null : shadowExtent,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(gradient: shadowGradient),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDivider({
    required BuildContext context,
    required int dividerIndex,
    required double availableExtent,
    required bool isHorizontal,
  }) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final duration = zylvaniReduceMotionOf(context)
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast;

    final hovered = _hoveredDivider == dividerIndex;
    final dragging = _draggingDivider == dividerIndex;
    final active = hovered || dragging;

    final leftCollapsed =
        !widget._legacyTwoPane && _displayedFractions[dividerIndex] <= 1e-4;
    final rightCollapsed =
        !widget._legacyTwoPane && _displayedFractions[dividerIndex + 1] <= 1e-4;
    final adjacentCollapsed = leftCollapsed || rightCollapsed;

    final collapsedTitle = leftCollapsed
        ? (widget.panes[dividerIndex].title ?? 'pane ${dividerIndex + 1}')
        : (rightCollapsed
              ? (widget.panes[dividerIndex + 1].title ??
                    'pane ${dividerIndex + 2}')
              : null);

    final handleColor = dragging
        ? colors.accent
        : (active
              ? colors.textMuted
              : (adjacentCollapsed
                    ? colors.accent.withValues(alpha: 0.75)
                    : colors.borderSubtle));

    final baseId = widget.semanticsIdentifier ?? 'app-split-pane';
    final dividerId = widget._legacyTwoPane
        ? '$baseId-divider'
        : '$baseId-divider-$dividerIndex';

    final grip = SizedBox(
      width: isHorizontal ? _dividerHitExtent : null,
      height: isHorizontal ? null : _dividerHitExtent,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedContainer(
            duration: duration,
            curve: ZylvaniPrimitiveMotion.emphasizedCurve,
            width: isHorizontal ? (active ? 2.0 : 1.0) : double.infinity,
            height: isHorizontal ? double.infinity : (active ? 2.0 : 1.0),
            color: handleColor.withValues(alpha: active ? 0.85 : 0.7),
          ),
          AnimatedContainer(
            duration: duration,
            curve: ZylvaniPrimitiveMotion.emphasizedCurve,
            width: isHorizontal
                ? (active ? 4.0 : (adjacentCollapsed ? 4.0 : 3.0))
                : (active ? 36.0 : (adjacentCollapsed ? 32.0 : 24.0)),
            height: isHorizontal
                ? (active ? 36.0 : (adjacentCollapsed ? 32.0 : 24.0))
                : (active ? 4.0 : (adjacentCollapsed ? 4.0 : 3.0)),
            decoration: BoxDecoration(
              color: handleColor,
              borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.pill),
            ),
          ),
        ],
      ),
    );

    // Always keep Tooltip inside GestureDetector with an invariant tree
    // structure so transitioning from collapsed (0px) to open (>0px) on the
    // first drag pixel never unmounts or remounts the GestureDetector.
    final tooltipMessage = (collapsedTitle != null && !dragging)
        ? 'Drag or double-click to reveal $collapsedTitle'
        : '';

    final interactive = GestureDetector(
      key: ValueKey('split-divider-gesture-$dividerIndex'),
      behavior: HitTestBehavior.opaque,
      onDoubleTap: () => _handleDoubleTapDivider(dividerIndex),
      onHorizontalDragStart: isHorizontal
          ? (_) => _handleDragStart(dividerIndex)
          : null,
      onHorizontalDragUpdate: isHorizontal
          ? (d) => _handleDragUpdate(dividerIndex, d.delta.dx, availableExtent)
          : null,
      onHorizontalDragEnd: isHorizontal
          ? (_) => _handleDragEnd(dividerIndex, availableExtent)
          : null,
      onHorizontalDragCancel: isHorizontal
          ? () {
              _preDragFractions = null;
              setState(() => _draggingDivider = null);
            }
          : null,
      onVerticalDragStart: !isHorizontal
          ? (_) => _handleDragStart(dividerIndex)
          : null,
      onVerticalDragUpdate: !isHorizontal
          ? (d) => _handleDragUpdate(dividerIndex, d.delta.dy, availableExtent)
          : null,
      onVerticalDragEnd: !isHorizontal
          ? (_) => _handleDragEnd(dividerIndex, availableExtent)
          : null,
      onVerticalDragCancel: !isHorizontal
          ? () {
              _preDragFractions = null;
              setState(() => _draggingDivider = null);
            }
          : null,
      child: AppTooltip(message: tooltipMessage, child: grip),
    );

    final mouseRegion = MouseRegion(
      cursor: isHorizontal
          ? SystemMouseCursors.resizeColumn
          : SystemMouseCursors.resizeRow,
      onEnter: (_) => setState(() => _hoveredDivider = dividerIndex),
      onExit: (_) {
        if (_hoveredDivider == dividerIndex) {
          setState(() => _hoveredDivider = null);
        }
      },
      child: interactive,
    );

    final focusableDivider = KeyboardFocusRing(
      radius: BorderRadius.circular(ZylvaniPrimitiveRadius.pill),
      child: Focus(
        onKeyEvent: (_, event) {
          if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
            return KeyEventResult.ignored;
          }
          final key = event.logicalKey;
          final decKey = isHorizontal
              ? LogicalKeyboardKey.arrowLeft
              : LogicalKeyboardKey.arrowUp;
          final incKey = isHorizontal
              ? LogicalKeyboardKey.arrowRight
              : LogicalKeyboardKey.arrowDown;
          if (key == decKey || key == incKey) {
            final stepPx = math.max(24.0, availableExtent * 0.04);
            final deltaPx = key == incKey ? stepPx : -stepPx;
            _handleKeyboardNudge(dividerIndex, deltaPx, availableExtent);
            return KeyEventResult.handled;
          }
          if (key == LogicalKeyboardKey.enter ||
              key == LogicalKeyboardKey.space ||
              key == LogicalKeyboardKey.home) {
            _handleDoubleTapDivider(dividerIndex);
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: mouseRegion,
      ),
    );

    return KeyedSubtree(
      key: ValueKey('split-divider-$dividerIndex'),
      child: ZylvaniTestSemantics(
        identifier: dividerId,
        label: collapsedTitle != null
            ? 'Reveal $collapsedTitle divider'
            : 'Resize divider',
        child: focusableDivider,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final isDark = theme.brightness == Brightness.dark;
    final isHorizontal = widget.axis == Axis.horizontal;

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-split-pane',
      label: 'Resizable split pane',
      container: true,
      explicitChildNodes: true,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.card),
          border: Border.all(
            color: isDark ? Colors.transparent : colors.borderSubtle,
          ),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final dividerCount = widget.panes.length - 1;
            final totalDividerExtent = dividerCount * _dividerHitExtent;
            final maxExtent = isHorizontal
                ? constraints.maxWidth
                : constraints.maxHeight;
            final available = (maxExtent - totalDividerExtent).clamp(
              0.0,
              double.infinity,
            );

            final children = <Widget>[];
            for (var i = 0; i < widget.panes.length; i++) {
              final slotExtent = available * _displayedFractions[i];
              children.add(
                _buildPane(
                  context: context,
                  index: i,
                  slotExtent: slotExtent,
                  isHorizontal: isHorizontal,
                ),
              );
              if (i < dividerCount) {
                children.add(
                  _buildDivider(
                    context: context,
                    dividerIndex: i,
                    availableExtent: available,
                    isHorizontal: isHorizontal,
                  ),
                );
              }
            }

            if (isHorizontal) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            );
          },
        ),
      ),
    );
  }
}
