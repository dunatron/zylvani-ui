import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../theme/tokens/breakpoints.dart';
import '../layout/app_breadcrumbs.dart';
import '../../theme/zylvani_tokens.dart';

/// Pinned or floating page header sliver wired to [ZylvaniSliverTheme].
///
/// Supports breadcrumbs, title, subtitle, leading widget, trailing actions,
/// optional bottom strip (e.g. tabs), and a smooth hairline bottom border that
/// fades in automatically once content scrolls underneath.
class ZylvaniSliverHeader extends StatelessWidget {
  const ZylvaniSliverHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.breadcrumbs = const [],
    this.leading,
    this.actions = const [],
    this.bottom,
    this.pinned = true,
    this.showBorderOnScroll = true,
    this.alwaysShowBorder = false,
    this.maxWidth = 1280,
    this.backgroundColor,
    this.padding,
    this.semanticsIdentifier,
  });

  final String title;
  final String? subtitle;
  final List<AppBreadcrumbItem> breadcrumbs;
  final Widget? leading;
  final List<Widget> actions;
  final Widget? bottom;

  /// When true, pins at the top of the [CustomScrollView] via
  /// [PinnedHeaderSliver]. When false, scrolls with content.
  final bool pinned;

  /// Paints a 1px bottom border once [SliverConstraints.scrollOffset] > 0.
  final bool showBorderOnScroll;

  /// Always paints the bottom border regardless of scroll offset.
  final bool alwaysShowBorder;

  /// Matches [ZylvaniSliverPage.maxWidth] so header text aligns with content.
  final double? maxWidth;

  final Color? backgroundColor;
  final EdgeInsetsGeometry? padding;

  /// Stable automation locator for Maestro / Marionette.
  final String? semanticsIdentifier;

  static const borderKey = ValueKey('zylvani-sliver-header-border');

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final sliverTheme = theme.sliver;
    final colors = theme.colors;
    final type = theme.typography;
    final bg = backgroundColor ?? sliverTheme.headerBackground;
    final duration = context.zylvaniDuration(theme.motion.base);

    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.crossAxisExtent;
        final compact = width < ZylvaniBreakpoints.compactMax;
        final baseGutter = compact ? 16.0 : theme.config.gutterScale.value;
        double padX = baseGutter;
        if (maxWidth != null && width > maxWidth! + baseGutter * 2) {
          padX = math.max(baseGutter, (width - maxWidth!) / 2);
        }

        final scrolled = constraints.scrollOffset > 0;
        final showBorder = alwaysShowBorder || (showBorderOnScroll && scrolled);

        final content = ZylvaniTestSemantics(
          identifier: semanticsIdentifier,
          label: title,
          header: true,
          container: true,
          explicitChildNodes: true,
          child: Material(
            color: bg,
            clipBehavior: Clip.none,
            child: AnimatedContainer(
              key: borderKey,
              duration: duration,
              curve: context.tMotion.enter,
              decoration: BoxDecoration(
                color: bg,
                border: Border(
                  bottom: BorderSide(
                    color: showBorder
                        ? sliverTheme.borderColor
                        : Colors.transparent,
                  ),
                ),
                boxShadow: (pinned && scrolled && showBorder)
                    ? theme.elevation.e1
                    : const [],
              ),
              child: Padding(
                padding:
                    padding ??
                    EdgeInsets.fromLTRB(
                      padX,
                      compact ? 12 : 16,
                      padX,
                      bottom != null ? 0 : (compact ? 12 : 14),
                    ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: math.max(0, sliverTheme.headerHeight - 24),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (breadcrumbs.isNotEmpty) ...[
                        AppBreadcrumbs(items: breadcrumbs),
                        const SizedBox(height: 6),
                      ],
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          if (leading != null) ...[
                            leading!,
                            const SizedBox(width: 12),
                          ],
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: (compact ? type.title : type.heading)
                                      .copyWith(color: colors.text),
                                ),
                                if (subtitle != null &&
                                    subtitle!.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    subtitle!,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: type.caption.copyWith(
                                      color: colors.textMuted,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (actions.isNotEmpty) ...[
                            const SizedBox(width: 12),
                            // Actions may take at most ~60% of the header row and
                            // wrap onto more lines on narrow screens or at large
                            // text sizes instead of overflowing.
                            Flexible(
                              flex: 3,
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: actions,
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (bottom != null) ...[
                        const SizedBox(height: 12),
                        bottom!,
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

        final wrappedContent = content;
        if (pinned) {
          return PinnedHeaderSliver(child: wrappedContent);
        }
        return SliverToBoxAdapter(child: content);
      },
    );
  }
}
