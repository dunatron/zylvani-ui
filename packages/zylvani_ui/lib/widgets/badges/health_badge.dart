import 'package:flutter/material.dart';

import '../../foundation/ui_health_status.dart';
import '../../theme/zylvani_tokens.dart';
import 'app_badge.dart';

class HealthBadge extends StatelessWidget {
  const HealthBadge(
    this.status, {
    super.key,
    this.label,
  });

  final UiHealthStatus status;

  /// Overrides the default status word. Monitor rows use this for
  /// Missed, Timed out, and Ok while keeping the status color.
  final String? label;

  @override
  Widget build(BuildContext context) {
    return AppBadge(
      label: label ?? status.label,
      tone: context.tStatus.byName(status.name),
      pulse: status == UiHealthStatus.down,
    );
  }
}
