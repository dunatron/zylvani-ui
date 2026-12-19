// GENERATED CODE - DO NOT MODIFY BY HAND.
// Source: tokens/zylvani.tokens.json
// Generator: dart run tool/generate_tokens.dart

import 'package:flutter/widgets.dart';

/// Tier 1 primitive color tokens (internal reference; widgets use semantic roles).
abstract final class ZylvaniPrimitiveColors {
  static const Color amber400 = Color(0xFFF9B826);
  static const Color amber50 = Color(0xFFFFFBEB);
  static const Color amber700 = Color(0xFF9A5200);
  static const Color amber950 = Color(0xFF261A04);
  static const Color cobalt100 = Color(0xFFDDEBFF);
  static const Color cobalt200 = Color(0xFFBCD7FF);
  static const Color cobalt300 = Color(0xFF7CC4FA);
  static const Color cobalt400 = Color(0xFF5C87FF);
  static const Color cobalt50 = Color(0xFFEFF6FF);
  static const Color cobalt500 = Color(0xFF3B6DF6);
  static const Color cobalt600 = Color(0xFF0B5CAD);
  static const Color cobalt700 = Color(0xFF1A44C2);
  static const Color cobalt800 = Color(0xFF1E3A8A);
  static const Color cobalt900 = Color(0xFF0B2559);
  static const Color cobalt950 = Color(0xFF0B1A2B);
  static const Color green400 = Color(0xFF00D294);
  static const Color green50 = Color(0xFFECFDF5);
  static const Color green700 = Color(0xFF007956);
  static const Color green950 = Color(0xFF042419);
  static const Color neutral0 = Color(0xFFFFFFFF);
  static const Color neutral100 = Color(0xFFEFEEEC);
  static const Color neutral1000 = Color(0xFF0B0A0A);
  static const Color neutral150 = Color(0xFFEAE8E5);
  static const Color neutral175 = Color(0xFFE6E4E1);
  static const Color neutral200 = Color(0xFFE5E3E0);
  static const Color neutral300 = Color(0xFFC9C6C1);
  static const Color neutral400 = Color(0xFF9E9E9E);
  static const Color neutral450 = Color(0xFF8E8B87);
  static const Color neutral50 = Color(0xFFF7F6F5);
  static const Color neutral500 = Color(0xFF767370);
  static const Color neutral550 = Color(0xFF6E6B68);
  static const Color neutral600 = Color(0xFF5C5A57);
  static const Color neutral700 = Color(0xFF3C3936);
  static const Color neutral75 = Color(0xFFFCFCFC);
  static const Color neutral750 = Color(0xFF2D2B29);
  static const Color neutral800 = Color(0xFF2B2927);
  static const Color neutral850 = Color(0xFF282624);
  static const Color neutral875 = Color(0xFF201F1D);
  static const Color neutral900 = Color(0xFF181716);
  static const Color neutral950 = Color(0xFF131211);
  static const Color red400 = Color(0xFFFF6568);
  static const Color red50 = Color(0xFFFFF1F2);
  static const Color red700 = Color(0xFFC81E27);
  static const Color red950 = Color(0xFF2A0D10);
  static const Color titanium200 = Color(0xFFE4E4E7);
  static const Color titanium300 = Color(0xFFD4D4D8);
  static const Color titanium600 = Color(0xFF3F3F46);
  static const Color titanium700 = Color(0xFF27272A);
}

/// Tier 1 primitive spacing scale (px).
abstract final class ZylvaniPrimitiveSpace {
  static const double s0 = 0.0;
  static const double s05 = 2.0;
  static const double s1 = 4.0;
  static const double s2 = 8.0;
  static const double s3 = 12.0;
  static const double s4 = 16.0;
  static const double s5 = 20.0;
  static const double s6 = 24.0;
  static const double s8 = 32.0;
  static const double s10 = 40.0;
  static const double s12 = 48.0;
  static const double s16 = 64.0;
  static const double s24 = 96.0;
}

/// Tier 1 primitive corner radius scale (px).
abstract final class ZylvaniPrimitiveRadius {
  static const double none = 0.0;
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double card = 24.0;
  static const double panel = 28.0;
  static const double xxl = 28.0;
  static const double pill = 999.0;
}

/// Tier 1 primitive motion durations and easing curves.
abstract final class ZylvaniPrimitiveMotion {
  static const Duration instant = Duration(milliseconds: 80);
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 200);
  static const Duration slow = Duration(milliseconds: 320);
  static const Cubic standardCurve = Cubic(0.4, 0, 0.2, 1);
  static const Cubic emphasizedCurve = Cubic(0.2, 0, 0, 1);
}

/// Tier 1 primitive typography families and base sizes.
abstract final class ZylvaniPrimitiveTypography {
  static const String sansFamily = 'Inter';
  static const String monoFamily = 'JetBrains Mono';
  static const double xs = 11.0;
  static const double sm = 12.0;
  static const double md = 13.0;
  static const double base = 14.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 28.0;
  static const double display = 36.0;
}

/// Tier 2 semantic color tokens for one brightness mode (Mono Dark or Mono Light).
@immutable
class ZylvaniSemanticColors {
  const ZylvaniSemanticColors({
    required this.accent,
    required this.accentHover,
    required this.accentInk,
    required this.bg,
    required this.border,
    required this.borderStrong,
    required this.borderSubtle,
    required this.error,
    required this.errorBg,
    required this.focusRing,
    required this.focusRingAlpha,
    required this.hoverOverlay,
    required this.info,
    required this.infoBg,
    required this.link,
    required this.muted,
    required this.primary,
    required this.primaryInk,
    required this.raised,
    required this.ringInteractive,
    required this.scrim,
    required this.statusInk,
    required this.success,
    required this.successBg,
    required this.surface,
    required this.text,
    required this.textMuted,
    required this.textSubtle,
    required this.warn,
    required this.warnBg,
  });

  final Color accent;
  final Color accentHover;
  final Color accentInk;
  final Color bg;
  final Color border;
  final Color borderStrong;
  final Color borderSubtle;
  final Color error;
  final Color errorBg;
  final Color focusRing;
  final Color focusRingAlpha;
  final Color hoverOverlay;
  final Color info;
  final Color infoBg;
  final Color link;
  final Color muted;
  final Color primary;
  final Color primaryInk;
  final Color raised;
  final Color ringInteractive;
  final Color scrim;
  final Color statusInk;
  final Color success;
  final Color successBg;
  final Color surface;
  final Color text;
  final Color textMuted;
  final Color textSubtle;
  final Color warn;
  final Color warnBg;

  static const ZylvaniSemanticColors monoDark = ZylvaniSemanticColors(
    accent: Color(0xFFFFFFFF),
    accentHover: Color(0xFFEAE8E5),
    accentInk: Color(0xFF201F1D),
    bg: Color(0xFF131211),
    border: Color(0xFF2B2927),
    borderStrong: Color(0xFF3C3936),
    borderSubtle: Color(0x0FFFFFFF),
    error: Color(0xFFFF6568),
    errorBg: Color(0xFF2A0D10),
    focusRing: Color(0xFFFFFFFF),
    focusRingAlpha: Color(0x4DFFFFFF),
    hoverOverlay: Color(0x0DFFFFFF),
    info: Color(0xFF7CC4FA),
    infoBg: Color(0xFF0B1A2B),
    link: Color(0xFFFFFFFF),
    muted: Color(0xFF282624),
    primary: Color(0xFFFFFFFF),
    primaryInk: Color(0xFF201F1D),
    raised: Color(0xFF201F1D),
    ringInteractive: Color(0x1FFFFFFF),
    scrim: Color(0xFF0B0A0A),
    statusInk: Color(0xFF0B0A0A),
    success: Color(0xFF00D294),
    successBg: Color(0xFF042419),
    surface: Color(0xFF181716),
    text: Color(0xFFFFFFFF),
    textMuted: Color(0xFF9E9E9E),
    textSubtle: Color(0xFF8E8B87),
    warn: Color(0xFFF9B826),
    warnBg: Color(0xFF261A04),
  );

  static const ZylvaniSemanticColors monoLight = ZylvaniSemanticColors(
    accent: Color(0xFF131211),
    accentHover: Color(0xFF2D2B29),
    accentInk: Color(0xFFFFFFFF),
    bg: Color(0xFFFFFFFF),
    border: Color(0xFFE5E3E0),
    borderStrong: Color(0xFFC9C6C1),
    borderSubtle: Color(0x12131211),
    error: Color(0xFFC81E27),
    errorBg: Color(0xFFFFF1F2),
    focusRing: Color(0xFF131211),
    focusRingAlpha: Color(0x4D131211),
    hoverOverlay: Color(0x0A131211),
    info: Color(0xFF0B5CAD),
    infoBg: Color(0xFFEFF6FF),
    link: Color(0xFF131211),
    muted: Color(0xFFE6E4E1),
    primary: Color(0xFF131211),
    primaryInk: Color(0xFFFFFFFF),
    raised: Color(0xFFEFEEEC),
    ringInteractive: Color(0x24131211),
    scrim: Color(0xFF131211),
    statusInk: Color(0xFFFFFFFF),
    success: Color(0xFF007956),
    successBg: Color(0xFFECFDF5),
    surface: Color(0xFFF7F6F5),
    text: Color(0xFF131211),
    textMuted: Color(0xFF5C5A57),
    textSubtle: Color(0xFF6E6B68),
    warn: Color(0xFF9A5200),
    warnBg: Color(0xFFFFFBEB),
  );

  ZylvaniSemanticColors copyWith({
    Color? accent,
    Color? accentHover,
    Color? accentInk,
    Color? bg,
    Color? border,
    Color? borderStrong,
    Color? borderSubtle,
    Color? error,
    Color? errorBg,
    Color? focusRing,
    Color? focusRingAlpha,
    Color? hoverOverlay,
    Color? info,
    Color? infoBg,
    Color? link,
    Color? muted,
    Color? primary,
    Color? primaryInk,
    Color? raised,
    Color? ringInteractive,
    Color? scrim,
    Color? statusInk,
    Color? success,
    Color? successBg,
    Color? surface,
    Color? text,
    Color? textMuted,
    Color? textSubtle,
    Color? warn,
    Color? warnBg,
  }) => ZylvaniSemanticColors(
    accent: accent ?? this.accent,
    accentHover: accentHover ?? this.accentHover,
    accentInk: accentInk ?? this.accentInk,
    bg: bg ?? this.bg,
    border: border ?? this.border,
    borderStrong: borderStrong ?? this.borderStrong,
    borderSubtle: borderSubtle ?? this.borderSubtle,
    error: error ?? this.error,
    errorBg: errorBg ?? this.errorBg,
    focusRing: focusRing ?? this.focusRing,
    focusRingAlpha: focusRingAlpha ?? this.focusRingAlpha,
    hoverOverlay: hoverOverlay ?? this.hoverOverlay,
    info: info ?? this.info,
    infoBg: infoBg ?? this.infoBg,
    link: link ?? this.link,
    muted: muted ?? this.muted,
    primary: primary ?? this.primary,
    primaryInk: primaryInk ?? this.primaryInk,
    raised: raised ?? this.raised,
    ringInteractive: ringInteractive ?? this.ringInteractive,
    scrim: scrim ?? this.scrim,
    statusInk: statusInk ?? this.statusInk,
    success: success ?? this.success,
    successBg: successBg ?? this.successBg,
    surface: surface ?? this.surface,
    text: text ?? this.text,
    textMuted: textMuted ?? this.textMuted,
    textSubtle: textSubtle ?? this.textSubtle,
    warn: warn ?? this.warn,
    warnBg: warnBg ?? this.warnBg,
  );

  static ZylvaniSemanticColors lerp(ZylvaniSemanticColors a, ZylvaniSemanticColors b, double t) => ZylvaniSemanticColors(
    accent: Color.lerp(a.accent, b.accent, t) ?? b.accent,
    accentHover: Color.lerp(a.accentHover, b.accentHover, t) ?? b.accentHover,
    accentInk: Color.lerp(a.accentInk, b.accentInk, t) ?? b.accentInk,
    bg: Color.lerp(a.bg, b.bg, t) ?? b.bg,
    border: Color.lerp(a.border, b.border, t) ?? b.border,
    borderStrong: Color.lerp(a.borderStrong, b.borderStrong, t) ?? b.borderStrong,
    borderSubtle: Color.lerp(a.borderSubtle, b.borderSubtle, t) ?? b.borderSubtle,
    error: Color.lerp(a.error, b.error, t) ?? b.error,
    errorBg: Color.lerp(a.errorBg, b.errorBg, t) ?? b.errorBg,
    focusRing: Color.lerp(a.focusRing, b.focusRing, t) ?? b.focusRing,
    focusRingAlpha: Color.lerp(a.focusRingAlpha, b.focusRingAlpha, t) ?? b.focusRingAlpha,
    hoverOverlay: Color.lerp(a.hoverOverlay, b.hoverOverlay, t) ?? b.hoverOverlay,
    info: Color.lerp(a.info, b.info, t) ?? b.info,
    infoBg: Color.lerp(a.infoBg, b.infoBg, t) ?? b.infoBg,
    link: Color.lerp(a.link, b.link, t) ?? b.link,
    muted: Color.lerp(a.muted, b.muted, t) ?? b.muted,
    primary: Color.lerp(a.primary, b.primary, t) ?? b.primary,
    primaryInk: Color.lerp(a.primaryInk, b.primaryInk, t) ?? b.primaryInk,
    raised: Color.lerp(a.raised, b.raised, t) ?? b.raised,
    ringInteractive: Color.lerp(a.ringInteractive, b.ringInteractive, t) ?? b.ringInteractive,
    scrim: Color.lerp(a.scrim, b.scrim, t) ?? b.scrim,
    statusInk: Color.lerp(a.statusInk, b.statusInk, t) ?? b.statusInk,
    success: Color.lerp(a.success, b.success, t) ?? b.success,
    successBg: Color.lerp(a.successBg, b.successBg, t) ?? b.successBg,
    surface: Color.lerp(a.surface, b.surface, t) ?? b.surface,
    text: Color.lerp(a.text, b.text, t) ?? b.text,
    textMuted: Color.lerp(a.textMuted, b.textMuted, t) ?? b.textMuted,
    textSubtle: Color.lerp(a.textSubtle, b.textSubtle, t) ?? b.textSubtle,
    warn: Color.lerp(a.warn, b.warn, t) ?? b.warn,
    warnBg: Color.lerp(a.warnBg, b.warnBg, t) ?? b.warnBg,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ZylvaniSemanticColors &&
          accent == other.accent &&
          accentHover == other.accentHover &&
          accentInk == other.accentInk &&
          bg == other.bg &&
          border == other.border &&
          borderStrong == other.borderStrong &&
          borderSubtle == other.borderSubtle &&
          error == other.error &&
          errorBg == other.errorBg &&
          focusRing == other.focusRing &&
          focusRingAlpha == other.focusRingAlpha &&
          hoverOverlay == other.hoverOverlay &&
          info == other.info &&
          infoBg == other.infoBg &&
          link == other.link &&
          muted == other.muted &&
          primary == other.primary &&
          primaryInk == other.primaryInk &&
          raised == other.raised &&
          ringInteractive == other.ringInteractive &&
          scrim == other.scrim &&
          statusInk == other.statusInk &&
          success == other.success &&
          successBg == other.successBg &&
          surface == other.surface &&
          text == other.text &&
          textMuted == other.textMuted &&
          textSubtle == other.textSubtle &&
          warn == other.warn &&
          warnBg == other.warnBg;

  @override
  int get hashCode => Object.hashAll([accent, accentHover, accentInk, bg, border, borderStrong, borderSubtle, error, errorBg, focusRing, focusRingAlpha, hoverOverlay, info, infoBg, link, muted, primary, primaryInk, raised, ringInteractive, scrim, statusInk, success, successBg, surface, text, textMuted, textSubtle, warn, warnBg]);
}

/// Tier 2 semantic layout dimensions.
abstract final class ZylvaniLayoutTokens {
  static const double controlHeightSm = 36.0;
  static const double controlHeightMd = 40.0;
  static const double controlHeightLg = 44.0;
  static const double gutterCompact = 16.0;
  static const double gutterStandard = 24.0;
  static const double gutterWide = 40.0;
  static const double maxWidth = 1200.0;
  static const double proseWidth = 720.0;
}

/// Tier 3 component default token values.
abstract final class ZylvaniComponentTokens {
  static const double buttonGap = 8.0;
  static const double buttonHeightLg = 44.0;
  static const double buttonHeightMd = 40.0;
  static const double buttonHeightSm = 36.0;
  static const double buttonPaddingX = 20.0;
  static const double buttonRadius = 999.0;
  static const double cardBorderWidth = 1.0;
  static const double cardPadding = 20.0;
  static const double cardRadius = 24.0;
  static const double chipGap = 4.0;
  static const double chipHeight = 36.0;
  static const double chipPaddingX = 12.0;
  static const double chipRadius = 999.0;
  static const double drawerMaxWidth = 560.0;
  static const double drawerPadding = 24.0;
  static const double drawerWidth = 420.0;
  static const double inputBorderWidth = 1.0;
  static const double inputHeight = 40.0;
  static const double inputPaddingX = 12.0;
  static const double inputRadius = 12.0;
  static const double modalMaxWidth = 560.0;
  static const double modalMinWidth = 360.0;
  static const double modalPadding = 24.0;
  static const double modalRadius = 28.0;
  static const double sidebarItemHeight = 40.0;
  static const double sidebarRailWidth = 64.0;
  static const double sidebarWidth = 240.0;
  static const double sliverHeaderHeight = 64.0;
  static const double sliverItemGap = 12.0;
  static const double sliverPinnedBarHeight = 48.0;
  static const double sliverSectionGap = 24.0;
  static const double tableCellPaddingX = 12.0;
  static const double tableHeaderHeight = 40.0;
  static const double tableRowHeight = 44.0;
}
