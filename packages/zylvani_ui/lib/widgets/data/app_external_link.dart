import 'package:flutter/material.dart';

import '../../foundation/app_icons.dart';
import '../../foundation/zylvani_semantics.dart';
import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../buttons/keyboard_focus_ring.dart';
import 'copy_icon_button.dart';
import '../overlays/app_tooltip.dart';

/// Inline external link: a crisp label (or the URL itself), a subtle
/// open-in-new-tab glyph, and an optional inline [CopyIconButton] that copies
/// the full [url].
///
/// The library stays pure Flutter, so opening is delegated to [onOpen]. Apps
/// plug in `url_launcher`, `window.open`, or their own router there. When
/// [onOpen] is null the label renders as plain, non-interactive text while the
/// copy button still works.
class AppExternalLink extends StatefulWidget {
  const AppExternalLink({
    super.key,
    required this.url,
    this.label,
    this.onOpen,
    this.showCopy = true,
    this.showIcon = true,
    this.mono = false,
    this.maxLines = 1,
    this.openTooltip,
    this.copyTooltip = 'Copy link',
    this.successMessage = 'Link copied',
    this.semanticsIdentifier,
  });

  /// Full destination URL. Always the value copied by the copy button.
  final String url;

  /// Visible label. Defaults to [url] when null or empty.
  final String? label;

  /// Called when the label or open icon is activated (tap or keyboard).
  final VoidCallback? onOpen;

  /// Shows the inline copy button after the link.
  final bool showCopy;

  /// Shows the subtle open-in-new-tab glyph after the label.
  final bool showIcon;

  /// Renders the label in monospace (useful when the label is the URL).
  final bool mono;

  final int maxLines;

  /// Tooltip on the link. Defaults to `Open <label> in a new tab`.
  final String? openTooltip;

  final String copyTooltip;
  final String successMessage;
  final String? semanticsIdentifier;

  @override
  State<AppExternalLink> createState() => _AppExternalLinkState();
}

class _AppExternalLinkState extends State<AppExternalLink> {
  bool _hovered = false;
  bool _focused = false;

  String get _label {
    final label = widget.label?.trim() ?? '';
    return label.isEmpty ? widget.url : label;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final type = context.zylvaniTypography;
    final interactive = widget.onOpen != null;
    final emphasized = interactive && (_hovered || _focused);
    final color = interactive ? colors.accentFg : colors.fg;
    final base = widget.mono ? type.monoSm : type.body;
    final style = base.copyWith(
      color: color,
      decoration: emphasized ? TextDecoration.underline : TextDecoration.none,
      decorationColor: color,
    );

    Widget label = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            _label,
            style: style,
            maxLines: widget.maxLines,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (widget.showIcon) ...[
          const SizedBox(width: 4),
          Icon(AppIcons.openInNew, size: 13, color: color),
        ],
      ],
    );

    if (interactive) {
      label = ZylvaniTestSemantics(
        identifier: widget.semanticsIdentifier ?? 'app-external-link',
        label: _label,
        hint: 'Opens in a new tab',
        button: false,
        child: Semantics(
          link: true,
          child: AppTooltip(
            message: widget.openTooltip ?? 'Open $_label in a new tab',
            child: FocusableActionDetector(
              mouseCursor: SystemMouseCursors.click,
              onShowHoverHighlight: (v) => setState(() => _hovered = v),
              onShowFocusHighlight: (v) => setState(() => _focused = v),
              actions: <Type, Action<Intent>>{
                ActivateIntent: CallbackAction<ActivateIntent>(
                  onInvoke: (_) {
                    widget.onOpen?.call();
                    return null;
                  },
                ),
              },
              child: KeyboardFocusRing(
                radius: BorderRadius.circular(context.zylvaniRadii.xs),
                focused: _focused,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onOpen,
                  child: label,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: label),
        if (widget.showCopy)
          CopyIconButton(
            text: widget.url,
            tooltip: widget.copyTooltip,
            successMessage: widget.successMessage,
          ),
      ],
    );
  }
}
