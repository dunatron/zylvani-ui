import 'package:flutter/material.dart';

import '../../theme/extensions/severity_theme.dart';
import '../../theme/extensions/status_theme.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/zylvani_tokens.dart';
import 'zylvani_component_themes.dart';
import 'zylvani_theme_config.dart';
import 'zylvani_tokens.g.dart';

/// First-class immutable Zylvani theme object.
///
/// Feeds both [ZylvaniTheme.of] and Material widgets via [toMaterialTheme].
/// Also implements [ThemeExtension] so [Theme.of] extensions and
/// [ZylvaniTheme.of] stay 100% synchronized.
@immutable
class ZylvaniThemeData extends ThemeExtension<ZylvaniThemeData> {
  const ZylvaniThemeData({
    required this.brightness,
    required this.config,
    required this.colors,
    required this.spacing,
    required this.radii,
    required this.typography,
    required this.motion,
    required this.elevation,
    required this.button,
    required this.card,
    required this.input,
    required this.chip,
    required this.modal,
    required this.drawer,
    required this.sheet,
    required this.table,
    required this.sliver,
    required this.shell,
  });

  factory ZylvaniThemeData.monoDark({
    ZylvaniThemeConfig config = const ZylvaniThemeConfig(),
    ZylvaniAccentOverride? accentOverride,
    bool useGoogleFonts = false,
  }) => _build(
    brightness: Brightness.dark,
    config: accentOverride != null
        ? config.copyWith(accentOverride: accentOverride)
        : config,
    useGoogleFonts: useGoogleFonts,
  );

  factory ZylvaniThemeData.monoLight({
    ZylvaniThemeConfig config = const ZylvaniThemeConfig(),
    ZylvaniAccentOverride? accentOverride,
    bool useGoogleFonts = false,
  }) => _build(
    brightness: Brightness.light,
    config: accentOverride != null
        ? config.copyWith(accentOverride: accentOverride)
        : config,
    useGoogleFonts: useGoogleFonts,
  );

  factory ZylvaniThemeData.preset(
    ZylvaniProduct product, {
    Brightness brightness = Brightness.dark,
    ZylvaniAccentOverride? accentOverride,
    bool useGoogleFonts = false,
  }) {
    final presetConfig = ZylvaniProductPresets.forProduct(product);
    return _build(
      brightness: brightness,
      config: accentOverride != null
          ? presetConfig.copyWith(accentOverride: accentOverride)
          : presetConfig,
      useGoogleFonts: useGoogleFonts,
    );
  }

  static ZylvaniThemeData _build({
    required Brightness brightness,
    required ZylvaniThemeConfig config,
    required bool useGoogleFonts,
  }) {
    final isDark = brightness == Brightness.dark;
    final baseColors = isDark
        ? ZylvaniSemanticColors.monoDark
        : ZylvaniSemanticColors.monoLight;
    final accentSpec = config.resolveAccent(brightness);
    final colors = baseColors.copyWith(
      accent: accentSpec.accent,
      accentHover: accentSpec.hover,
      accentInk: accentSpec.ink,
      focusRing: accentSpec.accent,
    );

    final spacing = _spacingFor(config);
    final radii = _radiiFor(config.radiusScale);
    final baseStyles = isDark
        ? ZylvaniTextStyles.dark
        : ZylvaniTextStyles.light;
    final styles = useGoogleFonts ? baseStyles.withGoogleFonts() : baseStyles;
    final typography = ZylvaniTypography(styles: styles);
    final motion = ZylvaniMotion.standardMotion;
    final elevation = isDark ? ZylvaniElevation.dark : ZylvaniElevation.light;

    return ZylvaniThemeData(
      brightness: brightness,
      config: config,
      colors: colors,
      spacing: spacing,
      radii: radii,
      typography: typography,
      motion: motion,
      elevation: elevation,
      button: ZylvaniButtonTheme.fromTokens(colors, config),
      card: ZylvaniCardTheme.fromTokens(colors, config),
      input: ZylvaniInputTheme.fromTokens(colors, config),
      chip: ZylvaniChipTheme.fromTokens(colors, config),
      modal: ZylvaniModalTheme.fromTokens(colors, config),
      drawer: ZylvaniDrawerTheme.fromTokens(colors, config),
      sheet: ZylvaniSheetTheme.fromTokens(colors, config),
      table: ZylvaniTableTheme.fromTokens(colors, config),
      sliver: ZylvaniSliverTheme.fromTokens(colors, config),
      shell: ZylvaniShellTheme.fromTokens(colors, config),
    );
  }

  static ZylvaniSpacing _spacingFor(ZylvaniThemeConfig config) {
    final d = switch (config.density) {
      ZylvaniDensity.compact => 0.88,
      ZylvaniDensity.standard => 1.0,
      ZylvaniDensity.comfortable => 1.12,
    };
    final gutter = config.gutterScale.value;
    return ZylvaniSpacing.standard.copyWith(
      gutterMobile: (gutter * 0.67).roundToDouble(),
      gutterTablet: gutter,
      gutterDesktop: (gutter * 1.33).roundToDouble(),
      rowCompact: (ZylvaniSpacing.standard.rowCompact * d).roundToDouble(),
      rowDefault: (ZylvaniSpacing.standard.rowDefault * d).roundToDouble(),
      rowComfortable: (ZylvaniSpacing.standard.rowComfortable * d)
          .roundToDouble(),
      controlSm: (ZylvaniLayoutTokens.controlHeightSm * d).roundToDouble(),
      controlMd: (ZylvaniLayoutTokens.controlHeightMd * d).roundToDouble(),
      controlLg: (ZylvaniLayoutTokens.controlHeightLg * d).roundToDouble(),
    );
  }

  static ZylvaniRadii _radiiFor(ZylvaniRadiusScale scale) {
    final f = scale.factor;
    return ZylvaniRadii(
      xs: (ZylvaniPrimitiveRadius.xs * f).roundToDouble(),
      sm: (ZylvaniPrimitiveRadius.sm * f).roundToDouble(),
      md: (ZylvaniPrimitiveRadius.md * f).roundToDouble(),
      lg: (ZylvaniPrimitiveRadius.lg * f).roundToDouble(),
      xl: (ZylvaniPrimitiveRadius.xl * f).roundToDouble(),
      full: ZylvaniPrimitiveRadius.pill,
    );
  }

  final Brightness brightness;
  final ZylvaniThemeConfig config;
  final ZylvaniSemanticColors colors;
  final ZylvaniSpacing spacing;
  final ZylvaniRadii radii;
  final ZylvaniTypography typography;
  final ZylvaniMotion motion;
  final ZylvaniElevation elevation;

  final ZylvaniButtonTheme button;
  final ZylvaniCardTheme card;
  final ZylvaniInputTheme input;
  final ZylvaniChipTheme chip;
  final ZylvaniModalTheme modal;
  final ZylvaniDrawerTheme drawer;
  final ZylvaniSheetTheme sheet;
  final ZylvaniTableTheme table;
  final ZylvaniSliverTheme sliver;
  final ZylvaniShellTheme shell;

  bool get isDark => brightness == Brightness.dark;

  /// Bridges this theme to a fully synchronized Material [ThemeData].
  ThemeData toMaterialTheme() {
    final legacyColors = ZylvaniColors.fromSemantic(colors, brightness);
    final scheme = zylvaniColorSchemeFromSemantic(colors, brightness);
    final severity = isDark ? SeverityTheme.dark : SeverityTheme.light;
    final status = isDark ? StatusTheme.dark : StatusTheme.light;
    final severityTones = isDark ? SeverityTones.dark : SeverityTones.light;
    final statusTones = isDark ? StatusTones.dark : StatusTones.light;
    final envTones = isDark ? EnvironmentTones.dark : EnvironmentTones.light;
    final chartPalette = isDark ? ChartPalette.dark : ChartPalette.light;
    final dataViz = isDark ? ZylvaniDataViz.dark : ZylvaniDataViz.light;

    final cardShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(card.radius),
      side: card.borderWidth > 0
          ? BorderSide(color: card.borderColor, width: card.borderWidth)
          : BorderSide.none,
    );

    final inputRadius = BorderRadius.circular(input.radius);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: colors.bg,
      canvasColor: colors.surface,
      dividerColor: colors.border,
      splashFactory: NoSplash.splashFactory,
      highlightColor: legacyColors.statePressed,
      hoverColor: legacyColors.stateHover,
      focusColor: Colors.transparent,
      textTheme: TextTheme(
        displayLarge: typography.display,
        headlineMedium: typography.headline,
        titleLarge: typography.heading,
        titleMedium: typography.title,
        bodyMedium: typography.body,
        bodySmall: typography.caption,
        labelMedium: typography.label,
        labelSmall: typography.labelSm,
      ),
      cardTheme: CardThemeData(
        color: card.backgroundColor,
        elevation: card.elevation,
        margin: EdgeInsets.zero,
        shape: cardShape,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: modal.backgroundColor,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(modal.radius),
          side: BorderSide(color: modal.borderColor),
        ),
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: drawer.backgroundColor,
        elevation: 0,
        width: drawer.width,
        surfaceTintColor: Colors.transparent,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: sheet.backgroundColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(sheet.topRadius),
          ),
          side: BorderSide(color: sheet.borderColor),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: input.fillColor,
        hoverColor: colors.text.withValues(alpha: isDark ? 0.03 : 0.02),
        isDense: config.density == ZylvaniDensity.compact,
        contentPadding: EdgeInsets.symmetric(
          horizontal: input.paddingX,
          vertical: 10,
        ),
        border: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(
            color: input.borderColor,
            width: input.borderWidth,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(
            color: input.borderColor,
            width: input.borderWidth,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: input.focusedBorderColor, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: input.errorBorderColor),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          animationDuration: motion.base,
          splashFactory: NoSplash.splashFactory,
          overlayColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.pressed)) {
              return colors.accentInk.withValues(alpha: 0.12);
            }
            if (states.contains(WidgetState.hovered)) {
              return colors.accentInk.withValues(alpha: 0.06);
            }
            return Colors.transparent;
          }),
          backgroundColor: button.backgroundColor,
          foregroundColor: button.foregroundColor,
          minimumSize: WidgetStatePropertyAll(Size(0, button.heightMd)),
          padding: WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: button.paddingX),
          ),
          shape: WidgetStatePropertyAll(
            button.radius >= 900
                ? const StadiumBorder()
                : RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(button.radius),
                  ),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          animationDuration: motion.base,
          splashFactory: NoSplash.splashFactory,
          foregroundColor: WidgetStatePropertyAll(colors.text),
          overlayColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.pressed) ||
                states.contains(WidgetState.hovered)) {
              return colors.hoverOverlay;
            }
            return Colors.transparent;
          }),
          minimumSize: WidgetStatePropertyAll(Size(0, button.heightMd)),
          padding: WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: button.paddingX),
          ),
          side: WidgetStatePropertyAll(
            BorderSide(color: colors.ringInteractive),
          ),
          shape: WidgetStatePropertyAll(
            button.radius >= 900
                ? const StadiumBorder()
                : RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(button.radius),
                  ),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          animationDuration: motion.base,
          splashFactory: NoSplash.splashFactory,
          foregroundColor: WidgetStatePropertyAll(colors.text),
          overlayColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.pressed) ||
                states.contains(WidgetState.hovered)) {
              return colors.hoverOverlay;
            }
            return Colors.transparent;
          }),
          shape: const WidgetStatePropertyAll(StadiumBorder()),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          animationDuration: motion.base,
          splashFactory: NoSplash.splashFactory,
          foregroundColor: WidgetStatePropertyAll(colors.textMuted),
          overlayColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.pressed) ||
                states.contains(WidgetState.hovered)) {
              return colors.hoverOverlay;
            }
            return Colors.transparent;
          }),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) return colors.textSubtle;
          if (states.contains(WidgetState.selected)) return colors.accentInk;
          return colors.textMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) return colors.muted;
          if (states.contains(WidgetState.selected)) return colors.accent;
          return colors.raised;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.transparent;
          return colors.borderStrong;
        }),
        overlayColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.hovered)) {
            return colors.text.withValues(alpha: isDark ? 0.06 : 0.05);
          }
          return Colors.transparent;
        }),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) return colors.muted;
          if (states.contains(WidgetState.selected)) return colors.accent;
          return Colors.transparent;
        }),
        checkColor: WidgetStatePropertyAll(colors.accentInk),
        side: BorderSide(color: colors.borderStrong, width: 1.5),
        overlayColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.hovered)) {
            return colors.text.withValues(alpha: isDark ? 0.06 : 0.05);
          }
          return Colors.transparent;
        }),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colors.text.withValues(alpha: 0.04),
        selectedColor: Color.alphaBlend(
          colors.text.withValues(
            alpha: brightness == Brightness.dark ? 0.14 : 0.10,
          ),
          colors.surface,
        ),
        side: BorderSide.none,
        showCheckmark: false,
        checkmarkColor: colors.text,
        labelStyle: typography.labelSm.copyWith(
          color: colors.textMuted,
          fontWeight: FontWeight.w500,
        ),
        secondaryLabelStyle: typography.labelSm.copyWith(
          color: colors.text,
          fontWeight: FontWeight.w500,
        ),
        shape: const StadiumBorder(),
      ),
      tabBarTheme: TabBarThemeData(
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        dividerHeight: 0,
        indicator: BoxDecoration(
          color: Color.alphaBlend(
            colors.text.withValues(alpha: isDark ? 0.12 : 0.09),
            colors.surface,
          ),
          borderRadius: BorderRadius.circular(radii.full),
        ),
        labelColor: colors.text,
        unselectedLabelColor: colors.textMuted,
        labelStyle: typography.labelSm.copyWith(fontWeight: FontWeight.w500),
        unselectedLabelStyle: typography.labelSm.copyWith(
          fontWeight: FontWeight.w500,
        ),
        splashFactory: NoSplash.splashFactory,
        overlayColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.transparent;
          if (states.contains(WidgetState.hovered)) {
            return colors.text.withValues(alpha: isDark ? 0.06 : 0.05);
          }
          return Colors.transparent;
        }),
      ),
      // Plain Material snackbars pick up the floating inverse toast look of
      // showZylvaniToast.
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: legacyColors.bgInverse,
        contentTextStyle: typography.body.copyWith(
          color: legacyColors.fgInverse,
        ),
        actionTextColor: legacyColors.accentFg,
        closeIconColor: legacyColors.fgInverse,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radii.sm),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: colors.border,
        thickness: 1,
        space: 1,
      ),
      extensions: <ThemeExtension<dynamic>>[
        this,
        legacyColors,
        spacing,
        radii,
        typography,
        typography.styles,
        severity,
        status,
        severityTones,
        statusTones,
        envTones,
        chartPalette,
        dataViz,
        elevation,
        motion,
      ],
    );
  }

  @override
  ZylvaniThemeData copyWith({
    Brightness? brightness,
    ZylvaniThemeConfig? config,
    ZylvaniAccentOverride? accentOverride,
    bool clearAccentOverride = false,
    ZylvaniSemanticColors? colors,
    ZylvaniSpacing? spacing,
    ZylvaniRadii? radii,
    ZylvaniTypography? typography,
    ZylvaniMotion? motion,
    ZylvaniElevation? elevation,
    ZylvaniButtonTheme? button,
    ZylvaniCardTheme? card,
    ZylvaniInputTheme? input,
    ZylvaniChipTheme? chip,
    ZylvaniModalTheme? modal,
    ZylvaniDrawerTheme? drawer,
    ZylvaniSheetTheme? sheet,
    ZylvaniTableTheme? table,
    ZylvaniSliverTheme? sliver,
    ZylvaniShellTheme? shell,
  }) {
    var nextConfig = config ?? this.config;
    if (clearAccentOverride) {
      nextConfig = nextConfig.copyWith(clearAccentOverride: true);
    } else if (accentOverride != null) {
      nextConfig = nextConfig.copyWith(accentOverride: accentOverride);
    }
    final nextBrightness = brightness ?? this.brightness;
    final rebuilt =
        (nextConfig != this.config || brightness != null)
        ? _build(
            brightness: nextBrightness,
            config: nextConfig,
            useGoogleFonts: false,
          )
        : null;

    return ZylvaniThemeData(
      brightness: nextBrightness,
      config: nextConfig,
      colors: colors ?? rebuilt?.colors ?? this.colors,
      spacing: spacing ?? rebuilt?.spacing ?? this.spacing,
      radii: radii ?? rebuilt?.radii ?? this.radii,
      typography: typography ?? rebuilt?.typography ?? this.typography,
      motion: motion ?? rebuilt?.motion ?? this.motion,
      elevation: elevation ?? rebuilt?.elevation ?? this.elevation,
      button: button ?? rebuilt?.button ?? this.button,
      card: card ?? rebuilt?.card ?? this.card,
      input: input ?? rebuilt?.input ?? this.input,
      chip: chip ?? rebuilt?.chip ?? this.chip,
      modal: modal ?? rebuilt?.modal ?? this.modal,
      drawer: drawer ?? rebuilt?.drawer ?? this.drawer,
      sheet: sheet ?? rebuilt?.sheet ?? this.sheet,
      table: table ?? rebuilt?.table ?? this.table,
      sliver: sliver ?? rebuilt?.sliver ?? this.sliver,
      shell: shell ?? rebuilt?.shell ?? this.shell,
    );
  }

  @override
  ZylvaniThemeData lerp(ThemeExtension<ZylvaniThemeData>? other, double t) {
    if (other is! ZylvaniThemeData) return this;
    return ZylvaniThemeData(
      brightness: t < 0.5 ? brightness : other.brightness,
      config: t < 0.5 ? config : other.config,
      colors: ZylvaniSemanticColors.lerp(colors, other.colors, t),
      spacing: spacing.lerp(other.spacing, t),
      radii: radii.lerp(other.radii, t),
      typography: typography.lerp(other.typography, t),
      motion: motion.lerp(other.motion, t),
      elevation: elevation.lerp(other.elevation, t),
      button: ZylvaniButtonTheme.lerp(button, other.button, t),
      card: ZylvaniCardTheme.lerp(card, other.card, t),
      input: ZylvaniInputTheme.lerp(input, other.input, t),
      chip: ZylvaniChipTheme.lerp(chip, other.chip, t),
      modal: ZylvaniModalTheme.lerp(modal, other.modal, t),
      drawer: ZylvaniDrawerTheme.lerp(drawer, other.drawer, t),
      sheet: ZylvaniSheetTheme.lerp(sheet, other.sheet, t),
      table: ZylvaniTableTheme.lerp(table, other.table, t),
      sliver: ZylvaniSliverTheme.lerp(sliver, other.sliver, t),
      shell: ZylvaniShellTheme.lerp(shell, other.shell, t),
    );
  }
}
