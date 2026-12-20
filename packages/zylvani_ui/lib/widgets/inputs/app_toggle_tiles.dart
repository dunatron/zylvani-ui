import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Full-row interactive checkbox control with title, optional subtitle, Warm
/// Obsidian animated checkbox, 180ms hover surface, and `:focus-visible`.
class AppCheckboxTile extends StatefulWidget {
  const AppCheckboxTile({
    super.key,
    required this.value,
    required this.onChanged,
    required this.title,
    this.subtitle,
    this.enabled = true,
    this.semanticsIdentifier,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String title;
  final String? subtitle;
  final bool enabled;
  final String? semanticsIdentifier;

  @override
  State<AppCheckboxTile> createState() => _AppCheckboxTileState();
}

class _AppCheckboxTileState extends State<AppCheckboxTile> {
  bool _hovered = false;

  void _toggle() {
    if (widget.enabled && widget.onChanged != null) {
      widget.onChanged!(!widget.value);
    }
  }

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
    final interactive = widget.enabled && widget.onChanged != null;

    final hoverBg = colors.text.withValues(alpha: isDark ? 0.05 : 0.04);

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier,
      label: widget.title,
      checked: widget.value,
      enabled: interactive,
      child: KeyboardFocusRing(
        radius: BorderRadius.circular(theme.radii.md),
        child: Focus(
          canRequestFocus: interactive,
          onKeyEvent: (_, event) {
            if (event is KeyDownEvent &&
                (event.logicalKey == LogicalKeyboardKey.space ||
                    event.logicalKey == LogicalKeyboardKey.enter)) {
              _toggle();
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
              onTap: interactive ? _toggle : null,
              child: AnimatedContainer(
                duration: duration,
                curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: _hovered && interactive ? hoverBg : Colors.transparent,
                  borderRadius: BorderRadius.circular(theme.radii.md),
                ),
                child: Row(
                  children: [
                    AnimatedContainer(
                      duration: duration,
                      curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: !interactive
                            ? colors.muted
                            : widget.value
                            ? colors.accent
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(
                          color: !interactive
                              ? colors.border
                              : widget.value
                              ? colors.accent
                              : colors.borderStrong,
                          width: 1.5,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: AnimatedScale(
                        scale: widget.value ? 1.0 : 0.0,
                        duration: duration,
                        curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                        child: Icon(
                          Icons.check_rounded,
                          size: 13,
                          color: colors.accentInk,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.title,
                            style: type.labelSm.copyWith(
                              color: interactive
                                  ? colors.text
                                  : colors.textSubtle,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (widget.subtitle != null)
                            Text(
                              widget.subtitle!,
                              style: type.caption.copyWith(
                                color: colors.textMuted,
                              ),
                            ),
                        ],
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

/// Full-row interactive switch control with title, optional subtitle, Warm
/// Obsidian animated pill switch (zero Material focus halo), 180ms hover
/// surface, and `:focus-visible`.
class AppSwitchTile extends StatefulWidget {
  const AppSwitchTile({
    super.key,
    required this.value,
    required this.onChanged,
    required this.title,
    this.subtitle,
    this.enabled = true,
    this.semanticsIdentifier,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String title;
  final String? subtitle;
  final bool enabled;
  final String? semanticsIdentifier;

  @override
  State<AppSwitchTile> createState() => _AppSwitchTileState();
}

class _AppSwitchTileState extends State<AppSwitchTile> {
  bool _hovered = false;

  void _toggle() {
    if (widget.enabled && widget.onChanged != null) {
      widget.onChanged!(!widget.value);
    }
  }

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
    final interactive = widget.enabled && widget.onChanged != null;

    final hoverBg = colors.text.withValues(alpha: isDark ? 0.05 : 0.04);

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier,
      label: widget.title,
      toggled: widget.value,
      enabled: interactive,
      child: KeyboardFocusRing(
        radius: BorderRadius.circular(theme.radii.md),
        child: Focus(
          canRequestFocus: interactive,
          onKeyEvent: (_, event) {
            if (event is KeyDownEvent &&
                (event.logicalKey == LogicalKeyboardKey.space ||
                    event.logicalKey == LogicalKeyboardKey.enter)) {
              _toggle();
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
              onTap: interactive ? _toggle : null,
              child: AnimatedContainer(
                duration: duration,
                curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: _hovered && interactive ? hoverBg : Colors.transparent,
                  borderRadius: BorderRadius.circular(theme.radii.md),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.title,
                            style: type.labelSm.copyWith(
                              color: interactive
                                  ? colors.text
                                  : colors.textSubtle,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (widget.subtitle != null)
                            Text(
                              widget.subtitle!,
                              style: type.caption.copyWith(
                                color: colors.textMuted,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    AnimatedContainer(
                      duration: duration,
                      curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                      width: 38,
                      height: 22,
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: !interactive
                            ? colors.muted
                            : widget.value
                            ? colors.accent
                            : colors.raised,
                        borderRadius: BorderRadius.circular(theme.radii.full),
                        border: widget.value
                            ? null
                            : Border.all(color: colors.borderStrong),
                      ),
                      child: AnimatedAlign(
                        duration: duration,
                        curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                        alignment: widget.value
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: !interactive
                                ? colors.textSubtle
                                : widget.value
                                ? colors.accentInk
                                : colors.textMuted,
                          ),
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
