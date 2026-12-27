import 'package:flutter/material.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../buttons/keyboard_focus_ring.dart';
import 'copy_icon_button.dart';
import '../overlays/app_tooltip.dart';

/// Shortens [value] in the middle with an ellipsis so both ends stay
/// recognisable (commit SHAs, snapshot IDs, key prefixes).
///
/// Returns [value] unchanged when it already fits or [maxChars] is too small
/// to be useful.
String middleEllipsis(String value, int maxChars) {
  if (maxChars < 5 || value.length <= maxChars) return value;
  final keep = maxChars - 1;
  final head = (keep / 2).ceil();
  final tail = keep - head;
  return '${value.substring(0, head)}…${value.substring(value.length - tail)}';
}

/// Compact monospace pill for IDs, commit SHAs, slugs, snapshot IDs, and key
/// prefixes, with an optional label prefix, optional middle truncation, an
/// optional [onTap] (for example to open a commit), and an inline
/// [CopyIconButton].
///
/// Truncation only affects what is displayed: the copy button and [onTap]
/// always work with the full [value].
class AppIdChip extends StatefulWidget {
  const AppIdChip({
    super.key,
    required this.value,
    this.label,
    this.displayValue,
    this.truncateMiddle,
    this.onTap,
    this.tapTooltip,
    this.showCopy = true,
    this.copyTooltip,
    this.successMessage = 'Copied',
    this.semanticsIdentifier,
  });

  /// Full identifier. Always the value copied by the copy button.
  final String value;

  /// Optional quiet prefix shown before the value, e.g. `commit` or `sha256`.
  final String? label;

  /// Optional explicit display text instead of [value].
  final String? displayValue;

  /// When set, the displayed value is middle-truncated to this many
  /// characters. Ignored when [displayValue] is set.
  final int? truncateMiddle;

  /// Optional tap handler on the pill (not the copy button).
  final VoidCallback? onTap;

  /// Tooltip shown when [onTap] is set.
  final String? tapTooltip;

  /// Shows the inline copy button inside the pill.
  final bool showCopy;

  /// Defaults to `Copy <label>` or `Copy` when there is no label.
  final String? copyTooltip;

  final String successMessage;
  final String? semanticsIdentifier;

  @override
  State<AppIdChip> createState() => _AppIdChipState();
}

class _AppIdChipState extends State<AppIdChip> {
  bool _hovered = false;
  bool _focused = false;

  String get _display {
    if (widget.displayValue != null) return widget.displayValue!;
    final max = widget.truncateMiddle;
    return max == null ? widget.value : middleEllipsis(widget.value, max);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final radii = context.zylvaniRadii;
    final type = context.zylvaniTypography;
    final interactive = widget.onTap != null;
    final radius = radii.fullAll;
    final label = widget.label?.trim() ?? '';

    Widget body = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label.isNotEmpty) ...[
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: type.caption.copyWith(color: colors.fgSubtle),
            ),
          ),
          const SizedBox(width: 6),
        ],
        Flexible(
          child: Text(
            _display,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: type.monoSm.copyWith(
              color: interactive && (_hovered || _focused)
                  ? colors.accentFg
                  : colors.fg,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );

    body = Padding(
      padding: EdgeInsets.only(
        left: 10,
        right: widget.showCopy ? 2 : 10,
        top: 3,
        bottom: 3,
      ),
      child: body,
    );

    if (interactive) {
      body = ZylvaniTestSemantics(
        identifier: widget.semanticsIdentifier ?? 'app-id-chip',
        label: label.isEmpty ? widget.value : '$label ${widget.value}',
        button: true,
        child: FocusableActionDetector(
          mouseCursor: SystemMouseCursors.click,
          onShowHoverHighlight: (v) => setState(() => _hovered = v),
          onShowFocusHighlight: (v) => setState(() => _focused = v),
          actions: <Type, Action<Intent>>{
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                widget.onTap?.call();
                return null;
              },
            ),
          },
          child: KeyboardFocusRing(
            radius: radius,
            focused: _focused,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.onTap,
              child: body,
            ),
          ),
        ),
      );
      if (widget.tapTooltip != null) {
        body = AppTooltip(message: widget.tapTooltip!, child: body);
      }
    } else {
      body = ZylvaniTestSemantics(
        identifier: widget.semanticsIdentifier ?? 'app-id-chip',
        label: label.isEmpty ? widget.value : '$label ${widget.value}',
        child: body,
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: interactive && _hovered ? colors.stateHover : colors.bgMuted,
        borderRadius: radius,
        border: Border.all(color: colors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: body),
          if (widget.showCopy)
            CopyIconButton(
              text: widget.value,
              tooltip:
                  widget.copyTooltip ??
                  (label.isEmpty ? 'Copy' : 'Copy $label'),
              successMessage: widget.successMessage,
            ),
        ],
      ),
    );
  }
}
