import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../buttons/zylvani_interactive_surface.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_typography.dart';

/// Inverse toast. Newer toasts should be placed above older ones.
@Deprecated('Use AppToast instead; will be removed in v1.0.0.')
class ZylvaniToast extends StatelessWidget {
  const ZylvaniToast({
    super.key,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.semanticsIdentifier,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Stable automation locator for Maestro / Marionette.
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    return ZylvaniTestSemantics(
      identifier: semanticsIdentifier ?? 'zylvani-toast',
      label: message,
      liveRegion: true,
      container: true,
      explicitChildNodes: true,
      child: Material(
        color: colors.bgInverse,
        borderRadius: context.zylvaniRadii.smAll,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  message,
                  style: context.zylvaniTypography.body.copyWith(
                    color: colors.fgInverse,
                  ),
                ),
              ),
              if (actionLabel != null) ...[
                const SizedBox(width: 12),
                ZylvaniInteractiveSurface(
                  semanticsIdentifier: semanticsIdentifier != null
                      ? '$semanticsIdentifier-action'
                      : 'zylvani-toast-action',
                  semanticLabel: actionLabel,
                  onTap: onAction,
                  borderRadius: context.zylvaniRadii.smAll,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  restingColor: Colors.transparent,
                  hoverColor: colors.fgInverse.withValues(alpha: 0.12),
                  restingBorderColor: Colors.transparent,
                  hoverBorderColor: Colors.transparent,
                  child: Text(
                    actionLabel!,
                    style: context.zylvaniTypography.label.copyWith(
                      color: colors.fgInverse,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Insets the app shell gives toasts, so a floating toast sits over the
/// content area and never covers the sidebar or rail.
class ToastInsets extends InheritedWidget {
  const ToastInsets({super.key, required this.start, required super.child});

  /// Width of the persistent navigation at the start edge.
  final double start;

  static double startOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<ToastInsets>()?.start ?? 0;

  @override
  bool updateShouldNotify(ToastInsets oldWidget) => oldWidget.start != start;
}

/// [theme] with floating snackbars inset past [start] of navigation, the
/// same margin [showZylvaniToast] uses, so a plain [SnackBar] (Copy ID,
/// clipboard and the rest) never covers the sidebar or rail (QA ui57 R5-1).
ThemeData themeWithToastInsets(
  ThemeData theme,
  double start,
  TextDirection direction,
) {
  final rtl = direction == TextDirection.rtl;
  return theme.copyWith(
    snackBarTheme: theme.snackBarTheme.copyWith(
      insetPadding: EdgeInsets.fromLTRB(
        rtl ? 16 : start + 16,
        0,
        rtl ? start + 16 : 16,
        16,
      ),
    ),
  );
}

/// The messenger is kept so a toast whose app or route has gone (its
/// messenger disposed) never swallows Esc or touches a disposed controller.
({
  ScaffoldMessengerState messenger,
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason> controller,
})?
_escapable;

/// Closes the toast shown with `dismissOnEscape: true`, if it is still up.
/// True when one was closed, so the caller's Esc stops there.
bool dismissEscapableToast() {
  final toast = _escapable;
  _escapable = null;
  if (toast == null || !toast.messenger.mounted) return false;
  toast.controller.close();
  return true;
}

/// Shows a floating toast over the content area.
///
/// With [dismissOnEscape], the next Esc closes this toast instead of doing
/// the page's usual Esc (Back): for toasts that answer a tap the user may
/// have expected to open something (QA ui57 R5-3).
void showZylvaniToast(
  BuildContext context, {
  required String message,
  String? actionLabel,
  VoidCallback? onAction,
  bool dismissOnEscape = false,
  Duration? duration,
}) {
  if (message.trim().isEmpty) return;
  final colors = context.zylvaniColors;
  final messenger = ScaffoldMessenger.of(context);
  final controller = messenger.showSnackBar(
    SnackBar(
      duration: duration ?? const Duration(milliseconds: 4000),
      // Flutter 3.47+ keeps action snackbars up until tap. Undo (and
      // every other timed toast) must still honour [duration].
      persist: false,
      behavior: SnackBarBehavior.floating,
      // Over the content area only (QA ui57: the toast covered the sidebar).
      margin: EdgeInsetsDirectional.fromSTEB(
        ToastInsets.startOf(context) + 16,
        0,
        16,
        16,
      ),
      backgroundColor: colors.bgInverse,
      content: Text(
        message,
        style: context.zylvaniTypography.body.copyWith(color: colors.fgInverse),
      ),
      action: actionLabel == null
          ? null
          : SnackBarAction(
              label: actionLabel,
              textColor: colors.accentFg,
              onPressed: onAction ?? () {},
            ),
    ),
  );
  if (dismissOnEscape) {
    final entry = (messenger: messenger, controller: controller);
    _escapable = entry;
    controller.closed.whenComplete(() {
      if (identical(_escapable, entry)) _escapable = null;
    });
  } else {
    // A newer toast replaces the escapable one on screen.
    _escapable = null;
  }
}
