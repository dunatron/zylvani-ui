import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import '../../theme/zylvani_tokens.dart';
import '../lists/list_density.dart';

/// Read-only mono field for DSNs and tokens. The copy icon swaps to a check
/// for 2 s. Secrets are masked with Reveal (only offer right after creation).
///
/// Single-line values stay [ZylvaniListDensity.rowCompact] tall. Values that
/// contain a newline expand with vertical scroll (up to 12 lines) and
/// horizontal scroll for long lines; copy sits top-right.
class CopyField extends StatefulWidget {
  const CopyField({
    super.key,
    required this.value,
    this.label,
    this.secret = false,
    this.revealable = false,
  });

  final String value;
  final String? label;
  final bool secret;
  final bool revealable;

  @override
  State<CopyField> createState() => _CopyFieldState();
}

class _CopyFieldState extends State<CopyField> {
  static const _maxVisibleLines = 12;

  var _copied = false;
  var _revealed = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.value));
    if (!mounted) return;
    SemanticsService.sendAnnouncement(
      View.of(context),
      'Copied',
      Directionality.of(context),
    );
    setState(() => _copied = true);
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  double _lineHeight(TextStyle style) =>
      style.fontSize! * (style.height ?? 1.0);

  Widget _copyButton(ZylvaniColors c) {
    return IconButton(
      tooltip: _copied ? 'Copied' : 'Copy',
      iconSize: 16,
      onPressed: _copy,
      icon: AnimatedSwitcher(
        duration: context.tMotion.fast,
        child: _copied
            ? Icon(
                Icons.check,
                key: const ValueKey(1),
                color: c.successFg,
              )
            : Icon(
                Icons.copy_outlined,
                key: const ValueKey(0),
                color: c.fgMuted,
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.tColors;
    final t = context.tText;
    final spacing = context.zylvaniSpacing;
    final masked = widget.secret && !_revealed;
    final shown = masked
        ? '${widget.value.substring(0, widget.value.length.clamp(0, 6))}${'•' * 20}'
        : widget.value;
    final mono = t.mono.copyWith(color: c.fg);
    final multiLine = !masked && widget.value.contains('\n');
    final fieldDecoration = BoxDecoration(
      color: c.bgMuted,
      border: Border.all(color: c.border),
      borderRadius: BorderRadius.circular(context.tRadii.sm),
    );

    final Widget field;
    if (multiLine) {
      final pad = spacing.s3;
      final maxTextHeight = _lineHeight(mono) * _maxVisibleLines;
      field = Container(
        decoration: fieldDecoration,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(pad, pad, pad + 40, pad),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxTextHeight),
                child: Scrollbar(
                  child: SingleChildScrollView(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SelectableText(shown, style: mono),
                    ),
                  ),
                ),
              ),
            ),
            if (widget.secret && widget.revealable)
              Positioned(
                top: 0,
                right: 40,
                child: TextButton(
                  onPressed: () => setState(() => _revealed = !_revealed),
                  child: Text(_revealed ? 'Hide' : 'Reveal'),
                ),
              ),
            Positioned(top: 0, right: 0, child: _copyButton(c)),
          ],
        ),
      );
    } else {
      field = Container(
        height: ZylvaniListDensity.rowCompact,
        padding: const EdgeInsets.only(left: 12),
        decoration: fieldDecoration,
        child: Row(
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SelectableText(shown, style: mono),
              ),
            ),
            if (widget.secret && widget.revealable)
              TextButton(
                onPressed: () => setState(() => _revealed = !_revealed),
                child: Text(_revealed ? 'Hide' : 'Reveal'),
              ),
            _copyButton(c),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) ...[
          Text(widget.label!, style: t.label.copyWith(color: c.fg)),
          const SizedBox(height: 6),
        ],
        field,
      ],
    );
  }
}
