import 'package:flutter/material.dart';

import '../../theme/zylvani_tokens.dart';
import 'app_badge.dart';

/// Live, paused, or off. The live state pulses its dot.
enum LivePillKind { live, paused, off }

class LivePill extends StatelessWidget {
  const LivePill(
    this.kind, {
    super.key,
  });

  final LivePillKind kind;

  @override
  Widget build(BuildContext context) {
    final status = context.tStatus;
    final (label, tone, pulse) = switch (kind) {
      LivePillKind.live => ('Live', status.healthy, true),
      LivePillKind.paused => ('Paused', status.unknown, false),
      LivePillKind.off => (
        'Off',
        ZylvaniTone(
          bg: context.zylvaniColors.bgMuted,
          fg: context.zylvaniColors.fgMuted,
          border: context.zylvaniColors.border,
        ),
        false,
      ),
    };
    return AppBadge(label: label, tone: tone, pulse: pulse);
  }
}
