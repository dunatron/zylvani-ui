import 'package:flutter/material.dart';

import '../zylvani_tokens.dart';

/// v1 text roles mapped onto the v2 scale.
///
/// [display] is the page title (`headline`, 24). The 32px hero style is [hero].
/// [labelSm] is `captionStrong` (badges, table headers).
@immutable
class ZylvaniTypography extends ThemeExtension<ZylvaniTypography> {
  const ZylvaniTypography({required this.styles});

  final ZylvaniTextStyles styles;

  TextStyle get labelSm => styles.captionStrong;
  TextStyle get body => styles.body;
  TextStyle get bodyStrong => styles.bodyStrong;
  TextStyle get title => styles.title;
  TextStyle get heading => styles.heading;
  TextStyle get display => styles.headline;
  TextStyle get headline => styles.headline;
  TextStyle get hero => styles.display;
  TextStyle get label => styles.label;
  TextStyle get caption => styles.caption;
  TextStyle get captionStrong => styles.captionStrong;
  TextStyle get railLabel => styles.railLabel;
  TextStyle get metric => styles.metric;
  TextStyle get metricSm => styles.metricSm;
  TextStyle get monoSm => styles.monoSm;
  TextStyle get mono => styles.mono;

  /// Button face. Even leading so descenders (`g j p q y`) stay inside
  /// the control [ZylvaniSpacing] height — do not pair this with a
  /// `maxHeight` tighter than the line box plus padding.
  TextStyle buttonLabel(TextStyle role, {Color? color}) {
    return role.copyWith(
      color: color,
      leadingDistribution: TextLeadingDistribution.even,
    );
  }

  factory ZylvaniTypography.forColors({
    required Color fg,
    required Color fgMuted,
  }) {
    final dark = fg.computeLuminance() > 0.5;
    final base = dark ? ZylvaniTextStyles.dark : ZylvaniTextStyles.light;
    return ZylvaniTypography(styles: base.withGoogleFonts());
  }

  @override
  ZylvaniTypography copyWith({ZylvaniTextStyles? styles}) {
    return ZylvaniTypography(styles: styles ?? this.styles);
  }

  @override
  ZylvaniTypography lerp(ThemeExtension<ZylvaniTypography>? other, double t) {
    if (other is! ZylvaniTypography) return this;
    return ZylvaniTypography(styles: styles.lerp(other.styles, t));
  }
}

extension ZylvaniTypographyX on BuildContext {
  ZylvaniTypography get zylvaniTypography {
    final ext = Theme.of(this).extension<ZylvaniTypography>();
    if (ext != null) return ext;
    final text = Theme.of(this).extension<ZylvaniTextStyles>();
    if (text != null) return ZylvaniTypography(styles: text);
    return ZylvaniTypography.forColors(fg: Colors.white, fgMuted: Colors.grey);
  }
}
