import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/tokens/measure.dart';
import '../branding/ai_mark.dart';
import '../branding/zylvani_logo.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../layout/zylvani_layout.dart';
import 'shell_a11y.dart';
import '../overlays/app_tooltip.dart';

/// Phone top chrome (< 600): lead control, page title, search and Ask.
///
/// Height is always [ZylvaniMeasure.topBar] (48). Phone-only; leave the
/// live shell's compact top bar at 56 until M3.1.
class ShellPhoneTopBar extends StatelessWidget {
  const ShellPhoneTopBar({
    super.key,
    required this.title,
    this.onBack,
    this.onHome,
    this.brandMark,
    this.brandLabel,
    this.onSearchTap,
    this.onAskTap,
    this.askLabel,
    this.askIcon,
    this.forcedStates,
    this.forcedStatesTarget,
    this.leadSemanticsIdentifier,
    this.searchSemanticsIdentifier,
    this.askSemanticsIdentifier,
  });

  /// Page title (`title` 15/600). Replaces the in-page H1 on phone.
  final String title;

  /// When set, shows a back chevron instead of the brand mark.
  final VoidCallback? onBack;

  /// Opens home from the brand mark when [onBack] is null.
  final VoidCallback? onHome;

  /// Optional custom brand mark shown when [onBack] is null.
  /// Defaults to [ZylvaniMark] when omitted.
  final Widget? brandMark;

  /// Optional tooltip and semantics label for the brand mark.
  /// Defaults to `'Zylvani'` when omitted.
  final String? brandLabel;

  /// Opens search / jump.
  final VoidCallback? onSearchTap;

  /// Opens the AI assistant.
  final VoidCallback? onAskTap;

  /// Optional tooltip and semantics label for the assistant button.
  /// Defaults to `'Ask Zylvani'` when omitted.
  final String? askLabel;

  /// Optional icon widget for the assistant button.
  /// Defaults to [AiMark] when omitted.
  final Widget? askIcon;

  /// Catalogue-only states (hover, focused, disabled, pressed).
  final Set<WidgetState>? forcedStates;

  /// Which control receives [forcedStates]: `lead`, `search`, or `ask`.
  /// Defaults to `search`.
  final String? forcedStatesTarget;

  final String? leadSemanticsIdentifier;
  final String? searchSemanticsIdentifier;
  final String? askSemanticsIdentifier;

  static const height = ZylvaniMeasure.topBar;

  static const markSize = 22.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;
    final target = forcedStatesTarget ?? 'search';
    final leadId =
        leadSemanticsIdentifier ?? shellPhoneTopBarLeadSemanticsIdentifier;
    final searchId =
        searchSemanticsIdentifier ?? shellPhoneTopBarSearchSemanticsIdentifier;
    final askId =
        askSemanticsIdentifier ?? shellPhoneTopBarAskSemanticsIdentifier;

    return Container(
      height: height,
      decoration: BoxDecoration(
        color: colors.bgCanvas,
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      padding: EdgeInsets.only(left: spacing.s3, right: spacing.s2),
      child: Row(
        children: [
          _LeadControl(
            key: const ValueKey('shell-phone-top-bar-lead'),
            onBack: onBack,
            onHome: onHome,
            brandMark: brandMark,
            brandLabel: brandLabel,
            forcedStates: target == 'lead' ? forcedStates : null,
            semanticsIdentifier: leadId,
          ),
          SizedBox(width: spacing.s2),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: typography.title.copyWith(color: colors.fg),
            ),
          ),
          if (onSearchTap != null)
            _IconHit(
              key: const ValueKey('shell-phone-top-bar-search'),
              tooltip: 'Search',
              onPressed: onSearchTap,
              forcedStates: target == 'search' ? forcedStates : null,
              semanticsIdentifier: searchId,
              child: Icon(
                AppIcons.search,
                size: 20,
                color: colors.fgMuted,
              ),
            ),
          if (onAskTap != null)
            _IconHit(
              key: const ValueKey('shell-phone-top-bar-ask'),
              tooltip: askLabel ?? 'Ask Zylvani',
              onPressed: onAskTap,
              forcedStates: target == 'ask' ? forcedStates : null,
              semanticsIdentifier: askId,
              child: askIcon ?? AiMark(size: 20, color: colors.ai),
            ),
        ],
      ),
    );
  }
}

class _LeadControl extends StatelessWidget {
  const _LeadControl({
    super.key,
    this.onBack,
    this.onHome,
    this.brandMark,
    this.brandLabel,
    this.forcedStates,
    this.semanticsIdentifier,
  });

  final VoidCallback? onBack;
  final VoidCallback? onHome;
  final Widget? brandMark;
  final String? brandLabel;
  final Set<WidgetState>? forcedStates;
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final back = onBack;
    if (back != null) {
      // 44×44 chevron-left; no `!` on nullable inputs.
      return _IconHit(
        tooltip: 'Back',
        onPressed: back,
        forcedStates: forcedStates,
        semanticsIdentifier: semanticsIdentifier,
        child: Icon(AppIcons.chevronLeft, size: 24, color: colors.fg),
      );
    }

    final home = onHome;
    final label = brandLabel ?? 'Zylvani';
    final mark = brandMark != null
        ? KeyedSubtree(
            key: const ValueKey('shell-phone-top-bar-mark'),
            child: brandMark!,
          )
        : ZylvaniMark(
            key: const ValueKey('shell-phone-top-bar-mark'),
            size: ShellPhoneTopBar.markSize,
            strokeColor: colors.fg,
          );
    if (home == null) {
      return Semantics(
        label: label,
        image: true,
        child: SizedBox(
          width: ZylvaniMeasure.hitTarget,
          height: ZylvaniMeasure.hitTarget,
          child: Center(child: mark),
        ),
      );
    }
    return _IconHit(
      tooltip: label,
      onPressed: home,
      forcedStates: forcedStates,
      semanticsIdentifier: semanticsIdentifier,
      child: mark,
    );
  }
}

class _IconHit extends StatelessWidget {
  const _IconHit({
    super.key,
    required this.tooltip,
    required this.onPressed,
    required this.child,
    this.forcedStates,
    this.semanticsIdentifier,
  });

  final String tooltip;
  final VoidCallback? onPressed;
  final Widget child;
  final Set<WidgetState>? forcedStates;
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final forced = forcedStates ?? const <WidgetState>{};
    final disabled = onPressed == null || forced.contains(WidgetState.disabled);
    final hovered = forced.contains(WidgetState.hovered) && !disabled;
    final pressed = forced.contains(WidgetState.pressed) && !disabled;
    final showFocus = forced.contains(WidgetState.focused);

    final Color fill;
    if (disabled) {
      fill = Colors.transparent;
    } else if (pressed) {
      fill = colors.statePressed;
    } else if (hovered) {
      fill = colors.stateHover;
    } else {
      fill = Colors.transparent;
    }

    final box = Material(
      color: fill,
      borderRadius: radii.smAll,
      child: InkWell(
        onTap: disabled ? null : onPressed,
        borderRadius: radii.smAll,
        splashFactory: NoSplash.splashFactory,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        focusColor: Colors.transparent,
        hoverColor: context.zylvaniHoverEnabled ? null : Colors.transparent,
        overlayColor: disabled
            ? const WidgetStatePropertyAll(Colors.transparent)
            : ZylvaniStates.overlay(colors),
        child: SizedBox(
          width: ZylvaniMeasure.hitTarget,
          height: ZylvaniMeasure.hitTarget,
          child: Center(child: child),
        ),
      ),
    );

    return AppTooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        enabled: !disabled,
        label: tooltip,
        identifier: semanticsIdentifier,
        child: KeyboardFocusRing(
          radius: radii.smAll,
          forced: showFocus,
          child: box,
        ),
      ),
    );
  }
}
