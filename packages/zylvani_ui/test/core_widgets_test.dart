import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

Widget _harness(ZylvaniThemeData theme, Widget child) {
  return MaterialApp(
    theme: theme.toMaterialTheme(),
    builder: (context, c) => ZylvaniTheme(data: theme, child: c!),
    home: Scaffold(body: child),
  );
}

void main() {
  for (final (modeName, theme) in [
    ('Mono Dark', ZylvaniThemeData.monoDark()),
    ('Mono Light', ZylvaniThemeData.monoLight()),
  ]) {
    group('Core widgets ($modeName)', () {
      testWidgets(
        'AppButton, TagChip, AppBadge, AppTextField, CollapsibleCard',
        (tester) async {
          var tapped = false;
          ThemeMode selectedMode = ThemeMode.dark;

          await tester.pumpWidget(
            _harness(
              theme,
              SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppButton(
                        label: 'Deploy',
                        onPressed: () => tapped = true,
                      ),
                      const SizedBox(height: 12),
                      const TagChip(labelKey: 'env', value: 'production'),
                      const SizedBox(height: 12),
                      const AppBadge(label: 'Active'),
                      const SizedBox(height: 12),
                      const AppTextField(hint: 'Workspace name'),
                      const SizedBox(height: 12),
                      AppearanceModeControl(
                        value: selectedMode,
                        onChanged: (m) => selectedMode = m,
                      ),
                      const SizedBox(height: 12),
                      const CollapsibleCard(
                        title: 'Details',
                        child: Text('Card content'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );

          await tester.tap(find.text('Deploy'));
          await tester.pump();
          expect(tapped, isTrue);
          expect(find.text('production'), findsOneWidget);
          expect(find.text('Active'), findsOneWidget);
          expect(find.text('Details'), findsOneWidget);
        },
      );

      testWidgets('AppEmptyState and AppErrorState render cleanly', (
        tester,
      ) async {
        await tester.pumpWidget(
          _harness(
            theme,
            const Column(
              children: [
                AppEmptyState(
                  title: 'No projects yet',
                  body: 'Create your first workspace to begin.',
                ),
                AppErrorState(
                  title: 'Failed to load',
                  body: 'Check your connection and retry.',
                ),
              ],
            ),
          ),
        );

        expect(find.text('No projects yet'), findsOneWidget);
        expect(find.text('Failed to load'), findsOneWidget);
      });

      testWidgets('AppDialog preserves ZylvaniTheme across route boundary', (
        tester,
      ) async {
        ZylvaniThemeData? dialogTheme;

        await tester.pumpWidget(
          _harness(
            theme,
            Builder(
              builder: (context) => AppButton(
                label: 'Open dialog',
                onPressed: () {
                  showAppDialog<void>(
                    context: context,
                    title: 'Confirm action',
                    body: Builder(
                      builder: (dialogContext) {
                        dialogTheme = ZylvaniTheme.of(dialogContext);
                        return const Text('Proceed with update?');
                      },
                    ),
                  );
                },
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open dialog'));
        await tester.pumpAndSettle();

        expect(find.text('Confirm action'), findsOneWidget);
        expect(find.text('Proceed with update?'), findsOneWidget);
        expect(dialogTheme?.brightness, theme.brightness);
      });

      testWidgets('ZylvaniToast renders message and action cleanly', (
        tester,
      ) async {
        var undid = false;
        await tester.pumpWidget(
          _harness(
            theme,
            Center(
              child: ZylvaniToast(
                message: 'Saved changes',
                actionLabel: 'Undo',
                onAction: () => undid = true,
              ),
            ),
          ),
        );

        expect(find.text('Saved changes'), findsOneWidget);
        await tester.tap(find.text('Undo'));
        await tester.pump();
        expect(undid, isTrue);
      });

      testWidgets('Sliver helpers compose inside CustomScrollView', (
        tester,
      ) async {
        await tester.pumpWidget(
          _harness(
            theme,
            CustomScrollView(
              slivers: [
                SliverPinnedBar(
                  child: SizedBox(
                    height: theme.sliver.pinnedBarHeight,
                    child: const Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Pinned Filter Bar'),
                    ),
                  ),
                ),
                SliverContentConstraints(
                  slivers: [
                    SliverList.builder(
                      itemCount: 3,
                      itemBuilder: (_, i) => ListTile(title: Text('Row $i')),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );

        expect(find.text('Pinned Filter Bar'), findsOneWidget);
        expect(find.text('Row 0'), findsOneWidget);
        expect(find.text('Row 2'), findsOneWidget);
      });
    });
  }
}
