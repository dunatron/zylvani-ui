// zylvani_tokens.dart: Zylvani Design System v2.2 tokens (generated from tokens.json, 2026-10-11).
//
// Drop-in proposal for package:zylvani_ui. It mirrors the existing ThemeExtension
// architecture (ZylvaniColors, ZylvaniSpacing, ZylvaniRadii, ZylvaniTextStyles,
// SeverityTones, StatusTones, skeleton) and adds ZylvaniElevation, ZylvaniMotion,
// EnvironmentTones and ChartPalette.
//
// Rules:
//  * Widgets read semantic tokens only (never primitives, never raw hex).
//  * Every extension implements copyWith + lerp. Tones now lerp too (v1 snapped at t=0.5).
//  * Regenerate rather than hand-edit: source/build_dart.py from tokens.json (see IMPLEMENTATION_REPORT.md), or port it to tool/gen_tokens.dart.
//
// ignore_for_file: public_member_api_docs, sort_constructors_first

import 'dart:math' as math;
import 'dart:ui' show FontFeature, lerpDouble;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:zylvani_ui/foundation/zylvani_layout_size.dart';
import 'package:zylvani_ui/foundation/zylvani_reduce_motion.dart';
import 'package:zylvani_ui/src/theme/zylvani_tokens.g.dart';

/// WCAG contrast ratio. Alpha is ignored; pass opaque colours.
double contrastRatio(Color a, Color b) {
  final lighter = math.max(a.computeLuminance(), b.computeLuminance());
  final darker = math.min(a.computeLuminance(), b.computeLuminance());
  return (lighter + 0.05) / (darker + 0.05);
}

// ───────────────────────────────────────────────────────────────────────────
// Primitive ramps (reference only; do not use in widgets)
// ───────────────────────────────────────────────────────────────────────────
abstract final class ZylvaniPalette {
  static const neutral0 = Color(0xFFFFFFFF);
  static const neutral50 = Color(0xFFFAFAFA);
  static const neutral100 = Color(0xFFF4F4F4);
  static const neutral150 = Color(0xFFEDEDED);
  static const neutral200 = Color(0xFFE5E5E5);
  static const neutral300 = Color(0xFFD4D4D4);
  static const neutral400 = Color(0xFFA3A3A3);
  static const neutral450 = Color(0xFF8A8A8A);
  static const neutral500 = Color(0xFF737373);
  static const neutral550 = Color(0xFF6B6B6B);
  static const neutral600 = Color(0xFF525252);
  static const neutral700 = Color(0xFF404040);
  static const neutral750 = Color(0xFF333333);
  static const neutral800 = Color(0xFF262626);
  static const neutral850 = Color(0xFF1F1F1F);
  static const neutral875 = Color(0xFF1C1C1C);
  static const neutral900 = Color(0xFF171717);
  static const neutral925 = Color(0xFF111111);
  static const neutral950 = Color(0xFF0A0A0A);
  static const neutral1000 = Color(0xFF000000);
  static const blue50 = Color(0xFFEFF6FF);
  static const blue100 = Color(0xFFDDEBFF);
  static const blue200 = Color(0xFFBCD7FF);
  static const blue300 = Color(0xFF8DBBFF);
  static const blue400 = Color(0xFF4D9BFF);
  static const blue500 = Color(0xFF1F82FA);
  static const blue600 = Color(0xFF0070F3);
  static const blue700 = Color(0xFF0062D6);
  static const blue800 = Color(0xFF0052B4);
  static const blue900 = Color(0xFF0B3A7A);
  static const blue950 = Color(0xFF0A1A33);
  static const red50 = Color(0xFFFFF2F2);
  static const red100 = Color(0xFFFFE3E3);
  static const red200 = Color(0xFFFFC9CA);
  static const red300 = Color(0xFFFFA3A5);
  static const red400 = Color(0xFFFF7B7E);
  static const red500 = Color(0xFFE5484D);
  static const red600 = Color(0xFFD13438);
  static const red700 = Color(0xFFC42B30);
  static const red800 = Color(0xFF9A1F24);
  static const red900 = Color(0xFF5C1518);
  static const red950 = Color(0xFF2A0F11);
  static const amber50 = Color(0xFFFFF8EB);
  static const amber100 = Color(0xFFFFEFCC);
  static const amber200 = Color(0xFFFFDD99);
  static const amber300 = Color(0xFFFFC95C);
  static const amber400 = Color(0xFFF7B541);
  static const amber500 = Color(0xFFF5A623);
  static const amber600 = Color(0xFFD98B0B);
  static const amber700 = Color(0xFF9A5B00);
  static const amber800 = Color(0xFF774500);
  static const amber900 = Color(0xFF4A2C00);
  static const amber950 = Color(0xFF241703);
  static const green50 = Color(0xFFEDFCF4);
  static const green100 = Color(0xFFD3F6E3);
  static const green200 = Color(0xFFA6ECC8);
  static const green300 = Color(0xFF6FDDA7);
  static const green400 = Color(0xFF3DD68C);
  static const green500 = Color(0xFF2BB673);
  static const green600 = Color(0xFF1E9A5E);
  static const green700 = Color(0xFF157A4A);
  static const green800 = Color(0xFF0F5C38);
  static const green900 = Color(0xFF0B3B25);
  static const green950 = Color(0xFF061F14);
  static const magenta50 = Color(0xFFFFF0F8);
  static const magenta100 = Color(0xFFFDE0EF);
  static const magenta200 = Color(0xFFF9C2E0);
  static const magenta300 = Color(0xFFF39ACB);
  static const magenta400 = Color(0xFFF472B6);
  static const magenta500 = Color(0xFFDB3E95);
  static const magenta600 = Color(0xFFC0267A);
  static const magenta700 = Color(0xFFA01F67);
  static const magenta800 = Color(0xFF7A184F);
  static const magenta900 = Color(0xFF4A0F31);
  static const magenta950 = Color(0xFF26081A);
  static const iris50 = Color(0xFFF4F2FF);
  static const iris100 = Color(0xFFEAE6FF);
  static const iris200 = Color(0xFFD5CCFF);
  static const iris300 = Color(0xFFB7A8FF);
  static const iris400 = Color(0xFF9A86FF);
  static const iris500 = Color(0xFF7C5CFF);
  static const iris600 = Color(0xFF6A45F0);
  static const iris700 = Color(0xFF5A34D6);
  static const iris800 = Color(0xFF4527A8);
  static const iris900 = Color(0xFF2C1B6E);
  static const iris950 = Color(0xFF160F38);
  static const teal50 = Color(0xFFEDFCF9);
  static const teal100 = Color(0xFFCFF7EF);
  static const teal200 = Color(0xFF9FEEDF);
  static const teal300 = Color(0xFF5FDDC8);
  static const teal400 = Color(0xFF2DD4BF);
  static const teal500 = Color(0xFF14B8A6);
  static const teal600 = Color(0xFF0D9488);
  static const teal700 = Color(0xFF0F766E);
  static const teal800 = Color(0xFF115E59);
  static const teal900 = Color(0xFF0B3F3B);
  static const teal950 = Color(0xFF05211F);
  static const plum50 = Color(0xFFFAF3FF);
  static const plum100 = Color(0xFFF3E4FF);
  static const plum200 = Color(0xFFE6C8FF);
  static const plum300 = Color(0xFFD3A1FF);
  static const plum400 = Color(0xFFC17BFF);
  static const plum500 = Color(0xFFA855F7);
  static const plum600 = Color(0xFF9333EA);
  static const plum700 = Color(0xFF7E22CE);
  static const plum800 = Color(0xFF5E1A99);
  static const plum900 = Color(0xFF3B1163);
  static const plum950 = Color(0xFF1E0933);
}

// ───────────────────────────────────────────────────────────────────────────
// ZylvaniColors v2 (semantic)
// ───────────────────────────────────────────────────────────────────────────
@immutable
class ZylvaniColors extends ThemeExtension<ZylvaniColors> {
  const ZylvaniColors({
    required this.bgCanvas,
    required this.bgSidebar,
    required this.bgSurface,
    required this.bgRaised,
    required this.bgMuted,
    required this.bgEmphasis,
    required this.bgInverse,
    required this.bgInverseHover,
    required this.border,
    required this.borderStrong,
    required this.borderSubtle,
    required this.borderControl,
    required this.fg,
    required this.fgMuted,
    required this.fgSubtle,
    required this.fgDisabled,
    required this.fgOnAccent,
    required this.fgInverse,
    required this.accent,
    required this.accentHover,
    required this.accentPressed,
    required this.accentFg,
    required this.accentSoft,
    required this.accentBorder,
    required this.focusRing,
    required this.danger,
    required this.dangerHover,
    required this.dangerFg,
    required this.dangerSoft,
    required this.dangerBorder,
    required this.warning,
    required this.warningFg,
    required this.warningSoft,
    required this.warningBorder,
    required this.warningOnFill,
    required this.success,
    required this.successFg,
    required this.successSoft,
    required this.successBorder,
    required this.fatal,
    required this.fatalFg,
    required this.fatalSoft,
    required this.ai,
    required this.aiFg,
    required this.aiSoft,
    required this.aiBorder,
    required this.aiGradientStart,
    required this.aiGradientEnd,
    required this.codeKeyword,
    required this.codeString,
    required this.codeNumber,
    required this.codeFunction,
    required this.codeType,
    required this.codeComment,
    required this.stateHover,
    required this.statePressed,
    required this.stateSelected,
    required this.stateDragged,
    required this.scrim,
    required this.selection,
    required this.skeletonBase,
    required this.skeletonHighlight,
    required this.scrollbar,
  });

  /// `bg.canvas` · App background behind everything (scaffold).
  final Color bgCanvas;

  /// `bg.sidebar` · Sidebar and top bar.
  final Color bgSidebar;

  /// `bg.surface` · Cards, tables, panels.
  final Color bgSurface;

  /// `bg.raised` · Menus, popovers, dialogs, drawers (pair with elevation).
  final Color bgRaised;

  /// `bg.muted` · Input fill, code, inline chips, skeleton base.
  final Color bgMuted;

  /// `bg.emphasis` · Selected neutral row, kbd, strong chip.
  final Color bgEmphasis;

  /// `bg.inverse` · Tooltip and toast surface.
  final Color bgInverse;

  /// `bg.inverseHover` · Primary button hover on inverse fill.
  final Color bgInverseHover;

  /// `border.default` · Dividers, card and input borders.
  final Color border;

  /// `border.strong` · Secondary button border, hovered input border.
  final Color borderStrong;

  /// `border.subtle` · Row separators inside cards.
  final Color borderSubtle;

  /// `border.control` · Empty text inputs, checkbox/radio rings, switch tracks (≥3:1 UI).
  final Color borderControl;

  /// `fg.default` · Primary text and icons.
  final Color fg;

  /// `fg.muted` · Secondary text, labels, metadata.
  final Color fgMuted;

  /// `fg.subtle` · Captions, placeholders, idle icons. AA on canvas, surface and muted.
  final Color fgSubtle;

  /// `fg.disabled` · Disabled text and icons (exempt from AA, kept >= 2.4:1).
  final Color fgDisabled;

  /// `fg.onAccent` · Text on accent, danger, fatal, AI fills.
  final Color fgOnAccent;

  /// `fg.inverse` · Text on inverse surface (tooltips, toasts).
  final Color fgInverse;

  /// `accent.default` · Primary fill, selected indicator. Brand blue #0070F3.
  final Color accent;

  /// `accent.hover` · Primary fill on hover.
  final Color accentHover;

  /// `accent.pressed` · Primary fill when pressed.
  final Color accentPressed;

  /// `accent.fg` · Links, accent text, selected nav text.
  final Color accentFg;

  /// `accent.soft` · Selected row/nav background, info banner.
  final Color accentSoft;

  /// `accent.border` · Info and selected borders.
  final Color accentBorder;

  /// `focus.ring` · 2px focus ring, 2px offset in bg colour.
  final Color focusRing;

  /// `danger.default` · Destructive button fill, error icons.
  final Color danger;

  /// `danger.hover` · Destructive fill hover.
  final Color dangerHover;

  /// `danger.fg` · Error text, bad deltas, invalid field message.
  final Color dangerFg;

  /// `danger.soft` · Error banner, error badge background.
  final Color dangerSoft;

  /// `danger.border` · Error banner and invalid input border (light uses danger.default for inputs).
  final Color dangerBorder;

  /// `warning.default` · Warning icon and fill. Same hue both themes.
  final Color warning;

  /// `warning.fg` · Warning text.
  final Color warningFg;

  /// `warning.soft` · Warning banner and badge background.
  final Color warningSoft;

  /// `warning.border` · Warning borders.
  final Color warningBorder;

  /// `warning.onFill` · Text on a solid warning fill (never white).
  final Color warningOnFill;

  /// `success.default` · Success icon/indicator. Never put text on it (use success.fg on success.soft).
  final Color success;

  /// `success.fg` · Success text, good deltas.
  final Color successFg;

  /// `success.soft` · Success banner and badge background.
  final Color successSoft;

  /// `success.border` · Success borders.
  final Color successBorder;

  /// `fatal.default` · Fatal dot, text tint and chart series.
  final Color fatal;

  /// `fatal.fg` · Fatal text.
  final Color fatalFg;

  /// `fatal.soft` · Fatal badge background (subtle only).
  final Color fatalSoft;

  /// `ai.default` · AI action fill and sparkle glyph.
  final Color ai;

  /// `ai.fg` · AI text, AI links.
  final Color aiFg;

  /// `ai.soft` · AI panel background.
  final Color aiSoft;

  /// `ai.border` · AI panel border.
  final Color aiBorder;

  /// `ai.gradientStart` · AI gradient stroke start.
  final Color aiGradientStart;

  /// `ai.gradientEnd` · AI gradient stroke end.
  final Color aiGradientEnd;

  /// `code.keyword` · Syntax: keywords.
  final Color codeKeyword;

  /// `code.string` · Syntax: strings.
  final Color codeString;

  /// `code.number` · Syntax: numbers.
  final Color codeNumber;

  /// `code.function` · Syntax: functions, links in markdown.
  final Color codeFunction;

  /// `code.type` · Syntax: types and classes.
  final Color codeType;

  /// `code.comment` · Syntax: comments.
  final Color codeComment;

  /// `state.hover`
  final Color stateHover;

  /// `state.pressed`
  final Color statePressed;

  /// `state.selected`
  final Color stateSelected;

  /// `state.dragged`
  final Color stateDragged;

  /// `scrim`
  final Color scrim;

  /// `selection`
  final Color selection;

  /// `skeleton.base`
  final Color skeletonBase;

  /// `skeleton.highlight`
  final Color skeletonHighlight;

  /// `scrollbar`
  final Color scrollbar;

  /// Live factory name.
  factory ZylvaniColors.fromScheme(ColorScheme scheme) =>
      ZylvaniColors.fromColorScheme(scheme);

  /// Delta colours. See [deltaColor].
  Color get deltaGood => successFg;
  Color get deltaBad => dangerFg;
  Color get deltaNeutral => fgMuted;

  /// Palette-invariant semantics (status soft fills, AI, code, chrome) for
  /// building [light]/[dark] without recursion. Neutrals and accent come from
  /// [ZylvaniSemanticColors] via [ZylvaniColors.fromSemantic].
  static const _semanticAnchorLight = ZylvaniColors(
    bgCanvas: Color(0xFFFAFAFA),
    bgSidebar: Color(0xFFFAFAFA),
    bgSurface: Color(0xFFFFFFFF),
    bgRaised: Color(0xFFFFFFFF),
    bgMuted: Color(0xFFF4F4F4),
    bgEmphasis: Color(0xFFEDEDED),
    bgInverse: Color(0xFF171717),
    bgInverseHover: Color(0xFF404040),
    border: Color(0xFFE5E5E5),
    borderStrong: Color(0xFFD4D4D4),
    borderSubtle: Color(0xFFEDEDED),
    borderControl: Color(0xFF8F8F8F),
    fg: Color(0xFF171717),
    fgMuted: Color(0xFF525252),
    fgSubtle: Color(0xFF6B6B6B),
    fgDisabled: Color(0xFFA3A3A3),
    fgOnAccent: Color(0xFFFFFFFF),
    fgInverse: Color(0xFFFAFAFA),
    accent: Color(0xFF0070F3),
    accentHover: Color(0xFF0062D6),
    accentPressed: Color(0xFF0052B4),
    accentFg: Color(0xFF0062D6),
    accentSoft: Color(0xFFEFF6FF),
    accentBorder: Color(0xFFBCD7FF),
    focusRing: Color(0xFF0070F3),
    danger: Color(0xFFD13438),
    dangerHover: Color(0xFFC42B30),
    dangerFg: Color(0xFFC42B30),
    dangerSoft: Color(0xFFFFF2F2),
    dangerBorder: Color(0xFFFFC9CA),
    warning: Color(0xFFF5A623),
    warningFg: Color(0xFF9A5B00),
    warningSoft: Color(0xFFFFF8EB),
    warningBorder: Color(0xFFFFDD99),
    warningOnFill: Color(0xFF171717),
    success: Color(0xFF1E9A5E),
    successFg: Color(0xFF137345),
    successSoft: Color(0xFFEDFCF4),
    successBorder: Color(0xFFA6ECC8),
    fatal: Color(0xFFC0267A),
    fatalFg: Color(0xFFA01F67),
    fatalSoft: Color(0xFFFFF0F8),
    ai: Color(0xFF6A45F0),
    aiFg: Color(0xFF5A34D6),
    aiSoft: Color(0xFFF4F2FF),
    aiBorder: Color(0xFFD5CCFF),
    aiGradientStart: Color(0xFF0070F3),
    aiGradientEnd: Color(0xFF7C5CFF),
    codeKeyword: Color(0xFF5A34D6),
    codeString: Color(0xFF157A4A),
    codeNumber: Color(0xFF9A5B00),
    codeFunction: Color(0xFF0062D6),
    codeType: Color(0xFF0F766E),
    codeComment: Color(0xFF6B6B6B),
    stateHover: Color(0xFFF4F4F4),
    statePressed: Color(0x17171717),
    stateSelected: Color(0xFFEDEDED),
    stateDragged: Color(0x24171717),
    scrim: Color(0x4D0A0A0A),
    selection: Color(0x330070F3),
    skeletonBase: Color(0xFFEDEDED),
    skeletonHighlight: Color(0xFFF7F7F7),
    scrollbar: Color(0x47171717),
  );

  static const _semanticAnchorDark = ZylvaniColors(
    bgCanvas: Color(0xFF0A0A0A),
    bgSidebar: Color(0xFF0A0A0A),
    bgSurface: Color(0xFF111111),
    bgRaised: Color(0xFF171717),
    bgMuted: Color(0xFF1C1C1C),
    bgEmphasis: Color(0xFF262626),
    bgInverse: Color(0xFFFAFAFA),
    bgInverseHover: Color(0xFFD4D4D4),
    border: Color(0xFF262626),
    borderStrong: Color(0xFF404040),
    borderSubtle: Color(0xFF1F1F1F),
    borderControl: Color(0xFF6B6B6B),
    fg: Color(0xFFFAFAFA),
    fgMuted: Color(0xFFA3A3A3),
    fgSubtle: Color(0xFF8A8A8A),
    fgDisabled: Color(0xFF5C5C5C),
    fgOnAccent: Color(0xFFFFFFFF),
    fgInverse: Color(0xFF171717),
    accent: Color(0xFF0070F3),
    accentHover: Color(0xFF0062D6),
    accentPressed: Color(0xFF0052B4),
    accentFg: Color(0xFF4D9BFF),
    accentSoft: Color(0xFF0A1A33),
    accentBorder: Color(0xFF0B3A7A),
    focusRing: Color(0xFF4D9BFF),
    danger: Color(0xFFD13438),
    dangerHover: Color(0xFFC42B30),
    dangerFg: Color(0xFFFF7B7E),
    dangerSoft: Color(0xFF2A0F11),
    dangerBorder: Color(0xFF5C1518),
    warning: Color(0xFFF5A623),
    warningFg: Color(0xFFF7B541),
    warningSoft: Color(0xFF241703),
    warningBorder: Color(0xFF4A2C00),
    warningOnFill: Color(0xFF171717),
    success: Color(0xFF3DD68C),
    successFg: Color(0xFF3DD68C),
    successSoft: Color(0xFF061F14),
    successBorder: Color(0xFF0B3B25),
    fatal: Color(0xFFC0267A),
    fatalFg: Color(0xFFF472B6),
    fatalSoft: Color(0xFF26081A),
    ai: Color(0xFF6A45F0),
    aiFg: Color(0xFFB7A8FF),
    aiSoft: Color(0xFF160F38),
    aiBorder: Color(0xFF2C1B6E),
    aiGradientStart: Color(0xFF4D9BFF),
    aiGradientEnd: Color(0xFF9A86FF),
    codeKeyword: Color(0xFFB7A8FF),
    codeString: Color(0xFF6FDDA7),
    codeNumber: Color(0xFFFFC95C),
    codeFunction: Color(0xFF8DBBFF),
    codeType: Color(0xFF5FDDC8),
    codeComment: Color(0xFF8A8A8A),
    stateHover: Color(0xFF1C1C1C),
    statePressed: Color(0x1AFAFAFA),
    stateSelected: Color(0xFF262626),
    stateDragged: Color(0x29FAFAFA),
    scrim: Color(0xCC000000),
    selection: Color(0x474D9BFF),
    skeletonBase: Color(0xFF1C1C1C),
    skeletonHighlight: Color(0xFF262626),
    scrollbar: Color(0x3DFAFAFA),
  );

  static final light = fromSemantic(
    ZylvaniSemanticColors.monoLight,
    Brightness.light,
  );

  static final dark = fromSemantic(
    ZylvaniSemanticColors.monoDark,
    Brightness.dark,
  );

  /// Builds [ZylvaniColors] from generated Mono [ZylvaniSemanticColors].
  static ZylvaniColors fromSemantic(ZylvaniSemanticColors v, Brightness b) {
    final anchor = b == Brightness.dark
        ? _semanticAnchorDark
        : _semanticAnchorLight;
    return anchor.copyWith(
      bgCanvas: v.bg,
      bgSidebar: v.bg,
      bgSurface: v.surface,
      bgRaised: v.raised,
      bgMuted: v.muted,
      bgEmphasis: Color.lerp(v.muted, v.borderStrong, 0.22),
      bgInverse: v.text,
      bgInverseHover: Color.lerp(v.text, v.bg, 0.14),
      border: v.border,
      borderStrong: v.borderStrong,
      borderSubtle: Color.lerp(v.border, v.bg, 0.4),
      borderControl: v.textSubtle,
      fg: v.text,
      fgMuted: v.textMuted,
      fgSubtle: v.textSubtle,
      fgDisabled: Color.lerp(v.textSubtle, v.bg, 0.36),
      fgOnAccent: v.accentInk,
      fgInverse: v.bg,
      accent: v.accent,
      accentHover: v.accentHover,
      accentPressed: v.accentHover,
      accentFg: v.link,
      accentSoft: Color.lerp(v.bg, v.accent, 0.14),
      accentBorder: Color.lerp(v.bg, v.accent, 0.42),
      focusRing: v.focusRing,
      danger: v.error,
      dangerHover: Color.lerp(
        v.error,
        b == Brightness.dark ? v.bg : v.text,
        0.12,
      ),
      dangerFg: v.error,
      warningFg: v.warn,
      successFg: v.success,
      stateHover: Color.lerp(v.bg, v.text, 0.05),
      stateSelected: Color.lerp(v.bg, v.accent, 0.14),
      selection: v.accent.withValues(alpha: 0.28),
      skeletonBase: v.muted,
      skeletonHighlight: v.raised,
      aiGradientStart: v.accent,
      aiGradientEnd: v.accentHover,
    );
  }

  /// Custom (seed) appearance: neutrals, accent and focus come from the
  /// ColorScheme. Status, severity, environment, AI and code colours stay fixed
  /// per brightness so their meaning never drifts.
  factory ZylvaniColors.fromColorScheme(ColorScheme cs) {
    final base = cs.brightness == Brightness.dark ? dark : light;
    final isDark = cs.brightness == Brightness.dark;
    return base.copyWith(
      bgCanvas: isDark ? cs.surfaceContainerLowest : cs.surfaceContainerLow,
      bgSidebar: isDark ? cs.surfaceContainerLowest : cs.surfaceContainerLow,
      bgSurface: isDark ? cs.surfaceContainerLow : cs.surfaceContainerLowest,
      bgRaised: isDark ? cs.surfaceContainer : cs.surfaceContainerLowest,
      bgMuted: cs.surfaceContainerHigh,
      bgEmphasis: cs.surfaceContainerHighest,
      bgInverse: cs.inverseSurface,
      fgInverse: cs.onInverseSurface,
      border: cs.outlineVariant,
      borderStrong: Color.alphaBlend(
        cs.outline.withValues(alpha: 0.55),
        cs.outlineVariant,
      ),
      borderSubtle: Color.alphaBlend(
        cs.outlineVariant.withValues(alpha: 0.6),
        cs.surface,
      ),
      fg: cs.onSurface,
      fgMuted: cs.onSurfaceVariant,
      // v1 used fgMuted@72%, which fails AA. A light 18% blend toward surface keeps AA for M3 schemes (verify with the contrast test).
      fgSubtle: _seedFgSubtle(cs),
      fgDisabled: cs.onSurface.withValues(alpha: 0.38),
      fgOnAccent: cs.onPrimary,
      accent: cs.primary,
      accentHover: Color.lerp(cs.primary, cs.onPrimaryContainer, 0.12)!,
      accentPressed: Color.lerp(cs.primary, cs.onPrimaryContainer, 0.24)!,
      accentFg: isDark
          ? cs.primary
          : Color.lerp(cs.primary, cs.onPrimaryContainer, 0.2)!,
      accentSoft: cs.primaryContainer.withValues(alpha: isDark ? 0.35 : 0.6),
      accentBorder: cs.primary.withValues(alpha: 0.35),
      focusRing: cs.primary,
      stateSelected: cs.primary.withValues(alpha: isDark ? 0.14 : 0.10),
      selection: cs.primary.withValues(alpha: 0.24),
      skeletonBase: cs.surfaceContainerHigh,
      skeletonHighlight: cs.surfaceContainerHighest,
    );
  }

  @override
  ZylvaniColors copyWith({
    Color? bgCanvas,
    Color? bgSidebar,
    Color? bgSurface,
    Color? bgRaised,
    Color? bgMuted,
    Color? bgEmphasis,
    Color? bgInverse,
    Color? bgInverseHover,
    Color? border,
    Color? borderStrong,
    Color? borderSubtle,
    Color? borderControl,
    Color? fg,
    Color? fgMuted,
    Color? fgSubtle,
    Color? fgDisabled,
    Color? fgOnAccent,
    Color? fgInverse,
    Color? accent,
    Color? accentHover,
    Color? accentPressed,
    Color? accentFg,
    Color? accentSoft,
    Color? accentBorder,
    Color? focusRing,
    Color? danger,
    Color? dangerHover,
    Color? dangerFg,
    Color? dangerSoft,
    Color? dangerBorder,
    Color? warning,
    Color? warningFg,
    Color? warningSoft,
    Color? warningBorder,
    Color? warningOnFill,
    Color? success,
    Color? successFg,
    Color? successSoft,
    Color? successBorder,
    Color? fatal,
    Color? fatalFg,
    Color? fatalSoft,
    Color? ai,
    Color? aiFg,
    Color? aiSoft,
    Color? aiBorder,
    Color? aiGradientStart,
    Color? aiGradientEnd,
    Color? codeKeyword,
    Color? codeString,
    Color? codeNumber,
    Color? codeFunction,
    Color? codeType,
    Color? codeComment,
    Color? stateHover,
    Color? statePressed,
    Color? stateSelected,
    Color? stateDragged,
    Color? scrim,
    Color? selection,
    Color? skeletonBase,
    Color? skeletonHighlight,
    Color? scrollbar,
  }) {
    return ZylvaniColors(
      bgCanvas: bgCanvas ?? this.bgCanvas,
      bgSidebar: bgSidebar ?? this.bgSidebar,
      bgSurface: bgSurface ?? this.bgSurface,
      bgRaised: bgRaised ?? this.bgRaised,
      bgMuted: bgMuted ?? this.bgMuted,
      bgEmphasis: bgEmphasis ?? this.bgEmphasis,
      bgInverse: bgInverse ?? this.bgInverse,
      bgInverseHover: bgInverseHover ?? this.bgInverseHover,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      borderControl: borderControl ?? this.borderControl,
      fg: fg ?? this.fg,
      fgMuted: fgMuted ?? this.fgMuted,
      fgSubtle: fgSubtle ?? this.fgSubtle,
      fgDisabled: fgDisabled ?? this.fgDisabled,
      fgOnAccent: fgOnAccent ?? this.fgOnAccent,
      fgInverse: fgInverse ?? this.fgInverse,
      accent: accent ?? this.accent,
      accentHover: accentHover ?? this.accentHover,
      accentPressed: accentPressed ?? this.accentPressed,
      accentFg: accentFg ?? this.accentFg,
      accentSoft: accentSoft ?? this.accentSoft,
      accentBorder: accentBorder ?? this.accentBorder,
      focusRing: focusRing ?? this.focusRing,
      danger: danger ?? this.danger,
      dangerHover: dangerHover ?? this.dangerHover,
      dangerFg: dangerFg ?? this.dangerFg,
      dangerSoft: dangerSoft ?? this.dangerSoft,
      dangerBorder: dangerBorder ?? this.dangerBorder,
      warning: warning ?? this.warning,
      warningFg: warningFg ?? this.warningFg,
      warningSoft: warningSoft ?? this.warningSoft,
      warningBorder: warningBorder ?? this.warningBorder,
      warningOnFill: warningOnFill ?? this.warningOnFill,
      success: success ?? this.success,
      successFg: successFg ?? this.successFg,
      successSoft: successSoft ?? this.successSoft,
      successBorder: successBorder ?? this.successBorder,
      fatal: fatal ?? this.fatal,
      fatalFg: fatalFg ?? this.fatalFg,
      fatalSoft: fatalSoft ?? this.fatalSoft,
      ai: ai ?? this.ai,
      aiFg: aiFg ?? this.aiFg,
      aiSoft: aiSoft ?? this.aiSoft,
      aiBorder: aiBorder ?? this.aiBorder,
      aiGradientStart: aiGradientStart ?? this.aiGradientStart,
      aiGradientEnd: aiGradientEnd ?? this.aiGradientEnd,
      codeKeyword: codeKeyword ?? this.codeKeyword,
      codeString: codeString ?? this.codeString,
      codeNumber: codeNumber ?? this.codeNumber,
      codeFunction: codeFunction ?? this.codeFunction,
      codeType: codeType ?? this.codeType,
      codeComment: codeComment ?? this.codeComment,
      stateHover: stateHover ?? this.stateHover,
      statePressed: statePressed ?? this.statePressed,
      stateSelected: stateSelected ?? this.stateSelected,
      stateDragged: stateDragged ?? this.stateDragged,
      scrim: scrim ?? this.scrim,
      selection: selection ?? this.selection,
      skeletonBase: skeletonBase ?? this.skeletonBase,
      skeletonHighlight: skeletonHighlight ?? this.skeletonHighlight,
      scrollbar: scrollbar ?? this.scrollbar,
    );
  }

  @override
  ZylvaniColors lerp(ThemeExtension<ZylvaniColors>? other, double t) {
    if (other is! ZylvaniColors) return this;
    return ZylvaniColors(
      bgCanvas: Color.lerp(bgCanvas, other.bgCanvas, t)!,
      bgSidebar: Color.lerp(bgSidebar, other.bgSidebar, t)!,
      bgSurface: Color.lerp(bgSurface, other.bgSurface, t)!,
      bgRaised: Color.lerp(bgRaised, other.bgRaised, t)!,
      bgMuted: Color.lerp(bgMuted, other.bgMuted, t)!,
      bgEmphasis: Color.lerp(bgEmphasis, other.bgEmphasis, t)!,
      bgInverse: Color.lerp(bgInverse, other.bgInverse, t)!,
      bgInverseHover: Color.lerp(bgInverseHover, other.bgInverseHover, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      borderControl: Color.lerp(borderControl, other.borderControl, t)!,
      fg: Color.lerp(fg, other.fg, t)!,
      fgMuted: Color.lerp(fgMuted, other.fgMuted, t)!,
      fgSubtle: Color.lerp(fgSubtle, other.fgSubtle, t)!,
      fgDisabled: Color.lerp(fgDisabled, other.fgDisabled, t)!,
      fgOnAccent: Color.lerp(fgOnAccent, other.fgOnAccent, t)!,
      fgInverse: Color.lerp(fgInverse, other.fgInverse, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentHover: Color.lerp(accentHover, other.accentHover, t)!,
      accentPressed: Color.lerp(accentPressed, other.accentPressed, t)!,
      accentFg: Color.lerp(accentFg, other.accentFg, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      accentBorder: Color.lerp(accentBorder, other.accentBorder, t)!,
      focusRing: Color.lerp(focusRing, other.focusRing, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerHover: Color.lerp(dangerHover, other.dangerHover, t)!,
      dangerFg: Color.lerp(dangerFg, other.dangerFg, t)!,
      dangerSoft: Color.lerp(dangerSoft, other.dangerSoft, t)!,
      dangerBorder: Color.lerp(dangerBorder, other.dangerBorder, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningFg: Color.lerp(warningFg, other.warningFg, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      warningBorder: Color.lerp(warningBorder, other.warningBorder, t)!,
      warningOnFill: Color.lerp(warningOnFill, other.warningOnFill, t)!,
      success: Color.lerp(success, other.success, t)!,
      successFg: Color.lerp(successFg, other.successFg, t)!,
      successSoft: Color.lerp(successSoft, other.successSoft, t)!,
      successBorder: Color.lerp(successBorder, other.successBorder, t)!,
      fatal: Color.lerp(fatal, other.fatal, t)!,
      fatalFg: Color.lerp(fatalFg, other.fatalFg, t)!,
      fatalSoft: Color.lerp(fatalSoft, other.fatalSoft, t)!,
      ai: Color.lerp(ai, other.ai, t)!,
      aiFg: Color.lerp(aiFg, other.aiFg, t)!,
      aiSoft: Color.lerp(aiSoft, other.aiSoft, t)!,
      aiBorder: Color.lerp(aiBorder, other.aiBorder, t)!,
      aiGradientStart: Color.lerp(aiGradientStart, other.aiGradientStart, t)!,
      aiGradientEnd: Color.lerp(aiGradientEnd, other.aiGradientEnd, t)!,
      codeKeyword: Color.lerp(codeKeyword, other.codeKeyword, t)!,
      codeString: Color.lerp(codeString, other.codeString, t)!,
      codeNumber: Color.lerp(codeNumber, other.codeNumber, t)!,
      codeFunction: Color.lerp(codeFunction, other.codeFunction, t)!,
      codeType: Color.lerp(codeType, other.codeType, t)!,
      codeComment: Color.lerp(codeComment, other.codeComment, t)!,
      stateHover: Color.lerp(stateHover, other.stateHover, t)!,
      statePressed: Color.lerp(statePressed, other.statePressed, t)!,
      stateSelected: Color.lerp(stateSelected, other.stateSelected, t)!,
      stateDragged: Color.lerp(stateDragged, other.stateDragged, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
      selection: Color.lerp(selection, other.selection, t)!,
      skeletonBase: Color.lerp(skeletonBase, other.skeletonBase, t)!,
      skeletonHighlight: Color.lerp(
        skeletonHighlight,
        other.skeletonHighlight,
        t,
      )!,
      scrollbar: Color.lerp(scrollbar, other.scrollbar, t)!,
    );
  }
}

/// Polarity of a metric. Delta colour comes from this, never from the metric name.
enum MetricPolarity { higherIsBetter, lowerIsBetter, neutral }

/// Good/bad/neutral colour for a change. Returns fgMuted when the baseline is
/// too small to be meaningful (callers should then show an absolute delta or '—').
Color deltaColor(
  ZylvaniColors c, {
  required num change,
  required MetricPolarity polarity,
  num? baseline,
  num minBaseline = 20,
}) {
  if (change == 0 || polarity == MetricPolarity.neutral) return c.deltaNeutral;
  if (baseline != null && baseline < minBaseline) {
    // still coloured, but caller must render the absolute change ("↑ 5 from 3")
  }
  final up = change > 0;
  final good = polarity == MetricPolarity.higherIsBetter ? up : !up;
  return good ? c.deltaGood : c.deltaBad;
}

// ───────────────────────────────────────────────────────────────────────────
// Tones (badge bg / fg / border). Replaces the v1 `eC(background, foreground, border)` record.
// ───────────────────────────────────────────────────────────────────────────
enum ZylvaniToneGlyph {
  dot,
  dotHollow,
  dotHalf,
  diamond,
  info,
  triangle,
  circleX,
  bolt,
  circle,
  arrowUpCircle,
  checkCircle,
  slashCircle,
  spinner,
}

@immutable
class ZylvaniTone {
  const ZylvaniTone({
    required this.bg,
    required this.fg,
    required this.border,
    this.glyph = ZylvaniToneGlyph.dot,
    this.solid = false,
    this.dashed = false,
  });
  final Color bg;
  final Color fg;
  final Color border;
  final ZylvaniToneGlyph glyph;

  /// Solid fill (fatal only). Text is fgOnAccent.
  final bool solid;

  /// Dashed border (test env).
  final bool dashed;
  static ZylvaniTone lerp(ZylvaniTone a, ZylvaniTone b, double t) =>
      ZylvaniTone(
        bg: Color.lerp(a.bg, b.bg, t)!,
        fg: Color.lerp(a.fg, b.fg, t)!,
        border: Color.lerp(a.border, b.border, t)!,
        glyph: t < 0.5 ? a.glyph : b.glyph,
        solid: t < 0.5 ? a.solid : b.solid,
        dashed: t < 0.5 ? a.dashed : b.dashed,
      );
}

/// UiSeverity { trace, debug, info, warning, error, fatal }. Error is tinted red; fatal is subtle magenta with a bolt glyph.
@immutable
class SeverityTones extends ThemeExtension<SeverityTones> {
  const SeverityTones({
    required this.trace,
    required this.debug,
    required this.info,
    required this.warning,
    required this.error,
    required this.fatal,
  });
  final ZylvaniTone trace;
  final ZylvaniTone debug;
  final ZylvaniTone info;
  final ZylvaniTone warning;
  final ZylvaniTone error;
  final ZylvaniTone fatal;

  static const light = SeverityTones(
    trace: ZylvaniTone(
      bg: Color(0xFFF4F4F4),
      fg: Color(0xFF6B6B6B),
      border: Color(0xFFE5E5E5),
      glyph: ZylvaniToneGlyph.dotHollow,
    ),
    debug: ZylvaniTone(
      bg: Color(0xFFEDEDED),
      fg: Color(0xFF525252),
      border: Color(0xFFD4D4D4),
      glyph: ZylvaniToneGlyph.dot,
    ),
    info: ZylvaniTone(
      bg: Color(0xFFEFF6FF),
      fg: Color(0xFF0062D6),
      border: Color(0xFFBCD7FF),
      glyph: ZylvaniToneGlyph.info,
    ),
    warning: ZylvaniTone(
      bg: Color(0xFFFFF8EB),
      fg: Color(0xFF9A5B00),
      border: Color(0xFFFFDD99),
      glyph: ZylvaniToneGlyph.triangle,
    ),
    error: ZylvaniTone(
      bg: Color(0xFFFFF2F2),
      fg: Color(0xFFC42B30),
      border: Color(0xFFFFC9CA),
      glyph: ZylvaniToneGlyph.circleX,
    ),
    fatal: ZylvaniTone(
      bg: Color(0xFFFFF0F8),
      fg: Color(0xFFA01F67),
      border: Color(0xFFFFF0F8),
      glyph: ZylvaniToneGlyph.bolt,
    ),
  );

  static const dark = SeverityTones(
    trace: ZylvaniTone(
      bg: Color(0xFF111111),
      fg: Color(0xFF8A8A8A),
      border: Color(0xFF262626),
      glyph: ZylvaniToneGlyph.dotHollow,
    ),
    debug: ZylvaniTone(
      bg: Color(0xFF1C1C1C),
      fg: Color(0xFFA3A3A3),
      border: Color(0xFF404040),
      glyph: ZylvaniToneGlyph.dot,
    ),
    info: ZylvaniTone(
      bg: Color(0xFF0A1A33),
      fg: Color(0xFF4D9BFF),
      border: Color(0xFF0B3A7A),
      glyph: ZylvaniToneGlyph.info,
    ),
    warning: ZylvaniTone(
      bg: Color(0xFF241703),
      fg: Color(0xFFF7B541),
      border: Color(0xFF4A2C00),
      glyph: ZylvaniToneGlyph.triangle,
    ),
    error: ZylvaniTone(
      bg: Color(0xFF2A0F11),
      fg: Color(0xFFFF7B7E),
      border: Color(0xFF5C1518),
      glyph: ZylvaniToneGlyph.circleX,
    ),
    fatal: ZylvaniTone(
      bg: Color(0xFF26081A),
      fg: Color(0xFFF472B6),
      border: Color(0xFF26081A),
      glyph: ZylvaniToneGlyph.bolt,
    ),
  );

  /// Map from the existing `UiSeverity` enum: `tones.byName(severity.name)`.
  ZylvaniTone byName(String name) => switch (name) {
    'trace' => trace,
    'debug' => debug,
    'info' => info,
    'warning' || 'warn' => warning,
    'error' => error,
    'fatal' || 'critical' => fatal,
    _ => debug, // open-switch: severity name string, not a closed enum
  };

  @override
  SeverityTones copyWith({
    ZylvaniTone? trace,
    ZylvaniTone? debug,
    ZylvaniTone? info,
    ZylvaniTone? warning,
    ZylvaniTone? error,
    ZylvaniTone? fatal,
  }) => SeverityTones(
    trace: trace ?? this.trace,
    debug: debug ?? this.debug,
    info: info ?? this.info,
    warning: warning ?? this.warning,
    error: error ?? this.error,
    fatal: fatal ?? this.fatal,
  );

  @override
  SeverityTones lerp(ThemeExtension<SeverityTones>? b, double t) {
    if (b is! SeverityTones) return this;
    return SeverityTones(
      trace: ZylvaniTone.lerp(trace, b.trace, t),
      debug: ZylvaniTone.lerp(debug, b.debug, t),
      info: ZylvaniTone.lerp(info, b.info, t),
      warning: ZylvaniTone.lerp(warning, b.warning, t),
      error: ZylvaniTone.lerp(error, b.error, t),
      fatal: ZylvaniTone.lerp(fatal, b.fatal, t),
    );
  }
}

/// IssueStatus {open, regressed, resolved, ignored} + UiHealthStatus {healthy, degraded, down, unknown, processing}.
@immutable
class StatusTones extends ThemeExtension<StatusTones> {
  const StatusTones({
    required this.open,
    required this.regressed,
    required this.resolved,
    required this.ignored,
    required this.healthy,
    required this.degraded,
    required this.down,
    required this.unknown,
    required this.processing,
  });
  final ZylvaniTone open;
  final ZylvaniTone regressed;
  final ZylvaniTone resolved;
  final ZylvaniTone ignored;
  final ZylvaniTone healthy;
  final ZylvaniTone degraded;
  final ZylvaniTone down;
  final ZylvaniTone unknown;
  final ZylvaniTone processing;

  static const light = StatusTones(
    open: ZylvaniTone(
      bg: Color(0xFFEFF6FF),
      fg: Color(0xFF0062D6),
      border: Color(0xFFBCD7FF),
      glyph: ZylvaniToneGlyph.circle,
    ),
    regressed: ZylvaniTone(
      bg: Color(0xFFFFF2F2),
      fg: Color(0xFFC42B30),
      border: Color(0xFFFFC9CA),
      glyph: ZylvaniToneGlyph.arrowUpCircle,
    ),
    resolved: ZylvaniTone(
      bg: Color(0xFFEDFCF4),
      fg: Color(0xFF157A4A),
      border: Color(0xFFA6ECC8),
      glyph: ZylvaniToneGlyph.checkCircle,
    ),
    ignored: ZylvaniTone(
      bg: Color(0xFFF4F4F4),
      fg: Color(0xFF525252),
      border: Color(0xFFE5E5E5),
      glyph: ZylvaniToneGlyph.slashCircle,
    ),
    healthy: ZylvaniTone(
      bg: Color(0xFFEDFCF4),
      fg: Color(0xFF157A4A),
      border: Color(0xFFA6ECC8),
      glyph: ZylvaniToneGlyph.dot,
    ),
    degraded: ZylvaniTone(
      bg: Color(0xFFFFF8EB),
      fg: Color(0xFF9A5B00),
      border: Color(0xFFFFDD99),
      glyph: ZylvaniToneGlyph.dot,
    ),
    down: ZylvaniTone(
      bg: Color(0xFFFFF2F2),
      fg: Color(0xFFC42B30),
      border: Color(0xFFFFC9CA),
      glyph: ZylvaniToneGlyph.dot,
    ),
    unknown: ZylvaniTone(
      bg: Color(0xFFF4F4F4),
      fg: Color(0xFF525252),
      border: Color(0xFFE5E5E5),
      glyph: ZylvaniToneGlyph.dotHollow,
    ),
    processing: ZylvaniTone(
      bg: Color(0xFFEFF6FF),
      fg: Color(0xFF0062D6),
      border: Color(0xFFBCD7FF),
      glyph: ZylvaniToneGlyph.spinner,
    ),
  );

  static const dark = StatusTones(
    open: ZylvaniTone(
      bg: Color(0xFF0A1A33),
      fg: Color(0xFF4D9BFF),
      border: Color(0xFF0B3A7A),
      glyph: ZylvaniToneGlyph.circle,
    ),
    regressed: ZylvaniTone(
      bg: Color(0xFF2A0F11),
      fg: Color(0xFFFF7B7E),
      border: Color(0xFF5C1518),
      glyph: ZylvaniToneGlyph.arrowUpCircle,
    ),
    resolved: ZylvaniTone(
      bg: Color(0xFF061F14),
      fg: Color(0xFF3DD68C),
      border: Color(0xFF0B3B25),
      glyph: ZylvaniToneGlyph.checkCircle,
    ),
    ignored: ZylvaniTone(
      bg: Color(0xFF1C1C1C),
      fg: Color(0xFFA3A3A3),
      border: Color(0xFF262626),
      glyph: ZylvaniToneGlyph.slashCircle,
    ),
    healthy: ZylvaniTone(
      bg: Color(0xFF061F14),
      fg: Color(0xFF3DD68C),
      border: Color(0xFF0B3B25),
      glyph: ZylvaniToneGlyph.dot,
    ),
    degraded: ZylvaniTone(
      bg: Color(0xFF241703),
      fg: Color(0xFFF7B541),
      border: Color(0xFF4A2C00),
      glyph: ZylvaniToneGlyph.dot,
    ),
    down: ZylvaniTone(
      bg: Color(0xFF2A0F11),
      fg: Color(0xFFFF7B7E),
      border: Color(0xFF5C1518),
      glyph: ZylvaniToneGlyph.dot,
    ),
    unknown: ZylvaniTone(
      bg: Color(0xFF1C1C1C),
      fg: Color(0xFFA3A3A3),
      border: Color(0xFF262626),
      glyph: ZylvaniToneGlyph.dotHollow,
    ),
    processing: ZylvaniTone(
      bg: Color(0xFF0A1A33),
      fg: Color(0xFF4D9BFF),
      border: Color(0xFF0B3A7A),
      glyph: ZylvaniToneGlyph.spinner,
    ),
  );

  ZylvaniTone byName(String name) => switch (name) {
    'open' || 'unresolved' => open,
    'regressed' => regressed,
    'resolved' => resolved,
    'ignored' || 'archived' => ignored,
    'healthy' || 'ok' => healthy,
    'degraded' || 'missed' || 'overlap' => degraded,
    'down' || 'error' || 'timed_out' => down,
    'processing' || 'in_progress' => processing,
    _ => unknown, // open-switch: status name string, not a closed enum
  };

  @override
  StatusTones copyWith({
    ZylvaniTone? open,
    ZylvaniTone? regressed,
    ZylvaniTone? resolved,
    ZylvaniTone? ignored,
    ZylvaniTone? healthy,
    ZylvaniTone? degraded,
    ZylvaniTone? down,
    ZylvaniTone? unknown,
    ZylvaniTone? processing,
  }) => StatusTones(
    open: open ?? this.open,
    regressed: regressed ?? this.regressed,
    resolved: resolved ?? this.resolved,
    ignored: ignored ?? this.ignored,
    healthy: healthy ?? this.healthy,
    degraded: degraded ?? this.degraded,
    down: down ?? this.down,
    unknown: unknown ?? this.unknown,
    processing: processing ?? this.processing,
  );

  @override
  StatusTones lerp(ThemeExtension<StatusTones>? b, double t) {
    if (b is! StatusTones) return this;
    return StatusTones(
      open: ZylvaniTone.lerp(open, b.open, t),
      regressed: ZylvaniTone.lerp(regressed, b.regressed, t),
      resolved: ZylvaniTone.lerp(resolved, b.resolved, t),
      ignored: ZylvaniTone.lerp(ignored, b.ignored, t),
      healthy: ZylvaniTone.lerp(healthy, b.healthy, t),
      degraded: ZylvaniTone.lerp(degraded, b.degraded, t),
      down: ZylvaniTone.lerp(down, b.down, t),
      unknown: ZylvaniTone.lerp(unknown, b.unknown, t),
      processing: ZylvaniTone.lerp(processing, b.processing, t),
    );
  }
}

/// Environment badges. Production = teal (solid dot), staging = plum (half dot), development = neutral (hollow dot), test = neutral dashed (diamond), anything else = other.
@immutable
class EnvironmentTones extends ThemeExtension<EnvironmentTones> {
  const EnvironmentTones({
    required this.production,
    required this.staging,
    required this.development,
    required this.test,
    required this.other,
  });
  final ZylvaniTone production;
  final ZylvaniTone staging;
  final ZylvaniTone development;
  final ZylvaniTone test;
  final ZylvaniTone other;

  static const light = EnvironmentTones(
    production: ZylvaniTone(
      bg: Color(0xFFEDFCF9),
      fg: Color(0xFF0F766E),
      border: Color(0xFF9FEEDF),
      glyph: ZylvaniToneGlyph.dot,
    ),
    staging: ZylvaniTone(
      bg: Color(0xFFFAF3FF),
      fg: Color(0xFF7E22CE),
      border: Color(0xFFE6C8FF),
      glyph: ZylvaniToneGlyph.dotHalf,
    ),
    development: ZylvaniTone(
      bg: Color(0xFFF4F4F4),
      fg: Color(0xFF525252),
      border: Color(0xFFD4D4D4),
      glyph: ZylvaniToneGlyph.dotHollow,
    ),
    test: ZylvaniTone(
      bg: Color(0xFFFFFFFF),
      fg: Color(0xFF525252),
      border: Color(0xFFD4D4D4),
      glyph: ZylvaniToneGlyph.diamond,
      dashed: true,
    ),
    other: ZylvaniTone(
      bg: Color(0xFFF4F4F4),
      fg: Color(0xFF525252),
      border: Color(0xFFE5E5E5),
      glyph: ZylvaniToneGlyph.dotHollow,
    ),
  );

  static const dark = EnvironmentTones(
    production: ZylvaniTone(
      bg: Color(0xFF05211F),
      fg: Color(0xFF2DD4BF),
      border: Color(0xFF0B3F3B),
      glyph: ZylvaniToneGlyph.dot,
    ),
    staging: ZylvaniTone(
      bg: Color(0xFF1E0933),
      fg: Color(0xFFD3A1FF),
      border: Color(0xFF3B1163),
      glyph: ZylvaniToneGlyph.dotHalf,
    ),
    development: ZylvaniTone(
      bg: Color(0xFF1C1C1C),
      fg: Color(0xFFA3A3A3),
      border: Color(0xFF404040),
      glyph: ZylvaniToneGlyph.dotHollow,
    ),
    test: ZylvaniTone(
      bg: Color(0xFF111111),
      fg: Color(0xFFA3A3A3),
      border: Color(0xFF404040),
      glyph: ZylvaniToneGlyph.diamond,
      dashed: true,
    ),
    other: ZylvaniTone(
      bg: Color(0xFF1C1C1C),
      fg: Color(0xFFA3A3A3),
      border: Color(0xFF262626),
      glyph: ZylvaniToneGlyph.dotHollow,
    ),
  );

  /// Normalises free-form env names. Unknown values fall back to [other].
  ZylvaniTone forEnvironment(String env) {
    final e = env.trim().toLowerCase();
    if (e == 'production' || e == 'prod' || e == 'live') return production;
    if (e == 'staging' || e == 'stage' || e == 'preprod' || e == 'uat') {
      return staging;
    }
    if (e == 'development' || e == 'dev' || e == 'local') return development;
    if (e == 'test' || e == 'testing' || e == 'ci') return test;
    return other;
  }

  @override
  EnvironmentTones copyWith({
    ZylvaniTone? production,
    ZylvaniTone? staging,
    ZylvaniTone? development,
    ZylvaniTone? test,
    ZylvaniTone? other,
  }) => EnvironmentTones(
    production: production ?? this.production,
    staging: staging ?? this.staging,
    development: development ?? this.development,
    test: test ?? this.test,
    other: other ?? this.other,
  );

  @override
  EnvironmentTones lerp(ThemeExtension<EnvironmentTones>? b, double t) {
    if (b is! EnvironmentTones) return this;
    return EnvironmentTones(
      production: ZylvaniTone.lerp(production, b.production, t),
      staging: ZylvaniTone.lerp(staging, b.staging, t),
      development: ZylvaniTone.lerp(development, b.development, t),
      test: ZylvaniTone.lerp(test, b.test, t),
      other: ZylvaniTone.lerp(other, b.other, t),
    );
  }
}

/// Colour-blind-safe chart palette (Okabe–Ito derived, tuned per theme).
/// Use categorical series in order; group beyond 5 into "Other" (index 7, grey).
@immutable
class ChartPalette extends ThemeExtension<ChartPalette> {
  const ChartPalette({
    required this.categorical,
    required this.sequential,
    required this.diverging,
    required this.grid,
    required this.axis,
    required this.areaOpacity,
    required this.trace,
    required this.debug,
    required this.info,
    required this.warning,
    required this.error,
    required this.fatal,
  });
  final List<Color> categorical;
  final List<Color> sequential;
  final List<Color> diverging;
  final Color grid;
  final Color axis;

  /// Area fill opacity under lines (dark and light).
  final double areaOpacity;
  // Severity series (stacked bars, legends). Full-strength, never pale tints.
  final Color trace, debug, info, warning, error, fatal;

  Color series(int i) => categorical[i % categorical.length];

  static const light = ChartPalette(
    categorical: [
      Color(0xFF2A3D79),
      Color(0xFF938825),
      Color(0xFF8D498D),
      Color(0xFF4C5B29),
      Color(0xFF2A6684),
      Color(0xFF783647),
      Color(0xFF2C5963),
      Color(0xFF766F60),
    ],
    sequential: [
      Color(0xFFC9D0E6),
      Color(0xFF9AA6CC),
      Color(0xFF6474A6),
      Color(0xFF2A3D79),
      Color(0xFF1C2A55),
    ],
    diverging: [
      Color(0xFF2A3D79),
      Color(0xFF9AA6CC),
      Color(0xFFE5E5E5),
      Color(0xFFD2CB8E),
      Color(0xFF938825),
    ],
    grid: Color(0xFFEDEDED),
    axis: Color(0xFF6B6B6B),
    areaOpacity: 0.16,
    trace: Color(0xFFA3A3A3),
    debug: Color(0xFF737373),
    info: Color(0xFF0070F3),
    warning: Color(0xFFF5A623),
    error: Color(0xFFE5484D),
    fatal: Color(0xFFC0267A),
  );

  static const dark = ChartPalette(
    categorical: [
      Color(0xFF7C8AB6),
      Color(0xFFD6CF8F),
      Color(0xFFD0B3D0),
      Color(0xFF7E924F),
      Color(0xFF8DB8CE),
      Color(0xFFD9A8B4),
      Color(0xFF76AAB2),
      Color(0xFFC2BEB7),
    ],
    sequential: [
      Color(0xFF2B3557),
      Color(0xFF4A5785),
      Color(0xFF6A79AA),
      Color(0xFF9AA6CC),
      Color(0xFFC9D0E6),
    ],
    diverging: [
      Color(0xFF7C8AB6),
      Color(0xFF4A5785),
      Color(0xFF333333),
      Color(0xFF6E6838),
      Color(0xFFD6CF8F),
    ],
    grid: Color(0xFF1F1F1F),
    axis: Color(0xFF8A8A8A),
    areaOpacity: 0.16,
    trace: Color(0xFF525252),
    debug: Color(0xFF8A8A8A),
    info: Color(0xFF4D9BFF),
    warning: Color(0xFFF5A623),
    error: Color(0xFFE5484D),
    fatal: Color(0xFFF472B6),
  );

  static List<Color> _lerpList(List<Color> a, List<Color> b, double t) => [
    for (var i = 0; i < a.length && i < b.length; i++)
      Color.lerp(a[i], b[i], t)!,
  ];

  @override
  ChartPalette copyWith({
    List<Color>? categorical,
    List<Color>? sequential,
    List<Color>? diverging,
    Color? grid,
    Color? axis,
    double? areaOpacity,
    Color? trace,
    Color? debug,
    Color? info,
    Color? warning,
    Color? error,
    Color? fatal,
  }) => ChartPalette(
    categorical: categorical ?? this.categorical,
    sequential: sequential ?? this.sequential,
    diverging: diverging ?? this.diverging,
    grid: grid ?? this.grid,
    axis: axis ?? this.axis,
    areaOpacity: areaOpacity ?? this.areaOpacity,
    trace: trace ?? this.trace,
    debug: debug ?? this.debug,
    info: info ?? this.info,
    warning: warning ?? this.warning,
    error: error ?? this.error,
    fatal: fatal ?? this.fatal,
  );

  @override
  ChartPalette lerp(ThemeExtension<ChartPalette>? other, double t) {
    if (other is! ChartPalette) return this;
    return ChartPalette(
      categorical: _lerpList(categorical, other.categorical, t),
      sequential: _lerpList(sequential, other.sequential, t),
      diverging: _lerpList(diverging, other.diverging, t),
      grid: Color.lerp(grid, other.grid, t)!,
      axis: Color.lerp(axis, other.axis, t)!,
      areaOpacity: lerpDouble(areaOpacity, other.areaOpacity, t)!,
      trace: Color.lerp(trace, other.trace, t)!,
      debug: Color.lerp(debug, other.debug, t)!,
      info: Color.lerp(info, other.info, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      error: Color.lerp(error, other.error, t)!,
      fatal: Color.lerp(fatal, other.fatal, t)!,
    );
  }
}

// ───── Data viz (v2.2) ─────
/// v2.2 data-dense component tokens: code/diff rows, heatmap ramp and the fixed metrics of
/// the trace waterfall, replay timeline, check-in timeline, funnel and command palette.
@immutable
class ZylvaniDataViz extends ThemeExtension<ZylvaniDataViz> {
  const ZylvaniDataViz({
    required this.diffAddBg,
    required this.diffAddFg,
    required this.diffDelBg,
    required this.diffDelFg,
    required this.heat,
  });
  final Color diffAddBg, diffAddFg, diffDelBg, diffDelFg;

  /// Heatmap ramp, cool to hot (5 stops, includes alpha).
  final List<Color> heat;
  static const light = ZylvaniDataViz(
    diffAddBg: Color(0xFFE6F7EE),
    diffAddFg: Color(0xFF0F5C38),
    diffDelBg: Color(0xFFFFEDED),
    diffDelFg: Color(0xFF9A1F24),
    heat: [
      Color(0x2E1F82FA),
      Color(0x6B0D9488),
      Color(0x94A68A00),
      Color(0xBDD46B08),
      Color(0xE6D13438),
    ],
  );
  static const dark = ZylvaniDataViz(
    diffAddBg: Color(0xFF0D2A1C),
    diffAddFg: Color(0xFF6FDDA7),
    diffDelBg: Color(0xFF2E1214),
    diffDelFg: Color(0xFFFFA3A5),
    heat: [
      Color(0x334D9BFF),
      Color(0x732DD4BF),
      Color(0x99E8D44D),
      Color(0xC2FF9F43),
      Color(0xEBFF7B7E),
    ],
  );
  // Waterfall
  static const double waterfallRow = 32,
      waterfallRowCompact = 44,
      waterfallBar = 12,
      waterfallBarMin = 2;
  static const double waterfallIndent = 16,
      waterfallIndentCompact = 12,
      waterfallNameFraction = 0.4;
  // Replay timeline
  static const double replayTrack = 8,
      replayMarkerW = 4,
      replayMarkerH = 16,
      replayHandle = 16;
  // Check-in timeline
  static const double checkinCell = 24, checkinCellDense = 20, checkinGap = 2;
  static const int checkinCellsExpanded = 56,
      checkinCellsMedium = 24,
      checkinCellsCompact = 16;
  // Funnel, palette, notifications
  static const double funnelBar = 200,
      funnelBarCompact = 10,
      funnelAnalyticsColumnHeight = 220,
      funnelAnalyticsBarTrack = 140;
  static const double paletteWidth = 640,
      paletteTop = 96,
      askPanelWidth = 440,
      paletteRow = 40,
      paletteRowTouch = 48;
  static const double notificationsWidth = 400;

  @override
  ZylvaniDataViz copyWith({
    Color? diffAddBg,
    Color? diffAddFg,
    Color? diffDelBg,
    Color? diffDelFg,
    List<Color>? heat,
  }) => ZylvaniDataViz(
    diffAddBg: diffAddBg ?? this.diffAddBg,
    diffAddFg: diffAddFg ?? this.diffAddFg,
    diffDelBg: diffDelBg ?? this.diffDelBg,
    diffDelFg: diffDelFg ?? this.diffDelFg,
    heat: heat ?? this.heat,
  );

  @override
  ZylvaniDataViz lerp(ThemeExtension<ZylvaniDataViz>? other, double t) {
    if (other is! ZylvaniDataViz) return this;
    return ZylvaniDataViz(
      diffAddBg: Color.lerp(diffAddBg, other.diffAddBg, t)!,
      diffAddFg: Color.lerp(diffAddFg, other.diffAddFg, t)!,
      diffDelBg: Color.lerp(diffDelBg, other.diffDelBg, t)!,
      diffDelFg: Color.lerp(diffDelFg, other.diffDelFg, t)!,
      heat: [
        for (var i = 0; i < heat.length && i < other.heat.length; i++)
          Color.lerp(heat[i], other.heat[i], t)!,
      ],
    );
  }
}

/// 4-pt spacing grid + layout metrics (content widths, density, control sizes).
/// v1 had 8 values (0,4,8,12,16,24,32,48); all are kept under the same steps.
@immutable
class ZylvaniSpacing extends ThemeExtension<ZylvaniSpacing> {
  const ZylvaniSpacing({
    required this.s0,
    required this.s0_5,
    required this.s1,
    required this.s2,
    required this.s3,
    required this.s4,
    required this.s6,
    required this.s8,
    required this.s10,
    required this.s12,
    required this.s16,
    required this.sidebarCollapsed,
    required this.sidebarExpanded,
    required this.topBar,
    required this.gutterMobile,
    required this.gutterTablet,
    required this.gutterDesktop,
    required this.railWidth,
    required this.rowCompact,
    required this.rowDefault,
    required this.rowComfortable,
    required this.controlSm,
    required this.controlMd,
    required this.controlLg,
    required this.hitTarget,
  });
  final double s0; // 0
  final double s0_5; // 2
  final double s1; // 4
  final double s2; // 8
  final double s3; // 12
  final double s4; // 16
  final double s6; // 24
  final double s8; // 32
  final double s10; // 40
  final double s12; // 48
  final double s16; // 64
  final double sidebarCollapsed; // 56
  final double sidebarExpanded; // 240
  final double topBar; // 48
  final double gutterMobile; // 16
  final double gutterTablet; // 24
  final double gutterDesktop; // 32
  final double railWidth; // 320
  final double rowCompact; // 36
  final double rowDefault; // 48
  final double rowComfortable; // 64
  final double controlSm; // 28
  final double controlMd; // 32
  final double controlLg; // 40
  final double hitTarget; // 44

  static const standard = ZylvaniSpacing(
    s0: 0.0,
    s0_5: 2.0,
    s1: 4.0,
    s2: 8.0,
    s3: 12.0,
    s4: 16.0,
    s6: 24.0,
    s8: 32.0,
    s10: 40.0,
    s12: 48.0,
    s16: 64.0,
    sidebarCollapsed: 56.0,
    sidebarExpanded: 240.0,
    topBar: 48.0,
    gutterMobile: 16.0,
    gutterTablet: 24.0,
    gutterDesktop: 32.0,
    railWidth: 320.0,
    rowCompact: 36.0,
    rowDefault: 48.0,
    rowComfortable: 64.0,
    controlSm: 28.0,
    controlMd: 32.0,
    controlLg: 40.0,
    hitTarget: 44.0,
  );

  /// Row height by density: compact 36, default 48, comfortable 64 (issue rows use 56 min).
  double rowHeight(ZylvaniDensity d) => switch (d) {
    ZylvaniDensity.compact => rowCompact,
    ZylvaniDensity.standard => rowDefault,
    ZylvaniDensity.comfortable => rowComfortable,
  };

  @override
  ZylvaniSpacing copyWith({
    double? s0,
    double? s0_5,
    double? s1,
    double? s2,
    double? s3,
    double? s4,
    double? s6,
    double? s8,
    double? s10,
    double? s12,
    double? s16,
    double? sidebarCollapsed,
    double? sidebarExpanded,
    double? topBar,
    double? gutterMobile,
    double? gutterTablet,
    double? gutterDesktop,
    double? railWidth,
    double? rowCompact,
    double? rowDefault,
    double? rowComfortable,
    double? controlSm,
    double? controlMd,
    double? controlLg,
    double? hitTarget,
  }) => ZylvaniSpacing(
    s0: s0 ?? this.s0,
    s0_5: s0_5 ?? this.s0_5,
    s1: s1 ?? this.s1,
    s2: s2 ?? this.s2,
    s3: s3 ?? this.s3,
    s4: s4 ?? this.s4,
    s6: s6 ?? this.s6,
    s8: s8 ?? this.s8,
    s10: s10 ?? this.s10,
    s12: s12 ?? this.s12,
    s16: s16 ?? this.s16,
    sidebarCollapsed: sidebarCollapsed ?? this.sidebarCollapsed,
    sidebarExpanded: sidebarExpanded ?? this.sidebarExpanded,
    topBar: topBar ?? this.topBar,
    gutterMobile: gutterMobile ?? this.gutterMobile,
    gutterTablet: gutterTablet ?? this.gutterTablet,
    gutterDesktop: gutterDesktop ?? this.gutterDesktop,
    railWidth: railWidth ?? this.railWidth,
    rowCompact: rowCompact ?? this.rowCompact,
    rowDefault: rowDefault ?? this.rowDefault,
    rowComfortable: rowComfortable ?? this.rowComfortable,
    controlSm: controlSm ?? this.controlSm,
    controlMd: controlMd ?? this.controlMd,
    controlLg: controlLg ?? this.controlLg,
    hitTarget: hitTarget ?? this.hitTarget,
  );

  @override
  ZylvaniSpacing lerp(ThemeExtension<ZylvaniSpacing>? other, double t) {
    if (other is! ZylvaniSpacing) return this;
    return ZylvaniSpacing(
      s0: lerpDouble(s0, other.s0, t)!,
      s0_5: lerpDouble(s0_5, other.s0_5, t)!,
      s1: lerpDouble(s1, other.s1, t)!,
      s2: lerpDouble(s2, other.s2, t)!,
      s3: lerpDouble(s3, other.s3, t)!,
      s4: lerpDouble(s4, other.s4, t)!,
      s6: lerpDouble(s6, other.s6, t)!,
      s8: lerpDouble(s8, other.s8, t)!,
      s10: lerpDouble(s10, other.s10, t)!,
      s12: lerpDouble(s12, other.s12, t)!,
      s16: lerpDouble(s16, other.s16, t)!,
      sidebarCollapsed: lerpDouble(
        sidebarCollapsed,
        other.sidebarCollapsed,
        t,
      )!,
      sidebarExpanded: lerpDouble(sidebarExpanded, other.sidebarExpanded, t)!,
      topBar: lerpDouble(topBar, other.topBar, t)!,
      gutterMobile: lerpDouble(gutterMobile, other.gutterMobile, t)!,
      gutterTablet: lerpDouble(gutterTablet, other.gutterTablet, t)!,
      gutterDesktop: lerpDouble(gutterDesktop, other.gutterDesktop, t)!,
      railWidth: lerpDouble(railWidth, other.railWidth, t)!,
      rowCompact: lerpDouble(rowCompact, other.rowCompact, t)!,
      rowDefault: lerpDouble(rowDefault, other.rowDefault, t)!,
      rowComfortable: lerpDouble(rowComfortable, other.rowComfortable, t)!,
      controlSm: lerpDouble(controlSm, other.controlSm, t)!,
      controlMd: lerpDouble(controlMd, other.controlMd, t)!,
      controlLg: lerpDouble(controlLg, other.controlLg, t)!,
      hitTarget: lerpDouble(hitTarget, other.hitTarget, t)!,
    );
  }
}

enum ZylvaniDensity { compact, standard, comfortable }

/// Radii: xs 4 (badge, kbd, tooltip) · sm 6 (button, input) · md 8 (card, menu) · lg 12 (dialog, drawer, panel) · xl 16 (page frame) · full (pill, avatar, toggle).
@immutable
class ZylvaniRadii extends ThemeExtension<ZylvaniRadii> {
  const ZylvaniRadii({
    required this.xs,
    required this.sm,
    required this.md,
    required this.lg,
    required this.xl,
    required this.full,
  });
  final double xs;
  final double sm;
  final double md;
  final double lg;
  final double xl;
  final double full;

  static const standard = ZylvaniRadii(
    xs: 4.0,
    sm: 8.0,
    md: 12.0,
    lg: 16.0,
    xl: 20.0,
    full: 999.0,
  );
  BorderRadius get xsBr => BorderRadius.circular(xs);
  BorderRadius get smBr => BorderRadius.circular(sm);
  BorderRadius get mdBr => BorderRadius.circular(md);
  BorderRadius get lgBr => BorderRadius.circular(lg);
  BorderRadius get xlBr => BorderRadius.circular(xl);
  BorderRadius get fullBr => BorderRadius.circular(full);

  /// Live v1 names. Values follow v2: [sm] is 6, [md] is 8, [lg] is 12.
  BorderRadius get xsAll => xsBr;
  BorderRadius get smAll => smBr;
  BorderRadius get mdAll => mdBr;
  BorderRadius get lgAll => lgBr;
  BorderRadius get xlAll => xlBr;
  BorderRadius get fullAll => fullBr;

  @override
  ZylvaniRadii copyWith({
    double? xs,
    double? sm,
    double? md,
    double? lg,
    double? xl,
    double? full,
  }) => ZylvaniRadii(
    xs: xs ?? this.xs,
    sm: sm ?? this.sm,
    md: md ?? this.md,
    lg: lg ?? this.lg,
    xl: xl ?? this.xl,
    full: full ?? this.full,
  );

  @override
  ZylvaniRadii lerp(ThemeExtension<ZylvaniRadii>? other, double t) {
    if (other is! ZylvaniRadii) return this;
    return ZylvaniRadii(
      xs: lerpDouble(xs, other.xs, t)!,
      sm: lerpDouble(sm, other.sm, t)!,
      md: lerpDouble(md, other.md, t)!,
      lg: lerpDouble(lg, other.lg, t)!,
      xl: lerpDouble(xl, other.xl, t)!,
      full: lerpDouble(full, other.full, t)!,
    );
  }
}

/// Type scale v2. Display 32 · Headline 24 · Heading 18 · Title 15 · Body 14 · Label 13 · Caption 12 (minimum).
/// Map from v1 AppTextVariant: display→headline, heading→heading, title→title, labelSm→caption/captionStrong, body/bodyStrong/mono/monoSm unchanged.
@immutable
class ZylvaniTextStyles extends ThemeExtension<ZylvaniTextStyles> {
  const ZylvaniTextStyles({
    required this.display,
    required this.headline,
    required this.heading,
    required this.title,
    required this.body,
    required this.bodyStrong,
    required this.label,
    required this.caption,
    required this.captionStrong,
    required this.railLabel,
    required this.metric,
    required this.metricSm,
    required this.mono,
    required this.monoSm,
  });

  /// 32/40 · w600 · Empty/404 hero, onboarding, plan price
  final TextStyle display;

  /// 24/32 · w600 · Page title (one per page)
  final TextStyle headline;

  /// 18/26 · w600 · Section heading inside a page
  final TextStyle heading;

  /// 15/22 · w600 · Card title, dialog title, row title
  final TextStyle title;

  /// 14/20 · w400 · Default UI text
  final TextStyle body;

  /// 14/20 · w500 · Emphasis, button md label, table primary cell
  final TextStyle bodyStrong;

  /// 13/18 · w500 · Form labels, button sm, tabs, nav items
  final TextStyle label;

  /// 12/16 · w400 · Helper text, metadata, timestamps (min size, AA colours only)
  final TextStyle caption;

  /// 12/16 · w500 · Badges, chip labels, table headers
  final TextStyle captionStrong;

  /// 11/14 · w500 · Global nav rail labels only (exception to 12 px minimum)
  final TextStyle railLabel;

  /// 28/32 · w600 · Stat tile value (tabular figures)
  final TextStyle metric;

  /// 20/28 · w600 · Inline stat value (tabular figures)
  final TextStyle metricSm;

  /// 13/20 · w400 · Stack frames, IDs, code
  final TextStyle mono;

  /// 12/16 · w400 · Tags, env values, fingerprints, kbd
  final TextStyle monoSm;

  static const light = ZylvaniTextStyles(
    display: TextStyle(
      fontFamily: 'Inter',
      fontSize: 32.0,
      height: 1.15,
      fontWeight: FontWeight.w500,
      letterSpacing: -0.8,
      color: Color(0xFF131211),
    ),
    headline: TextStyle(
      fontFamily: 'Inter',
      fontSize: 24.0,
      height: 1.25,
      fontWeight: FontWeight.w500,
      letterSpacing: -0.48,
      color: Color(0xFF131211),
    ),
    heading: TextStyle(
      fontFamily: 'Inter',
      fontSize: 18.0,
      height: 1.35,
      fontWeight: FontWeight.w500,
      letterSpacing: -0.24,
      color: Color(0xFF131211),
    ),
    title: TextStyle(
      fontFamily: 'Inter',
      fontSize: 15.0,
      height: 1.4,
      fontWeight: FontWeight.w500,
      letterSpacing: -0.15,
      color: Color(0xFF131211),
    ),
    body: TextStyle(
      fontFamily: 'Inter',
      fontSize: 14.0,
      height: 1.4286,
      fontWeight: FontWeight.w400,
      letterSpacing: 0,
      color: Color(0xFF171717),
    ),
    bodyStrong: TextStyle(
      fontFamily: 'Inter',
      fontSize: 14.0,
      height: 1.4286,
      fontWeight: FontWeight.w500,
      letterSpacing: 0,
      color: Color(0xFF171717),
    ),
    label: TextStyle(
      fontFamily: 'Inter',
      fontSize: 13.0,
      height: 1.3846,
      fontWeight: FontWeight.w500,
      letterSpacing: 0,
      color: Color(0xFF171717),
    ),
    caption: TextStyle(
      fontFamily: 'Inter',
      fontSize: 12.0,
      height: 1.3333,
      fontWeight: FontWeight.w400,
      letterSpacing: 0.06,
      color: Color(0xFF6B6B6B),
    ),
    captionStrong: TextStyle(
      fontFamily: 'Inter',
      fontSize: 12.0,
      height: 1.3333,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.06,
      color: Color(0xFF525252),
    ),
    railLabel: TextStyle(
      fontFamily: 'Inter',
      fontSize: 11.0,
      height: 1.2727,
      fontWeight: FontWeight.w500,
      letterSpacing: 0,
      color: Color(0xFF171717),
    ),
    metric: TextStyle(
      fontFamily: 'Inter',
      fontSize: 28.0,
      height: 1.1429,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.56,
      color: Color(0xFF171717),
      fontFeatures: [FontFeature.tabularFigures()],
    ),
    metricSm: TextStyle(
      fontFamily: 'Inter',
      fontSize: 20.0,
      height: 1.4000,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.24,
      color: Color(0xFF171717),
      fontFeatures: [FontFeature.tabularFigures()],
    ),
    mono: TextStyle(
      fontFamily: 'JetBrains Mono',
      fontSize: 13.0,
      height: 1.5385,
      fontWeight: FontWeight.w400,
      letterSpacing: 0,
      color: Color(0xFF171717),
    ),
    monoSm: TextStyle(
      fontFamily: 'JetBrains Mono',
      fontSize: 12.0,
      height: 1.3333,
      fontWeight: FontWeight.w400,
      letterSpacing: 0,
      color: Color(0xFF525252),
    ),
  );

  static const dark = ZylvaniTextStyles(
    display: TextStyle(
      fontFamily: 'Inter',
      fontSize: 32.0,
      height: 1.15,
      fontWeight: FontWeight.w500,
      letterSpacing: -0.8,
      color: Color(0xFFFFFFFF),
    ),
    headline: TextStyle(
      fontFamily: 'Inter',
      fontSize: 24.0,
      height: 1.25,
      fontWeight: FontWeight.w500,
      letterSpacing: -0.48,
      color: Color(0xFFFFFFFF),
    ),
    heading: TextStyle(
      fontFamily: 'Inter',
      fontSize: 18.0,
      height: 1.35,
      fontWeight: FontWeight.w500,
      letterSpacing: -0.24,
      color: Color(0xFFFFFFFF),
    ),
    title: TextStyle(
      fontFamily: 'Inter',
      fontSize: 15.0,
      height: 1.4,
      fontWeight: FontWeight.w500,
      letterSpacing: -0.15,
      color: Color(0xFFFFFFFF),
    ),
    body: TextStyle(
      fontFamily: 'Inter',
      fontSize: 14.0,
      height: 1.4286,
      fontWeight: FontWeight.w400,
      letterSpacing: 0,
      color: Color(0xFFFAFAFA),
    ),
    bodyStrong: TextStyle(
      fontFamily: 'Inter',
      fontSize: 14.0,
      height: 1.4286,
      fontWeight: FontWeight.w500,
      letterSpacing: 0,
      color: Color(0xFFFAFAFA),
    ),
    label: TextStyle(
      fontFamily: 'Inter',
      fontSize: 13.0,
      height: 1.3846,
      fontWeight: FontWeight.w500,
      letterSpacing: 0,
      color: Color(0xFFFAFAFA),
    ),
    caption: TextStyle(
      fontFamily: 'Inter',
      fontSize: 12.0,
      height: 1.3333,
      fontWeight: FontWeight.w400,
      letterSpacing: 0.06,
      color: Color(0xFF8A8A8A),
    ),
    captionStrong: TextStyle(
      fontFamily: 'Inter',
      fontSize: 12.0,
      height: 1.3333,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.06,
      color: Color(0xFFA3A3A3),
    ),
    railLabel: TextStyle(
      fontFamily: 'Inter',
      fontSize: 11.0,
      height: 1.2727,
      fontWeight: FontWeight.w500,
      letterSpacing: 0,
      color: Color(0xFFFAFAFA),
    ),
    metric: TextStyle(
      fontFamily: 'Inter',
      fontSize: 28.0,
      height: 1.1429,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.56,
      color: Color(0xFFFAFAFA),
      fontFeatures: [FontFeature.tabularFigures()],
    ),
    metricSm: TextStyle(
      fontFamily: 'Inter',
      fontSize: 20.0,
      height: 1.4000,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.24,
      color: Color(0xFFFAFAFA),
      fontFeatures: [FontFeature.tabularFigures()],
    ),
    mono: TextStyle(
      fontFamily: 'JetBrains Mono',
      fontSize: 13.0,
      height: 1.5385,
      fontWeight: FontWeight.w400,
      letterSpacing: 0,
      color: Color(0xFFFAFAFA),
    ),
    monoSm: TextStyle(
      fontFamily: 'JetBrains Mono',
      fontSize: 12.0,
      height: 1.3333,
      fontWeight: FontWeight.w400,
      letterSpacing: 0,
      color: Color(0xFFA3A3A3),
    ),
  );

  /// Adaptive scale. Only display, headline, heading, and metric change.
  /// Body sizes stay put. [expanded] is the base scale.
  ZylvaniTextStyles forSizeClass(ZylvaniLayoutSize size) => switch (size) {
    ZylvaniLayoutSize.compact => copyWith(
      display: display.copyWith(
        fontSize: 28,
        height: 36 / 28,
        letterSpacing: -0.616,
      ),
      headline: headline.copyWith(
        fontSize: 22,
        height: 28 / 22,
        letterSpacing: -0.396,
      ),
      heading: heading.copyWith(
        fontSize: 17,
        height: 24 / 17,
        letterSpacing: -0.204,
      ),
      metric: metric.copyWith(
        fontSize: 24,
        height: 28 / 24,
        letterSpacing: -0.48,
      ),
    ),
    ZylvaniLayoutSize.medium => copyWith(
      display: display.copyWith(
        fontSize: 30,
        height: 38 / 30,
        letterSpacing: -0.66,
      ),
      headline: headline.copyWith(
        fontSize: 20,
        height: 28 / 20,
        letterSpacing: -0.32,
      ),
      metric: metric.copyWith(
        fontSize: 26,
        height: 32 / 26,
        letterSpacing: -0.52,
      ),
    ),
    ZylvaniLayoutSize.expanded => copyWith(
      headline: headline.copyWith(
        fontSize: 20,
        height: 28 / 20,
        letterSpacing: -0.32,
      ),
    ),
    ZylvaniLayoutSize.large => copyWith(
      display: display.copyWith(
        fontSize: 36,
        height: 44 / 36,
        letterSpacing: -0.792,
      ),
      headline: headline.copyWith(
        fontSize: 20,
        height: 28 / 20,
        letterSpacing: -0.32,
      ),
    ),
  };

  /// Apply google_fonts (runtime-fetched, as today). Call once in buildTheme().
  ZylvaniTextStyles withGoogleFonts() {
    TextStyle sans$(TextStyle s) => GoogleFonts.inter(textStyle: s);
    TextStyle mono$(TextStyle s) => GoogleFonts.jetBrainsMono(textStyle: s);
    return ZylvaniTextStyles(
      display: sans$(display),
      headline: sans$(headline),
      heading: sans$(heading),
      title: sans$(title),
      body: sans$(body),
      bodyStrong: sans$(bodyStrong),
      label: sans$(label),
      caption: sans$(caption),
      captionStrong: sans$(captionStrong),
      railLabel: sans$(railLabel),
      metric: sans$(metric),
      metricSm: sans$(metricSm),
      mono: mono$(mono),
      monoSm: mono$(monoSm),
    );
  }

  @override
  ZylvaniTextStyles copyWith({
    TextStyle? display,
    TextStyle? headline,
    TextStyle? heading,
    TextStyle? title,
    TextStyle? body,
    TextStyle? bodyStrong,
    TextStyle? label,
    TextStyle? caption,
    TextStyle? captionStrong,
    TextStyle? railLabel,
    TextStyle? metric,
    TextStyle? metricSm,
    TextStyle? mono,
    TextStyle? monoSm,
  }) => ZylvaniTextStyles(
    display: display ?? this.display,
    headline: headline ?? this.headline,
    heading: heading ?? this.heading,
    title: title ?? this.title,
    body: body ?? this.body,
    bodyStrong: bodyStrong ?? this.bodyStrong,
    label: label ?? this.label,
    caption: caption ?? this.caption,
    captionStrong: captionStrong ?? this.captionStrong,
    railLabel: railLabel ?? this.railLabel,
    metric: metric ?? this.metric,
    metricSm: metricSm ?? this.metricSm,
    mono: mono ?? this.mono,
    monoSm: monoSm ?? this.monoSm,
  );

  @override
  ZylvaniTextStyles lerp(ThemeExtension<ZylvaniTextStyles>? other, double t) {
    if (other is! ZylvaniTextStyles) return this;
    return ZylvaniTextStyles(
      display: TextStyle.lerp(display, other.display, t)!,
      headline: TextStyle.lerp(headline, other.headline, t)!,
      heading: TextStyle.lerp(heading, other.heading, t)!,
      title: TextStyle.lerp(title, other.title, t)!,
      body: TextStyle.lerp(body, other.body, t)!,
      bodyStrong: TextStyle.lerp(bodyStrong, other.bodyStrong, t)!,
      label: TextStyle.lerp(label, other.label, t)!,
      caption: TextStyle.lerp(caption, other.caption, t)!,
      captionStrong: TextStyle.lerp(captionStrong, other.captionStrong, t)!,
      railLabel: TextStyle.lerp(railLabel, other.railLabel, t)!,
      metric: TextStyle.lerp(metric, other.metric, t)!,
      metricSm: TextStyle.lerp(metricSm, other.metricSm, t)!,
      mono: TextStyle.lerp(mono, other.mono, t)!,
      monoSm: TextStyle.lerp(monoSm, other.monoSm, t)!,
    );
  }
}

/// Elevation: e0 flat (cards/tables, border only) · e1 hovered card, sticky header · e2 menus, popovers, select, tooltip · e3 dialogs, drawers, ⌘K · e4 toasts.
/// In dark, pair e2+ with bgRaised and a 1px top highlight (`topHighlight`).
@immutable
class ZylvaniElevation extends ThemeExtension<ZylvaniElevation> {
  const ZylvaniElevation({
    required this.e0,
    required this.e1,
    required this.e2,
    required this.e3,
    required this.e4,
    required this.topHighlight,
  });
  final List<BoxShadow> e0, e1, e2, e3, e4;

  /// 1px inner top highlight for raised surfaces in dark (transparent in light).
  final Color topHighlight;

  static const light = ZylvaniElevation(
    e0: [],
    e1: [
      BoxShadow(
        offset: Offset(0.0, 1.0),
        blurRadius: 2.0,
        spreadRadius: 0.0,
        color: Color(0x0D000000),
      ),
      BoxShadow(
        offset: Offset(0.0, 1.0),
        blurRadius: 1.0,
        spreadRadius: 0.0,
        color: Color(0x08000000),
      ),
    ],
    e2: [
      BoxShadow(
        offset: Offset(0.0, 4.0),
        blurRadius: 12.0,
        spreadRadius: 0.0,
        color: Color(0x14000000),
      ),
      BoxShadow(
        offset: Offset(0.0, 1.0),
        blurRadius: 3.0,
        spreadRadius: 0.0,
        color: Color(0x0F000000),
      ),
    ],
    e3: [
      BoxShadow(
        offset: Offset(0.0, 12.0),
        blurRadius: 32.0,
        spreadRadius: 0.0,
        color: Color(0x1F000000),
      ),
      BoxShadow(
        offset: Offset(0.0, 2.0),
        blurRadius: 6.0,
        spreadRadius: 0.0,
        color: Color(0x0F000000),
      ),
    ],
    e4: [
      BoxShadow(
        offset: Offset(0.0, 24.0),
        blurRadius: 64.0,
        spreadRadius: 0.0,
        color: Color(0x2E000000),
      ),
      BoxShadow(
        offset: Offset(0.0, 4.0),
        blurRadius: 12.0,
        spreadRadius: 0.0,
        color: Color(0x14000000),
      ),
    ],
    topHighlight: Color(0x00FFFFFF),
  );

  static const dark = ZylvaniElevation(
    e0: [],
    e1: [
      BoxShadow(
        offset: Offset(0.0, 1.0),
        blurRadius: 2.0,
        spreadRadius: 0.0,
        color: Color(0x80000000),
      ),
    ],
    e2: /* inset highlight (CSS only): 0 1px 0 rgba(255,255,255,0.04) */ [
      BoxShadow(
        offset: Offset(0.0, 8.0),
        blurRadius: 24.0,
        spreadRadius: 0.0,
        color: Color(0x80000000),
      ),
    ],
    e3: /* inset highlight (CSS only): 0 1px 0 rgba(255,255,255,0.05) */ [
      BoxShadow(
        offset: Offset(0.0, 16.0),
        blurRadius: 48.0,
        spreadRadius: 0.0,
        color: Color(0x99000000),
      ),
    ],
    e4: /* inset highlight (CSS only): 0 1px 0 rgba(255,255,255,0.06) */ [
      BoxShadow(
        offset: Offset(0.0, 24.0),
        blurRadius: 72.0,
        spreadRadius: 0.0,
        color: Color(0xB2000000),
      ),
    ],
    topHighlight: Color(0x0DFFFFFF),
  );

  @override
  ZylvaniElevation copyWith({
    List<BoxShadow>? e0,
    List<BoxShadow>? e1,
    List<BoxShadow>? e2,
    List<BoxShadow>? e3,
    List<BoxShadow>? e4,
    Color? topHighlight,
  }) => ZylvaniElevation(
    e0: e0 ?? this.e0,
    e1: e1 ?? this.e1,
    e2: e2 ?? this.e2,
    e3: e3 ?? this.e3,
    e4: e4 ?? this.e4,
    topHighlight: topHighlight ?? this.topHighlight,
  );

  @override
  ZylvaniElevation lerp(ThemeExtension<ZylvaniElevation>? other, double t) {
    if (other is! ZylvaniElevation) return this;
    return ZylvaniElevation(
      e0: BoxShadow.lerpList(e0, other.e0, t)!,
      e1: BoxShadow.lerpList(e1, other.e1, t)!,
      e2: BoxShadow.lerpList(e2, other.e2, t)!,
      e3: BoxShadow.lerpList(e3, other.e3, t)!,
      e4: BoxShadow.lerpList(e4, other.e4, t)!,
      topHighlight: Color.lerp(topHighlight, other.topHighlight, t)!,
    );
  }
}

/// Motion tokens. Use [ZylvaniMotion.reduced] when zylvaniReduceMotionOf(context) is true.
@immutable
class ZylvaniMotion extends ThemeExtension<ZylvaniMotion> {
  const ZylvaniMotion({
    required this.fast,
    required this.base,
    required this.moderate,
    required this.slow,
    required this.deliberate,
    required this.shimmerPeriod,
    required this.standard,
    required this.enter,
    required this.exit,
    required this.tooltipWait,
    required this.skeletonDelay,
    required this.skeletonMinShow,
  });

  /// Hover, colour, focus ring.
  final Duration fast;

  /// Press, toggle, checkbox, tab indicator, segmented thumb.
  final Duration base;

  /// Menus, popovers, drawers (enter), toasts.
  final Duration moderate;

  /// Dialogs, page and focus-trail transitions.
  final Duration slow;

  /// Chart draw-in.
  final Duration deliberate;
  final Duration shimmerPeriod;
  final Curve standard, enter, exit;
  final Duration tooltipWait;

  /// Skeletons appear only after this delay, and stay at least [skeletonMinShow].
  final Duration skeletonDelay, skeletonMinShow;

  static const standardMotion = ZylvaniMotion(
    fast: Duration(milliseconds: 150),
    base: Duration(milliseconds: 200),
    moderate: Duration(milliseconds: 240),
    slow: Duration(milliseconds: 320),
    deliberate: Duration(milliseconds: 480),
    shimmerPeriod: Duration(milliseconds: 1200),
    standard: Cubic(0.4, 0, 0.2, 1),
    enter: Cubic(0.05, 0.7, 0.1, 1),
    exit: Cubic(0.3, 0, 1, 1),
    tooltipWait: Duration(milliseconds: 400),
    skeletonDelay: Duration(milliseconds: 150),
    skeletonMinShow: Duration(milliseconds: 300),
  );
  static const reduced = ZylvaniMotion(
    fast: Duration.zero,
    base: Duration(milliseconds: 100),
    moderate: Duration(milliseconds: 100),
    slow: Duration(milliseconds: 100),
    deliberate: Duration.zero,
    shimmerPeriod: Duration.zero,
    standard: Curves.linear,
    enter: Curves.linear,
    exit: Curves.linear,
    tooltipWait: Duration(milliseconds: 400),
    skeletonDelay: Duration(milliseconds: 150),
    skeletonMinShow: Duration(milliseconds: 300),
  );

  @override
  ZylvaniMotion copyWith({
    Duration? fast,
    Duration? base,
    Duration? moderate,
    Duration? slow,
    Duration? deliberate,
    Duration? shimmerPeriod,
    Curve? standard,
    Curve? enter,
    Curve? exit,
    Duration? tooltipWait,
    Duration? skeletonDelay,
    Duration? skeletonMinShow,
  }) => ZylvaniMotion(
    fast: fast ?? this.fast,
    base: base ?? this.base,
    moderate: moderate ?? this.moderate,
    slow: slow ?? this.slow,
    deliberate: deliberate ?? this.deliberate,
    shimmerPeriod: shimmerPeriod ?? this.shimmerPeriod,
    standard: standard ?? this.standard,
    enter: enter ?? this.enter,
    exit: exit ?? this.exit,
    tooltipWait: tooltipWait ?? this.tooltipWait,
    skeletonDelay: skeletonDelay ?? this.skeletonDelay,
    skeletonMinShow: skeletonMinShow ?? this.skeletonMinShow,
  );

  /// Durations and curves don't interpolate; snap at the midpoint.
  @override
  ZylvaniMotion lerp(ThemeExtension<ZylvaniMotion>? other, double t) =>
      (other is ZylvaniMotion && t >= 0.5) ? other : this;
}

// ───────────────────────────────────────────────────────────────────────────
// State layers + focus (token-driven hover/pressed/focus/disabled)
// ───────────────────────────────────────────────────────────────────────────
abstract final class ZylvaniStates {
  static const focusRingWidth = 2.0;
  static const focusRingOffset = 2.0;
  static const disabledOpacity = 0.48;

  /// Overlay for ghost/secondary/icon buttons, rows, nav items, menu items.
  ///
  /// Focus never paints a fill — [KeyboardFocusRing] owns keyboard focus.
  /// Returning transparent (not null) for focused avoids InkWell falling
  /// back to ThemeData.focusColor / ColorScheme.primary.
  static WidgetStateProperty<Color?> overlay(ZylvaniColors c) =>
      WidgetStateProperty.resolveWith((s) {
        if (s.contains(WidgetState.disabled)) return null;
        if (s.contains(WidgetState.pressed)) return c.statePressed;
        if (s.contains(WidgetState.dragged)) return c.stateDragged;
        if (s.contains(WidgetState.hovered)) return c.stateHover;
        if (s.contains(WidgetState.selected)) return c.stateSelected;
        if (s.contains(WidgetState.focused)) return const Color(0x00000000);
        return null;
      });

  /// Focus ring stroke colour and width. Prefer [KeyboardFocusRing] /
  /// [FocusRingPainter] — never paint as [BoxShadow].
  static ({Color color, double width}) focusRing(ZylvaniColors c) =>
      (color: c.focusRing, width: focusRingWidth);
}

// ───────────────────────────────────────────────────────────────────────────
// Registry + accessors
// ───────────────────────────────────────────────────────────────────────────
/// All v2 extensions for a brightness. In custom mode pass [custom] (from ColorScheme.fromSeed).
List<ThemeExtension<dynamic>> zylvaniExtensions(
  Brightness b, {
  ColorScheme? custom,
  bool reduceMotion = false,
}) {
  final dark = b == Brightness.dark;
  final colors = custom != null
      ? ZylvaniColors.fromColorScheme(custom)
      : (dark ? ZylvaniColors.dark : ZylvaniColors.light);
  return [
    colors,
    ZylvaniSpacing.standard,
    ZylvaniRadii.standard,
    (dark ? ZylvaniTextStyles.dark : ZylvaniTextStyles.light)
        .copyWith()
        .withGoogleFonts(),
    dark ? SeverityTones.dark : SeverityTones.light,
    dark ? StatusTones.dark : StatusTones.light,
    dark ? EnvironmentTones.dark : EnvironmentTones.light,
    dark ? ChartPalette.dark : ChartPalette.light,
    dark ? ZylvaniElevation.dark : ZylvaniElevation.light,
    reduceMotion ? ZylvaniMotion.reduced : ZylvaniMotion.standardMotion,
  ];
}

/// Material ColorScheme derived from Mono semantic tokens so stock widgets agree with Zylvani widgets.
ColorScheme zylvaniColorScheme(Brightness b) => zylvaniColorSchemeFromSemantic(
  b == Brightness.dark
      ? ZylvaniSemanticColors.monoDark
      : ZylvaniSemanticColors.monoLight,
  b,
);

/// Material ColorScheme derived from a [ZylvaniSemanticColors] instance.
ColorScheme zylvaniColorSchemeFromSemantic(
  ZylvaniSemanticColors v,
  Brightness b,
) {
  final c = ZylvaniColors.fromSemantic(v, b);
  return ColorScheme(
    brightness: b,
    primary: v.primary,
    onPrimary: v.primaryInk,
    primaryContainer: c.accentSoft,
    onPrimaryContainer: c.accentFg,
    secondary: v.accent,
    onSecondary: v.accentInk,
    tertiary: c.ai,
    onTertiary: c.fgOnAccent,
    tertiaryContainer: c.aiSoft,
    onTertiaryContainer: c.aiFg,
    error: c.danger,
    onError: c.fgOnAccent,
    errorContainer: c.dangerSoft,
    onErrorContainer: c.dangerFg,
    surface: c.bgSurface,
    onSurface: c.fg,
    onSurfaceVariant: c.fgMuted,
    surfaceContainerLowest: b == Brightness.dark ? c.bgCanvas : c.bgSurface,
    surfaceContainerLow: b == Brightness.dark ? c.bgSurface : c.bgCanvas,
    surfaceContainer: c.bgRaised,
    surfaceContainerHigh: c.bgMuted,
    surfaceContainerHighest: c.bgEmphasis,
    outline: c.borderStrong,
    outlineVariant: c.border,
    inverseSurface: c.bgInverse,
    onInverseSurface: c.fgInverse,
    inversePrimary: c.accentFg,
    shadow: const Color(0xFF000000),
    scrim: c.scrim,
    surfaceTint: const Color(0x00000000),
  );
}

Color _seedFgSubtle(ColorScheme cs) {
  final blended = Color.lerp(cs.onSurfaceVariant, cs.surface, 0.18)!;
  final canvas = cs.brightness == Brightness.dark
      ? cs.surfaceContainerLowest
      : cs.surfaceContainerLow;
  final surface = cs.brightness == Brightness.dark
      ? cs.surfaceContainerLow
      : cs.surfaceContainerLowest;
  final fails = [
    canvas,
    surface,
    cs.surfaceContainerHigh,
  ].any((background) => contrastRatio(blended, background) < 4.5);
  return fails ? cs.onSurfaceVariant : blended;
}

extension ZylvaniTokensX on BuildContext {
  ZylvaniColors get tColors =>
      Theme.of(this).extension<ZylvaniColors>() ?? ZylvaniColors.dark;
  ZylvaniColors get zylvaniColors => tColors;
  ZylvaniSpacing get tSpace =>
      Theme.of(this).extension<ZylvaniSpacing>() ?? ZylvaniSpacing.standard;
  ZylvaniSpacing get zylvaniSpacing => tSpace;
  ZylvaniRadii get tRadii =>
      Theme.of(this).extension<ZylvaniRadii>() ?? ZylvaniRadii.standard;
  ZylvaniRadii get zylvaniRadii => tRadii;
  ZylvaniTextStyles get tText =>
      Theme.of(this).extension<ZylvaniTextStyles>() ?? ZylvaniTextStyles.dark;
  SeverityTones get tSeverity =>
      Theme.of(this).extension<SeverityTones>() ?? SeverityTones.dark;
  StatusTones get tStatus =>
      Theme.of(this).extension<StatusTones>() ?? StatusTones.dark;
  EnvironmentTones get tEnv =>
      Theme.of(this).extension<EnvironmentTones>() ?? EnvironmentTones.dark;
  EnvironmentTones get environmentTones => tEnv;
  ChartPalette get tChart =>
      Theme.of(this).extension<ChartPalette>() ?? ChartPalette.dark;
  ChartPalette get chartPalette => tChart;
  ZylvaniElevation get tElevation =>
      Theme.of(this).extension<ZylvaniElevation>() ?? ZylvaniElevation.dark;
  ZylvaniElevation get zylvaniElevation => tElevation;
  ZylvaniMotion get tMotion => zylvaniReduceMotionOf(this)
      ? ZylvaniMotion.reduced
      : (Theme.of(this).extension<ZylvaniMotion>() ??
            ZylvaniMotion.standardMotion);

  ZylvaniDataViz get tDataViz =>
      Theme.of(this).extension<ZylvaniDataViz>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? ZylvaniDataViz.dark
          : ZylvaniDataViz.light);
  ZylvaniMotion get zylvaniMotion => tMotion;
  ZylvaniDataViz get zylvaniDataViz => tDataViz;
}
