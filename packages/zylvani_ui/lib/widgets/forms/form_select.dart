import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/zylvani_tokens.dart';
import '../../theme/tokens/breakpoints.dart';
import '../../theme/tokens/measure.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../layout/zylvani_layout.dart';
import '../layout/zylvani_popover.dart';
import 'form_field_frame.dart';
import 'form_models.dart';
import '../overlays/app_tooltip.dart';

/// Single-select over a [FormOption] list: field or compact inline trigger.
///
/// Desktop (≥ [ZylvaniBreakpoints.navigationPhoneMax]) opens a
/// [ZylvaniPopoverPanel] menu; phone opens a bottom sheet with 44-tall rows.
/// Catalogue demos pass [forcedStates] and [open]. No [AppDropdown], no
/// Material ripples. Trigger height is [ZylvaniSpacing.controlMd] or
/// [ZylvaniSpacing.hitTarget] below 600.
class FormSelect extends StatefulWidget {
  const FormSelect({
    super.key,
    required this.options,
    this.value,
    this.onChanged,
    this.label = '',
    this.hint,
    this.helpText,
    this.errorText,
    this.required = false,
    this.enabled = true,
    this.loading = false,
    this.inline = false,
    this.disabledTooltip,
    this.open = false,
    this.forcedStates,
    this.semanticsIdentifier,
  });

  final List<FormOption> options;

  /// Selected option [FormOption.id], or null when empty.
  final String? value;

  final ValueChanged<String>? onChanged;

  /// Stacked label for the field variant. Ignored when [inline] is true.
  final String label;

  final String? hint;
  final String? helpText;
  final String? errorText;
  final bool required;
  final bool enabled;

  /// Async options / validating — spinner on the trigger.
  final bool loading;

  /// Compact sentence select (`Fire when A is [above]`): no field frame.
  final bool inline;

  /// Why the whole control is disabled.
  final String? disabledTooltip;

  /// Catalogue / controlled: keep the menu painted open (inline under the
  /// trigger, no overlay — stacked demos stay in their own stage).
  final bool open;

  /// Catalogue-only: hovered, focused, pressed (open look), selected,
  /// disabled, error.
  final Set<WidgetState>? forcedStates;

  /// Stable walk locator on the trigger.
  final String? semanticsIdentifier;

  @override
  State<FormSelect> createState() => _FormSelectState();
}

class _FormSelectState extends State<FormSelect> {
  final MenuController _menu = MenuController();
  var _sheetOpen = false;

  @override
  void initState() {
    super.initState();
    if (widget.open) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _syncForcedOpen();
      });
    }
  }

  @override
  void didUpdateWidget(covariant FormSelect oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.open != oldWidget.open) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _syncForcedOpen();
      });
    }
  }

  bool get _phone {
    return MediaQuery.sizeOf(context).width <
        ZylvaniBreakpoints.navigationPhoneMax;
  }

  bool get _isOpen => widget.open || _menu.isOpen || _sheetOpen;

  bool get _disabled {
    final forced = widget.forcedStates ?? const <WidgetState>{};
    return !widget.enabled || forced.contains(WidgetState.disabled);
  }

  FormOption? get _selected {
    final id = widget.value;
    if (id == null) return null;
    for (final o in widget.options) {
      if (o.id == id) return o;
    }
    return null;
  }

  String get _triggerLabel {
    final selected = _selected;
    if (selected != null) return selected.label;
    final hint = widget.hint?.trim();
    if (hint != null && hint.isNotEmpty) return hint;
    return 'Select';
  }

  void _syncForcedOpen() {
    if (widget.open) return;
    if (_menu.isOpen && !_sheetOpen) _menu.close();
  }

  void _toggle() {
    if (_disabled || widget.loading) return;
    if (_phone) {
      _openSheet();
      return;
    }
    if (_menu.isOpen) {
      _menu.close();
    } else {
      _menu.open();
    }
  }

  Future<void> _openSheet() async {
    if (_sheetOpen) return;
    setState(() => _sheetOpen = true);
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Align(
          alignment: Alignment.bottomCenter,
          child: Material(
            color: colors.bgRaised,
            borderRadius: BorderRadius.vertical(top: Radius.circular(radii.lg)),
            clipBehavior: Clip.antiAlias,
            child: SafeArea(
              top: false,
              child: _SelectMenuBody(
                options: widget.options,
                idPrefix: widget.semanticsIdentifier,
                value: widget.value,
                phone: true,
                onSelect: (id) {
                  Navigator.of(sheetContext).pop();
                  _select(id);
                },
              ),
            ),
          ),
        );
      },
    );
    if (mounted) {
      setState(() => _sheetOpen = false);
    }
  }

  void _select(String id) {
    widget.onChanged?.call(id);
    if (_menu.isOpen) _menu.close();
  }

  @override
  Widget build(BuildContext context) {
    final forced = widget.forcedStates ?? const <WidgetState>{};
    final showError =
        widget.errorText != null || forced.contains(WidgetState.error);

    final trigger = _SelectTrigger(
      label: _triggerLabel,
      fieldLabel: widget.label,
      semanticsIdentifier: widget.semanticsIdentifier,
      empty: _selected == null,
      open: _isOpen || forced.contains(WidgetState.pressed),
      loading: widget.loading,
      enabled: widget.enabled,
      inline: widget.inline,
      error: showError,
      forcedStates: forced,
      onPressed: _disabled || widget.loading ? null : _toggle,
    );

    Widget control;
    if (widget.open) {
      control = Column(
        crossAxisAlignment: widget.inline
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          trigger,
          SizedBox(height: context.zylvaniSpacing.s2),
          ZylvaniPopoverPanel(
            maxWidth: widget.inline ? null : ZylvaniMeasure.field,
            shadowRoom: false,
            child: _SelectMenuBody(
              options: widget.options,
              idPrefix: widget.semanticsIdentifier,
              value: widget.value,
              phone: _phone,
              onSelect: _select,
            ),
          ),
        ],
      );
    } else {
      control = MenuAnchor(
        controller: _menu,
        consumeOutsideTap: true,
        style: zylvaniPopoverMenuStyle,
        onClose: () {
          if (mounted) setState(() {});
        },
        onOpen: () {
          if (mounted) setState(() {});
        },
        builder: (context, controller, child) => trigger,
        menuChildren: [
          ZylvaniPopoverPanel(
            maxWidth: widget.inline ? null : ZylvaniMeasure.field,
            child: _SelectMenuBody(
              options: widget.options,
              idPrefix: widget.semanticsIdentifier,
              value: widget.value,
              phone: false,
              onSelect: _select,
            ),
          ),
        ],
      );
    }

    if (widget.inline) {
      Widget inline = control;
      if (_disabled && widget.disabledTooltip != null) {
        inline = AppTooltip(message: widget.disabledTooltip!, child: inline);
      }
      return inline;
    }

    Widget framed = FormFieldFrame(
      label: widget.label,
      labelOnControl: true,
      required: widget.required,
      helpText: widget.helpText,
      errorText: widget.errorText,
      enabled: widget.enabled,
      forcedStates: forced.isEmpty ? null : forced,
      child: control,
    );

    if (_disabled && widget.disabledTooltip != null) {
      framed = AppTooltip(message: widget.disabledTooltip!, child: framed);
    }

    return framed;
  }
}

class _SelectTrigger extends StatelessWidget {
  const _SelectTrigger({
    required this.label,
    required this.empty,
    required this.open,
    required this.loading,
    required this.enabled,
    required this.inline,
    required this.error,
    required this.forcedStates,
    required this.onPressed,
    this.fieldLabel = '',
    this.semanticsIdentifier,
  });

  final String label;
  final String fieldLabel;
  final String? semanticsIdentifier;
  final bool empty;
  final bool open;
  final bool loading;
  final bool enabled;
  final bool inline;
  final bool error;
  final Set<WidgetState> forcedStates;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;

    final disabled =
        !enabled ||
        forcedStates.contains(WidgetState.disabled) ||
        onPressed == null;
    final hovered = forcedStates.contains(WidgetState.hovered);
    final showFocus = forcedStates.contains(WidgetState.focused);
    final isSelected = open || forcedStates.contains(WidgetState.selected);

    final phone =
        MediaQuery.sizeOf(context).width <
        ZylvaniBreakpoints.navigationPhoneMax;
    final height = phone ? spacing.hitTarget : spacing.controlMd;

    final Color fill;
    if (disabled) {
      fill = colors.bgSurface;
    } else if (isSelected) {
      fill = colors.stateSelected;
    } else if (hovered) {
      fill = colors.stateHover;
    } else {
      fill = colors.bgSurface;
    }

    final fg = disabled
        ? colors.fgDisabled
        : empty
        ? colors.fgMuted
        : colors.fg;
    final muted = disabled ? colors.fgDisabled : colors.fgMuted;

    final Color borderColor;
    if (error) {
      borderColor = colors.danger;
    } else if (disabled) {
      borderColor = colors.border;
    } else if (empty) {
      borderColor = colors.borderControl;
    } else {
      borderColor = colors.border;
    }

    final radius = radii.smAll;

    final labelText = Text(
      label,
      style: typography.label.copyWith(color: fg),
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
    );
    final trailing = loading
        ? SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(strokeWidth: 2, color: muted),
          )
        : Icon(AppIcons.expandMore, size: 16, color: muted);

    final content = Row(
      mainAxisSize: inline ? MainAxisSize.min : MainAxisSize.max,
      children: [
        if (inline) labelText else Expanded(child: labelText),
        SizedBox(width: spacing.s1),
        trailing,
      ],
    );

    Widget box = Material(
      color: fill,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: borderColor),
      ),
      child: InkWell(
        onTap: onPressed,
        borderRadius: radius,
        splashFactory: NoSplash.splashFactory,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        focusColor: Colors.transparent,
        hoverColor: context.zylvaniHoverEnabled ? null : Colors.transparent,
        overlayColor: ZylvaniStates.overlay(colors),
        child: KeyboardFocusRing(
          radius: radius,
          forced: showFocus,
          child: SizedBox(
            height: height,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: spacing.s2),
              child: Align(
                alignment: Alignment.centerLeft,
                // Name and value are on the trigger node below.
                child: ExcludeSemantics(child: content),
              ),
            ),
          ),
        ),
      ),
    );

    if (inline) {
      box = IntrinsicWidth(child: box);
    } else {
      box = SizedBox(width: double.infinity, child: box);
    }

    final named = fieldLabel.isNotEmpty;
    return Semantics(
      button: true,
      enabled: !disabled,
      expanded: open,
      identifier: semanticsIdentifier,
      label: named ? fieldLabel : label,
      value: named && !empty ? label : null,
      onTap: onPressed,
      child: box,
    );
  }
}

class _SelectMenuBody extends StatelessWidget {
  const _SelectMenuBody({
    required this.options,
    required this.value,
    required this.phone,
    required this.onSelect,
    this.idPrefix,
  });

  final List<FormOption> options;

  /// Trigger id; each option gets `<idPrefix>-option-<option id>`.
  final String? idPrefix;
  final String? value;
  final bool phone;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;
    final colors = context.zylvaniColors;

    if (options.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(
          horizontal: spacing.s3,
          vertical: spacing.s3,
        ),
        child: Text(
          'No options',
          style: typography.label.copyWith(color: colors.fgMuted),
        ),
      );
    }

    return Semantics(
      // Flutter 3.50 has no listbox/option roles: menu + menuItemRadio is
      // the closest single-select pattern (aria menu / menuitemradio).
      container: true,
      explicitChildNodes: true,
      role: SemanticsRole.menu,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: spacing.s1),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final option in options)
              _SelectOptionRow(
                option: option,
                selected: option.id == value,
                phone: phone,
                onPressed: option.enabled ? () => onSelect(option.id) : null,
                semanticsIdentifier: idPrefix == null
                    ? null
                    : '$idPrefix-option-${option.id}',
              ),
          ],
        ),
      ),
    );
  }
}

class _SelectOptionRow extends StatelessWidget {
  const _SelectOptionRow({
    required this.option,
    required this.selected,
    required this.phone,
    required this.onPressed,
    this.semanticsIdentifier,
  });

  final FormOption option;
  final bool selected;
  final bool phone;
  final VoidCallback? onPressed;
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;
    final typography = context.zylvaniTypography;
    final height = phone ? ZylvaniMeasure.hitTarget : spacing.controlMd;
    final disabled = onPressed == null;

    final fill = selected ? colors.stateSelected : Colors.transparent;
    final fg = disabled ? colors.fgDisabled : colors.fg;

    Widget row = Padding(
      padding: EdgeInsets.symmetric(horizontal: spacing.s1),
      child: Material(
        color: fill,
        borderRadius: radii.smAll,
        child: InkWell(
          onTap: onPressed,
          borderRadius: radii.smAll,
          splashFactory: NoSplash.splashFactory,
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          focusColor: Colors.transparent,
          hoverColor: context.zylvaniHoverEnabled ? null : Colors.transparent,
          overlayColor: ZylvaniStates.overlay(colors),
          child: KeyboardFocusRing(
            radius: radii.smAll,
            child: SizedBox(
              height: height,
              width: double.infinity,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: spacing.s2),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    option.label,
                    style:
                        (selected
                                ? typography.label.copyWith(
                                    fontWeight: FontWeight.w600,
                                  )
                                : typography.label)
                            .copyWith(color: fg),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (disabled && option.disabledReason != null) {
      row = AppTooltip(message: option.disabledReason!, child: row);
    }

    // One node per option: radio-in-menu role, checked/selected state, the
    // option id and the select action. The visible label merges in as name.
    // MergeSemantics folds the InkWell's focus node in, so the option is one
    // node with name, state, id, tap and focus (control plus own caption).
    return MergeSemantics(
      child: Semantics(
        role: SemanticsRole.menuItemRadio,
        checked: selected,
        selected: selected,
        inMutuallyExclusiveGroup: true,
        enabled: !disabled,
        identifier: semanticsIdentifier,
        onTap: onPressed,
        child: row,
      ),
    );
  }
}
