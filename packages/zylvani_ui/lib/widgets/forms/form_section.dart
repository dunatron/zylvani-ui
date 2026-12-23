import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/tokens/breakpoints.dart';
import '../../theme/tokens/measure.dart';

/// Form page section: title, one-line description, divider, readable fields.
///
/// Fields are capped at [readableMax] from 600 up; below
/// [ZylvaniBreakpoints.navigationPhoneMax] they stretch full width.
class FormSection extends StatelessWidget {
  const FormSection({
    super.key,
    required this.title,
    required this.child,
    this.description,
  });

  /// Readable fields column (mocks 27 / 28 / 35 / 16).
  static const double readableMax = 640;

  final String title;

  /// One-line muted summary under the title.
  final String? description;

  /// Fields column; wrapped in a [ConstrainedBox] at [readableMax].
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final typography = context.zylvaniTypography;
    final phone =
        MediaQuery.sizeOf(context).width < ZylvaniBreakpoints.navigationPhoneMax;

    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: typography.title),
        if (description != null) ...[
          const SizedBox(height: ZylvaniSpace.xxs),
          Text(
            description!,
            style: typography.labelSm.copyWith(color: colors.fgMuted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ],
    );

    final fields = Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: phone ? double.infinity : readableMax,
        ),
        child: child,
      ),
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: ZylvaniSpace.lg),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: colors.borderSubtle),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          const SizedBox(height: ZylvaniSpace.md),
          fields,
        ],
      ),
    );
  }
}
