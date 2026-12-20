import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundation/zylvani_semantics.dart';
import '../../src/theme/zylvani_theme.dart';
import '../../src/theme/zylvani_tokens.g.dart';
import '../buttons/keyboard_focus_ring.dart';
import '../../foundation/zylvani_reduce_motion.dart';

/// Warm Obsidian code and CLI snippet container with an elevated header bar
/// (language/filename pill badge + animated `Copy` → `Copied` pill button),
/// optional line numbers, tabular monospace typography, and horizontal scroll.
class AppCodeBlock extends StatefulWidget {
  const AppCodeBlock({
    super.key,
    required this.code,
    this.language,
    this.filename,
    this.showLineNumbers = true,
    this.copyable = true,
    this.onCopied,
    this.semanticsIdentifier,
  });

  final String code;
  final String? language;
  final String? filename;
  final bool showLineNumbers;
  final bool copyable;
  final VoidCallback? onCopied;
  final String? semanticsIdentifier;

  @override
  State<AppCodeBlock> createState() => _AppCodeBlockState();
}

class _AppCodeBlockState extends State<AppCodeBlock> {
  bool _copied = false;
  bool _copyHovered = false;
  bool _copyFocused = false;
  Timer? _resetTimer;

  @override
  void dispose() {
    _resetTimer?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.code));
    widget.onCopied?.call();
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
    final duration = zylvaniReduceMotionOf(context)
        ? Duration.zero
        : ZylvaniPrimitiveMotion.fast;

    final lines = widget.code.split('\n');
    final headerLabel = widget.filename ?? widget.language ?? 'snippet';

    final copyBg = _copied
        ? colors.success.withValues(alpha: 0.14)
        : (_copyHovered ? colors.hoverOverlay : colors.surface);
    final copyFg = _copied
        ? colors.success
        : (_copyHovered ? colors.text : colors.textMuted);

    return ZylvaniTestSemantics(
      identifier: widget.semanticsIdentifier ?? 'app-code-block',
      label: 'Code snippet $headerLabel',
      container: true,
      explicitChildNodes: true,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDark ? colors.borderSubtle : colors.border,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Elevated header bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: colors.raised,
                border: Border(bottom: BorderSide(color: colors.borderSubtle)),
              ),
              child: Row(
                children: [
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(
                          ZylvaniPrimitiveRadius.pill,
                        ),
                      ),
                      child: Text(
                        headerLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: type.monoSm.copyWith(
                          fontSize: 11.5,
                          color: colors.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                  if (widget.filename != null && widget.language != null) ...[
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        widget.language!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: type.caption.copyWith(color: colors.textSubtle),
                      ),
                    ),
                  ],
                  const Spacer(),
                  if (widget.copyable)
                    ZylvaniTestSemantics(
                      identifier: widget.semanticsIdentifier != null
                          ? '${widget.semanticsIdentifier}-copy'
                          : 'app-code-block-copy',
                      label: _copied ? 'Copied' : 'Copy code',
                      button: true,
                      child: FocusableActionDetector(
                        mouseCursor: SystemMouseCursors.click,
                        onShowHoverHighlight: (v) {
                          if (_copyHovered != v) {
                            setState(() => _copyHovered = v);
                          }
                        },
                        onShowFocusHighlight: (v) {
                          if (_copyFocused != v) {
                            setState(() => _copyFocused = v);
                          }
                        },
                        actions: {
                          ActivateIntent: CallbackAction<ActivateIntent>(
                            onInvoke: (_) {
                              _copy();
                              return null;
                            },
                          ),
                        },
                        child: KeyboardFocusRing(
                          radius: BorderRadius.circular(
                            ZylvaniPrimitiveRadius.pill,
                          ),
                          focused: _copyFocused,
                          child: GestureDetector(
                            onTap: _copy,
                            child: AnimatedContainer(
                              duration: duration,
                              curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                              constraints: const BoxConstraints(minWidth: 78),
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: copyBg,
                                borderRadius: BorderRadius.circular(
                                  ZylvaniPrimitiveRadius.pill,
                                ),
                              ),
                              child: AnimatedSwitcher(
                                duration: duration,
                                switchInCurve:
                                    ZylvaniPrimitiveMotion.emphasizedCurve,
                                switchOutCurve:
                                    ZylvaniPrimitiveMotion.emphasizedCurve,
                                child: Row(
                                  key: ValueKey(_copied),
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      _copied
                                          ? Icons.check_rounded
                                          : Icons.content_copy_rounded,
                                      size: 13,
                                      color: copyFg,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      _copied ? 'Copied' : 'Copy',
                                      style: type.captionStrong.copyWith(
                                        color: copyFg,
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
                    ),
                ],
              ),
            ),
            // Monospace scrollable code body
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (widget.showLineNumbers) ...[
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (var i = 0; i < lines.length; i++)
                          Text(
                            '${i + 1}',
                            style: type.mono.copyWith(
                              fontSize: 12.5,
                              height: 1.6,
                              color: colors.textSubtle.withValues(alpha: 0.65),
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 16),
                  ],
                  SelectableText(
                    widget.code,
                    style: type.mono.copyWith(
                      fontSize: 12.5,
                      height: 1.6,
                      color: colors.text,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
