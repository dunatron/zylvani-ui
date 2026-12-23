import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

Widget _harness(Widget home, {Size size = const Size(1200, 800)}) {
  final theme = ZylvaniThemeData.monoDark();
  return MaterialApp(
    theme: theme.toMaterialTheme(),
    builder: (context, c) => MediaQuery(
      data: MediaQueryData(size: size),
      child: ZylvaniTheme(data: theme, child: c!),
    ),
    home: home,
  );
}

const _groups = [
  AppShortcutGroup(
    title: 'Navigation',
    entries: [
      AppShortcutEntry(label: 'Open command palette', keys: ['Ctrl', 'K']),
      AppShortcutEntry(label: 'Go to issues', keys: ['G', 'I']),
    ],
  ),
  AppShortcutGroup(
    title: 'Editing',
    entries: [
      AppShortcutEntry(
        label: 'Save',
        keys: ['Ctrl', 'S'],
        description: 'Persist the draft',
      ),
    ],
  ),
];

void main() {
  group('AppToastStack', () {
    testWidgets('renders nothing when there are no toasts', (tester) async {
      await tester.pumpWidget(
        _harness(const Scaffold(body: AppToastStack(toasts: []))),
      );
      expect(find.byType(AppToast), findsNothing);
    });

    testWidgets('stacks toasts and dismisses the one whose button is tapped', (
      tester,
    ) async {
      final dismissed = <String>[];
      await tester.pumpWidget(
        _harness(
          Scaffold(
            body: AppToastStack(
              toasts: const [
                AppToastData(id: 'a', title: 'Saved', description: 'Draft'),
                AppToastData(
                  id: 'b',
                  title: 'Deploy failed',
                  tone: AppToastTone.danger,
                ),
              ],
              onDismiss: dismissed.add,
            ),
          ),
        ),
      );
      expect(find.byType(AppToast), findsNWidgets(2));
      expect(find.text('Draft'), findsOneWidget);

      final dismissButtons = find.bySemanticsLabel('Dismiss notification');
      expect(dismissButtons, findsNWidgets(2));
      await tester.tap(dismissButtons.at(1));
      expect(dismissed, ['b']);
    });

    testWidgets('without onDismiss no dismiss buttons are shown', (
      tester,
    ) async {
      await tester.pumpWidget(
        _harness(
          const Scaffold(
            body: AppToastStack(
              toasts: [AppToastData(id: 'a', title: 'Saved')],
            ),
          ),
        ),
      );
      expect(find.text('Saved'), findsOneWidget);
      expect(find.bySemanticsLabel('Dismiss notification'), findsNothing);
    });

    testWidgets('action pill invokes the toast action', (tester) async {
      var undone = 0;
      await tester.pumpWidget(
        _harness(
          Scaffold(
            body: AppToastStack(
              toasts: [
                AppToastData(
                  id: 'u',
                  title: 'Item archived',
                  actionLabel: 'Undo',
                  onAction: () => undone++,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.tap(find.text('Undo'));
      expect(undone, 1);
    });
  });

  group('showZylvaniConfirm', () {
    Future<void> open(
      WidgetTester tester,
      void Function(bool) onResult, {
      Size size = const Size(1200, 800),
    }) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        _harness(
          Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  onResult(
                    await showZylvaniConfirm(
                      context: context,
                      title: 'Delete project',
                      message: 'This cannot be undone.',
                      confirmLabel: 'Delete',
                      danger: true,
                    ),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
          size: size,
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
    }

    testWidgets('confirm returns true on desktop', (tester) async {
      bool? result;
      await open(tester, (r) => result = r);
      expect(find.text('Delete project'), findsOneWidget);
      expect(find.text('This cannot be undone.'), findsOneWidget);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(result, isTrue);
      expect(find.text('Delete project'), findsNothing);
    });

    testWidgets('cancel returns false on desktop', (tester) async {
      bool? result;
      await open(tester, (r) => result = r);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(result, isFalse);
    });

    testWidgets('compact windows confirm from the bottom sheet', (
      tester,
    ) async {
      bool? result;
      await open(tester, (r) => result = r, size: const Size(390, 800));
      expect(find.byType(BottomSheet), findsOneWidget);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(result, isTrue);
    });
  });

  group('showZylvaniPicker', () {
    testWidgets('selecting an item closes the picker and runs its callback', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final picked = <String>[];
      await tester.pumpWidget(
        _harness(
          Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showZylvaniPicker(
                  context: context,
                  title: 'Switch project',
                  items: [
                    AppSidebarPickerItem(
                      label: 'Alpha',
                      onTap: () => picked.add('Alpha'),
                    ),
                    AppSidebarPickerItem(
                      label: 'Beta',
                      selected: true,
                      onTap: () => picked.add('Beta'),
                    ),
                  ],
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Switch project'), findsOneWidget);

      await tester.tap(find.text('Beta'));
      await tester.pumpAndSettle();
      expect(picked, ['Beta']);
      expect(find.text('Switch project'), findsNothing);
    });
  });

  group('AppShortcutCheatsheet', () {
    Future<void> open(WidgetTester tester) async {
      await tester.pumpWidget(
        _harness(
          Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () =>
                    showAppShortcutCheatsheet(context, groups: _groups),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
    }

    testWidgets('lists every group and filters by label, key, or description', (
      tester,
    ) async {
      await open(tester);
      expect(find.text('Keyboard shortcuts'), findsOneWidget);
      expect(find.text('Open command palette'), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'persist');
      await tester.pumpAndSettle();
      expect(find.text('Save'), findsOneWidget);
      expect(find.text('Open command palette'), findsNothing);
      expect(find.text('Navigation'), findsNothing);

      await tester.enterText(find.byType(TextField), 'navigation');
      await tester.pumpAndSettle();
      expect(find.text('Open command palette'), findsOneWidget);
      expect(find.text('Go to issues'), findsOneWidget);
      expect(find.text('Save'), findsNothing);
    });

    testWidgets('shows a no-match message and clear filter restores groups', (
      tester,
    ) async {
      await open(tester);
      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('No shortcuts match "zzz"'), findsOneWidget);

      await tester.tap(find.byTooltip('Clear filter'));
      await tester.pumpAndSettle();
      expect(find.text('Open command palette'), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);
      expect(find.byTooltip('Clear filter'), findsNothing);
    });

    testWidgets('Escape and the close control dismiss the cheatsheet', (
      tester,
    ) async {
      await open(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Keyboard shortcuts'), findsNothing);

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Esc'));
      await tester.pumpAndSettle();
      expect(find.text('Keyboard shortcuts'), findsNothing);
    });
  });
}
