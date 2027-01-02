import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

Widget _wrap(Widget child, {bool dark = false}) {
  final themeData = dark
      ? ZylvaniThemeData.monoDark()
      : ZylvaniThemeData.monoLight();
  return MaterialApp(
    theme: themeData.toMaterialTheme(),
    builder: (context, c) => ZylvaniTheme(data: themeData, child: c!),
    home: Scaffold(body: Center(child: child)),
  );
}

class _FuzzySource extends AppCommandDataSource {
  const _FuzzySource(this.items);

  final List<AppCommandItem> items;

  @override
  List<AppCommandGroup> query(String query) => [
    AppCommandGroup(
      title: 'Commands',
      items: [
        for (final item in items)
          if (commandItemScore(
                query,
                label: item.label,
                subtitle: item.subtitle,
              ) !=
              null)
            item.withFuzzyMatch(query),
      ],
    ),
  ];
}

void main() {
  Text rendered(WidgetTester tester, String text) {
    final highlighted = find.byWidgetPredicate(
      (w) => w is AppHighlightedText && w.text == text,
    );
    expect(highlighted, findsOneWidget);
    return tester.widget<Text>(
      find.descendant(of: highlighted, matching: find.byType(Text)),
    );
  }

  List<String> marked(WidgetTester tester, String text) {
    final root = rendered(tester, text).textSpan as TextSpan?;
    if (root == null) return const [];
    final accent = ZylvaniTheme.of(
      tester.element(
        find.byWidgetPredicate(
          (w) => w is AppHighlightedText && w.text == text,
        ),
      ),
    ).colors.accent;
    final result = <String>[];
    for (final child in root.children ?? const <InlineSpan>[]) {
      final span = child as TextSpan;
      if (span.style != null) {
        expect(span.style!.color, accent);
        result.add(span.text!);
      }
    }
    return result;
  }

  for (final dark in [false, true]) {
    testWidgets('highlights supplied label and subtitle ranges (dark: $dark)', (
      tester,
    ) async {
      const label = 'Foundation work';
      const subtitle = 'Project foundation';
      await tester.pumpWidget(
        _wrap(
          AppCommandPalette(
            initialQuery: '',
            dataSource: StaticAppCommandDataSource(
              groups: [
                AppCommandGroup(
                  title: 'Commands',
                  items: [
                    AppCommandItem(
                      id: 'a',
                      label: label,
                      subtitle: subtitle,
                      labelMatchRanges: fuzzyMatch('fnd', label)!.ranges,
                      subtitleMatchRanges: const [FuzzyMatchRange(0, 7)],
                    ),
                  ],
                ),
              ],
            ),
            onSelected: (_) {},
          ),
          dark: dark,
        ),
      );
      await tester.pumpAndSettle();
      expect(marked(tester, label), ['F', 'nd']);
      expect(marked(tester, subtitle), ['Project']);
      expect(rendered(tester, label).maxLines, 1);
      expect(rendered(tester, label).overflow, TextOverflow.ellipsis);
      expect(rendered(tester, label).semanticsLabel, label);
      expect(rendered(tester, subtitle).maxLines, 1);
      expect(rendered(tester, subtitle).overflow, TextOverflow.ellipsis);
    });
  }

  testWidgets('callers without ranges keep plain labels and subtitles', (
    tester,
  ) async {
    AppCommandItem? selected;
    await tester.pumpWidget(
      _wrap(
        AppCommandPalette(
          items: const [
            AppCommandItem(
              id: 'a',
              label: 'Governance',
              subtitle: 'Project policies',
            ),
          ],
          onSelected: (item) => selected = item,
        ),
      ),
    );
    await tester.enterText(find.byType(EditableText), 'gov');
    await tester.pumpAndSettle();
    for (final text in ['Governance', 'Project policies']) {
      final widget = rendered(tester, text);
      expect(widget.data, text);
      expect(widget.textSpan, isNull);
      expect(widget.maxLines, 1);
      expect(widget.overflow, TextOverflow.ellipsis);
    }
    await tester.tap(find.text('Governance'));
    await tester.pumpAndSettle();
    expect(selected?.id, 'a');
    expect(selected?.labelMatchRanges, isNull);
  });

  testWidgets('highlights change with the query and clear when emptied', (
    tester,
  ) async {
    const item = AppCommandItem(
      id: 'a',
      label: 'Control plane health',
      subtitle: 'Plane metrics',
    );
    await tester.pumpWidget(
      _wrap(const AppCommandPalette(dataSource: _FuzzySource([item]))),
    );
    await tester.pumpAndSettle();
    expect(rendered(tester, item.label).data, item.label);

    await tester.enterText(find.byType(EditableText), 'plane');
    await tester.pumpAndSettle();
    expect(marked(tester, item.label), ['plane']);
    expect(marked(tester, item.subtitle!), ['Plane']);

    await tester.enterText(find.byType(EditableText), 'health');
    await tester.pumpAndSettle();
    expect(marked(tester, item.label), ['health']);
    expect(rendered(tester, item.subtitle!).data, item.subtitle);

    await tester.enterText(find.byType(EditableText), '');
    await tester.pumpAndSettle();
    expect(rendered(tester, item.label).data, item.label);
    expect(rendered(tester, item.subtitle!).data, item.subtitle);
  });

  testWidgets('destructive labels keep their error colour on mobile', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const label =
        'Delete this very long project and all of its associated work slices';
    final item = const AppCommandItem(
      id: 'delete',
      label: label,
      destructive: true,
    ).withFuzzyMatch('delete');
    await tester.pumpWidget(
      _wrap(
        AppCommandPalette(
          key: const Key('destructive'),
          dataSource: CallbackAppCommandDataSource(
            (_) async => [
              AppCommandGroup(title: 'Commands', items: [item]),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final root = rendered(tester, label).textSpan! as TextSpan;
    final first = root.children!.first as TextSpan;
    final colors = ZylvaniTheme.of(
      tester.element(find.byKey(const Key('destructive'))),
    ).colors;
    expect(first.text, 'Delete');
    expect(first.style!.color, colors.error);
    expect(tester.takeException(), isNull);
  });

  test('withFuzzyMatch preserves every other item property', () {
    void onSelected() {}
    final item = AppCommandItem(
      id: 'a',
      label: 'Foundation',
      subtitle: 'Docs',
      group: 'Projects',
      icon: Icons.home,
      href: '/projects/a',
      shortcutKeys: const ['G', 'P'],
      keywords: const ['home'],
      destructive: true,
      onSelected: onSelected,
      semanticsIdentifier: 'sem-a',
    );
    final copy = item.withFuzzyMatch('found');
    expect(copy.id, item.id);
    expect(copy.label, item.label);
    expect(copy.subtitle, item.subtitle);
    expect(copy.group, item.group);
    expect(copy.icon, item.icon);
    expect(copy.href, item.href);
    expect(copy.shortcutKeys, item.shortcutKeys);
    expect(copy.keywords, item.keywords);
    expect(copy.destructive, item.destructive);
    expect(copy.onSelected, same(item.onSelected));
    expect(copy.semanticsIdentifier, item.semanticsIdentifier);
    expect(copy.labelMatchRanges, const [FuzzyMatchRange(0, 5)]);
    expect(copy.subtitleMatchRanges, isNull);
    expect(item.labelMatchRanges, isNull);
    expect(copy.withFuzzyMatch('').labelMatchRanges, isEmpty);
  });
}
