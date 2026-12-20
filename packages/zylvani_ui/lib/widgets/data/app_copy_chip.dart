import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Compact inline copyable ID/token/URL pill with monospace typography,
/// 180ms hover fill, :focus-visible ring, and animated Copy -> Copied morph.
class AppCopyChip extends StatefulWidget {
  const AppCopyChip({
    super.key,
    required this.value,
    this.displayLabel,
    this.prefixIcon,
    this.copiedDuration = const Duration(milliseconds: 1800),
    this.onCopied,
    this.semanticsIdentifier,
  });

  /// Exact string copied to the system clipboard on tap.
  final String value;

  /// Optional shortened display label (defaults to [value]).
  final String? displayLabel;

  /// Optional leading icon inside the pill.
  final IconData? prefixIcon;

  /// Duration to show the "Copied" confirmation state.
  final Duration copiedDuration;

  /// Optional callback fired after copying to clipboard.
  final VoidCallback? onCopied;

  final String? semanticsIdentifier;

  @override
  State<AppCopyChip> createState() => _AppCopyChipState();
}

class _AppCopyChipState extends State<AppCopyChip> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;
  bool _copied = false;
  Timer? _resetTimer;

  @override
  void dispose() {
    _resetTimer?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.value));
    widget.onCopied?.call();
    _resetTimer?.cancel();
    if (!mounted) return;
    setState(() => _copied = true);
    _resetTimer = Timer(widget.copiedDuration, () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final duration = zylvaniReduceMotionOf(context)
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast;

    final bg = _copied
        ? colors.successBg
        : (_pressed
              ? colors.raised
              : (_hovered ? colors.hoverOverlay : colors.surface));

    final borderColor = _copied
        ? colors.success.withValues(alpha: 0.45)
        : (_hovered ? colors.border : colors.borderSubtle);

    final label = widget.displayLabel ?? widget.value;
    final radius = BorderRadius.circular(ZylvaniPrimitiveRadius.pill);

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-copy-chip',
      label: _copied ? 'Copied $label' : 'Copy $label',
      button: true,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowHoverHighlight: (v) => setState(() => _hovered = v),
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _copy();
              return null;
            },
          ),
        },
        child: KeyboardFocusRing(
          radius: radius,
          focused: _focused,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _copy,
            onTapDown: (_) => setState(() => _pressed = true),
            onTapUp: (_) => setState(() => _pressed = false),
            onTapCancel: () => setState(() => _pressed = false),
            child: AnimatedContainer(
              duration: duration,
              curve: ZylvaniPrimitiveMotion.emphasizedCurve,
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: radius,
                border: Border.all(color: borderColor),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.prefixIcon != null) ...[
                    Icon(
                      widget.prefixIcon,
                      size: 13,
                      color: _copied ? colors.success : colors.textSubtle,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.caption.copyWith(
                        fontFamily: ZylvaniPrimitiveTypography.monoFamily,
                        color: _copied ? colors.success : colors.text,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Builder(
                    builder: (context) {
                      final captionStyle = theme.typography.caption.copyWith(
                        fontWeight: FontWeight.w500,
                      );
                      final tp = TextPainter(
                        text: TextSpan(text: 'Copied', style: captionStyle),
                        textDirection: Directionality.of(context),
                        textScaler: MediaQuery.textScalerOf(context),
                      )..layout();
                      final slotWidth = tp.width + 13 + 4;
                      return SizedBox(
                        width: slotWidth,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: AnimatedSwitcher(
                            duration: duration,
                            switchInCurve:
                                ZylvaniPrimitiveMotion.emphasizedCurve,
                            switchOutCurve:
                                ZylvaniPrimitiveMotion.emphasizedCurve,
                            child: _copied
                                ? Row(
                                    key: const ValueKey('copied'),
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.check_rounded,
                                        size: 13,
                                        color: colors.success,
                                      ),
                                      const SizedBox(width: 3),
                                      Text(
                                        'Copied',
                                        style: theme.typography.caption
                                            .copyWith(
                                              color: colors.success,
                                              fontWeight: FontWeight.w500,
                                            ),
                                      ),
                                    ],
                                  )
                                : Row(
                                    key: const ValueKey('copy'),
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.content_copy_rounded,
                                        size: 13,
                                        color: _hovered
                                            ? colors.text
                                            : colors.textSubtle,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Copy',
                                        style: theme.typography.caption
                                            .copyWith(
                                              color: _hovered
                                                  ? colors.text
                                                  : colors.textSubtle,
                                              fontWeight: FontWeight.w500,
                                            ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
