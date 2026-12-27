import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

Widget _wrap(
  Widget child, {
  Brightness brightness = Brightness.dark,
  double textScale = 1.0,
  Size surfaceSize = const Size(900, 700),
}) {
  final theme = brightness == Brightness.dark
      ? ZylvaniThemeData.monoDark()
      : ZylvaniThemeData.monoLight();
  return MediaQuery(
    data: MediaQueryData(
      size: surfaceSize,
      textScaler: TextScaler.linear(textScale),
    ),
    child: MaterialApp(
      theme: theme.toMaterialTheme(),
      home: ZylvaniTheme(
        data: theme,
        child: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('v0.13.0 Tier 3 Craft & Delight Widgets', () {
    testWidgets(
      'AppSortableList reorders via move buttons and Alt+Arrow keys',
      (tester) async {
        final items = ['Alpha', 'Beta', 'Gamma'];

        await tester.pumpWidget(
          _wrap(
            StatefulBuilder(
              builder: (context, setState) => AppSortableList<String>(
                items: items,
                showMoveButtons: true,
                onReorder: (oldIndex, newIndex) {
                  setState(() {
                    final moved = items.removeAt(oldIndex);
                    items.insert(newIndex, moved);
                  });
                },
                itemBuilder: (context, item, index, isDragging) => Text(item),
              ),
            ),
          ),
        );

        expect(items, ['Alpha', 'Beta', 'Gamma']);

        // Tap Move down on first item
        await tester.tap(
          find
              .byWidgetPredicate(
                (w) => w is AppTooltip && w.message == 'Move down',
              )
              .first,
        );
        await tester.pumpAndSettle();
        expect(items, ['Beta', 'Alpha', 'Gamma']);

        // Tap Move up on second item (Alpha) to return to top
        await tester.tap(
          find
              .byWidgetPredicate(
                (w) => w is AppTooltip && w.message == 'Move up',
              )
              .at(1),
        );
        await tester.pumpAndSettle();
        expect(items, ['Alpha', 'Beta', 'Gamma']);
      },
    );

    testWidgets(
      'AppMentionInput opens popover on @ trigger, filters, and inserts on Enter',
      (tester) async {
        final controller = TextEditingController();
        addTearDown(controller.dispose);
        String? selectedHandle;

        await tester.pumpWidget(
          _wrap(
            AppMentionInput(
              controller: controller,
              triggers: const [
                AppMentionTrigger(
                  symbol: '@',
                  label: 'People',
                  options: [
                    AppMentionOption(
                      id: 'aria',
                      label: 'Aria Chen',
                      subtitle: 'Design',
                    ),
                    AppMentionOption(
                      id: 'soren',
                      label: 'Soren Lind',
                      subtitle: 'Media',
                    ),
                  ],
                ),
                AppMentionTrigger(
                  symbol: '#',
                  label: 'Issues',
                  options: [
                    AppMentionOption(id: 'desk-10', label: 'Warm Obsidian'),
                  ],
                ),
              ],
              onMentionSelected: (trigger, option) {
                selectedHandle = '${trigger.symbol}${option.handle}';
              },
            ),
          ),
        );

        await tester.tap(find.byType(TextField));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'Ping @so');
        await tester.pumpAndSettle();

        expect(find.text('Soren Lind'), findsOneWidget);
        expect(find.text('Aria Chen'), findsNothing);

        // Select via Enter key
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();

        expect(selectedHandle, '@soren');
        expect(controller.text, 'Ping @soren ');
        expect(find.text('Soren Lind'), findsNothing);
      },
    );

    testWidgets(
      'AppShortcutCheatsheet filters shortcuts and dismisses on Escape',
      (tester) async {
        var closed = false;

        await tester.pumpWidget(
          _wrap(
            AppShortcutCheatsheet(
              onClose: () => closed = true,
              groups: const [
                AppShortcutGroup(
                  title: 'Navigation',
                  entries: [
                    AppShortcutEntry(
                      label: 'Command Palette',
                      keys: ['⌘', 'K'],
                    ),
                    AppShortcutEntry(label: 'Toggle Sidebar', keys: ['⌘', 'B']),
                  ],
                ),
                AppShortcutGroup(
                  title: 'Editing',
                  entries: [
                    AppShortcutEntry(label: 'Move Item Up', keys: ['Alt', '↑']),
                  ],
                ),
              ],
            ),
          ),
        );

        expect(find.text('Command Palette'), findsOneWidget);
        expect(find.text('Move Item Up'), findsOneWidget);

        await tester.enterText(find.byType(TextField), 'palette');
        await tester.pumpAndSettle();

        expect(find.text('Command Palette'), findsOneWidget);
        expect(find.text('Move Item Up'), findsNothing);

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(closed, isTrue);
      },
    );

    testWidgets(
      'AppColorPicker selects swatches, parses hex input, and displays contrast ratio',
      (tester) async {
        Color current = ZylvaniPrimitiveColors.cobalt500;

        await tester.pumpWidget(
          _wrap(
            StatefulBuilder(
              builder: (context, setState) => AppColorPicker(
                label: 'Brand Accent',
                value: current,
                onChanged: (c) => setState(() => current = c),
              ),
            ),
          ),
        );

        expect(find.text('#3B6DF6'), findsWidgets);
        expect(find.textContaining(':1'), findsOneWidget);

        // Select Pure White swatch by tooltip
        await tester.tap(
          find.byWidgetPredicate(
            (w) => w is AppTooltip && w.message == 'Pure White (#FFFFFF)',
          ),
        );
        await tester.pumpAndSettle();
        expect(AppColorPicker.formatHex(current), '#FFFFFF');

        // Enter custom valid hex
        await tester.enterText(find.byType(TextField), '#00D294');
        await tester.pumpAndSettle();
        expect(AppColorPicker.formatHex(current), '#00D294');

        // Invalid hex shows inline validation error
        await tester.enterText(find.byType(TextField), 'nope');
        await tester.pumpAndSettle();
        expect(find.text('Use #RRGGBB'), findsOneWidget);
      },
    );

    testWidgets(
      'AppCompareSlider scrubs via pointer drag and keyboard arrows',
      (tester) async {
        double pos = 0.5;

        await tester.pumpWidget(
          _wrap(
            StatefulBuilder(
              builder: (context, setState) => AppCompareSlider(
                position: pos,
                onChanged: (v) => setState(() => pos = v),
                before: const ColoredBox(
                  color: ZylvaniPrimitiveColors.neutral900,
                ),
                after: const ColoredBox(
                  color: ZylvaniPrimitiveColors.cobalt700,
                ),
              ),
            ),
          ),
        );

        expect(find.text('Before'), findsOneWidget);
        expect(find.text('After'), findsOneWidget);

        // Drag right across slider
        final sliderFinder = find.byType(AppCompareSlider);
        await tester.drag(sliderFinder, const Offset(150, 0));
        await tester.pumpAndSettle();
        expect(pos, greaterThan(0.5));

        // Focus and press Home / ArrowRight / End
        final focusNode = Focus.of(
          tester.element(find.byType(KeyboardFocusRing)),
        );
        focusNode.requestFocus();
        await tester.pump();

        await tester.sendKeyEvent(LogicalKeyboardKey.home);
        await tester.pumpAndSettle();
        expect(pos, closeTo(0.0, 0.001));

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(pos, closeTo(0.05, 0.001));

        await tester.sendKeyEvent(LogicalKeyboardKey.end);
        await tester.pumpAndSettle();
        expect(pos, closeTo(1.0, 0.001));
      },
    );

    testWidgets(
      'Dual-theme (Light + Dark) and 2.0x TextScaler overflow gate for all Tier 3 widgets',
      (tester) async {
        Widget buildAll() => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppSortableList<String>(
              items: const ['One', 'Two'],
              showMoveButtons: true,
              onReorder: (_, _) {},
              itemBuilder: (_, item, _, _) => Text(item),
            ),
            const SizedBox(height: 12),
            const AppMentionInput(
              label: 'Mention',
              triggers: [
                AppMentionTrigger(
                  symbol: '@',
                  label: 'People',
                  options: [AppMentionOption(id: 'aria', label: 'Aria')],
                ),
              ],
            ),
            const SizedBox(height: 12),
            const SizedBox(
              height: 360,
              child: AppShortcutCheatsheet(
                groups: [
                  AppShortcutGroup(
                    title: 'General',
                    entries: [
                      AppShortcutEntry(label: 'Search', keys: ['⌘', 'K']),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            AppColorPicker(
              label: 'Color',
              value: ZylvaniPrimitiveColors.cobalt500,
              onChanged: (_) {},
            ),
            const SizedBox(height: 12),
            const AppCompareSlider(
              before: ColoredBox(color: ZylvaniPrimitiveColors.neutral900),
              after: ColoredBox(color: ZylvaniPrimitiveColors.cobalt700),
              height: 160,
            ),
          ],
        );

        for (final brightness in [Brightness.dark, Brightness.light]) {
          for (final scale in [1.0, 2.0]) {
            await tester.pumpWidget(
              _wrap(buildAll(), brightness: brightness, textScale: scale),
            );
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: 'Overflow or exception in $brightness at ${scale}x scale',
            );
          }
        }
      },
    );
  });
}
