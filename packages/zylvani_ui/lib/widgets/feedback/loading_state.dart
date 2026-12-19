import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../layout/v_gap.dart';
import '../typography/app_text.dart';

class LoadingState extends StatelessWidget {
  const LoadingState({super.key, this.message, this.semanticsIdentifier});

  final String? message;

  /// Container id flows wait on, e.g. `issues-loading`.
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    return Semantics(
      container: true,
      role: SemanticsRole.loadingSpinner,
      identifier: semanticsIdentifier,
      label: message ?? 'Loading',
      child: ExcludeSemantics(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: colors.accent,
                ),
              ),
              if (message != null) ...[
                VGap.md(),
                AppText.labelSm(message!, color: colors.fgMuted),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
