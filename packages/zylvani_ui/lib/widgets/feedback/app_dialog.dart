import 'dart:math' as math;
import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../foundation/zylvani_layout_size.dart';
import '../../theme/tokens/measure.dart';
import '../buttons/app_button.dart';
import '../buttons/app_button_variant.dart';
import '../layout/zylvani_layout.dart';
import '../layout/v_gap.dart';
import '../typography/app_text.dart';
import 'zylvani_focus_return.dart';
import 'zylvani_overlay_lifecycle.dart';

/// Shows a themed dialog wrapping [AppDialog].
///
/// Prefer building actions inside a dedicated dialog [StatefulWidget] so
/// [Navigator.pop] uses the dialog route context (important with nested
/// go_router / shell navigators). For confirmations, use [showConfirmDialog].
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
      showDialog<T>(
        context: context,
        barrierDismissible: barrierDismissible,
        useRootNavigator: true,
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
    showDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      useRootNavigator: true,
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
///
/// Uses [ZylvaniOverlayLifecycle.bindRootPop] (parity with [showAppDialog]) so
/// browser Back claims `?uiSheet=` and dismisses the confirm first — ~27
/// callers inherit OVERLAY_OWNS_BACK without per-site wiring.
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
    showDialog<bool>(
      context: context,
      useRootNavigator: true,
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

  /// The gap a dialog keeps from the area it sits in. A full-height dialog
  /// frame (Logs at 720-1023) fills its area minus this inset instead of
  /// reading the window height.
  static const EdgeInsets insetPadding = EdgeInsets.symmetric(
    horizontal: 16,
    vertical: 24,
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final radii = context.zylvaniRadii;
    final media = MediaQuery.of(context);
    final effectiveMaxWidth = math.min(maxWidth, media.size.width - 32);
    const verticalInset = 48.0;
    final effectiveMaxHeight = math.max(
      160.0,
      media.size.height - media.viewInsets.bottom - verticalInset,
    );

    return Dialog(
      backgroundColor: colors.bgSurface,
      insetPadding: insetPadding,
      clipBehavior: Clip.antiAlias,
      semanticsRole: SemanticsRole.none,
      shape: RoundedRectangleBorder(
        borderRadius: radii.lgAll,
        side: BorderSide(color: colors.border),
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
    );
  }
}

/// Accessible name and dialog role for confirm/app dialogs at every width
/// (scopesRoute/namesRoute, same pattern as MCP revoke).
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
