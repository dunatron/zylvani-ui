import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/app_icons.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../theme/tokens/breakpoints.dart';
import '../feedback/zylvani_focus_return.dart';
import '../feedback/zylvani_overlay_lifecycle.dart';

/// Which edge a [ZylvaniDrawer] slides in from on desktop/tablet widths.
enum ZylvaniDrawerSide { right, left }

/// Shows a themed [ZylvaniDrawer] overlay wired to [ZylvaniDrawerTheme].
///
/// - Below [ZylvaniBreakpoints.compactMax] (720px), renders as a full-screen
///   sheet so there are never competing dual scroll panes on phone.
/// - On desktop/tablet, slides in smoothly from [side] with a scrim, hairline
///   inner border, Escape key dismiss, focus trap, and focus return.
Future<T?> showZylvaniDrawer<T>({
  required BuildContext context,
  required String title,
  required Widget body,
  String? subtitle,
  List<Widget> headerActions = const [],
  Widget? footer,
  ZylvaniDrawerSide side = ZylvaniDrawerSide.right,
  double? width,
  bool barrierDismissible = true,
  bool scrollable = true,
  String? semanticLabel,
}) {
  final opener = FocusManager.instance.primaryFocus;
  final zylvaniTheme = ZylvaniTheme.of(context);
  final drawerTheme = zylvaniTheme.drawer;

  final future = showGeneralDialog<T>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: barrierDismissible,
    barrierLabel: semanticLabel ?? title,
    barrierColor: drawerTheme.scrimColor,
    transitionDuration: zylvaniTheme.motion.moderate,
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      return ZylvaniTheme(
        data: zylvaniTheme,
        child: Theme(
          data: zylvaniTheme.toMaterialTheme(),
          child: ZylvaniDrawer(
            title: title,
            subtitle: subtitle,
            headerActions: headerActions,
            footer: footer,
            side: side,
            width: width,
            dismissible: barrierDismissible,
            scrollable: scrollable,
            body: body,
          ),
        ),
      );
    },
    transitionBuilder: (dialogContext, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: zylvaniTheme.motion.enter,
        reverseCurve: zylvaniTheme.motion.exit,
      );
      final compact =
          MediaQuery.sizeOf(dialogContext).width < ZylvaniBreakpoints.compactMax;
      final beginOffset = compact
          ? const Offset(0, 0.08)
          : (side == ZylvaniDrawerSide.right
              ? const Offset(1, 0)
              : const Offset(-1, 0));

      return SlideTransition(
        position: Tween<Offset>(
          begin: beginOffset,
          end: Offset.zero,
        ).animate(curved),
        child: FadeTransition(opacity: curved, child: child),
      );
    },
  );

  return ZylvaniOverlayLifecycle.bindRootPop(
    context,
    future,
    debugLabel: 'zylvani-drawer',
    popOnBack: barrierDismissible,
  ).whenComplete(() => flashZylvaniFocus(opener));
}

/// Canonical Zylvani side drawer / responsive mobile sheet surface.
///
/// Owns its own vertical scroll surface so it never competes with the page
/// behind the scrim. Supports Escape key dismissal and traps keyboard focus.
class ZylvaniDrawer extends StatelessWidget {
  const ZylvaniDrawer({
    super.key,
    required this.title,
    required this.body,
    this.subtitle,
    this.headerActions = const [],
    this.footer,
    this.side = ZylvaniDrawerSide.right,
    this.width,
    this.dismissible = true,
    this.scrollable = true,
    this.onClose,
  });

  final String title;
  final String? subtitle;
  final Widget body;
  final List<Widget> headerActions;
  final Widget? footer;
  final ZylvaniDrawerSide side;
  final double? width;
  final bool dismissible;
  final bool scrollable;
  final VoidCallback? onClose;

  void _handleClose(BuildContext context) {
    if (onClose != null) {
      onClose!();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final drawerTheme = theme.drawer;
    final colors = theme.colors;
    final type = theme.typography;

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < ZylvaniBreakpoints.compactMax;
        final targetWidth = compact
            ? constraints.maxWidth
            : math.min(
                width ?? drawerTheme.width,
                math.min(drawerTheme.maxWidth, constraints.maxWidth * 0.92),
              );

        final alignment = compact
            ? Alignment.center
            : (side == ZylvaniDrawerSide.right
                ? Alignment.centerRight
                : Alignment.centerLeft);

        final innerBorder = compact
            ? null
            : (side == ZylvaniDrawerSide.right
                ? Border(left: BorderSide(color: drawerTheme.borderColor))
                : Border(right: BorderSide(color: drawerTheme.borderColor)));

        final contentBody = scrollable
            ? SingleChildScrollView(
                padding: EdgeInsets.all(drawerTheme.padding),
                child: body,
              )
            : Padding(
                padding: EdgeInsets.all(drawerTheme.padding),
                child: body,
              );

        final panel = FocusScope(
          autofocus: true,
          child: FocusTraversalGroup(
            child: CallbackShortcuts(
              bindings: {
                if (dismissible)
                  const SingleActivator(LogicalKeyboardKey.escape): () =>
                      _handleClose(context),
              },
              child: Semantics(
                scopesRoute: true,
                explicitChildNodes: true,
                label: title,
                child: SizedBox(
                  width: targetWidth,
                  height: constraints.maxHeight,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: drawerTheme.backgroundColor,
                      border: innerBorder,
                      boxShadow: compact ? null : theme.elevation.e3,
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: SafeArea(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Header
                            Container(
                              padding: EdgeInsets.fromLTRB(
                                drawerTheme.padding,
                                14,
                                12,
                                14,
                              ),
                              decoration: BoxDecoration(
                                border: Border(
                                  bottom: BorderSide(color: colors.border),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: type.title.copyWith(
                                            color: colors.text,
                                          ),
                                        ),
                                        if (subtitle != null &&
                                            subtitle!.isNotEmpty) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            subtitle!,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: type.caption.copyWith(
                                              color: colors.textMuted,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  ...headerActions,
                                  if (dismissible || onClose != null)
                                    IconButton(
                                      tooltip: 'Close (Esc)',
                                      onPressed: () => _handleClose(context),
                                      icon: Icon(
                                        AppIcons.close,
                                        size: 18,
                                        color: colors.textMuted,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            // Body (owns its own scroll)
                            Expanded(child: contentBody),
                            // Optional pinned footer
                            if (footer != null)
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: drawerTheme.padding,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  border: Border(
                                    top: BorderSide(color: colors.border),
                                  ),
                                ),
                                child: footer!,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        return Align(alignment: alignment, child: panel);
      },
    );
  }
}
