import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Visual surface treatment for [AppSurfaceCard].
enum AppSurfaceCardVariant {
  /// Borderless Warm Obsidian bento card on [ZylvaniSemanticColors.surface]
  /// (with a subtle hairline in Mono Light).
  bento,

  /// Elevated floating surface on [ZylvaniSemanticColors.raised].
  elevated,

  /// Outlined surface on [ZylvaniSemanticColors.surface] with a hairline border.
  outlined,
}

/// Composable Warm Obsidian surface card with optional header/footer slots,
/// smooth 180ms hover elevation when interactive, and :focus-visible ring.
class AppSurfaceCard extends StatefulWidget {
  const AppSurfaceCard({
    super.key,
    required this.child,
    this.variant = AppSurfaceCardVariant.bento,
    this.header,
    this.footer,
    this.padding = const EdgeInsets.all(20),
    this.radius,
    this.onTap,
    this.semanticsIdentifier,
    this.semanticLabel,
  });

  final Widget child;
  final AppSurfaceCardVariant variant;
  final Widget? header;
  final Widget? footer;
  final EdgeInsetsGeometry padding;
  final double? radius;
  final VoidCallback? onTap;
  final String? semanticsIdentifier;
  final String? semanticLabel;

  @override
  State<AppSurfaceCard> createState() => _AppSurfaceCardState();
}

class _AppSurfaceCardState extends State<AppSurfaceCard> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final isDark = theme.isDark;
    final interactive = widget.onTap != null;
    final duration = zylvaniReduceMotionOf(context)
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast;

    final baseBg = switch (widget.variant) {
      AppSurfaceCardVariant.bento => colors.surface,
      AppSurfaceCardVariant.elevated => colors.raised,
      AppSurfaceCardVariant.outlined => colors.surface,
    };

    final bg = interactive && _pressed
        ? Color.alphaBlend(colors.hoverOverlay.withValues(alpha: 0.16), baseBg)
        : (interactive && _hovered
              ? (widget.variant == AppSurfaceCardVariant.elevated
                    ? Color.alphaBlend(
                        colors.hoverOverlay.withValues(alpha: 0.1),
                        baseBg,
                      )
                    : colors.raised)
              : baseBg);

    final borderColor = switch (widget.variant) {
      AppSurfaceCardVariant.bento =>
        isDark
            ? (interactive && _hovered
                  ? colors.borderSubtle
                  : Colors.transparent)
            : colors.borderSubtle,
      AppSurfaceCardVariant.elevated =>
        interactive && _hovered ? colors.border : colors.borderSubtle,
      AppSurfaceCardVariant.outlined =>
        interactive && _hovered ? colors.borderStrong : colors.border,
    };

    final effectiveRadius = widget.radius ?? ZylvaniPrimitiveRadius.card;
    final borderRadius = BorderRadius.circular(effectiveRadius);

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.header != null) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: widget.header!,
          ),
          Divider(height: 1, thickness: 1, color: colors.borderSubtle),
        ],
        Padding(padding: widget.padding, child: widget.child),
        if (widget.footer != null) ...[
          Divider(height: 1, thickness: 1, color: colors.borderSubtle),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: widget.footer!,
          ),
        ],
      ],
    );

    final cardSurface = AnimatedContainer(
      duration: duration,
      curve: ZylvaniPrimitiveMotion.emphasizedCurve,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: borderRadius,
        border: Border.all(color: borderColor),
      ),
      child: content,
    );

    if (!interactive) {
      return ZylvaniTestSemantics(
        identifier: widget.semanticsIdentifier,
        label: widget.semanticLabel,
        container: true,
        child: cardSurface,
      );
    }

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier,
      label: widget.semanticLabel,
      button: true,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowHoverHighlight: (v) => setState(() => _hovered = v),
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap?.call();
              return null;
            },
          ),
        },
        child: KeyboardFocusRing(
          radius: borderRadius,
          focused: _focused,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap,
            onTapDown: (_) => setState(() => _pressed = true),
            onTapUp: (_) => setState(() => _pressed = false),
            onTapCancel: () => setState(() => _pressed = false),
            child: cardSurface,
          ),
        ),
      ),
    );
  }
}
