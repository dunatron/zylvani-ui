import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import 'zylvani_theme_config.dart';
import 'zylvani_tokens.g.dart';

double _densityScale(ZylvaniDensity density) => switch (density) {
  ZylvaniDensity.compact => 0.88,
  ZylvaniDensity.standard => 1.0,
  ZylvaniDensity.comfortable => 1.12,
};

/// Resolved button styling for a [ZylvaniThemeConfig].
///
/// The button shape is an intentional per-product preset choice driven by
/// [ZylvaniThemeConfig.radiusScale]: [ZylvaniRadiusScale.sharp] produces
/// slightly rounded 8px corners (ZylvaniPrimitiveRadius.sm) for technical
/// control-plane surfaces such as Zylvani Build, while every other scale keeps
/// the token default full-pill shape (999px,
/// ZylvaniComponentTokens.buttonRadius) used by Zylvani Desk and the
/// marketing surfaces. Differing button shapes across products are therefore
/// expected, not a bug.
@immutable
class ZylvaniButtonTheme {
  const ZylvaniButtonTheme({
    required this.backgroundColor,
    required this.foregroundColor,
    required this.borderColor,
    required this.radius,
    required this.heightSm,
    required this.heightMd,
    required this.heightLg,
    required this.paddingX,
    required this.gap,
  });

  factory ZylvaniButtonTheme.fromTokens(
    ZylvaniSemanticColors colors,
    ZylvaniThemeConfig config,
  ) {
    final d = _densityScale(config.density);
    return ZylvaniButtonTheme(
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return colors.muted;
        }
        if (states.contains(WidgetState.pressed)) {
          return colors.accentHover;
        }
        if (states.contains(WidgetState.hovered)) {
          return colors.accentHover;
        }
        return colors.accent;
      }),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return colors.textSubtle;
        }
        return colors.accentInk;
      }),
      borderColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.focused)) {
          return colors.focusRing;
        }
        if (states.contains(WidgetState.disabled)) {
          return colors.border;
        }
        return colors.ringInteractive;
      }),
      radius: config.radiusScale == ZylvaniRadiusScale.sharp
          ? ZylvaniPrimitiveRadius.sm
          : ZylvaniComponentTokens.buttonRadius,
      heightSm: (ZylvaniComponentTokens.buttonHeightSm * d).roundToDouble(),
      heightMd: (ZylvaniComponentTokens.buttonHeightMd * d).roundToDouble(),
      heightLg: (ZylvaniComponentTokens.buttonHeightLg * d).roundToDouble(),
      paddingX: (ZylvaniComponentTokens.buttonPaddingX * d).roundToDouble(),
      gap: ZylvaniComponentTokens.buttonGap,
    );
  }

  final WidgetStateProperty<Color> backgroundColor;
  final WidgetStateProperty<Color> foregroundColor;
  final WidgetStateProperty<Color> borderColor;
  final double radius;
  final double heightSm;
  final double heightMd;
  final double heightLg;
  final double paddingX;
  final double gap;

  ({Color background, Color foreground, Color border}) resolve(
    Set<WidgetState> states,
  ) => (
    background: backgroundColor.resolve(states),
    foreground: foregroundColor.resolve(states),
    border: borderColor.resolve(states),
  );

  ZylvaniButtonTheme copyWith({
    WidgetStateProperty<Color>? backgroundColor,
    WidgetStateProperty<Color>? foregroundColor,
    WidgetStateProperty<Color>? borderColor,
    double? radius,
    double? heightSm,
    double? heightMd,
    double? heightLg,
    double? paddingX,
    double? gap,
  }) => ZylvaniButtonTheme(
    backgroundColor: backgroundColor ?? this.backgroundColor,
    foregroundColor: foregroundColor ?? this.foregroundColor,
    borderColor: borderColor ?? this.borderColor,
    radius: radius ?? this.radius,
    heightSm: heightSm ?? this.heightSm,
    heightMd: heightMd ?? this.heightMd,
    heightLg: heightLg ?? this.heightLg,
    paddingX: paddingX ?? this.paddingX,
    gap: gap ?? this.gap,
  );

  static ZylvaniButtonTheme lerp(
    ZylvaniButtonTheme a,
    ZylvaniButtonTheme b,
    double t,
  ) => ZylvaniButtonTheme(
    backgroundColor: WidgetStateProperty.resolveWith(
      (states) =>
          Color.lerp(
            a.backgroundColor.resolve(states),
            b.backgroundColor.resolve(states),
            t,
          ) ??
          b.backgroundColor.resolve(states),
    ),
    foregroundColor: WidgetStateProperty.resolveWith(
      (states) =>
          Color.lerp(
            a.foregroundColor.resolve(states),
            b.foregroundColor.resolve(states),
            t,
          ) ??
          b.foregroundColor.resolve(states),
    ),
    borderColor: WidgetStateProperty.resolveWith(
      (states) =>
          Color.lerp(
            a.borderColor.resolve(states),
            b.borderColor.resolve(states),
            t,
          ) ??
          b.borderColor.resolve(states),
    ),
    radius: lerpDouble(a.radius, b.radius, t)!,
    heightSm: lerpDouble(a.heightSm, b.heightSm, t)!,
    heightMd: lerpDouble(a.heightMd, b.heightMd, t)!,
    heightLg: lerpDouble(a.heightLg, b.heightLg, t)!,
    paddingX: lerpDouble(a.paddingX, b.paddingX, t)!,
    gap: lerpDouble(a.gap, b.gap, t)!,
  );
}

@immutable
class ZylvaniCardTheme {
  const ZylvaniCardTheme({
    required this.backgroundColor,
    required this.borderColor,
    required this.borderWidth,
    required this.radius,
    required this.padding,
    required this.elevation,
  });

  factory ZylvaniCardTheme.fromTokens(
    ZylvaniSemanticColors colors,
    ZylvaniThemeConfig config,
  ) {
    final d = _densityScale(config.density);
    final r = config.radiusScale.factor;
    final bg = switch (config.surfaceStyle) {
      ZylvaniSurfaceStyle.flat => colors.surface,
      ZylvaniSurfaceStyle.bordered => colors.surface,
      ZylvaniSurfaceStyle.elevated => colors.raised,
    };
    return ZylvaniCardTheme(
      backgroundColor: bg,
      borderColor: colors.border,
      borderWidth: config.surfaceStyle == ZylvaniSurfaceStyle.flat
          ? 0.0
          : ZylvaniComponentTokens.cardBorderWidth,
      radius: ZylvaniComponentTokens.cardRadius * r,
      padding: (ZylvaniComponentTokens.cardPadding * d).roundToDouble(),
      elevation: config.surfaceStyle == ZylvaniSurfaceStyle.elevated ? 2.0 : 0.0,
    );
  }

  final Color backgroundColor;
  final Color borderColor;
  final double borderWidth;
  final double radius;
  final double padding;
  final double elevation;

  ZylvaniCardTheme copyWith({
    Color? backgroundColor,
    Color? borderColor,
    double? borderWidth,
    double? radius,
    double? padding,
    double? elevation,
  }) => ZylvaniCardTheme(
    backgroundColor: backgroundColor ?? this.backgroundColor,
    borderColor: borderColor ?? this.borderColor,
    borderWidth: borderWidth ?? this.borderWidth,
    radius: radius ?? this.radius,
    padding: padding ?? this.padding,
    elevation: elevation ?? this.elevation,
  );

  static ZylvaniCardTheme lerp(
    ZylvaniCardTheme a,
    ZylvaniCardTheme b,
    double t,
  ) => ZylvaniCardTheme(
    backgroundColor: Color.lerp(a.backgroundColor, b.backgroundColor, t)!,
    borderColor: Color.lerp(a.borderColor, b.borderColor, t)!,
    borderWidth: lerpDouble(a.borderWidth, b.borderWidth, t)!,
    radius: lerpDouble(a.radius, b.radius, t)!,
    padding: lerpDouble(a.padding, b.padding, t)!,
    elevation: lerpDouble(a.elevation, b.elevation, t)!,
  );
}

@immutable
class ZylvaniInputTheme {
  const ZylvaniInputTheme({
    required this.fillColor,
    required this.borderColor,
    required this.focusedBorderColor,
    required this.errorBorderColor,
    required this.radius,
    required this.height,
    required this.paddingX,
    required this.borderWidth,
  });

  factory ZylvaniInputTheme.fromTokens(
    ZylvaniSemanticColors colors,
    ZylvaniThemeConfig config,
  ) {
    final d = _densityScale(config.density);
    final r = config.radiusScale.factor;
    return ZylvaniInputTheme(
      fillColor: colors.surface,
      borderColor: colors.border,
      focusedBorderColor: colors.focusRing,
      errorBorderColor: colors.error,
      radius: ZylvaniComponentTokens.inputRadius * r,
      height: (ZylvaniComponentTokens.inputHeight * d).roundToDouble(),
      paddingX: (ZylvaniComponentTokens.inputPaddingX * d).roundToDouble(),
      borderWidth: ZylvaniComponentTokens.inputBorderWidth,
    );
  }

  final Color fillColor;
  final Color borderColor;
  final Color focusedBorderColor;
  final Color errorBorderColor;
  final double radius;
  final double height;
  final double paddingX;
  final double borderWidth;

  ZylvaniInputTheme copyWith({
    Color? fillColor,
    Color? borderColor,
    Color? focusedBorderColor,
    Color? errorBorderColor,
    double? radius,
    double? height,
    double? paddingX,
    double? borderWidth,
  }) => ZylvaniInputTheme(
    fillColor: fillColor ?? this.fillColor,
    borderColor: borderColor ?? this.borderColor,
    focusedBorderColor: focusedBorderColor ?? this.focusedBorderColor,
    errorBorderColor: errorBorderColor ?? this.errorBorderColor,
    radius: radius ?? this.radius,
    height: height ?? this.height,
    paddingX: paddingX ?? this.paddingX,
    borderWidth: borderWidth ?? this.borderWidth,
  );

  static ZylvaniInputTheme lerp(
    ZylvaniInputTheme a,
    ZylvaniInputTheme b,
    double t,
  ) => ZylvaniInputTheme(
    fillColor: Color.lerp(a.fillColor, b.fillColor, t)!,
    borderColor: Color.lerp(a.borderColor, b.borderColor, t)!,
    focusedBorderColor: Color.lerp(
      a.focusedBorderColor,
      b.focusedBorderColor,
      t,
    )!,
    errorBorderColor: Color.lerp(a.errorBorderColor, b.errorBorderColor, t)!,
    radius: lerpDouble(a.radius, b.radius, t)!,
    height: lerpDouble(a.height, b.height, t)!,
    paddingX: lerpDouble(a.paddingX, b.paddingX, t)!,
    borderWidth: lerpDouble(a.borderWidth, b.borderWidth, t)!,
  );
}

@immutable
class ZylvaniChipTheme {
  const ZylvaniChipTheme({
    required this.backgroundColor,
    required this.selectedBackgroundColor,
    required this.borderColor,
    required this.foregroundColor,
    required this.selectedForegroundColor,
    required this.radius,
    required this.height,
    required this.paddingX,
    required this.gap,
  });

  factory ZylvaniChipTheme.fromTokens(
    ZylvaniSemanticColors colors,
    ZylvaniThemeConfig config,
  ) {
    final d = _densityScale(config.density);
    return ZylvaniChipTheme(
      backgroundColor: colors.muted,
      selectedBackgroundColor: colors.accent,
      borderColor: colors.border,
      foregroundColor: colors.text,
      selectedForegroundColor: colors.accentInk,
      radius: ZylvaniComponentTokens.chipRadius,
      height: (ZylvaniComponentTokens.chipHeight * d).roundToDouble(),
      paddingX: (ZylvaniComponentTokens.chipPaddingX * d).roundToDouble(),
      gap: ZylvaniComponentTokens.chipGap,
    );
  }

  final Color backgroundColor;
  final Color selectedBackgroundColor;
  final Color borderColor;
  final Color foregroundColor;
  final Color selectedForegroundColor;
  final double radius;
  final double height;
  final double paddingX;
  final double gap;

  ZylvaniChipTheme copyWith({
    Color? backgroundColor,
    Color? selectedBackgroundColor,
    Color? borderColor,
    Color? foregroundColor,
    Color? selectedForegroundColor,
    double? radius,
    double? height,
    double? paddingX,
    double? gap,
  }) => ZylvaniChipTheme(
    backgroundColor: backgroundColor ?? this.backgroundColor,
    selectedBackgroundColor:
        selectedBackgroundColor ?? this.selectedBackgroundColor,
    borderColor: borderColor ?? this.borderColor,
    foregroundColor: foregroundColor ?? this.foregroundColor,
    selectedForegroundColor:
        selectedForegroundColor ?? this.selectedForegroundColor,
    radius: radius ?? this.radius,
    height: height ?? this.height,
    paddingX: paddingX ?? this.paddingX,
    gap: gap ?? this.gap,
  );

  static ZylvaniChipTheme lerp(
    ZylvaniChipTheme a,
    ZylvaniChipTheme b,
    double t,
  ) => ZylvaniChipTheme(
    backgroundColor: Color.lerp(a.backgroundColor, b.backgroundColor, t)!,
    selectedBackgroundColor: Color.lerp(
      a.selectedBackgroundColor,
      b.selectedBackgroundColor,
      t,
    )!,
    borderColor: Color.lerp(a.borderColor, b.borderColor, t)!,
    foregroundColor: Color.lerp(a.foregroundColor, b.foregroundColor, t)!,
    selectedForegroundColor: Color.lerp(
      a.selectedForegroundColor,
      b.selectedForegroundColor,
      t,
    )!,
    radius: lerpDouble(a.radius, b.radius, t)!,
    height: lerpDouble(a.height, b.height, t)!,
    paddingX: lerpDouble(a.paddingX, b.paddingX, t)!,
    gap: lerpDouble(a.gap, b.gap, t)!,
  );
}

@immutable
class ZylvaniModalTheme {
  const ZylvaniModalTheme({
    required this.backgroundColor,
    required this.scrimColor,
    required this.borderColor,
    required this.radius,
    required this.padding,
    required this.minWidth,
    required this.maxWidth,
  });

  factory ZylvaniModalTheme.fromTokens(
    ZylvaniSemanticColors colors,
    ZylvaniThemeConfig config,
  ) {
    final d = _densityScale(config.density);
    final r = config.radiusScale.factor;
    return ZylvaniModalTheme(
      backgroundColor: colors.raised,
      scrimColor: colors.scrim.withValues(alpha: 0.64),
      borderColor: colors.borderStrong,
      radius: ZylvaniComponentTokens.modalRadius * r,
      padding: (ZylvaniComponentTokens.modalPadding * d).roundToDouble(),
      minWidth: ZylvaniComponentTokens.modalMinWidth,
      maxWidth: ZylvaniComponentTokens.modalMaxWidth,
    );
  }

  final Color backgroundColor;
  final Color scrimColor;
  final Color borderColor;
  final double radius;
  final double padding;
  final double minWidth;
  final double maxWidth;

  ZylvaniModalTheme copyWith({
    Color? backgroundColor,
    Color? scrimColor,
    Color? borderColor,
    double? radius,
    double? padding,
    double? minWidth,
    double? maxWidth,
  }) => ZylvaniModalTheme(
    backgroundColor: backgroundColor ?? this.backgroundColor,
    scrimColor: scrimColor ?? this.scrimColor,
    borderColor: borderColor ?? this.borderColor,
    radius: radius ?? this.radius,
    padding: padding ?? this.padding,
    minWidth: minWidth ?? this.minWidth,
    maxWidth: maxWidth ?? this.maxWidth,
  );

  static ZylvaniModalTheme lerp(
    ZylvaniModalTheme a,
    ZylvaniModalTheme b,
    double t,
  ) => ZylvaniModalTheme(
    backgroundColor: Color.lerp(a.backgroundColor, b.backgroundColor, t)!,
    scrimColor: Color.lerp(a.scrimColor, b.scrimColor, t)!,
    borderColor: Color.lerp(a.borderColor, b.borderColor, t)!,
    radius: lerpDouble(a.radius, b.radius, t)!,
    padding: lerpDouble(a.padding, b.padding, t)!,
    minWidth: lerpDouble(a.minWidth, b.minWidth, t)!,
    maxWidth: lerpDouble(a.maxWidth, b.maxWidth, t)!,
  );
}

@immutable
class ZylvaniDrawerTheme {
  const ZylvaniDrawerTheme({
    required this.backgroundColor,
    required this.scrimColor,
    required this.borderColor,
    required this.width,
    required this.maxWidth,
    required this.padding,
  });

  factory ZylvaniDrawerTheme.fromTokens(
    ZylvaniSemanticColors colors,
    ZylvaniThemeConfig config,
  ) {
    final d = _densityScale(config.density);
    return ZylvaniDrawerTheme(
      backgroundColor: colors.surface,
      scrimColor: colors.scrim.withValues(alpha: 0.56),
      borderColor: colors.border,
      width: ZylvaniComponentTokens.drawerWidth,
      maxWidth: ZylvaniComponentTokens.drawerMaxWidth,
      padding: (ZylvaniComponentTokens.drawerPadding * d).roundToDouble(),
    );
  }

  final Color backgroundColor;
  final Color scrimColor;
  final Color borderColor;
  final double width;
  final double maxWidth;
  final double padding;

  ZylvaniDrawerTheme copyWith({
    Color? backgroundColor,
    Color? scrimColor,
    Color? borderColor,
    double? width,
    double? maxWidth,
    double? padding,
  }) => ZylvaniDrawerTheme(
    backgroundColor: backgroundColor ?? this.backgroundColor,
    scrimColor: scrimColor ?? this.scrimColor,
    borderColor: borderColor ?? this.borderColor,
    width: width ?? this.width,
    maxWidth: maxWidth ?? this.maxWidth,
    padding: padding ?? this.padding,
  );

  static ZylvaniDrawerTheme lerp(
    ZylvaniDrawerTheme a,
    ZylvaniDrawerTheme b,
    double t,
  ) => ZylvaniDrawerTheme(
    backgroundColor: Color.lerp(a.backgroundColor, b.backgroundColor, t)!,
    scrimColor: Color.lerp(a.scrimColor, b.scrimColor, t)!,
    borderColor: Color.lerp(a.borderColor, b.borderColor, t)!,
    width: lerpDouble(a.width, b.width, t)!,
    maxWidth: lerpDouble(a.maxWidth, b.maxWidth, t)!,
    padding: lerpDouble(a.padding, b.padding, t)!,
  );
}

@immutable
class ZylvaniSheetTheme {
  const ZylvaniSheetTheme({
    required this.backgroundColor,
    required this.scrimColor,
    required this.borderColor,
    required this.topRadius,
    required this.padding,
  });

  factory ZylvaniSheetTheme.fromTokens(
    ZylvaniSemanticColors colors,
    ZylvaniThemeConfig config,
  ) {
    final d = _densityScale(config.density);
    final r = config.radiusScale.factor;
    return ZylvaniSheetTheme(
      backgroundColor: colors.raised,
      scrimColor: colors.scrim.withValues(alpha: 0.6),
      borderColor: colors.borderStrong,
      topRadius: ZylvaniComponentTokens.modalRadius * r,
      padding: (ZylvaniComponentTokens.modalPadding * d).roundToDouble(),
    );
  }

  final Color backgroundColor;
  final Color scrimColor;
  final Color borderColor;
  final double topRadius;
  final double padding;

  ZylvaniSheetTheme copyWith({
    Color? backgroundColor,
    Color? scrimColor,
    Color? borderColor,
    double? topRadius,
    double? padding,
  }) => ZylvaniSheetTheme(
    backgroundColor: backgroundColor ?? this.backgroundColor,
    scrimColor: scrimColor ?? this.scrimColor,
    borderColor: borderColor ?? this.borderColor,
    topRadius: topRadius ?? this.topRadius,
    padding: padding ?? this.padding,
  );

  static ZylvaniSheetTheme lerp(
    ZylvaniSheetTheme a,
    ZylvaniSheetTheme b,
    double t,
  ) => ZylvaniSheetTheme(
    backgroundColor: Color.lerp(a.backgroundColor, b.backgroundColor, t)!,
    scrimColor: Color.lerp(a.scrimColor, b.scrimColor, t)!,
    borderColor: Color.lerp(a.borderColor, b.borderColor, t)!,
    topRadius: lerpDouble(a.topRadius, b.topRadius, t)!,
    padding: lerpDouble(a.padding, b.padding, t)!,
  );
}

@immutable
class ZylvaniTableTheme {
  const ZylvaniTableTheme({
    required this.headerBackground,
    required this.rowBackground,
    required this.hoverBackground,
    required this.borderColor,
    required this.headerHeight,
    required this.rowHeight,
    required this.cellPaddingX,
  });

  factory ZylvaniTableTheme.fromTokens(
    ZylvaniSemanticColors colors,
    ZylvaniThemeConfig config,
  ) {
    final d = _densityScale(config.density);
    return ZylvaniTableTheme(
      headerBackground: colors.raised,
      rowBackground: colors.surface,
      hoverBackground: colors.muted,
      borderColor: colors.border,
      headerHeight: (ZylvaniComponentTokens.tableHeaderHeight * d)
          .roundToDouble(),
      rowHeight: (ZylvaniComponentTokens.tableRowHeight * d).roundToDouble(),
      cellPaddingX: (ZylvaniComponentTokens.tableCellPaddingX * d)
          .roundToDouble(),
    );
  }

  final Color headerBackground;
  final Color rowBackground;
  final Color hoverBackground;
  final Color borderColor;
  final double headerHeight;
  final double rowHeight;
  final double cellPaddingX;

  ZylvaniTableTheme copyWith({
    Color? headerBackground,
    Color? rowBackground,
    Color? hoverBackground,
    Color? borderColor,
    double? headerHeight,
    double? rowHeight,
    double? cellPaddingX,
  }) => ZylvaniTableTheme(
    headerBackground: headerBackground ?? this.headerBackground,
    rowBackground: rowBackground ?? this.rowBackground,
    hoverBackground: hoverBackground ?? this.hoverBackground,
    borderColor: borderColor ?? this.borderColor,
    headerHeight: headerHeight ?? this.headerHeight,
    rowHeight: rowHeight ?? this.rowHeight,
    cellPaddingX: cellPaddingX ?? this.cellPaddingX,
  );

  static ZylvaniTableTheme lerp(
    ZylvaniTableTheme a,
    ZylvaniTableTheme b,
    double t,
  ) => ZylvaniTableTheme(
    headerBackground: Color.lerp(a.headerBackground, b.headerBackground, t)!,
    rowBackground: Color.lerp(a.rowBackground, b.rowBackground, t)!,
    hoverBackground: Color.lerp(a.hoverBackground, b.hoverBackground, t)!,
    borderColor: Color.lerp(a.borderColor, b.borderColor, t)!,
    headerHeight: lerpDouble(a.headerHeight, b.headerHeight, t)!,
    rowHeight: lerpDouble(a.rowHeight, b.rowHeight, t)!,
    cellPaddingX: lerpDouble(a.cellPaddingX, b.cellPaddingX, t)!,
  );
}

@immutable
class ZylvaniSliverTheme {
  const ZylvaniSliverTheme({
    required this.headerBackground,
    required this.pinnedBarBackground,
    required this.borderColor,
    required this.headerHeight,
    required this.pinnedBarHeight,
    required this.sectionGap,
    required this.itemGap,
  });

  factory ZylvaniSliverTheme.fromTokens(
    ZylvaniSemanticColors colors,
    ZylvaniThemeConfig config,
  ) {
    final d = _densityScale(config.density);
    return ZylvaniSliverTheme(
      headerBackground: colors.bg,
      pinnedBarBackground: colors.surface,
      borderColor: colors.border,
      headerHeight: (ZylvaniComponentTokens.sliverHeaderHeight * d)
          .roundToDouble(),
      pinnedBarHeight: (ZylvaniComponentTokens.sliverPinnedBarHeight * d)
          .roundToDouble(),
      sectionGap: (ZylvaniComponentTokens.sliverSectionGap * d).roundToDouble(),
      itemGap: (ZylvaniComponentTokens.sliverItemGap * d).roundToDouble(),
    );
  }

  final Color headerBackground;
  final Color pinnedBarBackground;
  final Color borderColor;
  final double headerHeight;
  final double pinnedBarHeight;
  final double sectionGap;
  final double itemGap;

  ZylvaniSliverTheme copyWith({
    Color? headerBackground,
    Color? pinnedBarBackground,
    Color? borderColor,
    double? headerHeight,
    double? pinnedBarHeight,
    double? sectionGap,
    double? itemGap,
  }) => ZylvaniSliverTheme(
    headerBackground: headerBackground ?? this.headerBackground,
    pinnedBarBackground: pinnedBarBackground ?? this.pinnedBarBackground,
    borderColor: borderColor ?? this.borderColor,
    headerHeight: headerHeight ?? this.headerHeight,
    pinnedBarHeight: pinnedBarHeight ?? this.pinnedBarHeight,
    sectionGap: sectionGap ?? this.sectionGap,
    itemGap: itemGap ?? this.itemGap,
  );

  static ZylvaniSliverTheme lerp(
    ZylvaniSliverTheme a,
    ZylvaniSliverTheme b,
    double t,
  ) => ZylvaniSliverTheme(
    headerBackground: Color.lerp(a.headerBackground, b.headerBackground, t)!,
    pinnedBarBackground: Color.lerp(
      a.pinnedBarBackground,
      b.pinnedBarBackground,
      t,
    )!,
    borderColor: Color.lerp(a.borderColor, b.borderColor, t)!,
    headerHeight: lerpDouble(a.headerHeight, b.headerHeight, t)!,
    pinnedBarHeight: lerpDouble(a.pinnedBarHeight, b.pinnedBarHeight, t)!,
    sectionGap: lerpDouble(a.sectionGap, b.sectionGap, t)!,
    itemGap: lerpDouble(a.itemGap, b.itemGap, t)!,
  );
}

@immutable
class ZylvaniShellTheme {
  const ZylvaniShellTheme({
    required this.sidebarBackground,
    required this.topBarBackground,
    required this.borderColor,
    required this.sidebarWidth,
    required this.railWidth,
    required this.itemHeight,
  });

  factory ZylvaniShellTheme.fromTokens(
    ZylvaniSemanticColors colors,
    ZylvaniThemeConfig config,
  ) {
    final d = _densityScale(config.density);
    return ZylvaniShellTheme(
      sidebarBackground: colors.bg,
      topBarBackground: colors.surface,
      borderColor: colors.border,
      sidebarWidth: ZylvaniComponentTokens.sidebarWidth,
      railWidth: ZylvaniComponentTokens.sidebarRailWidth,
      itemHeight: (ZylvaniComponentTokens.sidebarItemHeight * d)
          .roundToDouble(),
    );
  }

  final Color sidebarBackground;
  final Color topBarBackground;
  final Color borderColor;
  final double sidebarWidth;
  final double railWidth;
  final double itemHeight;

  ZylvaniShellTheme copyWith({
    Color? sidebarBackground,
    Color? topBarBackground,
    Color? borderColor,
    double? sidebarWidth,
    double? railWidth,
    double? itemHeight,
  }) => ZylvaniShellTheme(
    sidebarBackground: sidebarBackground ?? this.sidebarBackground,
    topBarBackground: topBarBackground ?? this.topBarBackground,
    borderColor: borderColor ?? this.borderColor,
    sidebarWidth: sidebarWidth ?? this.sidebarWidth,
    railWidth: railWidth ?? this.railWidth,
    itemHeight: itemHeight ?? this.itemHeight,
  );

  static ZylvaniShellTheme lerp(
    ZylvaniShellTheme a,
    ZylvaniShellTheme b,
    double t,
  ) => ZylvaniShellTheme(
    sidebarBackground: Color.lerp(a.sidebarBackground, b.sidebarBackground, t)!,
    topBarBackground: Color.lerp(a.topBarBackground, b.topBarBackground, t)!,
    borderColor: Color.lerp(a.borderColor, b.borderColor, t)!,
    sidebarWidth: lerpDouble(a.sidebarWidth, b.sidebarWidth, t)!,
    railWidth: lerpDouble(a.railWidth, b.railWidth, t)!,
    itemHeight: lerpDouble(a.itemHeight, b.itemHeight, t)!,
  );
}
