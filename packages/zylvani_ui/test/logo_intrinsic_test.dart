import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

Widget _wrap(Widget child, {bool dark = false, double textScale = 1}) {
  final data = dark
      ? ZylvaniThemeData.monoDark()
      : ZylvaniThemeData.monoLight();
  return MaterialApp(
    theme: data.toMaterialTheme(),
    home: MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
      child: ZylvaniTheme(data: data, child: child),
    ),
  );
}

void main() {
  testWidgets('ZylvaniLogo works under SliverFillRemaining', (tester) async {
    await tester.pumpWidget(
      _wrap(
        Scaffold(
          body: CustomScrollView(
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      ZylvaniLogo(productName: 'Desk'),
                      ZylvaniLogo(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('ZylvaniLogo keeps its intrinsic width in unbounded parents', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        Scaffold(
          body: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: const [ZylvaniLogo(productName: 'Desk')]),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(ZylvaniLogo)).width, greaterThan(60));
  });

  testWidgets('ZylvaniLogo scales down at 2x text in a narrow box', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 120,
              child: ZylvaniLogo(size: 28, productName: 'Desk'),
            ),
          ),
        ),
        dark: true,
        textScale: 2,
      ),
    );
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byType(ZylvaniLogo)).width,
      lessThanOrEqualTo(120),
    );
  });
}
