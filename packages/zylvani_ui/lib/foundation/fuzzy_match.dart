/// Fuzzy matching for search fields, pickers and command palettes.
///
/// A query matches when its characters appear in order in the candidate
/// (case-insensitive), so "gov" matches "Governance" and "zp19" matches
/// "ZP-19 property".
///
/// Scores are tiered so that stronger kinds of match always rank first:
/// exact text, then a prefix of the text, then a prefix of a word, then a
/// substring inside a word, then an abbreviation of one word that starts at
/// the word's first letter ("fndtn" for "Foundation"), then any other
/// scattered subsequence. Within a tier, tighter and shorter matches win.
///
/// [fuzzyMatch] returns the same score together with the matched character
/// ranges, so callers can highlight the matched text.
library;

const int _tierExact = 6000;
const int _tierPrefix = 5000;
const int _tierWordPrefix = 4000;
const int _tierSubstring = 3000;
const int _tierWordAbbreviation = 2000;
const int _tierScattered = 1000;

/// How a query matched a candidate, strongest first.
enum FuzzyMatchKind {
  /// The candidate equals the query (ignoring case and surrounding spaces).
  exact,

  /// The candidate starts with the query.
  prefix,

  /// A word inside the candidate starts with the query.
  wordPrefix,

  /// The query appears inside a word.
  substring,

  /// The query letters appear in order inside one word, starting at the
  /// word's first letter ("fndtn" in "Foundation").
  wordAbbreviation,

  /// The query letters appear in order, spread across the candidate.
  scattered,
}

/// A half-open range of UTF-16 code units in the original candidate text.
class FuzzyMatchRange {
  const FuzzyMatchRange(this.start, this.end)
    : assert(start >= 0),
      assert(end >= start);

  /// Index of the first matched code unit.
  final int start;

  /// Index just past the last matched code unit.
  final int end;

  /// Number of code units in the range.
  int get length => end - start;

  @override
  bool operator ==(Object other) =>
      other is FuzzyMatchRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'FuzzyMatchRange($start, $end)';
}

/// The result of matching a query against a candidate.
class FuzzyMatch {
  const FuzzyMatch({
    required this.score,
    required this.kind,
    required this.ranges,
  });

  /// Match score; higher is better. Comparable across candidates for the
  /// same query.
  final int score;

  /// The strongest kind of match found.
  final FuzzyMatchKind kind;

  /// Matched ranges in the original candidate, sorted, non-overlapping and
  /// merged when adjacent. Empty when the query is empty.
  final List<FuzzyMatchRange> ranges;

  @override
  String toString() => 'FuzzyMatch($kind, $score, $ranges)';
}

/// Matches [query] against [candidate].
///
/// Returns null when [query] does not match. An empty (or blank) query
/// matches every candidate with score 0, kind [FuzzyMatchKind.exact] and no
/// ranges.
FuzzyMatch? fuzzyMatch(String query, String candidate) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) {
    return const FuzzyMatch(
      score: 0,
      kind: FuzzyMatchKind.exact,
      ranges: <FuzzyMatchRange>[],
    );
  }
  final folded = _fold(candidate);
  final c = folded.text;
  if (c.isEmpty) return null;

  if (c == q) {
    return FuzzyMatch(
      score: _tierExact + 999,
      kind: FuzzyMatchKind.exact,
      ranges: _rangesFromSpans(folded, [(0, c.length)]),
    );
  }

  final exact = c.indexOf(q);
  if (exact == 0) {
    return FuzzyMatch(
      score: _tierPrefix + _lengthBonus(c.length),
      kind: FuzzyMatchKind.prefix,
      ranges: _rangesFromSpans(folded, [(0, q.length)]),
    );
  }
  if (exact > 0) {
    final wordStart = !_isWordChar(c.codeUnitAt(exact - 1));
    return FuzzyMatch(
      score:
          (wordStart ? _tierWordPrefix : _tierSubstring) +
          _lengthBonus(c.length) -
          exact.clamp(0, 200) ~/ 2,
      kind: wordStart ? FuzzyMatchKind.wordPrefix : FuzzyMatchKind.substring,
      ranges: _rangesFromSpans(folded, [(exact, exact + q.length)]),
    );
  }

  // Subsequence match across whitespace-separated query tokens.
  final tokens = q.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
  var total = 0;
  var abbreviation = tokens.isNotEmpty;
  final positions = <int>[];
  for (final token in tokens) {
    final s = _subsequenceScore(token, c);
    if (s == null) return null;
    total += s.score;
    positions.addAll(s.positions);
    if (!s.wordAbbreviation) abbreviation = false;
  }
  final average = total ~/ tokens.length;
  positions.sort();
  final spans = <(int, int)>[];
  for (final p in positions) {
    if (spans.isNotEmpty && p <= spans.last.$2) {
      final last = spans.removeLast();
      spans.add((last.$1, p + 1 > last.$2 ? p + 1 : last.$2));
    } else {
      spans.add((p, p + 1));
    }
  }
  return FuzzyMatch(
    score: (abbreviation ? _tierWordAbbreviation : _tierScattered) + average,
    kind: abbreviation
        ? FuzzyMatchKind.wordAbbreviation
        : FuzzyMatchKind.scattered,
    ranges: _rangesFromSpans(folded, spans),
  );
}

/// Returns a match score (higher is better), or null when [query] does not
/// match [candidate]. An empty query scores 0.
int? fuzzyScore(String query, String candidate) =>
    fuzzyMatch(query, candidate)?.score;

int _lengthBonus(int length) => 999 - length.clamp(0, 400) * 2;

bool _isWordChar(int code) =>
    (code >= 0x30 && code <= 0x39) ||
    (code >= 0x61 && code <= 0x7a) ||
    (code >= 0x41 && code <= 0x5a);

class _Subsequence {
  const _Subsequence(this.score, this.wordAbbreviation, this.positions);
  final int score;
  final bool wordAbbreviation;
  final List<int> positions;
}

_Subsequence? _subsequenceScore(String q, String c) {
  var qi = 0;
  var score = 300;
  var lastIndex = -2;
  var firstIndex = -1;
  final positions = <int>[];
  for (var ci = 0; ci < c.length && qi < q.length; ci++) {
    if (c.codeUnitAt(ci) != q.codeUnitAt(qi)) continue;
    if (ci == lastIndex + 1) {
      score += 12;
    } else if (ci == 0 || !_isWordChar(c.codeUnitAt(ci - 1))) {
      score += 8;
    } else {
      score -= 2;
    }
    score -= (ci - lastIndex - 1).clamp(0, 10);
    if (firstIndex < 0) firstIndex = ci;
    lastIndex = ci;
    positions.add(ci);
    qi++;
  }
  if (qi < q.length) return null;
  // Reject scattered matches: the matched characters must sit in a compact
  // span, otherwise unrelated long titles match almost any short query.
  final span = lastIndex - firstIndex + 1;
  if (span > q.length * 2 + 1) return null;

  // An abbreviation of one word: the match starts at a word's first letter
  // and ends inside that same word ("fndtn" inside "foundation").
  final startsWord =
      firstIndex == 0 || !_isWordChar(c.codeUnitAt(firstIndex - 1));
  var sameWord = true;
  for (var i = firstIndex; i <= lastIndex; i++) {
    if (!_isWordChar(c.codeUnitAt(i))) {
      sameWord = false;
      break;
    }
  }
  var wordEnd = lastIndex;
  while (wordEnd + 1 < c.length && _isWordChar(c.codeUnitAt(wordEnd + 1))) {
    wordEnd++;
  }
  final wordLength = wordEnd - firstIndex + 1;
  final quality =
      score -
      (span - q.length) * 6 -
      // Prefer words the query abbreviates closely over long words that
      // merely contain the letters.
      (startsWord && sameWord ? (wordLength - q.length).clamp(0, 40) : 0) -
      c.length.clamp(0, 400) ~/ 20;
  return _Subsequence(quality.clamp(0, 999), startsWord && sameWord, positions);
}

/// Best score of [query] against any of [candidates], or null if none match.
int? bestFuzzyScore(String query, Iterable<String?> candidates) {
  int? best;
  for (final candidate in candidates) {
    if (candidate == null || candidate.isEmpty) continue;
    final s = fuzzyScore(query, candidate);
    if (s != null && (best == null || s > best)) best = s;
  }
  return best;
}

/// Bonus for a match on an item's own label rather than its subtitle or
/// keywords, so a slice titled "Foundation" beats one that only sits in a
/// milestone called "Foundation". Smaller than the gap between tiers.
const int labelMatchBonus = 300;

/// Ranks a command item: the label score gets [labelMatchBonus]; otherwise
/// the best subtitle or keyword score is used.
int? commandItemScore(
  String query, {
  required String label,
  String? subtitle,
  Iterable<String> keywords = const [],
}) {
  final labelScore = fuzzyScore(query, label);
  final otherScore = bestFuzzyScore(query, [subtitle, ...keywords]);
  final boostedLabel = labelScore == null ? null : labelScore + labelMatchBonus;
  if (boostedLabel == null) return otherScore;
  if (otherScore == null) return boostedLabel;
  return boostedLabel > otherScore ? boostedLabel : otherScore;
}

/// Filters and ranks [items] by how well [query] matches the text returned
/// by [textOf] (or any of the texts returned by [textsOf]).
///
/// Provide exactly one of [textOf] or [textsOf]. With an empty query every
/// item is returned in its original order. Ties keep the original order, so
/// ranking is stable.
List<T> fuzzyRank<T>(
  String query,
  Iterable<T> items, {
  String Function(T item)? textOf,
  Iterable<String?> Function(T item)? textsOf,
}) {
  assert(
    (textOf == null) != (textsOf == null),
    'Provide exactly one of textOf or textsOf.',
  );
  final list = items.toList();
  if (query.trim().isEmpty) return list;
  final scored = <({T item, int score, int order})>[];
  var order = 0;
  for (final item in list) {
    final score = textOf != null
        ? fuzzyScore(query, textOf(item))
        : bestFuzzyScore(query, textsOf!(item));
    if (score != null) scored.add((item: item, score: score, order: order));
    order++;
  }
  scored.sort((a, b) {
    final byScore = b.score.compareTo(a.score);
    return byScore != 0 ? byScore : a.order.compareTo(b.order);
  });
  return [for (final s in scored) s.item];
}

/// Lowercased candidate plus, when lowercasing changed the length, a map
/// from each lowercased code-unit index to the original code-unit index it
/// came from, so highlight ranges point into the caller's original string.
class _Folded {
  _Folded(this.text, this.toOriginal, this.originalLength);
  final String text;
  final List<int>? toOriginal;
  final int originalLength;
}

_Folded _fold(String candidate) {
  final whole = candidate.toLowerCase();
  if (whole.length == candidate.length) {
    return _Folded(whole, null, candidate.length);
  }
  final buffer = StringBuffer();
  final map = <int>[];
  for (var i = 0; i < candidate.length; i++) {
    final lower = candidate[i].toLowerCase();
    buffer.write(lower);
    for (var k = 0; k < lower.length; k++) {
      map.add(i);
    }
  }
  // Per-unit lowercasing can differ from whole-string lowercasing for a few
  // context-sensitive characters. Keep scoring identical to whole-string
  // lowercasing and fall back to clamped indices for ranges.
  if (buffer.toString() != whole) {
    return _Folded(whole, null, candidate.length);
  }
  return _Folded(whole, map, candidate.length);
}

List<FuzzyMatchRange> _rangesFromSpans(_Folded folded, List<(int, int)> spans) {
  final map = folded.toOriginal;
  int origStart(int i) {
    if (map == null) return i;
    return i < map.length ? map[i] : folded.originalLength;
  }

  int origEnd(int endExclusive) {
    if (map == null) return endExclusive;
    final last = endExclusive - 1;
    return last < map.length ? map[last] + 1 : folded.originalLength;
  }

  final mapped = <FuzzyMatchRange>[];
  for (final span in spans) {
    if (span.$2 <= span.$1) continue;
    final start = origStart(span.$1).clamp(0, folded.originalLength);
    final end = origEnd(span.$2).clamp(start, folded.originalLength);
    if (end > start) mapped.add(FuzzyMatchRange(start, end));
  }
  mapped.sort((a, b) => a.start.compareTo(b.start));
  final merged = <FuzzyMatchRange>[];
  for (final r in mapped) {
    if (merged.isNotEmpty && r.start <= merged.last.end) {
      final last = merged.removeLast();
      merged.add(
        FuzzyMatchRange(last.start, r.end > last.end ? r.end : last.end),
      );
    } else {
      merged.add(r);
    }
  }
  return List.unmodifiable(merged);
}
