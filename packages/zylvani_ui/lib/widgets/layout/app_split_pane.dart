import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';

/// Resizable two-pane horizontal Warm Obsidian split layout with an
/// interactive hairline divider handle that subtly widens and brightens on
/// hover and drag.
class AppSplitPane extends StatefulWidget {
  const AppSplitPane({
    super.key,
    required this.left,
    required this.right,
    this.initialRatio = 0.45,
    this.minRatio = 0.2,
    this.maxRatio = 0.8,
    this.onRatioChanged,
    this.semanticsIdentifier,
  }) : assert(minRatio > 0 && maxRatio < 1 && minRatio < maxRatio);

  final Widget left;
  final Widget right;
  final double initialRatio;
  final double minRatio;
  final double maxRatio;
  final ValueChanged<double>? onRatioChanged;
  final String? semanticsIdentifier;

  @override
  State<AppSplitPane> createState() => _AppSplitPaneState();
}

class _AppSplitPaneState extends State<AppSplitPane> {
  late double _ratio;
  bool _hovered = false;
  bool _dragging = false;

  @override
  void initState() {
    super.initState();
    _ratio = widget.initialRatio.clamp(widget.minRatio, widget.maxRatio);
  }

  void _updateRatio(double deltaDx, double totalWidth) {
    if (totalWidth <= 0) return;
    final next = (_ratio + deltaDx / totalWidth).clamp(
      widget.minRatio,
      widget.maxRatio,
    );
    if ((next - _ratio).abs() > 1e-4) {
      setState(() => _ratio = next);
      widget.onRatioChanged?.call(next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final isDark = theme.brightness == Brightness.dark;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 180);

    final active = _hovered || _dragging;
    final handleColor = _dragging
        ? colors.accent
        : (_hovered ? colors.textMuted : colors.borderSubtle);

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
            const dividerHitWidth = 14.0;
            final available = (constraints.maxWidth - dividerHitWidth).clamp(
              0.0,
              double.infinity,
            );
            final leftWidth = available * _ratio;
            final rightWidth = available - leftWidth;

            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(width: leftWidth, child: widget.left),
                ZylvaniTestSemantics(
                  identifier:
                      '${widget.semanticsIdentifier ?? 'app-split-pane'}-divider',
                  label: 'Resize divider',
                  child: MouseRegion(
                    cursor: SystemMouseCursors.resizeColumn,
                    onEnter: (_) => setState(() => _hovered = true),
                    onExit: (_) => setState(() => _hovered = false),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onHorizontalDragStart: (_) =>
                          setState(() => _dragging = true),
                      onHorizontalDragUpdate: (d) =>
                          _updateRatio(d.delta.dx, available),
                      onHorizontalDragEnd: (_) =>
                          setState(() => _dragging = false),
                      onHorizontalDragCancel: () =>
                          setState(() => _dragging = false),
                      child: SizedBox(
                        width: dividerHitWidth,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // Full-height hairline
                            AnimatedContainer(
                              duration: duration,
                              curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                              width: active ? 2.0 : 1.0,
                              color: handleColor.withValues(
                                alpha: active ? 0.85 : 0.7,
                              ),
                            ),
                            // Centered pill grip indicator
                            AnimatedContainer(
                              duration: duration,
                              curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                              width: active ? 4.0 : 3.0,
                              height: active ? 36.0 : 24.0,
                              decoration: BoxDecoration(
                                color: handleColor,
                                borderRadius: BorderRadius.circular(
                                  ZylvaniPrimitiveRadius.pill,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: rightWidth, child: widget.right),
              ],
            );
          },
        ),
      ),
    );
  }
}
