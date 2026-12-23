import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../buttons/keyboard_focus_ring.dart';
import 'shell_nav_models.dart';

/// Stable scope-bar walk ids (shared shell chrome).
const shellScopeProjectSemanticsIdentifier = 'shell-scope-project';
const shellScopeEnvironmentSemanticsIdentifier = 'shell-scope-env';
const shellScopeRangeSemanticsIdentifier = 'shell-scope-range';

/// Default top-bar walk ids.
const shellTopBarJumpSemanticsIdentifier = 'shell-topbar-search';
const shellTopBarAskSemanticsIdentifier = 'shell-topbar-ask';
const shellTopBarNotificationsSemanticsIdentifier =
    'shell-topbar-notifications';
const shellTopBarAvatarSemanticsIdentifier = 'shell-account-menu';
const shellTopBarPanelToggleSemanticsIdentifier = 'shell-topbar-panel';

const shellPhoneTopBarSearchSemanticsIdentifier = 'shell-topbar-search';
const shellPhoneTopBarAskSemanticsIdentifier = 'shell-topbar-ask';
const shellPhoneTopBarLeadSemanticsIdentifier = 'shell-topbar-lead';

const shellOverflowMenuTriggerSemanticsIdentifier = 'shell-overflow-more';

/// Kebab-case slug for [ShellNavItem.id] (`onCall` → `on-call`; path slugs unchanged).
String shellNavItemIdSlug(String id) {
  final kebab = id
      .replaceAllMapped(
        RegExp('([a-z0-9])([A-Z])'),
        (m) => '${m[1]}-${m[2]}',
      )
      .replaceAll('_', '-')
      .toLowerCase();
  return kebab;
}

/// Rail destination walk id from [ShellNavItem.id] (e.g. `issues` → `shell-rail-issues`).
String shellRailSemanticsIdentifier(ShellNavItem item) =>
    item.semanticsIdentifier ?? 'shell-rail-${shellNavItemIdSlug(item.id)}';

/// Submenu row walk id (e.g. `issues-outages` → `shell-submenu-issues-outages`).
String shellSubmenuSemanticsIdentifier(ShellNavItem item) =>
    item.semanticsIdentifier ?? 'shell-submenu-${shellNavItemIdSlug(item.id)}';

/// Phone bottom bar destination walk id.
String shellBottomNavSemanticsIdentifier(ShellNavItem item) =>
    item.semanticsIdentifier ??
    'shell-bottom-nav-${shellNavItemIdSlug(item.id)}';

/// Phone More sheet row walk id.
String shellMoreSheetSemanticsIdentifier(ShellNavItem item) =>
    item.semanticsIdentifier ?? 'shell-more-${shellNavItemIdSlug(item.id)}';

/// Shell-wide accessibility hooks (skip link → page heading focus).
class ZylvaniShellA11yScope extends InheritedWidget {
  const ZylvaniShellA11yScope({
    super.key,
    required this.pageHeadingFocus,
    required super.child,
  });

  final FocusNode pageHeadingFocus;

  static ZylvaniShellA11yScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<ZylvaniShellA11yScope>();
  }

  static ZylvaniShellA11yScope of(BuildContext context) {
    final scope = maybeOf(context);
    assert(scope != null, 'ZylvaniShellA11yScope not found in context');
    return scope!;
  }

  @override
  bool updateShouldNotify(ZylvaniShellA11yScope oldWidget) =>
      pageHeadingFocus != oldWidget.pageHeadingFocus;
}

/// First tab stop in the authenticated shell; moves focus to the page H1.
class ShellSkipToContentLink extends StatefulWidget {
  const ShellSkipToContentLink({super.key});

  static const label = 'Skip to content';

  @override
  State<ShellSkipToContentLink> createState() => _ShellSkipToContentLinkState();
}

class _ShellSkipToContentLinkState extends State<ShellSkipToContentLink> {
  final _focus = FocusNode(debugLabel: 'shell-skip-to-content');
  var _visible = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_syncVisible);
  }

  void _syncVisible() {
    final next = _focus.hasFocus;
    if (next != _visible && mounted) setState(() => _visible = next);
  }

  @override
  void dispose() {
    _focus.removeListener(_syncVisible);
    _focus.dispose();
    super.dispose();
  }

  void _activate() {
    ZylvaniShellA11yScope.of(context).pageHeadingFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;

    return Semantics(
      button: true,
      label: ShellSkipToContentLink.label,
      child: Focus(
        focusNode: _focus,
        onKeyEvent: (node, event) {
          if (event is! KeyDownEvent) return KeyEventResult.ignored;
          if (event.logicalKey == LogicalKeyboardKey.enter ||
              event.logicalKey == LogicalKeyboardKey.space) {
            _activate();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: Offstage(
          offstage: !_visible,
          child: Padding(
            padding: EdgeInsets.all(spacing.s2),
            child: KeyboardFocusRing(
              radius: context.zylvaniRadii.smAll,
              forced: _visible,
              child: Material(
                color: colors.bgRaised,
                elevation: 2,
                borderRadius: BorderRadius.circular(4),
                child: InkWell(
                  onTap: _activate,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: spacing.s3,
                      vertical: spacing.s2,
                    ),
                    child: Text(
                      ShellSkipToContentLink.label,
                      style: typography.label.copyWith(color: colors.accentFg),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
