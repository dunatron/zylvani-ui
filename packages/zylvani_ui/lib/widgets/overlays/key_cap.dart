import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';

/// One part of a [KeyCap]: a word or an icon, never a font glyph.
class KeyCapPart {
  const KeyCapPart.text(this.text) : icon = null, semanticLabel = null;

  const KeyCapPart.icon(IconData this.icon, {required String label})
    : text = null,
      semanticLabel = label;

  final String? text;
  final IconData? icon;
  final String? semanticLabel;
}

/// Keyboard key cap (`Esc`, `Ctrl K`, enter, arrows).
///
/// Rule: key caps never rely on font glyphs for symbols such as the return
/// arrow, command or shift. Those are missing in the web fonts and render as
/// a crossed box. Use an icon ([KeyCap.enter], [KeyCap.command], arrows) or a
/// word (`Esc`, `Ctrl`, `Shift`, `Enter`). Letters and punctuation are fine.
@Deprecated('Use AppKbd instead; will be removed in v1.0.0.')
class KeyCap extends StatelessWidget {
  const KeyCap({super.key, required this.parts, this.onTap});

  KeyCap.text(String label, {Key? key, VoidCallback? onTap})
    : this(key: key, parts: [KeyCapPart.text(label)], onTap: onTap);

  /// Enter / return, as an icon.
  const KeyCap.enter({Key? key})
    : this(
        key: key,
        parts: const [
          KeyCapPart.icon(AppIcons.keyboardReturn, label: 'Enter'),
        ],
      );

  /// Command on Apple platforms, the word `Ctrl` elsewhere.
  KeyCap.modifier({Key? key}) : this(key: key, parts: [modifierPart()]);

  const KeyCap.arrowUp({Key? key})
    : this(
        key: key,
        parts: const [
          KeyCapPart.icon(AppIcons.arrowUpward, label: 'Up arrow'),
        ],
      );

  const KeyCap.arrowDown({Key? key})
    : this(
        key: key,
        parts: const [
          KeyCapPart.icon(AppIcons.arrowDownward, label: 'Down arrow'),
        ],
      );

  /// Shift is always the word, never a glyph.
  const KeyCap.shift({Key? key})
    : this(key: key, parts: const [KeyCapPart.text('Shift')]);

  /// `Esc` as a word.
  const KeyCap.escape({Key? key, VoidCallback? onTap})
    : this(key: key, parts: const [KeyCapPart.text('Esc')], onTap: onTap);

  /// Platform modifier part: command icon on Apple, `Ctrl` text elsewhere.
  static KeyCapPart modifierPart() {
    return switch (defaultTargetPlatform) {
      TargetPlatform.macOS || TargetPlatform.iOS => const KeyCapPart.icon(
        AppIcons.keyboardCommandKey,
        label: 'Command',
      ),
      // open-switch: non-Apple desktops show Ctrl as modifier label
      _ => const KeyCapPart.text('Ctrl'),
    };
  }

  final List<KeyCapPart> parts;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;
    final type = context.zylvaniTypography;
    final style = type.monoSm.copyWith(color: colors.fgMuted);

    final spoken = parts
        .map((p) => p.semanticLabel ?? p.text ?? '')
        .where((t) => t.isNotEmpty)
        .join(' ');

    final chip = DecoratedBox(
      decoration: BoxDecoration(
        color: colors.bgMuted,
        borderRadius: radii.xsAll,
        border: Border.all(color: colors.border),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: spacing.s1 + spacing.s0_5,
          vertical: spacing.s0_5 / 2,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < parts.length; i++) ...[
              if (i > 0) SizedBox(width: spacing.s1),
              if (parts[i].icon != null)
                Icon(
                  parts[i].icon,
                  size: (style.fontSize ?? 12) + 1,
                  color: colors.fgMuted,
                )
              else
                Text(parts[i].text ?? '', style: style),
            ],
          ],
        ),
      ),
    );

    final labelled = Semantics(
      label: spoken,
      excludeSemantics: true,
      child: chip,
    );
    if (onTap == null) return labelled;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(onTap: onTap, child: labelled),
    );
  }
}
