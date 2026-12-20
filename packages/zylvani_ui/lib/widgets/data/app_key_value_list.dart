import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Single key-value entry inside [AppKeyValueList].
@immutable
class AppKeyValueItem {
  const AppKeyValueItem({
    required this.label,
    required this.value,
    this.secret = false,
    this.copyable = false,
    this.monospace = false,
    this.badge,
    this.semanticsIdentifier,
  });

  final String label;
  final String value;
  final bool secret;
  final bool copyable;
  final bool monospace;
  final String? badge;
  final String? semanticsIdentifier;
}

/// Structured two-column Warm Obsidian metadata list for inspector drawers
/// and detail views, supporting tabular values, secret masking with reveal
/// toggle, and an animated `Copy` → `Copied` pill.
class AppKeyValueList extends StatelessWidget {
  const AppKeyValueList({
    super.key,
    required this.items,
    this.labelWidth = 148,
    this.onCopied,
    this.semanticsIdentifier,
  });

  final List<AppKeyValueItem> items;
  final double labelWidth;
  final ValueChanged<AppKeyValueItem>? onCopied;
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final isDark = theme.brightness == Brightness.dark;

    return ZylvaniTestSemantics(
      identifier: semanticsIdentifier ?? 'app-key-value-list',
      label: 'Metadata list',
      container: true,
      explicitChildNodes: true,
      child: Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.card),
          border: Border.all(
            color: isDark ? Colors.transparent : colors.borderSubtle,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Divider(height: 1, color: colors.borderSubtle),
                ),
              _KeyValueRow(
                item: items[i],
                labelWidth: labelWidth,
                onCopied: onCopied,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _KeyValueRow extends StatefulWidget {
  const _KeyValueRow({
    required this.item,
    required this.labelWidth,
    this.onCopied,
  });

  final AppKeyValueItem item;
  final double labelWidth;
  final ValueChanged<AppKeyValueItem>? onCopied;

  @override
  State<_KeyValueRow> createState() => _KeyValueRowState();
}

class _KeyValueRowState extends State<_KeyValueRow> {
  bool _revealed = false;
  bool _copied = false;
  Timer? _resetTimer;

  @override
  void dispose() {
    _resetTimer?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.item.value));
    widget.onCopied?.call(widget.item);
    if (!mounted) return;
    setState(() => _copied = true);
    _resetTimer?.cancel();
    _resetTimer = Timer(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final isDark = theme.brightness == Brightness.dark;

    final masked = widget.item.secret && !_revealed;
    final displayText = masked ? '••••••••••••' : widget.item.value;
    final valueStyle =
        (widget.item.monospace || widget.item.secret ? type.mono : type.body)
            .copyWith(
              color: masked ? colors.textSubtle : colors.text,
              fontWeight: FontWeight.w500,
              fontFeatures: const [FontFeature.tabularFigures()],
            );

    return ZylvaniTestSemantics(
      identifier: widget.item.semanticsIdentifier,
      label:
          '${widget.item.label}: ${masked ? 'Hidden value' : widget.item.value}',
      container: true,
      explicitChildNodes: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 420;
            final labelWidget = Text(
              widget.item.label,
              style: type.caption.copyWith(
                color: colors.textMuted,
                fontWeight: FontWeight.w500,
              ),
            );

            final valueContent = Row(
              children: [
                Expanded(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          displayText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: valueStyle,
                        ),
                      ),
                      if (widget.item.badge != null) ...[
                        const SizedBox(width: 8),
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: colors.raised,
                              borderRadius: BorderRadius.circular(
                                ZylvaniPrimitiveRadius.pill,
                              ),
                              border: Border.all(
                                color: isDark
                                    ? Colors.transparent
                                    : colors.borderSubtle,
                              ),
                            ),
                            child: Text(
                              widget.item.badge!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: type.captionStrong.copyWith(
                                color: colors.textMuted,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (widget.item.secret) ...[
                  const SizedBox(width: 8),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: _MiniActionPill(
                        label: _revealed ? 'Hide' : 'Reveal',
                        icon: _revealed
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        minWidth: 74,
                        semanticsIdentifier:
                            widget.item.semanticsIdentifier != null
                            ? '${widget.item.semanticsIdentifier}-reveal'
                            : null,
                        onTap: () => setState(() => _revealed = !_revealed),
                      ),
                    ),
                  ),
                ],
                if (widget.item.copyable) ...[
                  const SizedBox(width: 6),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: _MiniActionPill(
                        label: _copied ? 'Copied' : 'Copy',
                        icon: _copied
                            ? Icons.check_rounded
                            : Icons.content_copy_rounded,
                        highlighted: _copied,
                        minWidth: 76,
                        semanticsIdentifier:
                            widget.item.semanticsIdentifier != null
                            ? '${widget.item.semanticsIdentifier}-copy'
                            : null,
                        onTap: _copy,
                      ),
                    ),
                  ),
                ],
              ],
            );

            if (compact) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  labelWidget,
                  const SizedBox(height: 6),
                  valueContent,
                ],
              );
            }

            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(width: widget.labelWidth, child: labelWidget),
                const SizedBox(width: 12),
                Expanded(child: valueContent),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MiniActionPill extends StatefulWidget {
  const _MiniActionPill({
    required this.label,
    required this.icon,
    required this.onTap,
    this.highlighted = false,
    this.minWidth,
    this.semanticsIdentifier,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool highlighted;
  final double? minWidth;
  final String? semanticsIdentifier;

  @override
  State<_MiniActionPill> createState() => _MiniActionPillState();
}

class _MiniActionPillState extends State<_MiniActionPill> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final duration = zylvaniReduceMotionOf(context)
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast;

    final bg = widget.highlighted
        ? colors.success.withValues(alpha: 0.14)
        : (_hovered ? colors.hoverOverlay : colors.raised);
    final fg = widget.highlighted
        ? colors.success
        : (_hovered ? colors.text : colors.textMuted);

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier,
      label: widget.label,
      button: true,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowHoverHighlight: (v) {
          if (_hovered != v) setState(() => _hovered = v);
        },
        onShowFocusHighlight: (v) {
          if (_focused != v) setState(() => _focused = v);
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap();
              return null;
            },
          ),
        },
        child: KeyboardFocusRing(
          radius: BorderRadius.circular(ZylvaniPrimitiveRadius.pill),
          focused: _focused,
          child: GestureDetector(
            onTap: widget.onTap,
            child: AnimatedContainer(
              duration: duration,
              curve: ZylvaniPrimitiveMotion.emphasizedCurve,
              constraints: widget.minWidth != null
                  ? BoxConstraints(minWidth: widget.minWidth!)
                  : null,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(
                  ZylvaniPrimitiveRadius.pill,
                ),
              ),
              child: AnimatedSwitcher(
                duration: duration,
                switchInCurve: ZylvaniPrimitiveMotion.emphasizedCurve,
                switchOutCurve: ZylvaniPrimitiveMotion.emphasizedCurve,
                child: Row(
                  key: ValueKey(widget.label),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(widget.icon, size: 13, color: fg),
                    const SizedBox(width: 5),
                    Text(
                      widget.label,
                      style: type.captionStrong.copyWith(
                        color: fg,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
