import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/zylvani_interactive_surface.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Responsive Warm Obsidian bottom sheet modal with drag handle, optional
/// header/subtitle/close button, scrollable body, sticky footer actions,
/// [FocusScope] + Escape dismissal, max-width centered on desktop (560px)
/// and full-width on mobile.
class AppBottomSheet extends StatelessWidget {
  const AppBottomSheet({
    super.key,
    required this.child,
    this.title,
    this.subtitle,
    this.footer,
    this.showDragHandle = true,
    this.showCloseButton = true,
    this.maxWidth = 560,
    this.maxHeightFactor = 0.86,
    this.onDismiss,
    this.semanticsIdentifier,
  });

  final Widget child;
  final String? title;
  final String? subtitle;
  final Widget? footer;
  final bool showDragHandle;
  final bool showCloseButton;
  final double maxWidth;
  final double maxHeightFactor;
  final VoidCallback? onDismiss;
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final media = MediaQuery.sizeOf(context);
    final isDesktop = media.width >= 600;
    final dismiss = onDismiss ?? () => Navigator.of(context).maybePop();

    return FocusScope(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.escape) {
          dismiss();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: FocusTraversalGroup(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              isDesktop ? 16 : 0,
              24,
              isDesktop ? 16 : 0,
              isDesktop ? 16 : 0,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: isDesktop ? maxWidth : double.infinity,
                maxHeight: media.height * maxHeightFactor,
              ),
              child: ZylvaniTestSemantics(
                identifier: semanticsIdentifier ?? 'app-bottom-sheet',
                label: title ?? 'Bottom sheet',
                scopesRoute: true,
                namesRoute: true,
                container: true,
                explicitChildNodes: true,
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    decoration: BoxDecoration(
                      color: colors.raised,
                      borderRadius: isDesktop
                          ? BorderRadius.circular(ZylvaniPrimitiveRadius.card)
                          : const BorderRadius.vertical(
                              top: Radius.circular(ZylvaniPrimitiveRadius.card),
                            ),
                      border: Border.all(color: colors.borderStrong),
                      boxShadow: theme.elevation.e3,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (showDragHandle)
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onVerticalDragEnd: (details) {
                              if ((details.primaryVelocity ?? 0) > 250) {
                                dismiss();
                              }
                            },
                            child: Padding(
                              padding: const EdgeInsets.only(
                                top: 10,
                                bottom: 4,
                              ),
                              child: Center(
                                child: Container(
                                  width: 36,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: colors.borderStrong,
                                    borderRadius: BorderRadius.circular(
                                      ZylvaniPrimitiveRadius.pill,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        if (title != null || showCloseButton)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 12, 14, 12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (title != null)
                                        Semantics(
                                          header: true,
                                          child: Text(
                                            title!,
                                            style: type.title.copyWith(
                                              color: colors.text,
                                            ),
                                          ),
                                        ),
                                      if (subtitle != null) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          subtitle!,
                                          style: type.body.copyWith(
                                            color: colors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                if (showCloseButton) ...[
                                  const SizedBox(width: 8),
                                  ZylvaniInteractiveSurface(
                                    onTap: dismiss,
                                    borderWidth: 0,
                                    borderRadius: BorderRadius.circular(
                                      ZylvaniPrimitiveRadius.pill,
                                    ),
                                    restingColor: Colors.transparent,
                                    hoverColor: colors.muted,
                                    padding: const EdgeInsets.all(6),
                                    semanticLabel: 'Close sheet',
                                    child: Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                      color: colors.textMuted,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        if (title != null || showCloseButton)
                          Divider(height: 1, color: colors.borderSubtle),
                        Flexible(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(20),
                            child: child,
                          ),
                        ),
                        if (footer != null) ...[
                          Divider(height: 1, color: colors.borderSubtle),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 14,
                            ),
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
      ),
    );
  }
}

/// Opens an [AppBottomSheet] with smooth slide + fade transition and scrim.
Future<T?> showAppBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  String? title,
  String? subtitle,
  Widget? footer,
  bool showDragHandle = true,
  bool showCloseButton = true,
  bool barrierDismissible = true,
  double maxWidth = 560,
  double maxHeightFactor = 0.86,
  String? semanticsIdentifier,
}) {
  final theme = ZylvaniTheme.of(context);
  final reduceMotion = zylvaniReduceMotionOf(context);
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: 'Dismiss bottom sheet',
    barrierColor: theme.colors.scrim.withValues(alpha: 0.62),
    transitionDuration: reduceMotion
        ? Duration.zero
        : ZylvaniPrimitiveMotion.normal,
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      return AppBottomSheet(
        title: title,
        subtitle: subtitle,
        footer: footer,
        showDragHandle: showDragHandle,
        showCloseButton: showCloseButton,
        maxWidth: maxWidth,
        maxHeightFactor: maxHeightFactor,
        semanticsIdentifier: semanticsIdentifier,
        onDismiss: () => Navigator.of(dialogContext).maybePop(),
        child: builder(dialogContext),
      );
    },
    transitionBuilder: (dialogContext, animation, secondaryAnimation, child) {
      if (reduceMotion) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: ZylvaniPrimitiveMotion.emphasizedCurve,
        reverseCurve: ZylvaniPrimitiveMotion.standardCurve,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.14),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}
