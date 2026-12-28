import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/zylvani_tokens.dart';
import '../../theme/tokens/severity_colors.dart';
import '../buttons/zylvani_interactive_surface.dart';
import 'tone_glyph.dart';

/// Compact badge. Sentence case, with a glyph when a tone is supplied.
class AppBadge extends StatelessWidget {
  const AppBadge({
    super.key,
    required this.label,
    this.colors,
    this.tone,
    this.quiet = false,
    this.large = false,
    this.mono = false,
    this.pulse = false,
    this.onTap,
    this.semanticsKind,
  });

  final String label;
  final SeverityColorSet? colors;
  final ZylvaniTone? tone;
  final bool quiet;
  final bool large;
  final bool mono;
  final bool pulse;
  final VoidCallback? onTap;

  /// Spoken before the label, for example "Severity".
  final String? semanticsKind;

  static const double padX = 6;
  static const double padXLarge = 8;
  static const double glyphSize = 12;
  static const double glyphSizeLarge = 14;
  static const double glyphGap = 4;

  /// Intrinsic width of a compact badge: text + optional glyph chrome.
  static double measureWidth(
    BuildContext context,
    String label, {
    bool hasGlyph = true,
    bool large = false,
    bool mono = false,
  }) {
    final typography = context.zylvaniTypography;
    final style = mono ? typography.monoSm : typography.captionStrong;
    final painter = TextPainter(
      text: TextSpan(text: label, style: style),
      textDirection: Directionality.of(context),
      maxLines: 1,
    )..layout();
    final pad = large ? padXLarge : padX;
    var width = painter.width + pad * 2;
    if (hasGlyph) {
      width += (large ? glyphSizeLarge : glyphSize) + glyphGap;
    }
    return width;
  }

  @override
  Widget build(BuildContext context) {
    final themeColors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final typography = context.zylvaniTypography;
    final resolved = tone;
    final bg = quiet
        ? Colors.transparent
        : resolved?.bg ?? colors?.bg ?? themeColors.bgMuted;
    final fg = resolved?.fg ?? colors?.fg ?? themeColors.fgMuted;
    final spoken = semanticsKind == null ? label : '$semanticsKind: $label';
    final height = large ? 24.0 : 20.0;
    final textStyle = (mono ? typography.monoSm : typography.captionStrong)
        .copyWith(color: fg);

    final child = DecoratedBox(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: radii.xsAll,
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: large ? padXLarge : padX),
        // Minimum height rather than a fixed height, so the label grows
        // instead of being clipped vertically at large text scales.
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: height),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (resolved != null) ...[
                ToneGlyph(
                  glyph: resolved.glyph,
                  color: fg,
                  size: large ? glyphSizeLarge : glyphSize,
                  pulse: pulse || resolved.glyph == ZylvaniToneGlyph.spinner,
                ),
                const SizedBox(width: glyphGap),
              ],
              Flexible(
                child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textStyle,
              ),
              ),
            ],
          ),
        ),
      ),
    );

    if (onTap == null) {
      return Semantics(label: spoken, excludeSemantics: true, child: child);
    }

    return ZylvaniInteractiveSurface(
      onTap: onTap,
      borderRadius: radii.xsAll,
      borderWidth: 0,
      restingColor: Colors.transparent,
      hoverColor: themeColors.stateHover,
      pressedColor: themeColors.stateHover,
      semanticLabel: spoken,
      semanticButton: true,
      child: child,
    );
  }
}
