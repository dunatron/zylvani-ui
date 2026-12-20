import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Full-pill pagination bar with previous/next icon buttons, borderless tonal
/// active page pill, smart ellipsis truncation, and `:focus-visible` ring.
class AppPagination extends StatelessWidget {
  const AppPagination({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.onPageChanged,
    this.semanticsIdentifier,
  });

  /// 1-indexed current page.
  final int currentPage;
  final int totalPages;
  final ValueChanged<int> onPageChanged;
  final String? semanticsIdentifier;

  List<int?> _visiblePages() {
    if (totalPages <= 7) {
      return [for (var i = 1; i <= totalPages; i++) i];
    }
    final pages = <int?>[1];
    final start = (currentPage - 1).clamp(2, totalPages - 3);
    final end = (currentPage + 1).clamp(4, totalPages - 1);
    if (start > 2) pages.add(null);
    for (var i = start; i <= end; i++) {
      pages.add(i);
    }
    if (end < totalPages - 1) pages.add(null);
    pages.add(totalPages);
    return pages;
  }

  @override
  Widget build(BuildContext context) {
    if (totalPages <= 0) return const SizedBox.shrink();
    final current = currentPage.clamp(1, totalPages);
    final items = _visiblePages();

    return ZylvaniTestSemantics(
      identifier: semanticsIdentifier,
      label: 'Pagination, page $current of $totalPages',
      container: true,
      explicitChildNodes: true,
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _PagePillButton(
            icon: Icons.chevron_left_rounded,
            tooltip: 'Previous page',
            enabled: current > 1,
            selected: false,
            semanticsIdentifier: semanticsIdentifier != null
                ? '$semanticsIdentifier-prev'
                : null,
            onTap: () => onPageChanged(current - 1),
          ),
          for (final item in items)
            if (item == null)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: Text('…'),
              )
            else
              _PagePillButton(
                label: '$item',
                tooltip: 'Page $item',
                enabled: true,
                selected: item == current,
                semanticsIdentifier: semanticsIdentifier != null
                    ? '$semanticsIdentifier-page-$item'
                    : null,
                onTap: () => onPageChanged(item),
              ),
          _PagePillButton(
            icon: Icons.chevron_right_rounded,
            tooltip: 'Next page',
            enabled: current < totalPages,
            selected: false,
            semanticsIdentifier: semanticsIdentifier != null
                ? '$semanticsIdentifier-next'
                : null,
            onTap: () => onPageChanged(current + 1),
          ),
        ],
      ),
    );
  }
}

class _PagePillButton extends StatefulWidget {
  const _PagePillButton({
    this.label,
    this.icon,
    required this.tooltip,
    required this.enabled,
    required this.selected,
    required this.onTap,
    this.semanticsIdentifier,
  });

  final String? label;
  final IconData? icon;
  final String tooltip;
  final bool enabled;
  final bool selected;
  final VoidCallback onTap;
  final String? semanticsIdentifier;

  @override
  State<_PagePillButton> createState() => _PagePillButtonState();
}

class _PagePillButtonState extends State<_PagePillButton> {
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

    final activeBg = Color.alphaBlend(
      colors.text.withValues(alpha: isDark ? 0.12 : 0.09),
      colors.bg,
    );
    final hoverBg = colors.text.withValues(alpha: isDark ? 0.06 : 0.05);

    final bg = widget.selected
        ? activeBg
        : _hovered && widget.enabled
        ? hoverBg
        : Colors.transparent;

    final fg = !widget.enabled
        ? colors.textSubtle
        : widget.selected
        ? colors.text
        : colors.textMuted;

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier,
      label: widget.tooltip,
      button: true,
      selected: widget.selected,
      enabled: widget.enabled,
      child: KeyboardFocusRing(
        radius: BorderRadius.circular(theme.radii.full),
        child: Focus(
          canRequestFocus: widget.enabled,
          onKeyEvent: (_, event) {
            if (widget.enabled &&
                event is KeyDownEvent &&
                (event.logicalKey == LogicalKeyboardKey.enter ||
                    event.logicalKey == LogicalKeyboardKey.space)) {
              widget.onTap();
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          },
          child: MouseRegion(
            cursor: widget.enabled
                ? SystemMouseCursors.click
                : SystemMouseCursors.basic,
            onEnter: (_) => setState(() => _hovered = true),
            onExit: (_) => setState(() {
              _hovered = false;
              _pressed = false;
            }),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: widget.enabled
                  ? (_) => setState(() => _pressed = true)
                  : null,
              onTapUp: widget.enabled
                  ? (_) => setState(() => _pressed = false)
                  : null,
              onTapCancel: () => setState(() => _pressed = false),
              onTap: widget.enabled ? widget.onTap : null,
              child: AnimatedScale(
                scale: _pressed ? 0.96 : 1.0,
                duration: pressDuration,
                curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                child: AnimatedContainer(
                  duration: stateDuration,
                  curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(theme.radii.full),
                  ),
                  alignment: Alignment.center,
                  child: widget.icon != null
                      ? Icon(widget.icon, size: 18, color: fg)
                      : Text(
                          widget.label!,
                          style: type.labelSm.copyWith(
                            color: fg,
                            fontWeight: FontWeight.w500,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
