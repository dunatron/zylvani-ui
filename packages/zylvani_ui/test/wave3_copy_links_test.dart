import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

Widget _wrap(Widget child, {double? textScale}) {
  final t = ZylvaniThemeData.monoDark();
  return MaterialApp(
    theme: t.toMaterialTheme(),
    builder: textScale == null
        ? null
        : (context, app) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: app!,
          ),
    home: Scaffold(body: Center(child: child)),
  );
}

void _mockClipboard(void Function(String?) onCopy) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          onCopy((call.arguments as Map)['text'] as String?);
        }
        return null;
      });
}

void _clearClipboardMock() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(SystemChannels.platform, null);
}

// ignore: deprecated_member_use
const _paletteGroups = <ShellPaletteGroup>[
  // ignore: deprecated_member_use
  ShellPaletteGroup(
    caption: 'Jump to',
    items: [
      // ignore: deprecated_member_use
      ShellPaletteItem(
        id: 'projects',
        label: 'Projects',
        icon: Icons.folder_outlined,
        kind: ShellPaletteKind.jump,
      ),
    ],
  ),
];

void main() {
  group('ShellCommandPalette footer', () {
    Future<void> pumpPalette(
      WidgetTester tester, {
      required double width,
      double textScale = 1,
    }) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        _wrap(
          // ignore: deprecated_member_use
          const ShellCommandPalette(groups: _paletteGroups),
          textScale: textScale,
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('renders at 320px with no overflow', (tester) async {
      await pumpPalette(tester, width: 320);
      // ignore: deprecated_member_use
      expect(find.byType(ShellCommandPalette), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('hint footer never overflows on narrow desktop panels', (
      tester,
    ) async {
      for (final width in <double>[601, 640, 720]) {
        for (final scale in <double>[1, 1.3, 1.6]) {
          await pumpPalette(tester, width: width, textScale: scale);
          expect(find.text('new tab'), findsOneWidget);
          expect(
            tester.takeException(),
            isNull,
            reason: 'overflow at width $width, text scale $scale',
          );
        }
      }
    });
  });

  group('AppExternalLink', () {
    const url = 'https://github.com/example/repo/commit/0123456789abcdef';

    testWidgets('shows label, open icon, and opens on tap', (tester) async {
      var opened = 0;
      await tester.pumpWidget(
        _wrap(
          AppExternalLink(
            url: url,
            label: 'View commit',
            onOpen: () => opened++,
          ),
        ),
      );

      expect(find.text('View commit'), findsOneWidget);
      expect(find.byIcon(AppIcons.openInNew), findsOneWidget);
      expect(find.byType(CopyIconButton), findsOneWidget);

      await tester.tap(find.text('View commit'));
      await tester.pump();
      expect(opened, 1);

      await tester.tap(find.byIcon(AppIcons.openInNew));
      await tester.pump();
      expect(opened, 2);
    });

    testWidgets('opens with keyboard activation', (tester) async {
      var opened = 0;
      await tester.pumpWidget(
        _wrap(AppExternalLink(url: url, onOpen: () => opened++)),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(opened, 1);
    });

    testWidgets('copy button copies the full URL with feedback', (
      tester,
    ) async {
      String? copied;
      var opened = 0;
      _mockClipboard((text) => copied = text);
      addTearDown(_clearClipboardMock);

      await tester.pumpWidget(
        _wrap(
          AppExternalLink(
            url: url,
            label: 'View commit',
            onOpen: () => opened++,
          ),
        ),
      );
      await tester.tap(find.byType(CopyIconButton));
      await tester.pump();

      expect(copied, url);
      expect(opened, 0);
      expect(find.text('Link copied'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('hides copy button when showCopy is false and falls back to '
        'the URL as label', (tester) async {
      await tester.pumpWidget(
        _wrap(const AppExternalLink(url: url, showCopy: false)),
      );
      expect(find.text(url), findsOneWidget);
      expect(find.byType(CopyIconButton), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('fits a narrow 240px slot with a long URL', (tester) async {
      await tester.pumpWidget(
        _wrap(const SizedBox(width: 240, child: AppExternalLink(url: url))),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('AppIdChip', () {
    const sha = '0123456789abcdef0123456789abcdef01234567';

    testWidgets('shows label prefix and value', (tester) async {
      await tester.pumpWidget(
        _wrap(const AppIdChip(value: 'ac26e98', label: 'commit')),
      );
      expect(find.text('commit'), findsOneWidget);
      expect(find.text('ac26e98'), findsOneWidget);
      expect(find.byType(CopyIconButton), findsOneWidget);
    });

    testWidgets('truncates the middle for display but copies the full value', (
      tester,
    ) async {
      String? copied;
      _mockClipboard((text) => copied = text);
      addTearDown(_clearClipboardMock);

      await tester.pumpWidget(
        _wrap(const AppIdChip(value: sha, truncateMiddle: 11)),
      );
      expect(find.text(sha), findsNothing);
      expect(find.text('01234…34567'), findsOneWidget);

      await tester.tap(find.byType(CopyIconButton));
      await tester.pump();
      expect(copied, sha);
      expect(find.text('Copied'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('tap on the pill fires onTap without copying', (tester) async {
      String? copied;
      var taps = 0;
      _mockClipboard((text) => copied = text);
      addTearDown(_clearClipboardMock);

      await tester.pumpWidget(
        _wrap(
          AppIdChip(
            value: sha,
            label: 'commit',
            truncateMiddle: 9,
            tapTooltip: 'Open commit',
            onTap: () => taps++,
          ),
        ),
      );
      await tester.tap(find.text('0123…4567'));
      await tester.pump();
      expect(taps, 1);
      expect(copied, isNull);

      await tester.tap(find.byType(CopyIconButton));
      await tester.pump();
      expect(copied, sha);
      expect(taps, 1);
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('middleEllipsis leaves short values alone', (tester) async {
      expect(middleEllipsis('abc', 11), 'abc');
      expect(middleEllipsis(sha, 3), sha);
      expect(middleEllipsis(sha, 8), '0123…567');
    });

    testWidgets('fits a narrow 160px slot', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const SizedBox(
            width: 160,
            child: AppIdChip(
              value: 'snapshot-2026-12-24T01-00-00Z-very-long-identifier',
              label: 'snapshot',
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });
}
