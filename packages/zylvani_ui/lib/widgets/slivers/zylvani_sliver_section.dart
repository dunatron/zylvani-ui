import 'package:flutter/material.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import 'package:flutter/services.dart';

import '../../foundation/app_icons.dart';
import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../../foundation/zylvani_reduce_motion.dart';
import '../../theme/zylvani_tokens.dart';

/// Grouped sliver section with an optional sticky header and smoothly
/// animated collapsible body.
///
/// Built on [SliverMainAxisGroup] so when [sticky] is true, the header pins
/// within its section and scrolls away naturally as the next section arrives.
class ZylvaniSliverSection extends StatefulWidget {
  const ZylvaniSliverSection({
    super.key,
    required this.title,
    this.subtitle,
    this.count,
    this.badge,
    this.trailing,
    this.sliver,
    this.slivers = const [],
    this.sticky = true,
    this.collapsible = false,
    this.initiallyExpanded = true,
    this.onExpandedChanged,
    this.bottomGap,
    this.semanticsIdentifier,
  }) : assert(
         sliver != null || slivers.length > 0,
         'Provide either sliver or non-empty slivers',
       );

  final String title;
  final String? subtitle;
  final int? count;
  final Widget? badge;
  final Widget? trailing;

  /// Single body sliver. Use [slivers] for multiple body slivers.
  final Widget? sliver;
  final List<Widget> slivers;

  /// Pins the section header within this [SliverMainAxisGroup].
  final bool sticky;

  /// Allows collapsing/expanding the section body.
  final bool collapsible;
  final bool initiallyExpanded;
  final ValueChanged<bool>? onExpandedChanged;

  /// Vertical gap after the section. Defaults to [ZylvaniSliverTheme.sectionGap].
  final double? bottomGap;

  /// Stable automation locator for Maestro / Marionette.
  final String? semanticsIdentifier;

  @override
  State<ZylvaniSliverSection> createState() => _ZylvaniSliverSectionState();
}

class _ZylvaniSliverSectionState extends State<ZylvaniSliverSection>
    with SingleTickerProviderStateMixin {
  late bool _expanded;
  late final AnimationController _controller;
  late Animation<double> _fadeAnimation;
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _expanded = widget.initiallyExpanded;
    _controller =
        AnimationController(
          vsync: this,
          value: _expanded ? 1.0 : 0.0,
          duration: ZylvaniPrimitiveMotion.fast,
        )..addStatusListener((status) {
          if (mounted &&
              (status == AnimationStatus.dismissed ||
                  status == AnimationStatus.completed)) {
            setState(() {});
          }
        });
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.linear,
      reverseCurve: Curves.linear,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: context.tMotion.enter,
      reverseCurve: context.tMotion.exit,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    final reducedMotion = zylvaniReduceMotionOf(context);
    setState(() => _expanded = !_expanded);
    if (reducedMotion) {
      _controller.value = _expanded ? 1.0 : 0.0;
    } else if (_expanded) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
    widget.onExpandedChanged?.call(_expanded);
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final radii = theme.radii;
    final gap = widget.bottomGap ?? theme.sliver.sectionGap;
    final fastDuration = context.zylvaniDuration(theme.motion.fast);
    final baseDuration = context.zylvaniDuration(theme.motion.base);
    _controller.duration = baseDuration;

    final Color headerBg;
    if (!widget.collapsible) {
      headerBg = colors.bg;
    } else if (_pressed) {
      headerBg = colors.raised;
    } else if (_hovered) {
      headerBg = colors.surface;
    } else {
      headerBg = colors.bg;
    }

    final headerRow = AnimatedContainer(
      duration: fastDuration,
      curve: context.tMotion.enter,
      padding: EdgeInsets.symmetric(
        horizontal: widget.collapsible ? 8 : 0,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: headerBg,
        borderRadius: widget.collapsible
            ? BorderRadius.only(
                topLeft: Radius.circular(radii.sm),
                topRight: Radius.circular(radii.sm),
              )
            : null,
        border: Border(
          bottom: BorderSide(
            color: (_hovered && widget.collapsible)
                ? colors.borderStrong
                : colors.border,
          ),
        ),
      ),
      child: Row(
        children: [
          if (widget.collapsible) ...[
            AnimatedRotation(
              turns: _expanded ? 0.25 : 0.0,
              duration: baseDuration,
              curve: context.tMotion.enter,
              child: Icon(
                AppIcons.chevronRight,
                size: 16,
                color: _hovered ? colors.text : colors.textMuted,
              ),
            ),
            const SizedBox(width: 6),
          ],
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    widget.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: type.label.copyWith(
                      color: colors.text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (widget.count != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: colors.raised,
                      borderRadius: BorderRadius.circular(radii.full),
                      border: Border.all(color: colors.border),
                    ),
                    child: Text(
                      '${widget.count}',
                      style: type.caption.copyWith(
                        color: colors.textMuted,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
                if (widget.badge != null) ...[
                  const SizedBox(width: 8),
                  widget.badge!,
                ],
                if (widget.subtitle != null && widget.subtitle!.isNotEmpty) ...[
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      widget.subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: type.caption.copyWith(color: colors.textMuted),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (widget.trailing != null) ...[
            const SizedBox(width: 12),
            widget.trailing!,
          ],
        ],
      ),
    );

    final Widget rawHeader = widget.collapsible
        ? FocusableActionDetector(
            onShowHoverHighlight: (v) {
              if (_hovered != v) setState(() => _hovered = v);
            },
            onFocusChange: (v) {
              if (_focused != v) setState(() => _focused = v);
            },
            mouseCursor: SystemMouseCursors.click,
            shortcuts: const <ShortcutActivator, Intent>{
              SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
              SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
            },
            actions: <Type, Action<Intent>>{
              ActivateIntent: CallbackAction<ActivateIntent>(
                onInvoke: (_) {
                  _toggle();
                  return null;
                },
              ),
            },
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _toggle,
              onTapDown: (_) => setState(() => _pressed = true),
              onTapUp: (_) => setState(() => _pressed = false),
              onTapCancel: () => setState(() => _pressed = false),
              child: KeyboardFocusRing(
                radius: BorderRadius.circular(radii.sm),
                focused: _focused,
                child: headerRow,
              ),
            ),
          )
        : headerRow;

    final Widget headerContent = ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier,
      label: widget.title,
      header: true,
      button: widget.collapsible ? true : null,
      toggled: widget.collapsible ? _expanded : null,
      container: !widget.collapsible,
      explicitChildNodes: !widget.collapsible,
      child: rawHeader,
    );

    final bodySlivers = <Widget>[
      if (widget.sliver != null) widget.sliver!,
      ...widget.slivers,
    ];

    final showBody = _expanded || !_controller.isDismissed;

    return SliverMainAxisGroup(
      slivers: [
        if (widget.sticky)
          PinnedHeaderSliver(child: headerContent)
        else
          SliverToBoxAdapter(child: headerContent),
        if (showBody) ...[
          const SliverToBoxAdapter(child: SizedBox(height: 12)),
          for (final s in bodySlivers)
            SliverFadeTransition(opacity: _fadeAnimation, sliver: s),
        ],
        if (gap > 0) SliverToBoxAdapter(child: SizedBox(height: gap)),
      ],
    );
  }
}
