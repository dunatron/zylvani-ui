import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/tokens/motion.dart';
import '../feedback/app_help_content.dart';
import '../feedback/app_help_tip.dart';
import 'zylvani_layout.dart';
import 'v_gap.dart';

/// Labeled content block with optional trailing action.
///
/// Default padding is vertical-only so page gutters are not stacked.
/// Pass an explicit [padding] when the section needs its own card inset.
class Section extends StatelessWidget {
  const Section({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.help,
    this.helpContent,
    this.trailing,
    this.padding,
    this.collapsible = false,
    this.initiallyExpanded = false,
  });

  final String title;
  final String? subtitle;
  final String? help;
  final AppHelpContent? helpContent;
  final Widget child;
  final Widget? trailing;
  final EdgeInsetsGeometry? padding;

  /// When true, [child] stays hidden until the header is tapped. [subtitle]
  /// remains visible so a closed section can show a one-line summary.
  final bool collapsible;

  /// Used only when [collapsible] is true.
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    if (!collapsible) {
      return _SectionBody(
        title: title,
        subtitle: subtitle,
        help: help,
        helpContent: helpContent,
        trailing: trailing,
        padding: padding,
        open: true,
        child: child,
      );
    }
    return _CollapsibleSection(
      title: title,
      subtitle: subtitle,
      help: help,
      helpContent: helpContent,
      trailing: trailing,
      padding: padding,
      initiallyExpanded: initiallyExpanded,
      child: child,
    );
  }
}

class _CollapsibleSection extends StatefulWidget {
  const _CollapsibleSection({
    required this.title,
    required this.child,
    this.subtitle,
    this.help,
    this.helpContent,
    this.trailing,
    this.padding,
    required this.initiallyExpanded,
  });

  final String title;
  final String? subtitle;
  final String? help;
  final AppHelpContent? helpContent;
  final Widget child;
  final Widget? trailing;
  final EdgeInsetsGeometry? padding;
  final bool initiallyExpanded;

  @override
  State<_CollapsibleSection> createState() => _CollapsibleSectionState();
}

class _CollapsibleSectionState extends State<_CollapsibleSection> {
  late bool _open = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    return _SectionBody(
      title: widget.title,
      subtitle: widget.subtitle,
      help: widget.help,
      helpContent: widget.helpContent,
      trailing: widget.trailing,
      padding: widget.padding,
      open: _open,
      onToggle: () => setState(() => _open = !_open),
      child: widget.child,
    );
  }
}

class _SectionBody extends StatelessWidget {
  const _SectionBody({
    required this.title,
    required this.child,
    required this.open,
    this.subtitle,
    this.help,
    this.helpContent,
    this.trailing,
    this.padding,
    this.onToggle,
  });

  final String title;
  final String? subtitle;
  final String? help;
  final AppHelpContent? helpContent;
  final Widget child;
  final Widget? trailing;
  final EdgeInsetsGeometry? padding;
  final bool open;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final typography = context.zylvaniTypography;
    final spacing = context.zylvaniSpacing;
    final colors = context.zylvaniColors;
    final vPad = context.zylvaniLayout.preferPhoneLayout
        ? spacing.s3
        : spacing.s4;

    final header = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Flexible(
                    child: Text(
                      title,
                      style: typography.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (AppHelpContent.resolve(
                        help: help,
                        helpContent: helpContent,
                      )
                      case final tip?)
                    AppHelpTip.fromContent(tip),
                ],
              ),
              if (subtitle != null) ...[
                const VGap(4),
                Text(
                  subtitle!,
                  style: typography.labelSm.copyWith(color: colors.fgMuted),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          SizedBox(width: spacing.s3),
          trailing!,
        ],
        if (onToggle != null) ...[
          SizedBox(width: spacing.s2),
          AnimatedRotation(
            turns: open ? 0.5 : 0,
            duration: ZylvaniMotionTokens.normal,
            curve: ZylvaniMotionTokens.easeOut,
            child: Icon(
              AppIcons.expandMore,
              size: 20,
              color: colors.fgMuted,
            ),
          ),
        ],
      ],
    );

    return Padding(
      padding: padding ?? EdgeInsets.symmetric(vertical: vPad),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (onToggle == null)
            header
          else
            Semantics(
              button: true,
              expanded: open,
              child: InkWell(onTap: onToggle, child: header),
            ),
          AnimatedSize(
            duration: ZylvaniMotionTokens.normal,
            curve: ZylvaniMotionTokens.easeOut,
            alignment: Alignment.topCenter,
            child: open
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      VGap.md(),
                      child,
                    ],
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}
