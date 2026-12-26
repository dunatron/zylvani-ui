import 'package:flutter/material.dart';

import '../../foundation/zylvani_layout_size.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/tokens/measure.dart';
import '../layout/app_sidebar_picker.dart';
import '../layout/zylvani_layout.dart';
import '../typography/app_text.dart';
import 'app_dialog.dart';
import 'zylvani_focus_return.dart';
import 'zylvani_overlay_lifecycle.dart';

/// Picker: a bottom sheet below 900, a centred dialog on the desktop.
Future<void> showZylvaniPicker({
  required BuildContext context,
  required String title,
  required List<AppSidebarPickerItem> items,
}) {
  final layout = ZylvaniLayout.windowOf(context);
  final opener = FocusManager.instance.primaryFocus;
  if (layout.pickerOverlay == ZylvaniOverlayMode.bottomSheet) {
    return ZylvaniOverlayLifecycle.bindRootPop(
      context,
      showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        useSafeArea: true,
        showDragHandle: true,
        isScrollControlled: true,
        constraints: const BoxConstraints(
          maxWidth: ZylvaniMeasure.dialogMd,
        ),
        backgroundColor: context.zylvaniColors.bgRaised,
        builder: (sheetContext) {
          return _PickerSheet(title: title, items: items);
        },
      ),
      debugLabel: 'zylvani-picker',
    ).whenComplete(() => flashZylvaniFocus(opener));
  }

  return showAppDialog<void>(
    context: context,
    title: title,
    body: _PickerList(items: items),
  );
}

/// Form dialog. Compact windows use a full-screen dialog.
@Deprecated('Use showAppModalDialog instead; will be removed in v1.0.0.')
Future<T?> showZylvaniFormDialog<T>({
  required BuildContext context,
  required String title,
  required Widget body,
  List<Widget>? actions,
  bool barrierDismissible = true,
  double maxWidth = 440,
}) {
  return showAppDialog<T>(
    context: context,
    title: title,
    body: body,
    actions: actions,
    barrierDismissible: barrierDismissible,
    maxWidth: maxWidth,
  );
}

class _PickerSheet extends StatelessWidget {
  const _PickerSheet({required this.title, required this.items});

  final String title;
  final List<AppSidebarPickerItem> items;

  @override
  Widget build(BuildContext context) {
    final spacing = context.zylvaniSpacing;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(spacing.s4, 0, spacing.s4, spacing.s4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppText.title(title),
            SizedBox(height: spacing.s3),
            Flexible(child: _PickerList(items: items)),
          ],
        ),
      ),
    );
  }
}

class _PickerList extends StatelessWidget {
  const _PickerList({required this.items});

  final List<AppSidebarPickerItem> items;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    return ListView.builder(
      shrinkWrap: true,
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return ListTile(
          leading:
              item.leading ??
              (item.icon == null
                  ? null
                  : Icon(
                      item.icon,
                      color: item.selected ? colors.accentFg : colors.fgMuted,
                    )),
          title: AppText.body(
            item.label,
            color: item.selected ? colors.accentFg : colors.fg,
          ),
          selected: item.selected,
          onTap: () {
            Navigator.of(context).pop();
            item.onTap();
          },
        );
      },
    );
  }
}

/// Confirm on compact is a bottom sheet with the primary action first.
@Deprecated('Use showAppConfirmDialog instead; will be removed in v1.0.0.')
Future<bool> showZylvaniConfirm({
  required BuildContext context,
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  String cancelLabel = 'Cancel',
  bool danger = false,
}) {
  return showConfirmDialog(
    context: context,
    title: title,
    message: message,
    confirmLabel: confirmLabel,
    cancelLabel: cancelLabel,
    danger: danger,
  );
}
