import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/tokens/elevation.dart';
import '../typography/app_text.dart';
import '../feedback/zylvani_overlay_lifecycle.dart';
import '../../theme/zylvani_tokens.dart';
import '../overlays/app_tooltip.dart';

/// One row in an [AppSidebarPicker] overlay.
class AppSidebarPickerItem {
  const AppSidebarPickerItem({
    required this.label,
    required this.onTap,
    this.icon,
    this.leading,
    this.selected = false,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final Widget? leading;
  final bool selected;
}

/// Where the picker panel sits relative to the trigger.
enum AppSidebarPickerPlacement {
  /// Expand below the trigger (project switcher).
  below,

  /// Expand above the trigger (workspace footer).
  above,

  /// Expand to the end of the trigger (collapsed rail).
  after,
}

/// Sidebar select control. Closed it reads as a dropdown field; open it lifts
/// the control above a dim scrim so choosing an item is distinct from nav.
class AppSidebarPicker extends StatefulWidget {
  const AppSidebarPicker({
    super.key,
    required this.triggerLabel,
    required this.menuTitle,
    required this.items,
    this.triggerKey,
    this.triggerIcon,
    this.triggerLeading,
    this.collapsed = false,
    this.placement = AppSidebarPickerPlacement.below,
    this.dense = false,
    this.monoLabel = false,
    this.footerItems = const [],
    this.loading = false,
    this.emptyLabel,
    this.onOpen,
  });

  final Key? triggerKey;
  final String triggerLabel;
  final String menuTitle;
  final IconData? triggerIcon;
  final Widget? triggerLeading;
  final bool collapsed;
  final bool dense;

  /// Environment switcher labels are 12px mono.
  final bool monoLabel;
  final AppSidebarPickerPlacement placement;
  final List<AppSidebarPickerItem> items;
  final List<AppSidebarPickerItem> footerItems;
  final bool loading;
  final String? emptyLabel;
  final VoidCallback? onOpen;

  @override
  State<AppSidebarPicker> createState() => _AppSidebarPickerState();
}

class _AppSidebarPickerState extends State<AppSidebarPicker> {
  final _overlay = OverlayPortalController();
  VoidCallback? _unregisterBack;
  var _escapeAttached = false;

  bool get _isOpen => _overlay.isShowing;

  @override
  void dispose() {
    _detachEscape();
    _unregisterBack?.call();
    _unregisterBack = null;
    super.dispose();
  }

  /// Esc must not rely on overlay Focus winning over the shell's autofocus
  /// Focus (live smoke ad3470ce: CallbackShortcuts Esc was a no-op; outside
  /// click still closed). HardwareKeyboard is focus-independent.
  bool _onEscapeKey(KeyEvent event) {
    if (event is! KeyDownEvent) return false;
    if (event.logicalKey != LogicalKeyboardKey.escape) return false;
    if (!_isOpen) return false;
    _close();
    return true;
  }

  void _attachEscape() {
    if (_escapeAttached) return;
    HardwareKeyboard.instance.addHandler(_onEscapeKey);
    _escapeAttached = true;
  }

  void _detachEscape() {
    if (!_escapeAttached) return;
    HardwareKeyboard.instance.removeHandler(_onEscapeKey);
    _escapeAttached = false;
  }

  void _toggle() {
    if (_isOpen) {
      _close();
      return;
    }
    widget.onOpen?.call();
    _unregisterBack = ZylvaniOverlayLifecycle.register(
      _close,
      debugLabel: 'sidebar-picker',
    );
    _attachEscape();
    _overlay.show();
    setState(() {});
  }

  void _close() {
    if (!_isOpen) return;
    _detachEscape();
    _unregisterBack?.call();
    _unregisterBack = null;
    _overlay.hide();
    setState(() {});
  }

  void _select(AppSidebarPickerItem item) {
    item.onTap();
    _close();
  }

  @override
  Widget build(BuildContext context) {
    final trigger = _PickerTrigger(
      triggerKey: widget.triggerKey,
      label: widget.triggerLabel,
      icon: widget.triggerIcon,
      leading: widget.triggerLeading,
      collapsed: widget.collapsed,
      dense: widget.dense,
      monoLabel: widget.monoLabel,
      isOpen: _isOpen,
      onTap: _toggle,
    );

    return OverlayPortal.overlayChildLayoutBuilder(
      controller: _overlay,
      overlayChildBuilder: (context, info) => _PickerOverlay(
        info: info,
        placement: widget.placement,
        collapsed: widget.collapsed,
        menuTitle: widget.menuTitle,
        items: widget.items,
        footerItems: widget.footerItems,
        loading: widget.loading,
        emptyLabel: widget.emptyLabel,
        onDismiss: _close,
        onSelect: _select,
        trigger: _PickerTrigger(
          label: widget.triggerLabel,
          icon: widget.triggerIcon,
          leading: widget.triggerLeading,
          collapsed: widget.collapsed,
          dense: widget.dense,
          monoLabel: widget.monoLabel,
          isOpen: true,
          onTap: _toggle,
        ),
      ),
      child: ExcludeSemantics(
        excluding: _isOpen,
        child: IgnorePointer(ignoring: _isOpen, child: trigger),
      ),
    );
  }
}

class _PickerTrigger extends StatelessWidget {
  const _PickerTrigger({
    required this.label,
    required this.collapsed,
    required this.dense,
    this.monoLabel = false,
    required this.isOpen,
    required this.onTap,
    this.triggerKey,
    this.icon,
    this.leading,
  });

  final Key? triggerKey;
  final String label;
  final IconData? icon;
  final Widget? leading;
  final bool collapsed;
  final bool dense;
  final bool monoLabel;
  final bool isOpen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;
    final borderColor = isOpen
        ? colors.accent
        : (dense ? colors.border : colors.borderStrong);
    final fg = isOpen ? colors.fg : colors.fgMuted;

    final content = LayoutBuilder(
      builder: (context, constraints) {
        // Sidebar collapse animates width before [collapsed] flips the other
        // way. Keep the icon-only trigger until the label + chevron fit.
        final compact = collapsed || constraints.maxWidth < 72;
        if (compact) {
          return Center(
            child: _TriggerGlyph(icon: icon, leading: leading, color: fg),
          );
        }
        final labelStyle =
            (monoLabel
                    ? context.zylvaniTypography.monoSm
                    : dense
                    ? context.zylvaniTypography.labelSm
                    : context.zylvaniTypography.body)
                .copyWith(color: colors.fg);
        final labelText = Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: labelStyle,
        );
        // The top-bar environment chip hugs its label. A fixed width
        // ellipsizes "All environments".
        if (dense) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _TriggerGlyph(icon: icon, leading: leading, color: fg, size: 14),
              const SizedBox(width: 8),
              labelText,
              const SizedBox(width: 4),
              Icon(
                AppIcons.expandMore,
                size: 14,
                color: isOpen ? colors.accent : colors.fgSubtle,
              ),
            ],
          );
        }
        return Row(
          children: [
            _TriggerGlyph(icon: icon, leading: leading, color: fg),
            SizedBox(width: spacing.s3),
            Expanded(child: labelText),
            AnimatedRotation(
              turns: isOpen ? 0.5 : 0,
              duration: context.tMotion.fast,
              curve: context.tMotion.enter,
              child: Icon(
                AppIcons.expandMore,
                size: 16,
                color: isOpen ? colors.accent : colors.fgSubtle,
              ),
            ),
          ],
        );
      },
    );

    final field = Material(
      color: isOpen
          ? colors.bgCanvas
          : (dense ? colors.bgSurface : colors.bgMuted),
      borderRadius: dense ? radii.smAll : radii.mdAll,
      child: InkWell(
        key: triggerKey,
        onTap: onTap,
        borderRadius: dense ? radii.smAll : radii.mdAll,
        child: AnimatedContainer(
          duration: context.tMotion.fast,
          curve: context.tMotion.enter,
          height: dense ? 28 : null,
          padding: EdgeInsets.symmetric(
            horizontal: dense ? 8 : spacing.s3,
            vertical: dense ? 0 : spacing.s2,
          ),
          decoration: BoxDecoration(
            borderRadius: dense ? radii.smAll : radii.mdAll,
            border: Border.all(color: borderColor, width: isOpen ? 1.5 : 1),
          ),
          child: content,
        ),
      ),
    );

    if (collapsed && !isOpen) {
      return AppTooltip(message: label, child: field);
    }
    return field;
  }
}

class _TriggerGlyph extends StatelessWidget {
  const _TriggerGlyph({
    required this.color,
    this.icon,
    this.leading,
    this.size = 18,
  });

  final IconData? icon;
  final Widget? leading;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (leading != null) {
      return IconTheme(
        data: IconThemeData(color: color, size: size),
        child: SizedBox(width: size, height: size, child: leading),
      );
    }
    return Icon(icon ?? AppIcons.folderOutlined, size: size, color: color);
  }
}

class _PickerOverlay extends StatelessWidget {
  const _PickerOverlay({
    required this.info,
    required this.placement,
    required this.collapsed,
    required this.menuTitle,
    required this.items,
    required this.footerItems,
    required this.loading,
    required this.onDismiss,
    required this.onSelect,
    required this.trigger,
    this.emptyLabel,
  });

  final OverlayChildLayoutInfo info;
  final AppSidebarPickerPlacement placement;
  final bool collapsed;
  final String menuTitle;
  final List<AppSidebarPickerItem> items;
  final List<AppSidebarPickerItem> footerItems;
  final bool loading;
  final String? emptyLabel;
  final VoidCallback onDismiss;
  final ValueChanged<AppSidebarPickerItem> onSelect;
  final Widget trigger;

  @override
  Widget build(BuildContext context) {
    final triggerSize = info.childSize;
    final origin = MatrixUtils.transformPoint(
      info.childPaintTransform,
      Offset.zero,
    );
    final menuWidth = placement == AppSidebarPickerPlacement.after
        ? 228.0
        : math.max(triggerSize.width, kSidebarPickerMinMenuWidth);

    final panel = _PickerPanel(
      width: menuWidth,
      menuTitle: menuTitle,
      items: items,
      footerItems: footerItems,
      loading: loading,
      emptyLabel: emptyLabel,
      onSelect: onSelect,
    );

    final liftedWidth = placement == AppSidebarPickerPlacement.after
        ? triggerSize.width + 8 + menuWidth
        : (triggerSize.width > menuWidth ? triggerSize.width : menuWidth);
    // A menu wider than its trigger (a narrow top-bar chip) shifts left so it
    // stays on screen. The replica keeps sitting over the real trigger.
    final maxLeft = info.overlaySize.width - liftedWidth - 8;
    final left = origin.dx > maxLeft ? math.max(8.0, maxLeft) : origin.dx;
    final replicaInset = math.max(0.0, origin.dx - left);

    final replica = Align(
      alignment: Alignment.topLeft,
      child: Padding(
        padding: EdgeInsets.only(left: replicaInset),
        child: SizedBox(
          width: triggerSize.width,
          height: triggerSize.height,
          child: trigger,
        ),
      ),
    );

    final lifted = switch (placement) {
      AppSidebarPickerPlacement.below => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [replica, const SizedBox(height: 8), panel],
      ),
      AppSidebarPickerPlacement.above => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [panel, const SizedBox(height: 8), replica],
      ),
      AppSidebarPickerPlacement.after => Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [replica, const SizedBox(width: 8), panel],
      ),
    };

    final shortcuts = CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): onDismiss},
      child: Focus(
        autofocus: true,
        child: Material(
          color: Colors.transparent,
          child: SizedBox(width: liftedWidth, child: lifted),
        ),
      ),
    );

    // Collapsed rail: open below the trigger and to the end of the rail so
    // the panel does not cover the first nav icon.
    final collapsedBelow =
        collapsed && placement == AppSidebarPickerPlacement.below;
    final panelLeft = collapsedBelow ? origin.dx + triggerSize.width + 8 : left;
    final panelTop = collapsedBelow
        ? origin.dy + triggerSize.height + 8
        : origin.dy;

    return SizedBox(
      width: info.overlaySize.width,
      height: info.overlaySize.height,
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              key: const ValueKey('sidebar-picker-barrier'),
              behavior: HitTestBehavior.opaque,
              onTap: onDismiss,
              child: ColoredBox(
                color: ZylvaniElevationTokens.scrim(
                  Theme.of(context).brightness,
                ),
              ),
            ),
          ),
          if (collapsedBelow) ...[
            Positioned(
              left: origin.dx,
              top: origin.dy,
              width: triggerSize.width,
              height: triggerSize.height,
              child: trigger,
            ),
            Positioned(
              left: panelLeft,
              top: panelTop,
              child: CallbackShortcuts(
                bindings: {
                  const SingleActivator(LogicalKeyboardKey.escape): onDismiss,
                },
                child: Focus(
                  autofocus: true,
                  child: Material(color: Colors.transparent, child: panel),
                ),
              ),
            ),
          ] else
            switch (placement) {
              AppSidebarPickerPlacement.below ||
              AppSidebarPickerPlacement.after => Positioned(
                left: left,
                top: origin.dy,
                child: shortcuts,
              ),
              AppSidebarPickerPlacement.above => Positioned(
                left: left,
                bottom:
                    info.overlaySize.height - (origin.dy + triggerSize.height),
                child: shortcuts,
              ),
            },
        ],
      ),
    );
  }
}

/// Narrowest a below/above menu gets, so labels like "All environments"
/// fit even when the trigger is a small chip.
const double kSidebarPickerMinMenuWidth = 200;

class _PickerPanel extends StatelessWidget {
  const _PickerPanel({
    required this.width,
    required this.menuTitle,
    required this.items,
    required this.footerItems,
    required this.loading,
    required this.onSelect,
    this.emptyLabel,
  });

  final double width;
  final String menuTitle;
  final List<AppSidebarPickerItem> items;
  final List<AppSidebarPickerItem> footerItems;
  final bool loading;
  final String? emptyLabel;
  final ValueChanged<AppSidebarPickerItem> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;

    return Material(
      key: const ValueKey('sidebar-picker-menu'),
      color: colors.bgMuted,
      elevation: 0,
      shadowColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: radii.mdAll,
        side: BorderSide(color: colors.borderStrong),
      ),
      child: Container(
        width: width,
        constraints: const BoxConstraints(maxHeight: 360),
        decoration: BoxDecoration(
          borderRadius: radii.mdAll,
          boxShadow: ZylvaniElevationTokens.forBrightness(
            Theme.of(context).brightness,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                spacing.s3,
                spacing.s3,
                spacing.s3,
                spacing.s2,
              ),
              child: AppText.labelSm(
                menuTitle.toUpperCase(),
                color: colors.fgSubtle,
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 300),
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  spacing.s1,
                  0,
                  spacing.s1,
                  spacing.s1,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (loading)
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: spacing.s3,
                          vertical: spacing.s3,
                        ),
                        child: AppText.labelSm(
                          'Loading…',
                          color: colors.fgMuted,
                        ),
                      )
                    else if (items.isEmpty && emptyLabel != null)
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: spacing.s3,
                          vertical: spacing.s3,
                        ),
                        child: AppText.labelSm(
                          emptyLabel!,
                          color: colors.fgMuted,
                        ),
                      )
                    else
                      for (final item in items)
                        _PickerRow(item: item, onSelect: onSelect),
                    if (footerItems.isNotEmpty) ...[
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: spacing.s1),
                        child: Divider(color: colors.border, height: 1),
                      ),
                      for (final item in footerItems)
                        _PickerRow(item: item, onSelect: onSelect),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PickerRow extends StatelessWidget {
  const _PickerRow({required this.item, required this.onSelect});

  final AppSidebarPickerItem item;
  final ValueChanged<AppSidebarPickerItem> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;
    final fg = item.selected ? colors.fg : colors.fgMuted;

    return Padding(
      padding: EdgeInsets.only(bottom: spacing.s1),
      child: Material(
        color: item.selected ? colors.bgSurface : Colors.transparent,
        borderRadius: radii.smAll,
        child: InkWell(
          onTap: () => onSelect(item),
          borderRadius: radii.smAll,
          hoverColor: colors.bgSurface,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: spacing.s2,
              vertical: spacing.s2,
            ),
            child: Row(
              children: [
                _RowGlyph(item: item, color: fg),
                SizedBox(width: spacing.s3),
                Expanded(
                  child: item.selected
                      ? AppText.bodyStrong(
                          item.label,
                          color: colors.fg,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        )
                      : AppText.body(
                          item.label,
                          color: colors.fg,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                ),
                SizedBox(
                  width: 18,
                  child: item.selected
                      ? Icon(AppIcons.check, size: 16, color: colors.accent)
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RowGlyph extends StatelessWidget {
  const _RowGlyph({required this.item, required this.color});

  final AppSidebarPickerItem item;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (item.leading != null) {
      return IconTheme(
        data: IconThemeData(color: color, size: 18),
        child: SizedBox(width: 18, height: 18, child: item.leading),
      );
    }
    if (item.icon != null) {
      return Icon(item.icon, size: 18, color: color);
    }
    return const SizedBox(width: 18, height: 18);
  }
}
