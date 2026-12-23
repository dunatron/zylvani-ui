import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../buttons/app_button.dart';
import '../buttons/app_button_variant.dart';
import '../buttons/app_icon_button.dart';

enum AppBannerTone { neutral, info, success, warning, danger }

/// Inline Warm Obsidian status/callout banner with semantic tone, icon, title,
/// optional body, optional action button, and optional dismiss control.
class AppBanner extends StatelessWidget {
  const AppBanner({
    super.key,
    required this.title,
    this.body,
    this.tone = AppBannerTone.neutral,
    this.icon,
    this.actionLabel,
    this.onAction,
    this.onDismiss,
    this.semanticsIdentifier,
  });

  final String title;
  final String? body;
  final AppBannerTone tone;
  final IconData? icon;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onDismiss;
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final isDark = theme.brightness == Brightness.dark;

    final (accentColor, defaultIcon) = switch (tone) {
      AppBannerTone.neutral => (colors.textMuted, Icons.info_outline_rounded),
      AppBannerTone.info => (colors.info, Icons.info_outline_rounded),
      AppBannerTone.success => (
        colors.success,
        Icons.check_circle_outline_rounded,
      ),
      AppBannerTone.warning => (
        colors.warn,
        Icons.warning_amber_rounded,
      ),
      AppBannerTone.danger => (colors.error, Icons.error_outline_rounded),
    };

    final bg = Color.alphaBlend(
      accentColor.withValues(alpha: isDark ? 0.10 : 0.08),
      colors.surface,
    );
    final border = accentColor.withValues(alpha: isDark ? 0.28 : 0.24);

    return ZylvaniTestSemantics(
      identifier: semanticsIdentifier,
      label: title,
      liveRegion: true,
      container: true,
      explicitChildNodes: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(theme.radii.md),
          border: Border.all(color: border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(icon ?? defaultIcon, size: 18, color: accentColor),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: type.label.copyWith(
                      color: colors.text,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (body != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      body!,
                      style: type.caption.copyWith(color: colors.textMuted),
                    ),
                  ],
                ],
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(width: 10),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: AppButton(
                label: actionLabel!,
                size: AppButtonSize.sm,
                variant: AppButtonVariant.secondary,
                onPressed: onAction,
              ),
                ),
              ),
            ],
            if (onDismiss != null) ...[
              const SizedBox(width: 4),
              AppIconButton(
                icon: Icons.close_rounded,
                tooltip: 'Dismiss',
                semanticsIdentifier: semanticsIdentifier != null
                    ? '$semanticsIdentifier-dismiss'
                    : null,
                onPressed: onDismiss,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
