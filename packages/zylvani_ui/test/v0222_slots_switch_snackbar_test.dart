import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

Widget _harness(
  Widget child, {
  Size size = const Size(1280, 800),
  bool dark = true,
}) {
  final theme = dark
      ? ZylvaniThemeData.monoDark()
      : ZylvaniThemeData.monoLight();
  return MaterialApp(
    theme: theme.toMaterialTheme(),
    builder: (context, c) => ZylvaniTheme(data: theme, child: c!),
    home: MediaQuery(
      data: MediaQueryData(size: size),
      child: child,
    ),
  );
}

Future<void> _pumpAt(WidgetTester tester, Widget widget, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(widget);
  await tester.pump();
}

const _marketingCopy = [
  'See what broke, and why.',
  'Fingerprinted issues, distributed traces, and searchable logs for your '
      'whole team.',
  'Errors, traces and logs in one place',
  'Null check operator used on a null value',
  '14-day trial. No card required.',
];

void main() {
  group('AuthSplitLayout slots', () {
    testWidgets('omitted slots render neutral defaults with Zylvani brand', (
      tester,
    ) async {
      await _pumpAt(
        tester,
        _harness(const AuthSplitLayout(child: Text('Form'))),
        const Size(1280, 800),
      );
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('auth-brand-panel')), findsOneWidget);
      expect(find.byType(ZylvaniLogo), findsOneWidget);
      for (final copy in _marketingCopy) {
        expect(find.text(copy), findsNothing, reason: copy);
      }
      expect(find.byKey(const ValueKey('auth-brand-headline')), findsNothing);
      expect(find.byKey(const ValueKey('auth-brand-footer')), findsNothing);
      expect(find.byKey(const ValueKey('auth-brand-sample')), findsNothing);
    });

    testWidgets('custom brand and content slots replace defaults', (
      tester,
    ) async {
      await _pumpAt(
        tester,
        _harness(
          const AuthSplitLayout(
            brandLogo: Text('Custom lockup', key: ValueKey('custom-lockup')),
            headline: 'Custom headline',
            supportingLine: 'Custom supporting line',
            features: [
              AuthSplitFeature(icon: Icons.check, label: 'Custom feature one'),
              AuthSplitFeature(icon: Icons.star, label: 'Custom feature two'),
            ],
            sample: Text('Custom sample'),
            footer: 'Custom footer',
            child: Text('Form'),
          ),
        ),
        const Size(1280, 800),
      );
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('custom-lockup')), findsOneWidget);
      expect(find.byType(ZylvaniLogo), findsNothing);
      expect(find.text('Custom headline'), findsOneWidget);
      expect(find.text('Custom supporting line'), findsOneWidget);
      expect(find.text('Custom feature one'), findsOneWidget);
      expect(find.text('Custom feature two'), findsOneWidget);
      expect(find.text('Custom sample'), findsOneWidget);
      expect(find.text('Custom footer'), findsOneWidget);
      for (final copy in _marketingCopy) {
        expect(find.text(copy), findsNothing, reason: copy);
      }
    });

    testWidgets('brandMark is used on the narrow header', (tester) async {
      await _pumpAt(
        tester,
        _harness(
          const AuthSplitLayout(
            brandMark: SizedBox(
              key: ValueKey('custom-mark'),
              width: 32,
              height: 32,
            ),
            child: Text('Form'),
          ),
          size: const Size(400, 800),
        ),
        const Size(400, 800),
      );
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('auth-brand-panel')), findsNothing);
      expect(find.byKey(const ValueKey('custom-mark')), findsOneWidget);
      expect(find.byType(ZylvaniMark), findsNothing);
    });

    testWidgets('narrow default shows ZylvaniMark when no brand is passed', (
      tester,
    ) async {
      await _pumpAt(
        tester,
        _harness(
          const AuthSplitLayout(child: Text('Form')),
          size: const Size(400, 800),
        ),
        const Size(400, 800),
      );
      expect(find.byType(ZylvaniMark), findsOneWidget);
    });

    testWidgets('showLogo false hides default brand on narrow and wide', (
      tester,
    ) async {
      await _pumpAt(
        tester,
        _harness(
          const AuthSplitLayout(showLogo: false, child: Text('Form')),
          size: const Size(400, 800),
        ),
        const Size(400, 800),
      );
      expect(find.byType(ZylvaniMark), findsNothing);

      await _pumpAt(
        tester,
        _harness(const AuthSplitLayout(showLogo: false, child: Text('Form'))),
        const Size(1280, 800),
      );
      expect(find.byType(ZylvaniLogo), findsNothing);
      expect(find.byKey(const ValueKey('auth-brand-panel')), findsOneWidget);
    });

    testWidgets('custom brandLogo shows on wide panel even if showLogo false', (
      tester,
    ) async {
      await _pumpAt(
        tester,
        _harness(
          const AuthSplitLayout(
            showLogo: false,
            brandLogo: Text('Wide brand', key: ValueKey('wide-brand')),
            child: Text('Form'),
          ),
        ),
        const Size(1280, 800),
      );
      expect(find.byKey(const ValueKey('wide-brand')), findsOneWidget);
      expect(find.byType(ZylvaniLogo), findsNothing);
    });

    testWidgets('compact wide panel with tall content does not overflow', (
      tester,
    ) async {
      await _pumpAt(
        tester,
        _harness(
          AuthSplitLayout(
            headline: 'A fairly long headline that wraps across lines',
            supportingLine:
                'Supporting copy that is long enough to wrap over several '
                'lines when the panel is short and narrow.',
            features: const [
              AuthSplitFeature(icon: Icons.check, label: 'Feature one'),
              AuthSplitFeature(icon: Icons.check, label: 'Feature two'),
              AuthSplitFeature(icon: Icons.check, label: 'Feature three'),
              AuthSplitFeature(icon: Icons.check, label: 'Feature four'),
            ],
            sample: const SizedBox(height: 120, child: Text('Sample')),
            footer: 'Footer',
            child: const Text('Form'),
          ),
        ),
        const Size(760, 320),
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(FittedBox), findsWidgets);
    });

    testWidgets('narrow layout does not overflow', (tester) async {
      await _pumpAt(
        tester,
        _harness(
          const AuthSplitLayout(headline: 'Headline', child: Text('Form')),
          size: const Size(320, 480),
        ),
        const Size(320, 480),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Form'), findsOneWidget);
    });
  });

  group('AppSwitch label wrapping', () {
    const longLabel =
        'Capture prompts and completions for this project and keep them '
        'available for later review';

    testWidgets('long label wraps inside a narrow bounded width', (
      tester,
    ) async {
      await _pumpAt(
        tester,
        _harness(
          Scaffold(
            body: Center(
              child: SizedBox(
                width: 180,
                child: AppSwitch(
                  value: true,
                  label: longLabel,
                  help: 'Help text',
                  onChanged: (_) {},
                ),
              ),
            ),
          ),
          size: const Size(400, 800),
        ),
        const Size(400, 800),
      );
      expect(tester.takeException(), isNull);
      final switchRect = tester.getRect(find.byType(AppSwitch));
      expect(switchRect.width, lessThanOrEqualTo(180.5));
      final labelSize = tester.getSize(find.text(longLabel));
      expect(labelSize.height, greaterThan(24));
    });

    testWidgets('keeps compact intrinsic width when unconstrained', (
      tester,
    ) async {
      await _pumpAt(
        tester,
        _harness(
          Scaffold(
            body: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppSwitch(value: false, label: 'Short', onChanged: (_) {}),
                ],
              ),
            ),
          ),
        ),
        const Size(1280, 800),
      );
      expect(tester.takeException(), isNull);
      final width = tester.getSize(find.byType(AppSwitch)).width;
      expect(width, lessThan(200));
    });
  });

  group('ZylvaniMaterialTheme snackBarTheme', () {
    for (final dark in [true, false]) {
      testWidgets(
        'matches toast aesthetic in ${dark ? 'dark' : 'light'} mode',
        (tester) async {
          final data = dark
              ? ZylvaniThemeData.monoDark()
              : ZylvaniThemeData.monoLight();
          final theme = dark
              ? ZylvaniMaterialTheme.dark()
              : ZylvaniMaterialTheme.light();
          final snack = theme.snackBarTheme;
          final legacy = theme.extension<ZylvaniColors>()!;
          expect(snack.behavior, SnackBarBehavior.floating);
          expect(snack.backgroundColor, legacy.bgInverse);
          expect(snack.contentTextStyle?.color, legacy.fgInverse);
          expect(snack.actionTextColor, legacy.accentFg);
          expect(snack.elevation, 2);
          final shape = snack.shape! as RoundedRectangleBorder;
          expect(shape.borderRadius, BorderRadius.circular(data.radii.sm));

          await _pumpAt(
            tester,
            _harness(
              Scaffold(
                body: Builder(
                  builder: (context) => TextButton(
                    onPressed: () {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(const SnackBar(content: Text('Saved')));
                    },
                    child: const Text('Show'),
                  ),
                ),
              ),
              dark: dark,
            ),
            const Size(800, 600),
          );
          await tester.tap(find.text('Show'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          expect(find.text('Saved'), findsOneWidget);
          final material = tester.widget<Material>(
            find
                .descendant(
                  of: find.byType(SnackBar),
                  matching: find.byType(Material),
                )
                .first,
          );
          expect(material.color, legacy.bgInverse);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
