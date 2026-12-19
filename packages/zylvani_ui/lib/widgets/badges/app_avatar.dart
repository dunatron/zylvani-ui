import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';

enum AppAvatarSize { sm, md, lg }

enum AppAvatarStatus { online, busy, away, offline }

/// Circular user/entity avatar supporting initials, icon, or image, with
/// optional live status dot and three standard sizes.
class AppAvatar extends StatelessWidget {
  const AppAvatar({
    super.key,
    this.initials,
    this.icon,
    this.image,
    this.size = AppAvatarSize.md,
    this.status,
    this.semanticLabel,
    this.semanticsIdentifier,
  });

  final String? initials;
  final IconData? icon;
  final ImageProvider? image;
  final AppAvatarSize size;
  final AppAvatarStatus? status;
  final String? semanticLabel;
  final String? semanticsIdentifier;

  double get _diameter => switch (size) {
        AppAvatarSize.sm => 28,
        AppAvatarSize.md => 36,
        AppAvatarSize.lg => 48,
      };

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final isDark = theme.brightness == Brightness.dark;
    final d = _diameter;
    final dotSize = switch (size) {
      AppAvatarSize.sm => 8.0,
      AppAvatarSize.md => 10.0,
      AppAvatarSize.lg => 12.0,
    };

    final bg = Color.alphaBlend(
      colors.text.withValues(alpha: isDark ? 0.12 : 0.08),
      colors.surface,
    );

    final statusColor = switch (status) {
      AppAvatarStatus.online => colors.success,
      AppAvatarStatus.busy => colors.error,
      AppAvatarStatus.away => colors.warn,
      AppAvatarStatus.offline => colors.textSubtle,
      null => null,
    };

    final fontSize = switch (size) {
      AppAvatarSize.sm => 11.0,
      AppAvatarSize.md => 13.0,
      AppAvatarSize.lg => 16.0,
    };

    return ZylvaniTestSemantics(
      identifier: semanticsIdentifier,
      label: semanticLabel ?? initials ?? 'Avatar',
      child: SizedBox(
        width: d,
        height: d,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: d,
              height: d,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: bg,
                border: Border.all(color: colors.border),
                image: image != null
                    ? DecorationImage(image: image!, fit: BoxFit.cover)
                    : null,
              ),
              alignment: Alignment.center,
              child: image != null
                  ? null
                  : icon != null
                      ? Icon(icon, size: d * 0.48, color: colors.text)
                      : Text(
                          (initials ?? '?').toUpperCase(),
                          style: type.labelSm.copyWith(
                            color: colors.text,
                            fontSize: fontSize,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
            ),
            if (statusColor != null)
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: dotSize,
                  height: dotSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: statusColor,
                    border: Border.all(color: colors.bg, width: 1.5),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Overlapping row of [AppAvatar] widgets with an automatic `+N` tonal
/// overflow pill when [avatars] exceeds [maxVisible].
class AppAvatarGroup extends StatelessWidget {
  const AppAvatarGroup({
    super.key,
    required this.avatars,
    this.maxVisible = 4,
    this.size = AppAvatarSize.md,
    this.semanticsIdentifier,
  });

  final List<AppAvatar> avatars;
  final int maxVisible;
  final AppAvatarSize size;
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final isDark = theme.brightness == Brightness.dark;
    final d = switch (size) {
      AppAvatarSize.sm => 28.0,
      AppAvatarSize.md => 36.0,
      AppAvatarSize.lg => 48.0,
    };
    final step = d * 0.72;
    final shown = avatars.take(maxVisible).toList();
    final overflow = avatars.length - shown.length;
    final count = shown.length + (overflow > 0 ? 1 : 0);
    final totalWidth = count == 0 ? 0.0 : (count - 1) * step + d;

    final overflowBg = Color.alphaBlend(
      colors.text.withValues(alpha: isDark ? 0.14 : 0.10),
      colors.surface,
    );

    return ZylvaniTestSemantics(
      identifier: semanticsIdentifier,
      label: '${avatars.length} avatars',
      child: SizedBox(
        width: totalWidth,
        height: d,
        child: Stack(
          children: [
            for (var i = 0; i < shown.length; i++)
              Positioned(
                left: i * step,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.bg, width: 2),
                  ),
                  child: shown[i],
                ),
              ),
            if (overflow > 0)
              Positioned(
                left: shown.length * step,
                child: Container(
                  width: d,
                  height: d,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: overflowBg,
                    border: Border.all(color: colors.bg, width: 2),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '+$overflow',
                    style: type.caption.copyWith(
                      color: colors.text,
                      fontWeight: FontWeight.w500,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
