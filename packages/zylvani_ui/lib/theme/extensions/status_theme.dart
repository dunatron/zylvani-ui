import 'package:flutter/material.dart';

import '../../foundation/ui_health_status.dart';
import '../tokens/severity_colors.dart';
import '../tokens/status_colors.dart';

@immutable
class StatusTheme extends ThemeExtension<StatusTheme> {
  const StatusTheme({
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

  final SeverityColorSet open;
  final SeverityColorSet regressed;
  final SeverityColorSet resolved;
  final SeverityColorSet ignored;
  final SeverityColorSet healthy;
  final SeverityColorSet degraded;
  final SeverityColorSet down;
  final SeverityColorSet unknown;
  final SeverityColorSet processing;

  SeverityColorSet forHealth(UiHealthStatus status) => switch (status) {
    UiHealthStatus.healthy => healthy,
    UiHealthStatus.degraded => degraded,
    UiHealthStatus.down => down,
    UiHealthStatus.unknown => unknown,
    UiHealthStatus.processing => processing,
  };

  static const StatusTheme dark = StatusTheme(
    open: ZylvaniStatusColorTokens.darkOpen,
    regressed: ZylvaniStatusColorTokens.darkRegressed,
    resolved: ZylvaniStatusColorTokens.darkResolved,
    ignored: ZylvaniStatusColorTokens.darkIgnored,
    healthy: ZylvaniStatusColorTokens.darkHealthy,
    degraded: ZylvaniStatusColorTokens.darkDegraded,
    down: ZylvaniStatusColorTokens.darkDown,
    unknown: ZylvaniStatusColorTokens.darkUnknown,
    processing: ZylvaniStatusColorTokens.darkProcessing,
  );

  static const StatusTheme light = StatusTheme(
    open: ZylvaniStatusColorTokens.lightOpen,
    regressed: ZylvaniStatusColorTokens.lightRegressed,
    resolved: ZylvaniStatusColorTokens.lightResolved,
    ignored: ZylvaniStatusColorTokens.lightIgnored,
    healthy: ZylvaniStatusColorTokens.lightHealthy,
    degraded: ZylvaniStatusColorTokens.lightDegraded,
    down: ZylvaniStatusColorTokens.lightDown,
    unknown: ZylvaniStatusColorTokens.lightUnknown,
    processing: ZylvaniStatusColorTokens.lightProcessing,
  );

  @override
  StatusTheme copyWith({
    SeverityColorSet? open,
    SeverityColorSet? regressed,
    SeverityColorSet? resolved,
    SeverityColorSet? ignored,
    SeverityColorSet? healthy,
    SeverityColorSet? degraded,
    SeverityColorSet? down,
    SeverityColorSet? unknown,
    SeverityColorSet? processing,
  }) {
    return StatusTheme(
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
  }

  @override
  StatusTheme lerp(ThemeExtension<StatusTheme>? other, double t) {
    if (other is! StatusTheme) return this;
    return StatusTheme(
      open: SeverityColorSet.lerp(open, other.open, t),
      regressed: SeverityColorSet.lerp(regressed, other.regressed, t),
      resolved: SeverityColorSet.lerp(resolved, other.resolved, t),
      ignored: SeverityColorSet.lerp(ignored, other.ignored, t),
      healthy: SeverityColorSet.lerp(healthy, other.healthy, t),
      degraded: SeverityColorSet.lerp(degraded, other.degraded, t),
      down: SeverityColorSet.lerp(down, other.down, t),
      unknown: SeverityColorSet.lerp(unknown, other.unknown, t),
      processing: SeverityColorSet.lerp(processing, other.processing, t),
    );
  }
}

extension StatusThemeX on BuildContext {
  StatusTheme get statusTheme =>
      Theme.of(this).extension<StatusTheme>() ?? StatusTheme.dark;
}
