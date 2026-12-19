import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../../theme/tokens/measure.dart';

/// Width used when [AppDropdown] is placed where the width is unbounded.
const double kAppDropdownUnboundedWidth = ZylvaniMeasure.range;

@Deprecated('Use AppSelect instead; will be removed in v1.0.0.')
class AppDropdown<T> extends StatelessWidget {
  const AppDropdown({
    super.key,
    required this.items,
    required this.onChanged,
    this.value,
    this.label,
    this.hint,
    this.itemLabel,

    /// Stable walk locator, e.g. `settings-env-dropdown`.
    this.semanticsIdentifier,
  });

  final List<T> items;
  final T? value;
  final ValueChanged<T?> onChanged;
  final String? label;
  final String? hint;
  final String Function(T)? itemLabel;

  /// Playwright walk id (kebab-case).
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final column = _column(context);
        // DropdownMenu.expandedInsets fills the parent width. In an unbounded
        // slot (e.g. Section.trailing, a Row child) that is infinite and the
        // layout fails, so fall back to a fixed width there.
        if (constraints.hasBoundedWidth) return column;
        return SizedBox(width: kAppDropdownUnboundedWidth, child: column);
      },
    );
  }

  Widget _column(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final typography = context.zylvaniTypography;
    final spacing = context.zylvaniSpacing;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          Text(label!, style: typography.labelSm),
          SizedBox(height: spacing.s1),
        ],
        Theme(
          data: Theme.of(context).copyWith(
            visualDensity: VisualDensity.compact,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: SizedBox(
            height: ZylvaniSpace.xl,
            child: _menu(colors, radii, typography),
          ),
        ),
      ],
    );
  }

  Widget _menu(
    ZylvaniColors colors,
    ZylvaniRadii radii,
    ZylvaniTypography typography,
  ) {
    final decoration = InputDecorationTheme(
      isDense: true,
      filled: true,
      fillColor: colors.bgMuted,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: ZylvaniSpace.sm,
        vertical: 0,
      ),
      constraints: const BoxConstraints.tightFor(height: ZylvaniSpace.xl),
      border: OutlineInputBorder(
        borderRadius: radii.mdAll,
        borderSide: BorderSide(color: colors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: radii.mdAll,
        borderSide: BorderSide(color: colors.border),
      ),
    );
    final entries = [
      for (final item in items)
        DropdownMenuEntry<T>(
          value: item,
          label: itemLabel?.call(item) ?? item.toString(),
        ),
    ];
    final id = semanticsIdentifier;
    if (id == null) {
      return DropdownMenu<T>(
        initialSelection: value,
        hintText: hint,
        textStyle: typography.labelSm,
        expandedInsets: EdgeInsets.zero,
        inputDecorationTheme: decoration,
        dropdownMenuEntries: entries,
        onSelected: onChanged,
      );
    }
    final spoken = value == null
        ? (hint ?? label ?? '')
        : (itemLabel?.call(value as T) ?? value.toString());
    return _IdentifiedDropdownMenu<T>(
      identifier: id,
      spoken: spoken,
      fieldLabel: label,
      initialSelection: value,
      hintText: hint,
      textStyle: typography.labelSm,
      decoration: decoration,
      entries: entries,
      onSelected: onChanged,
    );
  }
}

class _IdentifiedDropdownMenu<T> extends StatefulWidget {
  const _IdentifiedDropdownMenu({
    required this.identifier,
    required this.spoken,
    this.fieldLabel,
    required this.initialSelection,
    required this.hintText,
    required this.textStyle,
    required this.decoration,
    required this.entries,
    required this.onSelected,
  });

  final String identifier;
  final String spoken;
  final String? fieldLabel;
  final T? initialSelection;
  final String? hintText;
  final TextStyle? textStyle;
  final InputDecorationTheme decoration;
  final List<DropdownMenuEntry<T>> entries;
  final ValueChanged<T?> onSelected;

  @override
  State<_IdentifiedDropdownMenu<T>> createState() =>
      _IdentifiedDropdownMenuState<T>();
}

class _IdentifiedDropdownMenuState<T>
    extends State<_IdentifiedDropdownMenu<T>> {
  final _controller = MenuController();
  final _focusNode = FocusNode(debugLabel: 'AppDropdown');

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_refresh);
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_refresh)
      ..dispose();
    super.dispose();
  }

  // DropdownMenu has no open/close callbacks; re-read MenuController.isOpen
  // after anything that can open or close it (open action, selection, focus
  // change, outside tap, Escape) so the expanded flag stays true to the UI.
  void _refresh() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  void _open() {
    _focusNode.requestFocus();
    _controller.open();
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final menu = DropdownMenu<T>(
      selectOnly: true,
      menuController: _controller,
      focusNode: _focusNode,
      initialSelection: widget.initialSelection,
      hintText: widget.hintText,
      textStyle: widget.textStyle,
      expandedInsets: EdgeInsets.zero,
      inputDecorationTheme: widget.decoration,
      dropdownMenuEntries: widget.entries,
      onSelected: (value) {
        widget.onSelected(value);
        _refresh();
      },
    );
    final named = widget.fieldLabel != null;
    return Semantics(
      identifier: widget.identifier,
      button: true,
      expanded: _controller.isOpen,
      label: widget.fieldLabel ?? widget.spoken,
      value: named && widget.spoken.isNotEmpty ? widget.spoken : null,
      onTap: _open,
      onFocus: _focusNode.requestFocus,
      child: TapRegion(
        onTapOutside: (_) => _refresh(),
        child: Focus(
          canRequestFocus: false,
          skipTraversal: true,
          onKeyEvent: (_, _) {
            _refresh();
            return KeyEventResult.ignored;
          },
          child: ExcludeSemantics(child: menu),
        ),
      ),
    );
  }
}
