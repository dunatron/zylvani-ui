import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../buttons/app_button.dart';
import '../buttons/app_button_variant.dart';
import '../buttons/app_icon_button.dart';
import 'app_overflow_menu.dart';
import 'page_action.dart';
import 'zylvani_layout.dart';
import '../shell/shell_a11y.dart';

/// Single-row page toolbar. Never wraps; leftover [PageAction]s go to More.
class PageActionBar extends StatelessWidget {
  const PageActionBar({
    super.key,
    required this.actions,
    this.align = PageActionAlign.start,
    this.overflowTriggerSemanticsIdentifier,
  });

  final List<PageAction> actions;
  final PageActionAlign align;

  /// Walk id for the More trigger. Defaults to [shellOverflowMenuTriggerSemanticsIdentifier].
  final String? overflowTriggerSemanticsIdentifier;

  static const double moreWidth = 44;

  /// More / icon-only slot. Desktop paints 32; phone uses the 48
  /// touch target. Using the painted size keeps Fix labelled at
  /// 1024+56 instead of over-reserving 44 and wrapping.
  static double moreWidthOf(BuildContext context) =>
      context.zylvaniWindowLayout.minTouchTarget;

  @override
  Widget build(BuildContext context) {
    if (actions.isEmpty) return const SizedBox.shrink();

    final spacing = context.zylvaniSpacing;
    final gap = spacing.s2;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : ZylvaniLayout.of(context).width;
        final packed = packPageActions(
          actions: actions,
          maxWidth: maxWidth,
          gap: gap,
          moreWidth: moreWidthOf(context),
          widthOf: (action) => measurePageActionWidth(context, action),
        );

        final bar = Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: align == PageActionAlign.end
              ? MainAxisAlignment.end
              : MainAxisAlignment.start,
          children: [
            for (var i = 0; i < packed.visible.length; i++) ...[
              if (i > 0) SizedBox(width: gap),
              if (packed.visible[i].fill)
                Expanded(child: _VisibleAction(action: packed.visible[i]))
              else
                _VisibleAction(action: packed.visible[i]),
            ],
            if (packed.overflow.isNotEmpty) ...[
              if (packed.visible.isNotEmpty) SizedBox(width: gap),
              AppOverflowMenu(
                triggerSemanticsIdentifier:
                    overflowTriggerSemanticsIdentifier ??
                    shellOverflowMenuTriggerSemanticsIdentifier,
                items: [
                  for (final action in packed.overflow)
                    AppOverflowMenuItem(
                      label: action.label,
                      onPressed: action.onPressed,
                      icon: action.icon,
                      iconWidget: action.iconWidget,
                      danger:
                          action.danger ||
                          action.variant == AppButtonVariant.danger,
                      group: action.group,
                      semanticsIdentifier: action.semanticsIdentifier,
                    ),
                ],
              ),
            ],
          ],
        );

        if (packed.overflow.isEmpty) return bar;

        // Headless web capture reads the semantics tree without opening More.
        return Stack(
          clipBehavior: Clip.none,
          children: [
            bar,
            Positioned(
              left: -10000,
              top: 0,
              width: 1,
              height: 1,
              child: ExcludeSemantics(
                excluding: false,
                child: ClipRect(
                  clipBehavior: Clip.none,
                  child: Semantics(
                    container: true,
                    explicitChildNodes: true,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        for (final action in packed.overflow)
                          if (action.display != PageActionDisplay.overflowOnly)
                            PageActionOverflowProbe(action: action),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Intrinsic width used by [packPageActions] for a visible [PageAction].
double measurePageActionWidth(BuildContext context, PageAction action) {
  if (action.display == PageActionDisplay.icon) {
    return PageActionBar.moreWidthOf(context);
  }
  if (action.child != null) {
    return action.childWidth ?? 160;
  }

  final spacing = context.zylvaniSpacing;
  final typography = context.zylvaniTypography;
  final style = switch (action.size) {
    AppButtonSize.sm => typography.labelSm,
    AppButtonSize.md || AppButtonSize.compact => typography.bodyStrong,
    AppButtonSize.lg => typography.title,
  };
  final painter = TextPainter(
    text: TextSpan(text: action.label, style: style),
    textDirection: Directionality.of(context),
    maxLines: 1,
  )..layout();

  final hPad = switch (action.size) {
    AppButtonSize.sm => spacing.s3,
    AppButtonSize.md || AppButtonSize.compact => spacing.s4,
    AppButtonSize.lg => spacing.s6,
  };
  var width = painter.width + hPad * 2;
  if (action.icon != null || action.iconWidget != null) {
    final iconSize = switch (action.size) {
      AppButtonSize.sm => 14.0,
      AppButtonSize.md || AppButtonSize.compact => 16.0,
      AppButtonSize.lg => 18.0,
    };
    width += iconSize + spacing.s2;
  }
  if (action.variant == AppButtonVariant.secondary) {
    width += 2;
  }
  // AI face is a 1px gradient pad around the button.
  if (action.variant == AppButtonVariant.ai) {
    width += 2;
  }
  if (action.onSplit != null) width += 36;
  return width;
}

class _VisibleAction extends StatelessWidget {
  const _VisibleAction({required this.action});

  final PageAction action;

  @override
  Widget build(BuildContext context) {
    if (action.child != null) {
      return Semantics(
        button: true,
        label: action.label,
        identifier: action.semanticsIdentifier,
        enabled: action.onPressed != null && !action.loading,
        onTap: action.loading ? null : action.onPressed,
        child: ExcludeSemantics(
          child: PageActionDisplayScope(
            display: action.display,
            child: action.child!,
          ),
        ),
      );
    }
    final Widget control;
    if (action.display == PageActionDisplay.icon) {
      control = AppIconButton(
        icon: action.icon,
        iconWidget: action.iconWidget,
        tooltip: action.label,
        outlined: action.outlined,
        onPressed: action.onPressed,
        semanticsIdentifier: action.semanticsIdentifier,
      );
    } else {
      control = AppButton(
        key: action.actionKey,
        label: action.label,
        onPressed: action.onPressed,
        icon: action.icon,
        iconWidget: action.iconWidget,
        variant: action.variant,
        size: action.size,
        loading: action.loading,
        expanded: action.fill,
        onSplit: action.onSplit,
        focusNode: action.focusNode,
        semanticsIdentifier: action.semanticsIdentifier,
      );
    }
    // Live ba0a2313: null onPressed alone did not stop Esc-alone → /alerts/new
    // with pointer on Create alert. Absorb pointer while disabled so hover /
    // synthetic clicks cannot activate the control.
    if (action.onPressed == null && !action.loading) {
      return AbsorbPointer(child: control);
    }
    return Semantics(
      button: true,
      label: action.label,
      identifier: action.semanticsIdentifier,
      enabled: action.onPressed != null && !action.loading,
      onTap: action.loading ? null : action.onPressed,
      child: ExcludeSemantics(child: control),
    );
  }
}
