import 'package:flutter/material.dart';

import '../../foundation/ui_severity.dart';
import '../tokens/severity_colors.dart';

@immutable
class SeverityTheme extends ThemeExtension<SeverityTheme> {
  const SeverityTheme({
    required this.trace,
    required this.debug,
    required this.info,
    required this.warning,
    required this.error,
    required this.fatal,
  });

  final SeverityColorSet trace;
  final SeverityColorSet debug;
  final SeverityColorSet info;
  final SeverityColorSet warning;
  final SeverityColorSet error;
  final SeverityColorSet fatal;

  /// Colour for a dot, bar or chart series on the page background.
  /// Fatal's `fg` is white text for its solid badge, so marks use the
  /// magenta fill instead (QA L8: the Fatal legend dot vanished in light).
  Color markOf(UiSeverity severity) =>
      severity == UiSeverity.fatal ? fatal.bg : of(severity).fg;

  /// [markOf] by level name ('fatal', 'error', …). Unknown names fall back
  /// to debug.
  Color markFor(String level) => markOf(
    UiSeverity.values.firstWhere(
      (s) => s.name == level,
      orElse: () => UiSeverity.debug,
    ),
  );

  SeverityColorSet of(UiSeverity severity) => switch (severity) {
    UiSeverity.trace => trace,
    UiSeverity.debug => debug,
    UiSeverity.info => info,
    UiSeverity.warning => warning,
    UiSeverity.error => error,
    UiSeverity.fatal => fatal,
  };

  static const SeverityTheme dark = SeverityTheme(
    trace: ZylvaniSeverityColorTokens.darkTrace,
    debug: ZylvaniSeverityColorTokens.darkDebug,
    info: ZylvaniSeverityColorTokens.darkInfo,
    warning: ZylvaniSeverityColorTokens.darkWarning,
    error: ZylvaniSeverityColorTokens.darkError,
    fatal: ZylvaniSeverityColorTokens.darkFatal,
  );

  static const SeverityTheme light = SeverityTheme(
    trace: ZylvaniSeverityColorTokens.lightTrace,
    debug: ZylvaniSeverityColorTokens.lightDebug,
    info: ZylvaniSeverityColorTokens.lightInfo,
    warning: ZylvaniSeverityColorTokens.lightWarning,
    error: ZylvaniSeverityColorTokens.lightError,
    fatal: ZylvaniSeverityColorTokens.lightFatal,
  );

  @override
  SeverityTheme copyWith({
    SeverityColorSet? trace,
    SeverityColorSet? debug,
    SeverityColorSet? info,
    SeverityColorSet? warning,
    SeverityColorSet? error,
    SeverityColorSet? fatal,
  }) {
    return SeverityTheme(
      trace: trace ?? this.trace,
      debug: debug ?? this.debug,
      info: info ?? this.info,
      warning: warning ?? this.warning,
      error: error ?? this.error,
      fatal: fatal ?? this.fatal,
    );
  }

  @override
  SeverityTheme lerp(ThemeExtension<SeverityTheme>? other, double t) {
    if (other is! SeverityTheme) return this;
    return SeverityTheme(
      trace: SeverityColorSet.lerp(trace, other.trace, t),
      debug: SeverityColorSet.lerp(debug, other.debug, t),
      info: SeverityColorSet.lerp(info, other.info, t),
      warning: SeverityColorSet.lerp(warning, other.warning, t),
      error: SeverityColorSet.lerp(error, other.error, t),
      fatal: SeverityColorSet.lerp(fatal, other.fatal, t),
    );
  }
}

extension SeverityThemeX on BuildContext {
  SeverityTheme get severityTheme =>
      Theme.of(this).extension<SeverityTheme>() ?? SeverityTheme.dark;
}
