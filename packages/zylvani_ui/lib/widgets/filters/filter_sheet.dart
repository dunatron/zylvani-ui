import 'package:flutter/material.dart';
import '../../foundation/app_icons.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../buttons/app_button.dart';
import '../buttons/app_button_variant.dart';
import '../buttons/app_icon_button.dart';
import '../feedback/app_help_tip.dart';
import '../feedback/zylvani_focus_return.dart';
import '../feedback/zylvani_overlay_lifecycle.dart';
import '../layout/v_gap.dart';

/// One labelled block inside [showFilterSheet].
class FilterSheetSection {
  const FilterSheetSection({
    required this.title,
    required this.child,
    this.help,
  });

  final String title;
  final String? help;
  final Widget child;
}

/// Opens a themed filter bottom sheet with scrollable sections and sticky footer.
Future<void> showFilterSheet({
  required BuildContext context,
  required List<FilterSheetSection> sections,
  VoidCallback? onClearAll,
  String title = 'Filters',
  String doneLabel = 'Done',
  String clearLabel = 'Clear all',
}) {
  final opener = FocusManager.instance.primaryFocus;
  return ZylvaniOverlayLifecycle.bindRootPop(
    context,
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        // Android / predictive back: refuse route pop so OverlayBack LIFO
        // owns dismiss. Web browser Back is owned by claimHistory +
        // browserPopGuard (live smoke f6e640d9: PopScope alone did not stop
        // the hop on multi-entry history). Esc / dismissTop use Navigator.pop.
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            final nav = Navigator.of(sheetContext);
            if (nav.canPop()) nav.pop();
          },
          child: _FilterSheetScaffold(
            title: title,
            sections: sections,
            onClearAll: onClearAll,
            doneLabel: doneLabel,
            clearLabel: clearLabel,
          ),
        );
      },
    ),
    debugLabel: 'filter-sheet',
  ).whenComplete(() => flashZylvaniFocus(opener));
}

class _FilterSheetScaffold extends StatelessWidget {
  const _FilterSheetScaffold({
    required this.title,
    required this.sections,
    required this.doneLabel,
    required this.clearLabel,
    this.onClearAll,
  });

  final String title;
  final List<FilterSheetSection> sections;
  final VoidCallback? onClearAll;
  final String doneLabel;
  final String clearLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final spacing = context.zylvaniSpacing;
    final radii = context.zylvaniRadii;
    final typography = context.zylvaniTypography;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.9;

    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Material(
          color: colors.bgSurface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(radii.lg)),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Padding(
                  padding: EdgeInsets.only(top: spacing.s2),
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colors.borderStrong,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  spacing.s4,
                  spacing.s3,
                  spacing.s2,
                  spacing.s2,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(title, style: typography.title),
                    ),
                    AppIconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: AppIcons.close,
                    ),
                  ],
                ),
              ),
              Flexible(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    spacing.s4,
                    0,
                    spacing.s4,
                    spacing.s4,
                  ),
                  children: [
                    for (var i = 0; i < sections.length; i++) ...[
                      if (i > 0) VGap.lg(),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              sections[i].title,
                              style: typography.labelSm.copyWith(
                                color: colors.fgMuted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (sections[i].help != null)
                            AppHelpTip(message: sections[i].help!),
                        ],
                      ),
                      VGap.sm(),
                      sections[i].child,
                    ],
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.fromLTRB(
                  spacing.s4,
                  spacing.s3,
                  spacing.s4,
                  spacing.s4 + MediaQuery.paddingOf(context).bottom,
                ),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: colors.border)),
                ),
                child: Row(
                  children: [
                    if (onClearAll != null)
                      AppButton(
                        label: clearLabel,
                        variant: AppButtonVariant.ghost,
                        onPressed: onClearAll,
                      ),
                    const Spacer(),
                    AppButton(
                      label: doneLabel,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
