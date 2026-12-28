import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

// Regression coverage for 0.27.3: AppBadge used a fixed height (20, or 24 when
// large), which clipped the bottom of its label at 2x text scale. The badge
// now treats that height as a minimum and grows with the label, while keeping
// its previous size at the default text scale.

Widget _wrap(Widget child, double scale) {
  final themeData = ZylvaniThemeData.monoLight();
  return MaterialApp(
    theme: themeData.toMaterialTheme(),
    builder: (context, c) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
      child: ZylvaniTheme(data: themeData, child: c!),
    ),
    home: Scaffold(
      body: Center(
        child: SizedBox(width: 358, child: child),
      ),
    ),
  );
}

void main() {
  testWidgets('AppBadge keeps its default height at 1x text', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const Wrap(
          children: [
            AppBadge(label: 'Idea', quiet: true),
            AppBadge(label: 'Idea', large: true),
          ],
        ),
        1.0,
      ),
    );
    final badges = find.byType(AppBadge);
    expect(tester.getSize(badges.at(0)).height, 20.0);
    expect(tester.getSize(badges.at(1)).height, 24.0);
  });

  for (final large in [false, true]) {
    testWidgets('AppBadge label is not clipped at 2x text (large $large)', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _wrap(
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              AppBadge(label: 'Idea', quiet: true, large: large),
              AppBadge(label: '#ai', quiet: true, large: large),
              AppBadge(label: '#test', quiet: true, large: large),
              AppBadge(label: 'In progress', large: large, tone: null),
              const Text('18 Dec'),
            ],
          ),
          2.0,
        ),
      );
      expect(tester.takeException(), isNull);
      for (final badge in find.byType(AppBadge).evaluate()) {
        final badgeFinder = find.byWidget(badge.widget);
        final textFinder = find.descendant(of: badgeFinder, matching: find.byType(Text));
        final paragraph = tester.renderObject<RenderParagraph>(textFinder);
        final intrinsic = paragraph.getMaxIntrinsicHeight(paragraph.size.width);
        expect(
          paragraph.size.height,
          greaterThanOrEqualTo(intrinsic - 0.01),
          reason: 'label "${(badge.widget as AppBadge).label}" is clipped vertically',
        );
        expect(paragraph.didExceedMaxLines, isFalse);
        final badgeRect = tester.getRect(badgeFinder);
        final textRect = tester.getRect(textFinder);
        expect(textRect.top, greaterThanOrEqualTo(badgeRect.top - 0.01));
        expect(textRect.bottom, lessThanOrEqualTo(badgeRect.bottom + 0.01));
      }
      // At 2x the label needs more than the old fixed 20 / 24 px.
      final first = tester.getSize(find.byType(AppBadge).first).height;
      expect(first, greaterThan(large ? 24.0 : 20.0));
    });
  }
}
