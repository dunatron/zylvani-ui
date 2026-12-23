import 'package:flutter/material.dart';

import '../../theme/zylvani_tokens.dart';
import 'app_badge.dart';

/// Environment value in mono, with the tone glyph for that environment.
class EnvironmentBadge extends StatelessWidget {
  const EnvironmentBadge(
    this.value, {
    super.key,
    this.quiet = false,
  });

  final String value;
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    final tone = context.environmentTones.forEnvironment(value);
    return AppBadge(
      label: value,
      tone: tone,
      mono: true,
      quiet: quiet,
      semanticsKind: 'Environment',
    );
  }
}
