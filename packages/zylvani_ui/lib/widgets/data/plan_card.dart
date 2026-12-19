import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/tokens/severity_colors.dart';
import '../badges/app_badge.dart';
import '../buttons/app_button.dart';
import '../buttons/app_button_variant.dart';
import '../layout/v_gap.dart';
import '../typography/app_text.dart';

/// Presentational plan comparison card.
///
/// Set [pinCta] only when a parent gives this card a bounded height, such as
/// [PlanCardGrid] on a multi-column row. The footer button then sits on the
/// bottom edge. Do not measure that with [LayoutBuilder]: it reports no
/// intrinsic height and collapses the row.
class PlanCard extends StatelessWidget {
  const PlanCard({
    super.key,
    required this.name,
    required this.price,
    required this.features,
    this.priceNote,
    this.priceSubnote,
    this.description,
    this.meteringNote,
    this.isCurrent = false,
    this.highlighted = false,
    this.ctaLabel,
    this.onCta,
    this.ctaVariant = AppButtonVariant.secondary,
    this.ctaBusy = false,
    this.pinCta = false,
  });

  final String name;
  final String price;
  final String? priceNote;
  final String? priceSubnote;
  final String? description;
  final String? meteringNote;
  final List<String> features;
  final bool isCurrent;
  final bool highlighted;
  final String? ctaLabel;
  final VoidCallback? onCta;
  final AppButtonVariant ctaVariant;
  final bool ctaBusy;
  final bool pinCta;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;
    final borderColor = highlighted || isCurrent
        ? colors.accent
        : colors.border;

    return Container(
      clipBehavior: Clip.antiAlias,
      padding: EdgeInsets.all(spacing.s4),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: radii.mdAll,
        border: Border.all(
          color: borderColor,
          width: highlighted || isCurrent ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: AppText.title(name),
              ),
              if (isCurrent) const AppBadge(label: 'Current'),
              if (!isCurrent && highlighted)
                AppBadge(
                  label: 'Recommended',

                  colors: SeverityColorSet(
                    bg: colors.accentSoft,
                    fg: colors.accent,
                    border: colors.accent.withValues(alpha: 0.35),
                  ),
                ),
            ],
          ),
          VGap.sm(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(price, style: typography.heading),
              if (priceNote != null) ...[
                SizedBox(width: spacing.s2),
                Flexible(
                  child: AppText.labelSm(priceNote!, color: colors.fgMuted),
                ),
              ],
            ],
          ),
          if (priceSubnote != null) ...[
            SizedBox(height: spacing.s1),
            AppText.labelSm(priceSubnote!, color: colors.fgMuted),
          ],
          if (description != null) ...[
            VGap.sm(),
            AppText.body(description!, color: colors.fgMuted),
          ],
          if (meteringNote != null) ...[
            SizedBox(height: spacing.s2),
            AppText.labelSm(meteringNote!, color: colors.fgMuted),
          ],
          VGap.md(),
          for (final feature in features)
            Padding(
              padding: EdgeInsets.only(bottom: spacing.s2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    AppIcons.check,
                    size: 16,
                    color: colors.accent,
                  ),
                  SizedBox(width: spacing.s2),
                  Expanded(
                    child: AppText.body(feature),
                  ),
                ],
              ),
            ),
          if (ctaLabel != null) ...[
            if (pinCta) const Spacer() else VGap.md(),
            AppButton(
              label: ctaLabel!,
              semanticsIdentifier: ctaLabel,
              onPressed: onCta,
              variant: ctaVariant,
              expanded: true,
              loading: ctaBusy,
            ),
          ] else if (pinCta)
            const Spacer(),
        ],
      ),
    );
  }
}
