import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

List<String> _pieces(String text, FuzzyMatch m) => [
  for (final r in m.ranges) text.substring(r.start, r.end),
];

Widget _wrap(Widget child, {bool dark = false}) {
  final themeData = dark
      ? ZylvaniThemeData.monoDark()
      : ZylvaniThemeData.monoLight();
  return MaterialApp(
    theme: themeData.toMaterialTheme(),
    builder: (context, c) => ZylvaniTheme(data: themeData, child: c!),
    home: Scaffold(body: child),
  );
}

void main() {
  group('fuzzyScore', () {
    test('matches subsequences, prefixes and ignores case', () {
      expect(fuzzyScore('gov', 'Governance'), isNotNull);
      expect(fuzzyScore('INBX', 'Inbox'), isNotNull);
      expect(fuzzyScore('zp19', 'ZP-19 property'), isNotNull);
      expect(fuzzyScore('xyz', 'Inbox'), isNull);
    });

    test('empty query scores 0 and empty candidate does not match', () {
      expect(fuzzyScore('', 'Anything'), 0);
      expect(fuzzyScore('   ', 'Anything'), 0);
      expect(fuzzyScore('a', ''), isNull);
    });

    test('tiers rank stronger matches first', () {
      final exact = fuzzyScore('triage', 'Triage')!;
      final prefix = fuzzyScore('tri', 'Triage')!;
      final wordPrefix = fuzzyScore('pla', 'Control plane')!;
      final substring = fuzzyScore('lan', 'Control plane')!;
      final abbreviation = fuzzyScore('govrn', 'Governance')!;
      final scattered = fuzzyScore('conpl', 'Control plane metrics')!;
      expect(exact, greaterThan(prefix));
      expect(prefix, greaterThan(wordPrefix));
      expect(wordPrefix, greaterThan(substring));
      expect(substring, greaterThan(abbreviation));
      expect(abbreviation, greaterThan(scattered));
      expect(fuzzyScore('gov', 'Governance')!, greaterThan(abbreviation));
      expect(
        fuzzyScore('found', 'Foundation work')!,
        greaterThan(fuzzyScore('fndtn', 'Foundation work')!),
      );
    });

    test('shorter candidates win within a tier', () {
      expect(
        fuzzyScore('gov', 'Governance')!,
        greaterThan(fuzzyScore('gov', 'Governance and approvals')!),
      );
    });

    test('rejects loosely scattered subsequences', () {
      expect(fuzzyScore('abc', 'a x x x x x x b x x x x x c'), isNull);
    });
  });

  group('fuzzyMatch ranges and kinds', () {
    test('empty query matches with no ranges', () {
      final m = fuzzyMatch('', 'Inbox')!;
      expect(m.score, 0);
      expect(m.ranges, isEmpty);
    });

    test('exact and prefix highlight the leading text', () {
      final exact = fuzzyMatch('inbox', 'Inbox')!;
      expect(exact.kind, FuzzyMatchKind.exact);
      expect(_pieces('Inbox', exact), ['Inbox']);
      final prefix = fuzzyMatch('gov', 'Governance')!;
      expect(prefix.kind, FuzzyMatchKind.prefix);
      expect(_pieces('Governance', prefix), ['Gov']);
    });

    test('word prefix and substring highlight the occurrence', () {
      final word = fuzzyMatch('pla', 'Control plane')!;
      expect(word.kind, FuzzyMatchKind.wordPrefix);
      expect(_pieces('Control plane', word), ['pla']);
      final sub = fuzzyMatch('lan', 'Control plane')!;
      expect(sub.kind, FuzzyMatchKind.substring);
      expect(sub.ranges, [const FuzzyMatchRange(9, 12)]);
    });

    test('abbreviations highlight each matched letter, merged', () {
      const text = 'Foundation work';
      final m = fuzzyMatch('fndtn', text)!;
      expect(m.kind, FuzzyMatchKind.wordAbbreviation);
      expect(_pieces(text, m), ['F', 'nd', 't', 'n']);
    });

    test('scattered matches across separators highlight matched runs', () {
      const text = 'ZP-19 property';
      final m = fuzzyMatch('zp19', text)!;
      expect(m.kind, FuzzyMatchKind.scattered);
      expect(_pieces(text, m), ['ZP', '19']);
    });

    test('multi-token queries highlight every token', () {
      const text = 'ZP-19 property';
      final m = fuzzyMatch('zp 19', text)!;
      expect(_pieces(text, m), ['ZP', '19']);
    });

    test('ranges index the original text when lowercasing grows it', () {
      const text = 'İstanbul office';
      final m = fuzzyMatch('stanbul', text)!;
      expect(_pieces(text, m), ['stanbul']);
      final whole = fuzzyMatch('istanbul office', text)!;
      expect(whole.ranges.single.end, text.length);
    });

    test('score equals fuzzyScore', () {
      for (final q in ['gov', 'fndtn', 'tri', 'zz', '']) {
        for (final c in ['Governance', 'Foundation', 'Triage', 'İstanbul']) {
          expect(fuzzyMatch(q, c)?.score, fuzzyScore(q, c));
        }
      }
    });

    test('range equality', () {
      expect(const FuzzyMatchRange(1, 3), const FuzzyMatchRange(1, 3));
      expect(const FuzzyMatchRange(1, 3).length, 2);
      expect(
        const FuzzyMatchRange(1, 3).hashCode,
        const FuzzyMatchRange(1, 3).hashCode,
      );
    });
  });

  group('bestFuzzyScore, commandItemScore and fuzzyRank', () {
    test('bestFuzzyScore skips null and empty candidates', () {
      expect(bestFuzzyScore('gov', [null, '', 'Inbox']), isNull);
      expect(
        bestFuzzyScore('gov', [null, 'Inbox', 'Governance']),
        fuzzyScore('gov', 'Governance'),
      );
    });

    test('label matches outrank subtitle or keyword matches', () {
      final label = commandItemScore('found', label: 'Foundation')!;
      final keyword = commandItemScore(
        'found',
        label: 'Scaffold',
        keywords: ['Foundation'],
      )!;
      expect(label, keyword + labelMatchBonus);
      expect(commandItemScore('zzz', label: 'Foundation'), isNull);
    });

    test('fuzzyRank filters, orders by score and is stable', () {
      final items = ['Control plane metrics', 'Inbox', 'Triage', 'Trials'];
      expect(fuzzyRank('tri', items, textOf: (s) => s), [
        'Triage',
        'Trials',
        'Control plane metrics',
      ]);
      expect(fuzzyRank('', items, textOf: (s) => s), items);
      expect(
        fuzzyRank(
          'gov',
          items,
          textsOf: (s) => [s, s == 'Inbox' ? 'Governance' : null],
        ),
        ['Inbox'],
      );
    });
  });

  group('AppHighlightedText', () {
    TextSpan rootSpan(WidgetTester tester) {
      final rich = tester.widget<Text>(find.byType(Text));
      return rich.textSpan! as TextSpan;
    }

    testWidgets('highlights matched characters from a query', (tester) async {
      await tester.pumpWidget(
        _wrap(const AppHighlightedText('Foundation work', query: 'fndtn')),
      );
      final span = rootSpan(tester);
      final highlighted = [
        for (final c in span.children!.cast<TextSpan>())
          if (c.style != null) c.text,
      ];
      expect(highlighted, ['F', 'nd', 't', 'n']);
      expect(span.toPlainText(), 'Foundation work');
    });

    testWidgets('renders plain text when nothing matches', (tester) async {
      await tester.pumpWidget(
        _wrap(const AppHighlightedText('Inbox', query: 'zzz')),
      );
      final text = tester.widget<Text>(find.byType(Text));
      expect(text.data, 'Inbox');
      expect(text.textSpan, isNull);
    });

    testWidgets('accepts explicit ranges and clamps them', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const AppHighlightedText(
            'Inbox',
            ranges: [FuzzyMatchRange(1, 3), FuzzyMatchRange(4, 40)],
          ),
          dark: true,
        ),
      );
      final span = rootSpan(tester);
      final highlighted = [
        for (final c in span.children!.cast<TextSpan>())
          if (c.style != null) c.text,
      ];
      expect(highlighted, ['nb', 'x']);
    });

    testWidgets('screen readers hear the plain text', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _wrap(const AppHighlightedText('Governance', query: 'gov')),
      );
      expect(find.bySemanticsLabel('Governance'), findsOneWidget);
      handle.dispose();
    });
  });
}
