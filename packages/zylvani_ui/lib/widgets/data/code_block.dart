import 'package:flutter/material.dart';

import '../../theme/extensions/zylvani_colors.dart';
import '../../theme/extensions/zylvani_radii.dart';
import '../../theme/extensions/zylvani_spacing.dart';
import '../../theme/extensions/zylvani_typography.dart';
import '../buttons/app_button.dart';
import '../buttons/app_button_variant.dart';

/// Monospace code, selectable.
///
/// It never scrolls vertically: the page or pane it sits in is the only
/// vertical scroll. Long code shows the first [previewLines] lines and a
/// "Show all N lines" toggle that expands it in place (the clipped preview
/// fades out at the bottom). "Show fewer lines" collapses it again and
/// keeps the toggle in view. Long lines scroll horizontally inside the
/// block.
@Deprecated('Use AppCodeBlock instead; will be removed in v1.0.0.')
class CodeBlock extends StatefulWidget {
  const CodeBlock(this.code, {super.key, this.previewLines = 12});

  static const toggleKey = ValueKey<String>('code-block-toggle');
  static const fadeKey = ValueKey<String>('code-block-fade');

  final String code;

  /// Lines shown before "Show all". Code at or under this is shown whole.
  final int previewLines;

  @override
  State<CodeBlock> createState() => _CodeBlockState();
}

class _CodeBlockState extends State<CodeBlock> {
  final _horizontal = ScrollController();
  var _expanded = false;
  final _toggle = GlobalKey();

  void _setExpanded(bool value) {
    setState(() => _expanded = value);
    if (value) return;
    // Collapsing shrinks the block above the toggle: bring the toggle back
    // if it left the viewport (no-op while it is still on screen).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _toggle.currentContext;
      if (!mounted || target == null) return;
      if (Scrollable.maybeOf(target) == null) return;
      Scrollable.ensureVisible(
        target,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      );
      Scrollable.ensureVisible(
        target,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    });
  }

  @override
  void dispose() {
    _horizontal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zylvaniColors;
    final typography = context.zylvaniTypography;
    final radii = context.zylvaniRadii;
    final spacing = context.zylvaniSpacing;

    final lines = widget.code.split('\n');
    final long = lines.length > widget.previewLines;
    final shown = long && !_expanded
        ? lines.take(widget.previewLines).join('\n')
        : widget.code;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(spacing.s3),
      decoration: BoxDecoration(
        color: colors.bgMuted,
        borderRadius: radii.mdAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              Scrollbar(
                controller: _horizontal,
                child: SingleChildScrollView(
                  controller: _horizontal,
                  scrollDirection: Axis.horizontal,
                  primary: false,
                  child: SelectableText(shown, style: typography.mono),
                ),
              ),
              if (long && !_expanded)
                Positioned(
                  key: CodeBlock.fadeKey,
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: spacing.s8,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            colors.bgMuted.withValues(alpha: 0),
                            colors.bgMuted,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (long) ...[
            SizedBox(height: spacing.s2),
            KeyedSubtree(
              key: _toggle,
              child: AppButton(
                key: CodeBlock.toggleKey,
                label: _expanded
                    ? 'Show fewer lines'
                    : 'Show all ${lines.length} lines',
                variant: AppButtonVariant.ghost,
                size: AppButtonSize.sm,
                onPressed: () => _setExpanded(!_expanded),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
