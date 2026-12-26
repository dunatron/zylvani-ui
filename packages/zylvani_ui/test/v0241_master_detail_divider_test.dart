import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

const _masterKey = Key('amd-master');
const _detailKey = Key('amd-detail');

Widget _wrap(Widget child, {TextDirection direction = TextDirection.ltr}) {
  return MaterialApp(
    home: Directionality(
      textDirection: direction,
      child: ZylvaniTheme(
        data: ZylvaniThemeData.monoDark(),
        child: Scaffold(body: child),
      ),
    ),
  );
}

Widget _masterDetail({
  bool resizable = true,
  double splitBreakpoint = 1024,
  double initialDetailFraction = 0.45,
  Widget? emptyDetail,
  Widget? detail = const SizedBox.expand(key: _detailKey),
}) {
  return AppMasterDetail(
    resizable: resizable,
    splitBreakpoint: splitBreakpoint,
    initialDetailFraction: initialDetailFraction,
    emptyDetail: emptyDetail,
    master: const SizedBox.expand(key: _masterKey),
    detail: detail,
  );
}

Finder _handle() => find.descendant(
  of: find.byType(AppMasterDetail),
  matching: find.byWidgetPredicate((w) => w is SizedBox && w.width == 9.0),
);

void _setSurface(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
}

/// Asserts no layout exception and that the panes plus divider fill the width.
void _expectNoOverflowAndFilled(WidgetTester tester, double width) {
  expect(tester.takeException(), isNull);
  final master = tester.getSize(find.byKey(_masterKey)).width;
  final detail = tester.getSize(find.byKey(_detailKey)).width;
  final divider = _handle().evaluate().isEmpty
      ? 1.0
      : tester.getSize(_handle()).width;
  expect(
    master + detail + divider,
    moreOrLessEquals(width, epsilon: 0.01),
    reason: 'master $master + detail $detail + divider $divider != $width',
  );
}

/// Drags the divider by [dx] logical pixels. The first 20 px overcome the
/// horizontal drag slop, so the divider itself moves by exactly [dx].
Future<void> _dragDivider(WidgetTester tester, double dx) async {
  final gesture = await tester.startGesture(
    tester.getCenter(_handle()),
    kind: PointerDeviceKind.mouse,
  );
  await gesture.moveBy(Offset(dx.sign * 20, 0));
  await tester.pump();
  await gesture.moveBy(Offset(dx, 0));
  await tester.pump();
  await gesture.up();
  await tester.pumpAndSettle();
}

void main() {
  group('AppMasterDetail resizable divider', () {
    testWidgets('resizable split renders without overflow at desktop widths', (
      tester,
    ) async {
      addTearDown(tester.view.reset);
      for (final width in <double>[1024, 1280, 1440, 1920, 2560]) {
        _setSurface(tester, Size(width, 900));
        await tester.pumpWidget(_wrap(_masterDetail()));
        await tester.pumpAndSettle();
        _expectNoOverflowAndFilled(tester, width);
        expect(tester.getSize(_handle()).width, 9.0);
      }
    });

    testWidgets('non-resizable split keeps a 1 px divider and fills width', (
      tester,
    ) async {
      addTearDown(tester.view.reset);
      _setSurface(tester, const Size(1440, 900));
      await tester.pumpWidget(_wrap(_masterDetail(resizable: false)));
      await tester.pumpAndSettle();
      expect(_handle(), findsNothing);
      _expectNoOverflowAndFilled(tester, 1440);
    });

    testWidgets('dragging the divider resizes panes without overflow', (
      tester,
    ) async {
      addTearDown(tester.view.reset);
      _setSurface(tester, const Size(1440, 900));
      await tester.pumpWidget(_wrap(_masterDetail()));
      await tester.pumpAndSettle();
      _expectNoOverflowAndFilled(tester, 1440);

      final before = tester.getSize(find.byKey(_detailKey)).width;

      // Drag left: detail grows.
      await _dragDivider(tester, -120);
      _expectNoOverflowAndFilled(tester, 1440);
      final grown = tester.getSize(find.byKey(_detailKey)).width;
      expect(grown, moreOrLessEquals(before + 120, epsilon: 0.5));

      // Drag right: detail shrinks.
      await _dragDivider(tester, 200);
      _expectNoOverflowAndFilled(tester, 1440);
      final shrunk = tester.getSize(find.byKey(_detailKey)).width;
      expect(shrunk, moreOrLessEquals(grown - 200, epsilon: 0.5));
    });

    testWidgets('dragging far past either limit never overflows', (
      tester,
    ) async {
      addTearDown(tester.view.reset);
      for (final width in <double>[1024, 1440]) {
        _setSurface(tester, Size(width, 900));
        await tester.pumpWidget(_wrap(_masterDetail()));
        await tester.pumpAndSettle();

        await _dragDivider(tester, -5000);
        _expectNoOverflowAndFilled(tester, width);
        expect(
          tester.getSize(find.byKey(_masterKey)).width,
          greaterThanOrEqualTo(320 - 0.01),
        );

        await _dragDivider(tester, 5000);
        _expectNoOverflowAndFilled(tester, width);
        expect(
          tester.getSize(find.byKey(_detailKey)).width,
          greaterThanOrEqualTo(340 - 0.01),
        );

        // After hitting a limit, a drag back responds immediately.
        final atMin = tester.getSize(find.byKey(_detailKey)).width;
        await _dragDivider(tester, -60);
        _expectNoOverflowAndFilled(tester, width);
        expect(
          tester.getSize(find.byKey(_detailKey)).width,
          moreOrLessEquals(atMin + 60, epsilon: 0.5),
        );
      }
    });

    testWidgets('RTL drag follows the pointer without overflow', (
      tester,
    ) async {
      addTearDown(tester.view.reset);
      _setSurface(tester, const Size(1440, 900));
      await tester.pumpWidget(
        _wrap(_masterDetail(), direction: TextDirection.rtl),
      );
      await tester.pumpAndSettle();
      _expectNoOverflowAndFilled(tester, 1440);
      final before = tester.getSize(find.byKey(_detailKey)).width;
      // In RTL the detail pane sits on the left, so dragging right grows it.
      await _dragDivider(tester, 100);
      _expectNoOverflowAndFilled(tester, 1440);
      expect(
        tester.getSize(find.byKey(_detailKey)).width,
        moreOrLessEquals(before + 100, epsilon: 0.5),
      );
    });

    testWidgets('narrow split with oversized minimums never overflows', (
      tester,
    ) async {
      addTearDown(tester.view.reset);
      for (final width in <double>[400, 600, 700]) {
        _setSurface(tester, Size(width, 700));
        await tester.pumpWidget(
          _wrap(
            _masterDetail(
              splitBreakpoint: 360,
              emptyDetail: const SizedBox.expand(key: _detailKey),
              detail: null,
            ),
          ),
        );
        await tester.pumpAndSettle();
        _expectNoOverflowAndFilled(tester, width);
        await _dragDivider(tester, -300);
        _expectNoOverflowAndFilled(tester, width);
      }
    });
  });
}
