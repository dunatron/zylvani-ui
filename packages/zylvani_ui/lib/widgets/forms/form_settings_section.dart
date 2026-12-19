import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/tokens/breakpoints.dart';
import '../../theme/tokens/measure.dart';
import 'form_section.dart';

/// Settings page section: title and help left, fields right (mock `.fsec`).
///
/// Stacks below [ZylvaniBreakpoints.splitMin]. The fields column respects
/// [FormSection.readableMax].
class FormSettingsSection extends StatelessWidget {
  const FormSettingsSection({
    super.key,
    required this.title,
    required this.child,
    this.description,
  });

  final String title;
  final String? description;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final typography = context.zylvaniTypography;
    final stack =
        MediaQuery.sizeOf(context).width < ZylvaniBreakpoints.splitMin;

    final lead = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: typography.title),
        if (description != null) ...[
          const SizedBox(height: ZylvaniSpace.xxs),
          Text(
            description!,
            style: typography.labelSm.copyWith(color: colors.fgMuted),
          ),
        ],
      ],
    );

    final fields = Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: FormSection.readableMax),
        child: child,
      ),
    );

    final sectionBody = stack
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              lead,
              const SizedBox(height: ZylvaniSpace.md),
              fields,
            ],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: ZylvaniFormMetrics.settingsLeadColumn,
                child: lead,
              ),
              const SizedBox(width: ZylvaniSpace.lg),
              Expanded(child: fields),
            ],
          );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: ZylvaniSpace.lg),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: colors.borderSubtle),
        ),
      ),
      child: sectionBody,
    );
  }
}
