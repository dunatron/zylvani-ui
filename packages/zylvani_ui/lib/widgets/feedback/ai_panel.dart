import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../branding/ai_mark.dart';

/// Investigation chrome. A soft AI wash, a gradient mark, and a labelled title.
///
/// AI output stays inside [body]. The panel does not invent a conclusion.
class AiPanel extends StatelessWidget {
  const AiPanel({
    super.key,
    required this.title,
    required this.body,
    this.badge,
    this.actions = const [],
    this.onCopy,
    this.onClose,
    this.footer,
    this.expandBody = false,
  });

  final String title;
  final Widget body;
  final Widget? badge;
  final List<Widget> actions;
  final VoidCallback? onCopy;
  final VoidCallback? onClose;
  final Widget? footer;

  /// Fill the parent. Used when the panel is the AI drawer.
  final bool expandBody;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final radius = expandBody ? BorderRadius.zero : radii.lgAll;

    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _AiPanelHeader(
          title: title,
          badge: badge,
          actions: actions,
          onCopy: onCopy,
          onClose: onClose,
        ),
        if (expandBody) Expanded(child: body) else body,
        ?footer,
      ],
    );

    return Material(
      color: colors.bgSurface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: colors.aiBorder),
      ),
      child: Stack(
        fit: expandBody ? StackFit.expand : StackFit.loose,
        children: [
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 140,
            child: _AiWash(),
          ),
          column,
        ],
      ),
    );
  }
}

class _AiWash extends StatelessWidget {
  const _AiWash();

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [colors.aiSoft, colors.bgSurface],
        ),
      ),
    );
  }
}

class _AiPanelHeader extends StatelessWidget {
  const _AiPanelHeader({
    required this.title,
    this.badge,
    this.actions = const [],
    this.onCopy,
    this.onClose,
  });

  final String title;
  final Widget? badge;
  final List<Widget> actions;
  final VoidCallback? onCopy;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.borderSubtle)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(14, spacing.s3, spacing.s2, spacing.s3),
        child: Row(
          children: [
            const _AiMarkBadge(),
            SizedBox(width: spacing.s2),
            Flexible(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.zylvaniTypography.label.copyWith(
                  color: colors.fg,
                ),
              ),
            ),
            if (badge != null) ...[
              const SizedBox(width: 4),
              badge!,
            ],
            const Spacer(),
            ...actions,
            if (onCopy != null)
              _AiHeaderButton(
                icon: AppIcons.copyOutlined,
                tooltip: 'Copy',
                onPressed: onCopy!,
              ),
            if (onClose != null)
              _AiHeaderButton(
                icon: AppIcons.close,
                tooltip: 'Close',
                onPressed: onClose!,
              ),
          ],
        ),
      ),
    );
  }
}

class _AiHeaderButton extends StatelessWidget {
  const _AiHeaderButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    return Tooltip(
      message: tooltip,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onPressed,
          borderRadius: context.zylvaniRadii.smAll,
          child: SizedBox(
            width: 24,
            height: 24,
            child: Icon(icon, size: 14, color: colors.fgSubtle),
          ),
        ),
      ),
    );
  }
}

class _AiMarkBadge extends StatelessWidget {
  const _AiMarkBadge();

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.aiGradientStart, colors.aiGradientEnd],
        ),
      ),
      child: SizedBox(
        width: 22,
        height: 22,
        child: Center(
          child: AiMark(size: 13, color: colors.fgOnAccent),
        ),
      ),
    );
  }
}

/// Monospace token inside an AI sentence.
class AiInlineCode extends StatelessWidget {
  const AiInlineCode(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: colors.bgMuted,
        borderRadius: context.zylvaniRadii.xsAll,
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Text(
        text,
        style: context.zylvaniTypography.monoSm.copyWith(
          color: colors.fg,
          fontSize: 12,
        ),
      ),
    );
  }
}
