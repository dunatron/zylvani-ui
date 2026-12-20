import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/app_button.dart';
import '../buttons/app_button_variant.dart';
import '../buttons/app_icon_button.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Warm Obsidian 28px-radius modal dialog surface with optional icon badge,
/// title/subtitle header, close button, body, and bottom action row.
class AppModalDialog extends StatelessWidget {
  const AppModalDialog({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.destructive = false,
    this.body,
    this.actions = const [],
    this.maxWidth = 460.0,
    this.showCloseButton = true,
    this.onClose,
    this.semanticsIdentifier,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final bool destructive;
  final Widget? body;
  final List<Widget> actions;
  final double maxWidth;
  final bool showCloseButton;
  final VoidCallback? onClose;
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final isDark = theme.isDark;
    final id = semanticsIdentifier ?? 'app-modal-dialog';

    final iconBg = destructive ? colors.errorBg : colors.surface;
    final iconFg = destructive ? colors.error : colors.text;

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
            identifier: id,
            label: title,
            container: true,
            explicitChildNodes: true,
            child: Material(
              type: MaterialType.transparency,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: Container(
                  margin: const EdgeInsets.all(20),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: colors.raised,
                    borderRadius: BorderRadius.circular(
                      ZylvaniPrimitiveRadius.panel,
                    ),
                    border: Border.all(color: colors.borderSubtle),
                    boxShadow: [
                      BoxShadow(
                        color: colors.bg.withValues(alpha: isDark ? 0.65 : 0.2),
                        blurRadius: 40,
                        offset: const Offset(0, 16),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (icon != null) ...[
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: iconBg,
                                borderRadius: BorderRadius.circular(
                                  ZylvaniPrimitiveRadius.md,
                                ),
                                border: Border.all(color: colors.borderSubtle),
                              ),
                              child: Icon(icon, size: 20, color: iconFg),
                            ),
                            const SizedBox(width: 14),
                          ],
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Semantics(
                                  header: true,
                                  child: Text(
                                    title,
                                    style: theme.typography.title.copyWith(
                                      color: colors.text,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                if (subtitle != null) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    subtitle!,
                                    style: theme.typography.caption.copyWith(
                                      color: colors.textMuted,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (showCloseButton)
                            AppIconButton(
                              icon: Icons.close_rounded,
                              tooltip: 'Close dialog',
                              semanticsIdentifier: '$id-close',
                              onPressed:
                                  onClose ??
                                  () => Navigator.of(context).maybePop(),
                            ),
                        ],
                      ),
                      if (body != null) ...[const SizedBox(height: 16), body!],
                      if (actions.isNotEmpty) ...[
                        const SizedBox(height: 22),
                        Wrap(
                          alignment: WrapAlignment.end,
                          spacing: 10,
                          runSpacing: 10,
                          children: actions,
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

/// Presents an [AppModalDialog] with smooth 220ms scale (0.96 -> 1.0) and fade
/// transitions over a Warm Obsidian scrim.
Future<T?> showAppModalDialog<T>({
  required BuildContext context,
  required String title,
  String? subtitle,
  IconData? icon,
  bool destructive = false,
  Widget? body,
  List<Widget> actions = const [],
  double maxWidth = 460.0,
  bool barrierDismissible = true,
  bool showCloseButton = true,
  String? semanticsIdentifier,
}) {
  final theme = ZylvaniTheme.of(context);
  final reduceMotion = zylvaniReduceMotionOf(context);

  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: title,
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
          child: Center(
            child: AppModalDialog(
              title: title,
              subtitle: subtitle,
              icon: icon,
              destructive: destructive,
              body: body,
              actions: actions,
              maxWidth: maxWidth,
              showCloseButton: showCloseButton,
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
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Presents a Warm Obsidian confirmation dialog returning true on confirm,
/// false on cancel, or null if dismissed via scrim/Escape.
Future<bool?> showAppConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  String cancelLabel = 'Cancel',
  IconData? icon,
  bool destructive = false,
  String? semanticsIdentifier,
}) {
  final id = semanticsIdentifier ?? 'app-confirm-dialog';
  return showAppModalDialog<bool>(
    context: context,
    title: title,
    icon:
        icon ??
        (destructive
            ? Icons.warning_amber_rounded
            : Icons.help_outline_rounded),
    destructive: destructive,
    semanticsIdentifier: id,
    body: Builder(
      builder: (ctx) {
        final theme = ZylvaniTheme.of(ctx);
        return Text(
          message,
          style: theme.typography.body.copyWith(color: theme.colors.textMuted),
        );
      },
    ),
    actions: [
      Builder(
        builder: (ctx) => AppButton(
          label: cancelLabel,
          variant: AppButtonVariant.ghost,
          semanticsIdentifier: '$id-cancel',
          onPressed: () => Navigator.of(ctx).pop(false),
        ),
      ),
      Builder(
        builder: (ctx) => AppButton(
          label: confirmLabel,
          variant: destructive
              ? AppButtonVariant.danger
              : AppButtonVariant.primary,
          semanticsIdentifier: '$id-confirm',
          onPressed: () => Navigator.of(ctx).pop(true),
        ),
      ),
    ],
  );
}
