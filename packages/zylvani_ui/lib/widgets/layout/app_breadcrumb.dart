import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Single trail segment for [AppBreadcrumb].
class AppBreadcrumbSegment {
  const AppBreadcrumbSegment({
    required this.label,
    this.onTap,
    this.icon,
    this.semanticsIdentifier,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final String? semanticsIdentifier;
}

/// Interactive navigation trail with 180ms pill hover highlights, subtle
/// chevron separators, and true `:focus-visible` ring.
class AppBreadcrumb extends StatelessWidget {
  const AppBreadcrumb({
    super.key,
    required this.segments,
    this.semanticsIdentifier,
  });

  final List<AppBreadcrumbSegment> segments;
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final colors = ZylvaniTheme.of(context).colors;

    return ZylvaniTestSemantics(
      identifier: semanticsIdentifier,
      label: 'Breadcrumb',
      container: true,
      explicitChildNodes: true,
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 2,
        runSpacing: 4,
        children: [
          for (var i = 0; i < segments.length; i++) ...[
            if (i > 0)
              Icon(
                Icons.chevron_right_rounded,
                size: 16,
                color: colors.textSubtle,
              ),
            _BreadcrumbPill(
              segment: segments[i],
              isCurrent: i == segments.length - 1,
            ),
          ],
        ],
      ),
    );
  }
}

class _BreadcrumbPill extends StatefulWidget {
  const _BreadcrumbPill({required this.segment, required this.isCurrent});

  final AppBreadcrumbSegment segment;
  final bool isCurrent;

  @override
  State<_BreadcrumbPill> createState() => _BreadcrumbPillState();
}

class _BreadcrumbPillState extends State<_BreadcrumbPill> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final isDark = theme.brightness == Brightness.dark;
    final reducedMotion = zylvaniReduceMotionOf(context);
    final duration = reducedMotion
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast;
    final interactive = !widget.isCurrent && widget.segment.onTap != null;

    final hoverBg = colors.text.withValues(alpha: isDark ? 0.06 : 0.05);

    return ZylvaniTestSemantics(
      identifier: widget.segment.semanticsIdentifier,
      label: widget.segment.label,
      button: interactive,
      child: KeyboardFocusRing(
        radius: BorderRadius.circular(theme.radii.full),
        child: Focus(
          canRequestFocus: interactive,
          onKeyEvent: (_, event) {
            if (interactive &&
                event is KeyDownEvent &&
                (event.logicalKey == LogicalKeyboardKey.enter ||
                    event.logicalKey == LogicalKeyboardKey.space)) {
              widget.segment.onTap!();
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          },
          child: MouseRegion(
            cursor: interactive
                ? SystemMouseCursors.click
                : SystemMouseCursors.basic,
            onEnter: (_) => setState(() => _hovered = true),
            onExit: (_) => setState(() => _hovered = false),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: interactive ? widget.segment.onTap : null,
              child: AnimatedContainer(
                duration: duration,
                curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _hovered && interactive ? hoverBg : Colors.transparent,
                  borderRadius: BorderRadius.circular(theme.radii.full),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.segment.icon != null) ...[
                      Icon(
                        widget.segment.icon,
                        size: 14,
                        color: widget.isCurrent
                            ? colors.text
                            : colors.textMuted,
                      ),
                      const SizedBox(width: 5),
                    ],
                    Flexible(
                      child: Text(
                        widget.segment.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: type.labelSm.copyWith(
                          color: widget.isCurrent
                              ? colors.text
                              : (_hovered ? colors.text : colors.textMuted),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
