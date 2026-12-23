import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

Widget _wrap(Widget child, {bool dark = true}) {
  final t = dark ? ZylvaniThemeData.monoDark() : ZylvaniThemeData.monoLight();
  return MaterialApp(
    theme: t.toMaterialTheme(),
    home: Scaffold(body: Center(child: child)),
  );
}

void main() {
  testWidgets('AppKbd and AppShortcutHint render keycap pills', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppKbd('Esc'),
            SizedBox(width: 8),
            AppShortcutHint(keys: ['⌘', 'K']),
          ],
        ),
      ),
    );
    expect(find.text('Esc'), findsOneWidget);
    expect(find.text('⌘'), findsOneWidget);
    expect(find.text('K'), findsOneWidget);
  });

  testWidgets(
    'AppCommandPalette filters, navigates with keyboard, and selects',
    (tester) async {
      AppCommandItem? picked;
      var dismissed = false;

      final items = [
        AppCommandItem(
          id: 'create',
          label: 'Create Workspace',
          group: 'Workspace',
          shortcutKeys: const ['⌘', 'N'],
        ),
        AppCommandItem(
          id: 'deploy',
          label: 'Deploy Build',
          subtitle: 'Publish release',
          group: 'Actions',
        ),
      ];

      await tester.pumpWidget(
        _wrap(
          AppCommandPalette(
            items: items,
            onSelected: (item) => picked = item,
            onDismiss: () => dismissed = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Create Workspace'), findsOneWidget);
      expect(find.text('Deploy Build'), findsOneWidget);

      // Filter down to empty state
      await tester.enterText(find.byType(TextField), 'zzzz-no-match');
      await tester.pumpAndSettle();
      expect(find.text('No matching commands'), findsOneWidget);

      // Clear and filter to Deploy
      await tester.enterText(find.byType(TextField), 'deploy');
      await tester.pumpAndSettle();
      expect(find.text('Deploy Build'), findsOneWidget);
      expect(find.text('Create Workspace'), findsNothing);

      // Press Enter to select
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(picked?.id, 'deploy');

      // Press Escape to dismiss
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(dismissed, isTrue);
    },
  );

  testWidgets('AppPopoverMenu opens, invokes item, and closes', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      _wrap(
        AppPopoverMenu(
          entries: [
            AppMenuItem(
              label: 'Duplicate',
              icon: Icons.copy_rounded,
              onSelected: () => tapped = true,
            ),
            const AppMenuDivider(),
            const AppMenuItem(label: 'Delete', destructive: true),
          ],
          builder: (context, toggle, isOpen) =>
              AppButton(label: 'Actions', onPressed: toggle),
        ),
      ),
    );

    await tester.tap(find.text('Actions'));
    await tester.pumpAndSettle();
    expect(find.text('Duplicate'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);

    await tester.tap(find.text('Duplicate'));
    await tester.pumpAndSettle();
    expect(tapped, isTrue);
    expect(find.text('Duplicate'), findsNothing);
  });

  testWidgets('AppMetricCard and AppSparkline scrub on hover', (tester) async {
    await tester.pumpWidget(
      _wrap(
        SizedBox(
          width: 300,
          child: AppMetricCard(
            label: 'Active Sessions',
            value: '18,420',
            delta: '+14.2%',
            caption: '24h active',
            tone: AppSparklineTone.positive,
            sparklineValues: const [10, 20, 30, 40, 50],
            sparklineFormatter: (v) => 'val:${v.round()}',
          ),
        ),
      ),
    );

    expect(find.text('Active Sessions'), findsOneWidget);
    expect(find.text('18,420'), findsOneWidget);
    expect(find.text('+14.2%'), findsOneWidget);

    final sparklineCenter = tester.getCenter(find.byType(AppSparkline));
    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: Offset.zero);
    await tester.pump();
    await gesture.moveTo(sparklineCenter);
    await tester.pumpAndSettle();

    expect(find.text('val:30'), findsOneWidget);
    await gesture.moveTo(Offset.zero);
    await gesture.removePointer();
    await tester.pumpAndSettle();
    expect(find.text('18,420'), findsOneWidget);
  });

  testWidgets('AppActivityTimeline renders entries and metadata pills', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const SizedBox(
          width: 480,
          child: AppActivityTimeline(
            entries: [
              AppTimelineEntry(
                id: '1',
                title: 'Release shipped',
                timestamp: '2m ago',
                actorName: 'Tron',
                actorInitials: 'TR',
                tone: AppTimelineTone.success,
                description: 'All checks green.',
                metadataTags: ['v0.8.0', 'prod'],
              ),
              AppTimelineEntry(
                id: '2',
                title: 'Build queued',
                timestamp: '10m ago',
                filledNode: false,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Release shipped'), findsOneWidget);
    expect(find.text('TR'), findsOneWidget);
    expect(find.text('v0.8.0'), findsOneWidget);
    expect(find.text('Build queued'), findsOneWidget);
  });

  testWidgets('AppKeyValueList masks secret, reveals, and copies', (
    tester,
  ) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          return null;
        });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    AppKeyValueItem? copied;
    await tester.pumpWidget(
      _wrap(
        SizedBox(
          width: 520,
          child: AppKeyValueList(
            onCopied: (item) => copied = item,
            items: const [
              AppKeyValueItem(
                label: 'Secret Key',
                value: 'zv_secret_1234',
                secret: true,
                copyable: true,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('••••••••••••'), findsOneWidget);
    expect(find.text('zv_secret_1234'), findsNothing);

    await tester.tap(find.text('Reveal'));
    await tester.pumpAndSettle();
    expect(find.text('zv_secret_1234'), findsOneWidget);

    await tester.tap(find.text('Copy'));
    await tester.pump();
    expect(copied?.value, 'zv_secret_1234');
    expect(find.text('Copied'), findsOneWidget);

    // Advance past 1600ms reset timer cleanly
    await tester.pump(const Duration(milliseconds: 1700));
  });

  testWidgets('AppCodeBlock renders snippet, line numbers, and copy morph', (
    tester,
  ) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          return null;
        });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    var copied = false;
    await tester.pumpWidget(
      _wrap(
        SizedBox(
          width: 520,
          child: AppCodeBlock(
            filename: 'main.dart',
            language: 'dart',
            code: 'void main() {\n  runApp(const App());\n}',
            onCopied: () => copied = true,
          ),
        ),
      ),
    );

    expect(find.text('main.dart'), findsOneWidget);
    expect(find.text('Copy'), findsOneWidget);
    await tester.tap(find.text('Copy'));
    await tester.pump();
    expect(copied, isTrue);
    expect(find.text('Copied'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1700));
  });

  testWidgets('AppFileDropzone triggers picker and removes files', (
    tester,
  ) async {
    var picked = false;
    AppUploadedFile? removed;
    const sample = AppUploadedFile(
      id: 'f1',
      name: 'tokens.json',
      sizeLabel: '42 KB',
      progress: 0.5,
    );

    await tester.pumpWidget(
      _wrap(
        SizedBox(
          width: 480,
          child: AppFileDropzone(
            onPickFiles: () => picked = true,
            files: const [sample],
            onRemoveFile: (f) => removed = f,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Drop files here or click to browse'));
    await tester.pump();
    expect(picked, isTrue);

    expect(find.text('tokens.json'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pump();
    expect(removed?.id, 'f1');
  });

  testWidgets('AppOtpInput distributes pasted code and fires onCompleted', (
    tester,
  ) async {
    String? completed;
    await tester.pumpWidget(
      _wrap(
        AppOtpInput(
          length: 6,
          label: 'Code',
          onCompleted: (v) => completed = v,
        ),
      ),
    );

    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(6));
    await tester.enterText(fields.first, '482910');
    await tester.pumpAndSettle();
    expect(completed, '482910');
  });

  testWidgets('AppToggleButtonGroup supports multi and single select', (
    tester,
  ) async {
    Set<String> selected = {'bold'};
    await tester.pumpWidget(
      _wrap(
        StatefulBuilder(
          builder: (context, setState) => AppToggleButtonGroup<String>(
            selected: selected,
            onChanged: (next) => setState(() => selected = next),
            options: const [
              AppToggleOption(value: 'bold', label: 'Bold'),
              AppToggleOption(value: 'italic', label: 'Italic'),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.text('Italic'));
    await tester.pumpAndSettle();
    expect(selected, {'bold', 'italic'});

    await tester.tap(find.text('Bold'));
    await tester.pumpAndSettle();
    expect(selected, {'italic'});
  });

  testWidgets('AppRating updates on tap and respects readOnly', (tester) async {
    double rating = 2;
    await tester.pumpWidget(
      _wrap(
        StatefulBuilder(
          builder: (context, setState) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppRating(
                value: rating,
                onChanged: (v) => setState(() => rating = v),
              ),
              const AppRating(value: 4.5, readOnly: true),
            ],
          ),
        ),
      ),
    );

    expect(find.text('2 / 5'), findsOneWidget);
    expect(find.text('4.5 / 5'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.star_outline_rounded).last);
    await tester.pumpAndSettle();
    expect(rating, 5);
    expect(find.text('5 / 5'), findsOneWidget);
  });

  testWidgets('AppSplitPane resizes when divider is dragged', (tester) async {
    double ratio = 0.5;
    await tester.pumpWidget(
      _wrap(
        SizedBox(
          width: 600,
          height: 200,
          child: AppSplitPane(
            initialRatio: ratio,
            onRatioChanged: (r) => ratio = r,
            left: const Text('Left Pane'),
            right: const Text('Right Pane'),
          ),
        ),
      ),
    );

    expect(find.text('Left Pane'), findsOneWidget);
    expect(find.text('Right Pane'), findsOneWidget);

    final divider = find.byWidgetPredicate(
      (w) => w is MouseRegion && w.cursor == SystemMouseCursors.resizeColumn,
    );
    await tester.drag(divider, const Offset(100, 0));
    await tester.pumpAndSettle();
    expect(ratio, greaterThan(0.55));
  });

  testWidgets('showAppToast mounts in overlay and dismisses via button', (
    tester,
  ) async {
    var actionCalled = false;
    await tester.pumpWidget(
      _wrap(
        Builder(
          builder: (context) => AppButton(
            label: 'Show Toast',
            onPressed: () => showAppToast(
              context: context,
              title: 'Saved',
              description: 'Changes persisted.',
              tone: AppToastTone.success,
              actionLabel: 'Undo',
              duration: Duration.zero,
              onAction: () => actionCalled = true,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Show Toast'));
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(actionCalled, isTrue);
    expect(find.text('Saved'), findsNothing);
  });
}
