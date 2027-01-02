import 'package:flutter/material.dart';

import '../../foundation/fuzzy_match.dart';
import '../../src/theme/zylvani_theme.dart';

/// Text that highlights the parts of [text] matched by a fuzzy [query].
///
/// Pass either [query], which is matched with [fuzzyMatch], or explicit
/// [ranges] from a [FuzzyMatch] you already computed. When the query does
/// not match, or neither is given, [text] renders unhighlighted.
///
/// Matched characters use [highlightStyle] when given; otherwise they take
/// the theme accent colour and a semibold weight. Highlighting is purely
/// visual: screen readers read the plain [text].
class AppHighlightedText extends StatelessWidget {
  const AppHighlightedText(
    this.text, {
    super.key,
    this.query,
    this.ranges,
    this.style,
    this.highlightStyle,
    this.maxLines,
    this.overflow,
    this.textAlign,
    this.softWrap,
  }) : assert(
         query == null || ranges == null,
         'Provide query or ranges, not both.',
       );

  /// The full text to display.
  final String text;

  /// Query whose fuzzy match in [text] is highlighted.
  final String? query;

  /// Explicit ranges of [text] to highlight.
  final List<FuzzyMatchRange>? ranges;

  /// Base style. Defaults to the ambient [DefaultTextStyle].
  final TextStyle? style;

  /// Style merged onto matched characters.
  final TextStyle? highlightStyle;

  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;
  final bool? softWrap;

  /// The ranges this widget highlights for the given inputs.
  static List<FuzzyMatchRange> resolveRanges(
    String text, {
    String? query,
    List<FuzzyMatchRange>? ranges,
  }) {
    if (ranges != null) {
      return ranges
          .where((r) => r.end > r.start && r.start < text.length)
          .map(
            (r) => FuzzyMatchRange(
              r.start.clamp(0, text.length),
              r.end.clamp(0, text.length),
            ),
          )
          .toList();
    }
    if (query == null) return const <FuzzyMatchRange>[];
    return fuzzyMatch(query, text)?.ranges ?? const <FuzzyMatchRange>[];
  }

  @override
  Widget build(BuildContext context) {
    final base = style ?? DefaultTextStyle.of(context).style;
    final matched = resolveRanges(text, query: query, ranges: ranges);
    if (matched.isEmpty) {
      return Text(
        text,
        style: style,
        maxLines: maxLines,
        overflow: overflow,
        textAlign: textAlign,
        softWrap: softWrap,
      );
    }
    final colors = ZylvaniTheme.of(context).colors;
    final highlight =
        highlightStyle ??
        TextStyle(color: colors.accent, fontWeight: FontWeight.w600);
    final spans = <TextSpan>[];
    var cursor = 0;
    for (final range in matched) {
      final start = range.start < cursor ? cursor : range.start;
      if (range.end <= start) continue;
      if (start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, start)));
      }
      spans.add(
        TextSpan(text: text.substring(start, range.end), style: highlight),
      );
      cursor = range.end;
    }
    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }
    return Text.rich(
      TextSpan(style: base, children: spans),
      maxLines: maxLines,
      overflow: overflow,
      textAlign: textAlign,
      softWrap: softWrap,
      semanticsLabel: text,
    );
  }
}
