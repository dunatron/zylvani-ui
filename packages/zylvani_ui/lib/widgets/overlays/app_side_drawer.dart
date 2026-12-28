import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/app_icon_button.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Edge from which [AppSideDrawer] slides into view.
enum AppSideDrawerSide { left, right }

/// Warm Obsidian slide-in inspector drawer with header, close pill button,
/// scrollable body, and optional sticky footer action bar.
class AppSideDrawer extends StatelessWidget {
  const AppSideDrawer({
    super.key,
    required this.body,
    this.title,
    this.subtitle,
    this.leading,
    this.footer,
    this.width = 420.0,
    this.side = AppSideDrawerSide.right,
    this.onClose,
    this.semanticsIdentifier,
  });

  final Widget body;
  final String? title;
  final String? subtitle;
  final Widget? leading;
  final Widget? footer;
  final double width;
  final AppSideDrawerSide side;
  final VoidCallback? onClose;
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final isDark = theme.isDark;
    final screenW = MediaQuery.sizeOf(context).width;
    // Below ~304 px, 92% of the screen is narrower than the 280 px minimum,
    // and clamp() throws when its lower bound exceeds its upper bound.
    // Compact phones use the full width so footer actions and titles keep
    // room; wider screens keep a 92% drawer with a peek of the page behind.
    final preferredMax = screenW < 480.0 ? screenW : screenW * 0.92;
    final effectiveWidth = preferredMax < 280.0
        ? screenW
        : width.clamp(280.0, preferredMax).toDouble();
    final isRight = side == AppSideDrawerSide.right;

    final radius = isRight
        ? const BorderRadius.horizontal(
            left: Radius.circular(ZylvaniPrimitiveRadius.card),
          )
        : const BorderRadius.horizontal(
            right: Radius.circular(ZylvaniPrimitiveRadius.card),
          );

    return FocusScope(
      autofocus: true,
      child: FocusTraversalGroup(
        policy: OrderedTraversalPolicy(),
        child: CallbackShortcuts(
          bindings: <ShortcutActivator, VoidCallback>{
            const SingleActivator(LogicalKeyboardKey.escape): () =>
                (onClose ?? () => Navigator.of(context).maybePop())(),
          },
          child: ZylvaniTestSemantics(
            identifier: semanticsIdentifier ?? 'app-side-drawer',
            label: title ?? 'Side drawer',
            container: true,
            explicitChildNodes: true,
            child: Material(
              type: MaterialType.transparency,
              child: Container(
                width: effectiveWidth,
                height: double.infinity,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: colors.raised,
                  borderRadius: radius,
                  border: Border(
                    left: isRight
                        ? BorderSide(color: colors.borderSubtle)
                        : BorderSide.none,
                    right: !isRight
                        ? BorderSide(color: colors.borderSubtle)
                        : BorderSide.none,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: colors.bg.withValues(alpha: isDark ? 0.65 : 0.18),
                      blurRadius: 36,
                      offset: Offset(isRight ? -8 : 8, 0),
                    ),
                  ],
                ),
                child: SafeArea(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (title != null ||
                          subtitle != null ||
                          leading != null) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 18, 14, 16),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (leading != null) ...[
                                leading!,
                                const SizedBox(width: 12),
                              ],
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (title != null)
                                      Semantics(
                                        header: true,
                                        child: Text(
                                          title!,
                                          style: theme.typography.title
                                              .copyWith(
                                                color: colors.text,
                                                fontWeight: FontWeight.w500,
                                              ),
                                        ),
                                      ),
                                    if (subtitle != null) ...[
                                      const SizedBox(height: 3),
                                      Text(
                                        subtitle!,
                                        style: theme.typography.caption
                                            .copyWith(color: colors.textMuted),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              AppIconButton(
                                icon: Icons.close_rounded,
                                tooltip: 'Close drawer',
                                semanticsIdentifier:
                                    '${semanticsIdentifier ?? 'app-side-drawer'}-close',
                                onPressed:
                                    onClose ??
                                    () => Navigator.of(context).maybePop(),
                              ),
                            ],
                          ),
                        ),
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: colors.borderSubtle,
                        ),
                      ],
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(20),
                          child: body,
                        ),
                      ),
                      if (footer != null) ...[
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: colors.borderSubtle,
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                          child: footer!,
                        ),
                      ],
                    ],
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

/// Presents an [AppSideDrawer] sliding smoothly from the left or right edge
/// over a Warm Obsidian scrim backdrop (220ms emphasized easing, Escape &
/// barrier dismissal).
Future<T?> showAppSideDrawer<T>({
  required BuildContext context,
  required Widget body,
  String? title,
  String? subtitle,
  Widget? leading,
  Widget? footer,
  double width = 420.0,
  AppSideDrawerSide side = AppSideDrawerSide.right,
  bool barrierDismissible = true,
  String? semanticsIdentifier,
}) {
  final theme = ZylvaniTheme.of(context);
  final reduceMotion = zylvaniReduceMotionOf(context);
  final isRight = side == AppSideDrawerSide.right;

  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: title ?? 'Close drawer',
    barrierColor: theme.colors.scrim,
    transitionDuration: reduceMotion
        ? Duration.zero
        : ZylvaniPrimitiveMotion.normal,
    pageBuilder: (dialogContext, _, _) {
      return CallbackShortcuts(
        bindings: <ShortcutActivator, VoidCallback>{
          if (barrierDismissible)
            const SingleActivator(LogicalKeyboardKey.escape): () =>
                Navigator.of(dialogContext).maybePop(),
        },
        child: FocusScope(
          autofocus: true,
          child: Align(
            alignment: isRight ? Alignment.centerRight : Alignment.centerLeft,
            child: AppSideDrawer(
              title: title,
              subtitle: subtitle,
              leading: leading,
              body: body,
              footer: footer,
              width: width,
              side: side,
              onClose: () => Navigator.of(dialogContext).maybePop(),
              semanticsIdentifier: semanticsIdentifier,
            ),
          ),
        ),
      );
    },
    transitionBuilder: (_, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: ZylvaniPrimitiveMotion.emphasizedCurve,
      );
      final beginOffset = isRight
          ? const Offset(1.0, 0.0)
          : const Offset(-1.0, 0.0);
      return SlideTransition(
        position: Tween<Offset>(
          begin: beginOffset,
          end: Offset.zero,
        ).animate(curved),
        child: child,
      );
    },
  );
}
