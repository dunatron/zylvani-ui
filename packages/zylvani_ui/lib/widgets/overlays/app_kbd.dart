import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';

/// Size scale for [AppKbd] keycap pills.
enum AppKbdSize { sm, md }

/// Crisp Warm Obsidian keyboard shortcut keycap pill (`⌘`, `K`, `Shift`, `⏎`).
class AppKbd extends StatelessWidget {
  const AppKbd(
    this.label, {
    super.key,
    this.size = AppKbdSize.sm,
    this.semanticsIdentifier,
    this.icon,
  });

  final String label;

  /// Optional glyph drawn instead of [label]. Use this for symbols such as
  /// arrows and return that some platform fonts render as a missing-glyph box.
  /// [label] is still used as the semantics label.
  final IconData? icon;
  final AppKbdSize size;
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final isDark = theme.brightness == Brightness.dark;

    final minWidth = size == AppKbdSize.sm ? 20.0 : 26.0;
    final height = size == AppKbdSize.sm ? 20.0 : 24.0;
    final hPad = size == AppKbdSize.sm ? 5.5 : 7.5;
    final radius = size == AppKbdSize.sm ? 6.0 : 7.0;

    final textStyle = (size == AppKbdSize.sm ? type.monoSm : type.mono)
        .copyWith(
          fontSize: size == AppKbdSize.sm ? 11 : 12,
          fontWeight: FontWeight.w500,
          height: 1.0,
          color: colors.textMuted,
          fontFeatures: const [FontFeature.tabularFigures()],
        );

    return ZylvaniTestSemantics(
      identifier: semanticsIdentifier,
      label: label,
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: minWidth, minHeight: height),
        child: Container(
          height: height,
          padding: EdgeInsets.symmetric(horizontal: hPad),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isDark ? colors.raised : colors.surface,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: colors.borderSubtle),
            boxShadow: [
              BoxShadow(
                color: colors.border.withValues(alpha: isDark ? 0.55 : 0.35),
                offset: const Offset(0, 1),
                blurRadius: 0,
              ),
            ],
          ),
          child: icon == null
              ? Text(label, style: textStyle)
              : Icon(
                  icon,
                  size: size == AppKbdSize.sm ? 12 : 13,
                  color: colors.textMuted,
                ),
        ),
      ),
    );
  }
}

/// Renders a horizontal sequence of [AppKbd] keycaps (e.g. `['⌘', 'K']`).
class AppShortcutHint extends StatelessWidget {
  const AppShortcutHint({
    super.key,
    required this.keys,
    this.size = AppKbdSize.sm,
    this.spacing = 4,
    this.semanticsIdentifier,
  });

  final List<String> keys;
  final AppKbdSize size;
  final double spacing;
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    return ZylvaniTestSemantics(
      identifier: semanticsIdentifier,
      label: keys.join(' + '),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < keys.length; i++) ...[
            if (i > 0) SizedBox(width: spacing),
            AppKbd(keys[i], size: size),
          ],
        ],
      ),
    );
  }
}
