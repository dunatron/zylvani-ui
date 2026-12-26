import 'dart:math' as math;
import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';

import '../../foundation/zylvani_layout_size.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/tokens/measure.dart';
import '../buttons/app_button.dart';
import '../buttons/app_button_variant.dart';
import '../layout/v_gap.dart';
import '../layout/zylvani_layout.dart';
import '../typography/app_text.dart';
import 'zylvani_focus_return.dart';
import 'zylvani_overlay_lifecycle.dart';
import '../../foundation/zylvani_reduce_motion.dart';
import '../../theme/zylvani_tokens.dart';

Future<T?> _showAnimatedZylvaniDialog<T>({
  required BuildContext context,
  required bool barrierDismissible,
  required String barrierLabel,
  required WidgetBuilder builder,
}) {
  final zTheme = ZylvaniTheme.of(context);
  final reducedMotion = zylvaniReduceMotionOf(context);
  final duration = reducedMotion ? Duration.zero : zTheme.motion.moderate;

  return showGeneralDialog<T>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: barrierDismissible,
    barrierLabel: barrierLabel,
    barrierColor: zTheme.modal.scrimColor,
    transitionDuration: duration,
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      return ZylvaniTheme(
        data: zTheme,
        child: Theme(
          data: zTheme.toMaterialTheme(),
          child: builder(dialogContext),
        ),
      );
    },
    transitionBuilder: (dialogContext, animation, secondaryAnimation, child) {
      if (reducedMotion) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: context.tMotion.enter,
        reverseCurve: context.tMotion.exit,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.015),
            end: Offset.zero,
          ).animate(curved),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
            child: child,
          ),
        ),
      );
    },
  );
}

/// Shows a themed dialog wrapping [AppDialog] with smooth token-driven
/// scale/fade/lift transitions and Escape key dismissal.
@Deprecated('Use showAppModalDialog instead; will be removed in v1.0.0.')
Future<T?> showAppDialog<T>({
  required BuildContext context,
  required String title,
  required Widget body,
  List<Widget>? actions,
  bool barrierDismissible = true,
  double maxWidth = ZylvaniMeasure.dialogMd,
}) {
  final opener = FocusManager.instance.primaryFocus;
  Future<T?> track(Future<T?> future) => ZylvaniOverlayLifecycle.bindRootPop(
    context,
    future,
    debugLabel: 'app-dialog',
    popOnBack: barrierDismissible,
  ).whenComplete(() => flashZylvaniFocus(opener));

  if (ZylvaniLayout.windowOf(context).formDialog ==
      ZylvaniOverlayMode.fullscreen) {
    return track(
      _showAnimatedZylvaniDialog<T>(
        context: context,
        barrierDismissible: barrierDismissible,
        barrierLabel: title,
        builder: (dialogContext) => Dialog.fullscreen(
          child: Material(
            color: dialogContext.zylvaniColors.bgCanvas,
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: EdgeInsets.all(dialogContext.zylvaniSpacing.s4),
                    child: AppText.heading(title),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.symmetric(
                        horizontal: dialogContext.zylvaniSpacing.s4,
                      ),
                      child: body,
                    ),
                  ),
                  if (actions != null)
                    Padding(
                      padding: EdgeInsets.all(dialogContext.zylvaniSpacing.s4),
                      child: Wrap(
                        spacing: dialogContext.zylvaniSpacing.s2,
                        children: actions,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
  return track(
    _showAnimatedZylvaniDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierLabel: title,
      builder: (dialogContext) => AppDialog(
        title: title,
        body: body,
        actions: actions,
        maxWidth: maxWidth,
      ),
    ),
  );
}

/// Confirm dialog returning `true` when confirmed, `false` when cancelled.
@Deprecated('Use showAppConfirmDialog instead; will be removed in v1.0.0.')
Future<bool> showConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  String cancelLabel = 'Cancel',
  bool danger = false,
  String? semanticsIdentifier = 'confirm-dialog',
}) {
  final opener = FocusManager.instance.primaryFocus;
  Future<bool?> track(Future<bool?> future) =>
      ZylvaniOverlayLifecycle.bindRootPop(
        context,
        future,
        debugLabel: 'confirm-dialog',
      ).whenComplete(() => flashZylvaniFocus(opener));

  if (ZylvaniLayout.windowOf(context).isCompact) {
    return track(
      showModalBottomSheet<bool>(
        context: context,
        useRootNavigator: true,
        useSafeArea: true,
        showDragHandle: true,
        constraints: const BoxConstraints(maxWidth: ZylvaniMeasure.dialogMd),
        backgroundColor: context.zylvaniColors.bgRaised,
        builder: (sheetContext) {
          final spacing = sheetContext.zylvaniSpacing;
          return _namedDialogRoute(
            title: title,
            identifier: semanticsIdentifier,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                spacing.s4,
                0,
                spacing.s4,
                spacing.s4,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppText.title(title),
                  SizedBox(height: spacing.s2),
                  AppText.body(
                    message,
                    color: sheetContext.zylvaniColors.fgMuted,
                  ),
                  SizedBox(height: spacing.s4),
                  AppButton(
                    label: confirmLabel,
                    expanded: true,
                    variant: danger
                        ? AppButtonVariant.danger
                        : AppButtonVariant.primary,
                    onPressed: () => Navigator.of(sheetContext).pop(true),
                  ),
                  SizedBox(height: spacing.s2),
                  AppButton(
                    label: cancelLabel,
                    expanded: true,
                    variant: AppButtonVariant.ghost,
                    onPressed: () => Navigator.of(sheetContext).pop(false),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ).then((sheet) => sheet ?? false);
  }
  return track(
    _showAnimatedZylvaniDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: title,
      builder: (dialogContext) {
        final colors = dialogContext.zylvaniColors;
        return AppDialog(
          semanticsIdentifier: semanticsIdentifier,
          title: title,
          body: AppText.body(message, color: colors.fgMuted),
          actions: [
            AppButton(
              label: cancelLabel,
              onPressed: () => Navigator.of(dialogContext).pop(false),
              variant: AppButtonVariant.ghost,
            ),
            AppButton(
              label: confirmLabel,
              onPressed: () => Navigator.of(dialogContext).pop(true),
              variant: danger
                  ? AppButtonVariant.danger
                  : AppButtonVariant.primary,
            ),
          ],
        );
      },
    ),
  ).then((result) => result ?? false);
}

/// Content wrapper for themed dialogs (title, body, actions row).
@Deprecated('Use AppModalDialog instead; will be removed in v1.0.0.')
class AppDialog extends StatelessWidget {
  const AppDialog({
    super.key,
    required this.title,
    required this.body,
    this.actions,
    this.maxWidth = ZylvaniMeasure.dialogMd,
    this.semanticsIdentifier,
  });

  /// Dialog container id, e.g. `invite-dialog`.
  final String? semanticsIdentifier;

  final String title;
  final Widget body;
  final List<Widget>? actions;
  final double maxWidth;

  static const EdgeInsets insetPadding = EdgeInsets.symmetric(
    horizontal: 16,
    vertical: 24,
  );

  @override
  Widget build(BuildContext context) {
    final zTheme = ZylvaniTheme.of(context);
    final spacing = context.zylvaniSpacing;
    final radii = context.zylvaniRadii;
    final isDark = zTheme.brightness == Brightness.dark;
    final media = MediaQuery.of(context);
    final effectiveMaxWidth = math.min(maxWidth, media.size.width - 32);
    const verticalInset = 48.0;
    final effectiveMaxHeight = math.max(
      160.0,
      media.size.height - media.viewInsets.bottom - verticalInset,
    );

    return Dialog(
      backgroundColor: zTheme.modal.backgroundColor,
      insetPadding: insetPadding,
      clipBehavior: Clip.antiAlias,
      semanticsRole: SemanticsRole.none,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(zTheme.modal.radius),
        side: BorderSide(color: zTheme.modal.borderColor),
      ),
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: radii.lgAll,
          border: isDark
              ? Border(
                  top: BorderSide(
                    color: zTheme.elevation.topHighlight,
                    width: 1,
                  ),
                )
              : null,
        ),
        child: _namedDialogRoute(
          title: title,
          identifier: semanticsIdentifier,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: effectiveMaxWidth,
              maxHeight: effectiveMaxHeight,
            ),
            child: Padding(
              padding: EdgeInsets.all(spacing.s6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppText.title(title),
                  VGap.md(),
                  Flexible(child: SingleChildScrollView(child: body)),
                  if (actions != null && actions!.isNotEmpty) ...[
                    VGap.lg(),
                    Wrap(
                      alignment: WrapAlignment.end,
                      spacing: spacing.s2,
                      runSpacing: spacing.s2,
                      children: actions!,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Widget _namedDialogRoute({
  required String title,
  required Widget child,
  String? identifier,
}) {
  return Semantics(
    container: true,
    identifier: identifier,
    scopesRoute: true,
    namesRoute: true,
    explicitChildNodes: true,
    label: title,
    role: SemanticsRole.dialog,
    child: child,
  );
}
