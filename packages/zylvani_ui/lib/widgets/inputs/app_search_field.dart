import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';

import '../../foundation/zylvani_layout_size.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/tokens/measure.dart';
import '../layout/zylvani_layout.dart';
import 'app_text_field.dart';

class AppSearchField extends StatelessWidget {
  const AppSearchField({
    super.key,
    this.controller,
    this.hint = 'Search…',
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.autofocus = false,
    this.shortcut,
    this.size,
    this.forcedStates,

    /// Stable walk locator, e.g. `issues-list-search`.
    this.semanticsIdentifier,
    this.semanticsLabel,
  });

  final TextEditingController? controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;
  final bool autofocus;

  /// Keyboard hint shown on the right while the field is empty, such as `/`.
  final String? shortcut;

  /// Control-height token for a search that sits in a chip or button row
  /// (`sm` = 28 desktop, 36 touch). Null keeps the form-field height.
  final ZylvaniControlSize? size;

  /// Catalogue-only states (hover, focused, disabled, error).
  final Set<WidgetState>? forcedStates;

  /// Playwright walk id (kebab-case).
  final String? semanticsIdentifier;

  /// Accessible name of the field; defaults to [hint].
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final submit = onSubmitted;
    final size = this.size;
    final height = size == null
        ? null
        : context.zylvaniWindowLayout.controlHeight(size);
    final iconBox = height == null
        ? null
        : BoxConstraints(minWidth: height + 4, minHeight: 0);
    return AppTextField(
      height: height,
      prefixIconConstraints: iconBox,
      controller: controller,
      hint: hint,
      semanticsIdentifier: semanticsIdentifier,
      semanticsLabel: semanticsLabel ?? hint,
      onChanged: onChanged,
      onSubmitted: submit,
      textInputAction: submit == null ? null : TextInputAction.search,
      autofocus: autofocus,
      forcedStates: forcedStates,
      prefixIcon: Icon(AppIcons.search, size: 18, color: colors.fgMuted),
      suffixIconConstraints: BoxConstraints(
        minWidth: 0,
        minHeight: height == null ? ZylvaniSpace.xl : 0,
      ),
      suffixIcon: _SearchSuffix(
        controller: controller,
        color: colors.fgMuted,
        onClear: onClear,
        shortcut: shortcut,
        compact: height != null,
        clearIdentifier: semanticsIdentifier == null
            ? null
            : '${semanticsIdentifier!}-clear',
      ),
    );
  }
}

class _SearchSuffix extends StatelessWidget {
  const _SearchSuffix({
    required this.color,
    this.controller,
    this.onClear,
    this.shortcut,
    this.compact = false,
    this.clearIdentifier,
  });

  final TextEditingController? controller;
  final Color color;
  final bool compact;
  final VoidCallback? onClear;
  final String? shortcut;
  final String? clearIdentifier;

  @override
  Widget build(BuildContext context) {
    final controller = this.controller;
    if (controller == null) {
      return _actions(showClear: onClear != null, text: '');
    }
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        return _actions(
          showClear: onClear != null && value.text.isNotEmpty,
          text: value.text,
        );
      },
    );
  }

  Widget _actions({required bool showClear, required String text}) {
    final hint = shortcut;
    if (!showClear && (hint == null || text.isNotEmpty)) {
      return const SizedBox.shrink();
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hint != null && text.isEmpty)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: color.withValues(alpha: 0.4)),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Text(hint, style: TextStyle(color: color, fontSize: 12)),
              ),
            ),
          ),
        if (showClear)
          MergeSemantics(
            child: Semantics(
              identifier: clearIdentifier,
              child: IconButton(
                tooltip: 'Clear',
                onPressed: onClear,
                icon: Icon(AppIcons.close, size: 16, color: color),
                visualDensity: compact ? VisualDensity.compact : null,
                constraints: compact
                    ? const BoxConstraints.tightFor(width: 24, height: 24)
                    : null,
                padding: compact ? EdgeInsets.zero : null,
                style: compact
                    ? const ButtonStyle(
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      )
                    : null,
              ),
            ),
          ),
      ],
    );
  }
}
