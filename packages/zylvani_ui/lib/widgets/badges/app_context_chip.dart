import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/app_icons.dart';
import '../../foundation/zylvani_layout_size.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/zylvani_tokens.dart';
import '../../theme/tokens/measure.dart';
import '../buttons/app_button.dart';
import '../buttons/app_button_variant.dart';
import '../buttons/app_icon_button.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../layout/zylvani_layout.dart';
import 'app_badge.dart';

/// Generic AI / context attachment chip chrome (issue, event, trace, …).
enum AppContextChipState { ready, loading, failed, full }

class AppContextChip extends StatelessWidget {
  const AppContextChip({
    super.key,
    required this.leading,
    required this.primaryLabel,
    required this.semanticsLabel,
    required this.onRemove,
    this.secondaryTitle,
    this.metaText,
    this.caption,
    this.state = AppContextChipState.ready,
    this.stale = false,
    this.live = false,
    this.compact = false,
    this.onOpen,
    this.onRetry,
    this.errorText,
    this.removeSemanticsLabel,

    /// Stable walk locator on web (`flt-semantics-identifier`), e.g.
    /// `ai-context-chip`.
    this.semanticsIdentifier,
  });

  final IconData leading;
  final String primaryLabel;
  final String? secondaryTitle;
  final String? metaText;
  final String? caption;
  final AppContextChipState state;
  final bool stale;
  final bool live;
  final bool compact;
  final VoidCallback? onOpen;
  final VoidCallback onRemove;
  final VoidCallback? onRetry;
  final String semanticsLabel;
  final String? errorText;
  final String? removeSemanticsLabel;

  /// Playwright / accessibility walk id (kebab-case), e.g. `ai-context-chip`.
  final String? semanticsIdentifier;

  static const double _iconSize = AppBadge.glyphSizeLarge;
  static const double _staleOpacity = 0.72;

  @override
  Widget build(BuildContext context) {
    // No root LayoutBuilder: Alchemist golden groups and sliver fill
    // remaining query max intrinsic height, which LayoutBuilder cannot
    // provide (see EmptyState).
    return _buildChip(context, null);
  }

  Widget _buildChip(BuildContext context, double? maxWidth) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;
    final layout = context.zylvaniWindowLayout;
    final failed = state == AppContextChipState.failed;
    final full = state == AppContextChipState.full;
    final loading = state == AppContextChipState.loading;
    final bounded = maxWidth != null;
    final rowSize = bounded ? MainAxisSize.max : MainAxisSize.min;
    final minHeight = compact
        ? layout.controlHeight(ZylvaniControlSize.md)
        : layout.controlHeight(ZylvaniControlSize.sm);
    final removeLabel = removeSemanticsLabel ?? 'Remove $primaryLabel';

    final Widget? retryAction = failed && onRetry != null
        ? AppButton(
            label: 'Retry',
            variant: AppButtonVariant.ghost,
            size: AppButtonSize.sm,
            onPressed: onRetry,
            semanticsIdentifier: semanticsIdentifier != null
                ? '$semanticsIdentifier-retry'
                : null,
          )
        : null;

    final Widget body;
    if (full) {
      body = Text(
        primaryLabel,
        style: typography.caption.copyWith(color: colors.fgMuted),
        overflow: TextOverflow.ellipsis,
        maxLines: 2,
      );
    } else if (failed) {
      body = Row(
        mainAxisSize: rowSize,
        children: [
          Icon(
            AppIcons.warningAmberOutlined,
            size: _iconSize,
            color: colors.dangerFg,
          ),
          SizedBox(width: spacing.s2),
          Flexible(
            child: Text(
              errorText ?? "Couldn't attach $primaryLabel",
              style: typography.label.copyWith(color: colors.dangerFg),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      );
    } else if (loading) {
      body = Row(
        mainAxisSize: rowSize,
        children: [
          Icon(leading, size: _iconSize, color: colors.fgMuted),
          SizedBox(width: spacing.s2),
          Flexible(
            child: Text(
              primaryLabel,
              style: typography.label.copyWith(color: colors.fgMuted),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      );
    } else {
      body = Row(
        mainAxisSize: rowSize,
        children: [
          Icon(leading, size: _iconSize, color: colors.fgMuted),
          SizedBox(width: spacing.s2),
          Flexible(
            child: Text(
              primaryLabel,
              style: typography.monoSm.copyWith(color: colors.fg),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
          if (!compact &&
              secondaryTitle != null &&
              secondaryTitle!.isNotEmpty) ...[
            SizedBox(width: spacing.s2),
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: ZylvaniMeasure.geoChipLabelMax,
                ),
                child: Text(
                  secondaryTitle!,
                  style: typography.label.copyWith(color: colors.fgMuted),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
            ),
          ],
          if (!compact && metaText != null && metaText!.isNotEmpty) ...[
            SizedBox(width: spacing.s2),
            Flexible(
              child: Text(
                metaText!,
                style: typography.caption.copyWith(color: colors.fgSubtle),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
          ],
          if (caption != null && caption!.isNotEmpty) ...[
            SizedBox(width: spacing.s2),
            Flexible(
              child: Text(
                caption!,
                style: typography.caption.copyWith(
                  color: stale ? colors.fgSubtle : colors.accentFg,
                  fontWeight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
          ],
        ],
      );
    }

    Widget chip = Opacity(
      opacity: stale ? _staleOpacity : 1,
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.delete): onRemove,
          const SingleActivator(LogicalKeyboardKey.backspace): onRemove,
        },
        child: Focus(
          child: Builder(
            builder: (focusContext) {
              final tappable = Semantics(
                container: true,
                button: onOpen != null,
                label: semanticsLabel,
                identifier: semanticsIdentifier,
                excludeSemantics: true,
                // The exclusion drops the child InkWell actions; keep tap on the node.
                onTap: onOpen,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      Focus.of(focusContext).requestFocus();
                      onOpen?.call();
                    },
                    borderRadius: radii.xsAll,
                    hoverColor: context.zylvaniHoverEnabled
                        ? null
                        : Colors.transparent,
                    focusColor: Colors.transparent,
                    child: body,
                  ),
                ),
              );
              return DecoratedBox(
                decoration: BoxDecoration(
                  color: failed
                      ? colors.dangerSoft
                      : full
                      ? Colors.transparent
                      : colors.bgMuted,
                  borderRadius: radii.xsAll,
                  border: Border.all(
                    color: failed ? colors.dangerBorder : colors.border,
                  ),
                ),
                child: DecoratedBox(
                  decoration: live
                      ? BoxDecoration(
                          border: Border(
                            left: BorderSide(
                              color: colors.accent,
                              width: ZylvaniStates.focusRingWidth,
                            ),
                          ),
                        )
                      : const BoxDecoration(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: minHeight),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        spacing.s2,
                        spacing.s1,
                        spacing.s0_5,
                        spacing.s1,
                      ),
                      child: Row(
                        mainAxisSize: rowSize,
                        children: [
                          Flexible(
                            child: KeyboardFocusRing(
                              radius: radii.xsAll,
                              child: tappable,
                            ),
                          ),
                          if (retryAction != null) ...[
                            SizedBox(width: spacing.s1),
                            retryAction,
                          ],
                          if (!full)
                            AppIconButton(
                              icon: AppIcons.close,
                              tooltip: removeLabel,
                              semanticsLabel: removeLabel,
                              semanticsIdentifier: semanticsIdentifier != null
                                  ? '$semanticsIdentifier-remove'
                                  : null,
                              onPressed: onRemove,
                              size: compact ? 16 : _iconSize,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );

    if (maxWidth != null) {
      chip = SizedBox(width: maxWidth, child: chip);
    }

    return chip;
  }
}
