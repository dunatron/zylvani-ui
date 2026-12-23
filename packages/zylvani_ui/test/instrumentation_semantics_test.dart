import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

Widget _wrap(Widget child, {Brightness brightness = Brightness.dark}) {
  final themeData = brightness == Brightness.dark
      ? ZylvaniThemeData.monoDark()
      : ZylvaniThemeData.monoLight();
  return ZylvaniTheme(
    data: themeData,
    child: MaterialApp(
      theme: themeData.toMaterialTheme(),
      home: Scaffold(body: child),
    ),
  );
}

SemanticsNode? _findNodeByIdentifier(WidgetTester tester, String id) {
  SemanticsNode? match;
  void visit(SemanticsNode node) {
    if (match != null) return;
    if (node.getSemanticsData().identifier == id) {
      match = node;
      return;
    }
    node.visitChildren((child) {
      visit(child);
      return match == null;
    });
  }

  final root = tester
      .renderObject(find.byType(MaterialApp))
      .owner
      ?.semanticsOwner
      ?.rootSemanticsNode;
  if (root != null) visit(root);
  return match;
}

void main() {
  group('Monochrome Obsidian theme defaults', () {
    test('defaults to monochrome accent and true obsidian dark surfaces', () {
      const config = ZylvaniThemeConfig();
      expect(config.accent, ZylvaniAccent.monochrome);

      final dark = ZylvaniThemeData.monoDark();
      expect(dark.colors.bg, const Color(0xFF131211));
      expect(dark.colors.primary, const Color(0xFFFFFFFF));
      expect(dark.colors.primaryInk, const Color(0xFF201F1D));
      expect(dark.colors.accent, const Color(0xFFFFFFFF));
      expect(dark.colors.accentInk, const Color(0xFF201F1D));
      expect(dark.button.radius, 999.0);

      final light = ZylvaniThemeData.monoLight();
      expect(light.colors.bg, const Color(0xFFFFFFFF));
      expect(light.colors.primary, const Color(0xFF131211));
      expect(light.colors.primaryInk, const Color(0xFFFFFFFF));
      expect(light.colors.accent, const Color(0xFF131211));
      expect(light.colors.accentInk, const Color(0xFFFFFFFF));
    });
  });

  group('Marionette & Maestro widget semantics instrumentation', () {
    testWidgets(
      'ZylvaniInteractiveSurface exposes identifier, selected, and tap action',
      (tester) async {
        final handle = tester.ensureSemantics();
        var tapped = false;

        await tester.pumpWidget(
          _wrap(
            Center(
              child: ZylvaniInteractiveSurface(
                semanticsIdentifier: 'surface-deploy',
                semanticLabel: 'Deploy build',
                selected: true,
                onTap: () => tapped = true,
                child: const Text('Deploy'),
              ),
            ),
          ),
        );

        final node = _findNodeByIdentifier(tester, 'surface-deploy');
        expect(node, isNotNull);
        final data = node!.getSemanticsData();
        expect(data.identifier, 'surface-deploy');
        expect(data.flagsCollection.isButton, isTrue);
        expect(data.flagsCollection.isSelected, Tristate.isTrue);
        expect(data.hasAction(SemanticsAction.tap), isTrue);

        await tester.tap(find.text('Deploy'));
        expect(tapped, isTrue);
        handle.dispose();
      },
    );

    testWidgets(
      'AppButton and AppSelectableChip preserve tap actions and identifiers',
      (tester) async {
        final handle = tester.ensureSemantics();
        var chipSelected = false;

        await tester.pumpWidget(
          _wrap(
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppButton(
                  label: 'Launch',
                  semanticsIdentifier: 'btn-launch',
                  onPressed: () {},
                ),
                AppSelectableChip(
                  label: const Text('Active'),
                  selected: true,
                  semanticsIdentifier: 'chip-active',
                  semanticsLabel: 'Active filter',
                  onSelected: (v) => chipSelected = v,
                ),
              ],
            ),
          ),
        );

        final btnNode = _findNodeByIdentifier(tester, 'btn-launch');
        expect(btnNode, isNotNull);
        final btnData = btnNode!.getSemanticsData();
        expect(btnData.flagsCollection.isButton, isTrue);
        expect(btnData.hasAction(SemanticsAction.tap), isTrue);

        final chipNode = _findNodeByIdentifier(tester, 'chip-active');
        expect(chipNode, isNotNull);
        final chipData = chipNode!.getSemanticsData();
        expect(chipData.flagsCollection.isButton, isTrue);
        expect(chipData.flagsCollection.isSelected, Tristate.isTrue);
        expect(chipData.hasAction(SemanticsAction.tap), isTrue);

        await tester.tap(find.text('Active'));
        expect(chipSelected, isFalse);
        handle.dispose();
      },
    );

    testWidgets(
      'AppTextField keeps native textField flag and tap/focus actions',
      (tester) async {
        final handle = tester.ensureSemantics();
        final controller = TextEditingController();

        await tester.pumpWidget(
          _wrap(
            Padding(
              padding: const EdgeInsets.all(16),
              child: AppTextField(
                controller: controller,
                label: 'Workspace slug',
                semanticsIdentifier: 'input-workspace-slug',
              ),
            ),
          ),
        );

        final node = _findNodeByIdentifier(tester, 'input-workspace-slug');
        expect(node, isNotNull);
        final data = node!.getSemanticsData();
        expect(data.flagsCollection.isTextField, isTrue);
        expect(data.hasAction(SemanticsAction.tap), isTrue);

        await tester.enterText(find.byType(TextField), 'orbital-1');
        expect(controller.text, 'orbital-1');
        controller.dispose();
        handle.dispose();
      },
    );

    testWidgets(
      'ZylvaniDrawer exposes route identifier and close button identifier',
      (tester) async {
        final handle = tester.ensureSemantics();

        await tester.pumpWidget(
          _wrap(
            const ZylvaniDrawer(
              title: 'Inspector',
              semanticsIdentifier: 'inspector-drawer',
              body: Text('Telemetry payload'),
            ),
          ),
        );

        final drawerNode = _findNodeByIdentifier(tester, 'inspector-drawer');
        expect(drawerNode, isNotNull);
        expect(
          drawerNode!.getSemanticsData().flagsCollection.scopesRoute,
          isTrue,
        );

        final closeNode = _findNodeByIdentifier(
          tester,
          'inspector-drawer-close',
        );
        expect(closeNode, isNotNull);
        expect(
          closeNode!.getSemanticsData().hasAction(SemanticsAction.tap),
          isTrue,
        );
        handle.dispose();
      },
    );

    testWidgets('ZylvaniToast sets liveRegion and action identifier', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();

      await tester.pumpWidget(
        _wrap(
          Center(
            child: ZylvaniToast(
              message: 'Deployment complete',
              actionLabel: 'Undo',
              onAction: () {},
              semanticsIdentifier: 'toast-deploy',
            ),
          ),
        ),
      );

      final toastNode = _findNodeByIdentifier(tester, 'toast-deploy');
      expect(toastNode, isNotNull);
      expect(
        toastNode!.getSemanticsData().flagsCollection.isLiveRegion,
        isTrue,
      );

      final actionNode = _findNodeByIdentifier(tester, 'toast-deploy-action');
      expect(actionNode, isNotNull);
      expect(
        actionNode!.getSemanticsData().hasAction(SemanticsAction.tap),
        isTrue,
      );
      handle.dispose();
    });

    testWidgets(
      'Sliver primitives expose page, header, filter search, section toggle, and item identifiers',
      (tester) async {
        final handle = tester.ensureSemantics();
        final searchCtrl = TextEditingController();

        await tester.pumpWidget(
          _wrap(
            ZylvaniSliverPage(
              semanticsIdentifier: 'sliver-page-demo',
              header: const ZylvaniSliverHeader(
                title: 'Mission Control',
                semanticsIdentifier: 'sliver-header-demo',
              ),
              filterBar: ZylvaniSliverFilterBar(
                semanticsIdentifier: 'sliver-filter-demo',
                searchSemanticsIdentifier: 'sliver-search-demo',
                searchController: searchCtrl,
                onSearchChanged: (_) {},
              ),
              slivers: [
                ZylvaniSliverSection(
                  title: 'Active Nodes',
                  collapsible: true,
                  semanticsIdentifier: 'sliver-section-nodes',
                  sliver: ZylvaniSliverList<String>(
                    items: const ['node-alpha', 'node-beta'],
                    itemSemanticsIdentifierBuilder: (item, _) =>
                        'sliver-item-$item',
                    itemBuilder: (_, item, _) => Text(item),
                  ),
                ),
              ],
            ),
          ),
        );

        final headerNode = _findNodeByIdentifier(tester, 'sliver-header-demo');
        expect(headerNode, isNotNull);
        expect(headerNode!.getSemanticsData().flagsCollection.isHeader, isTrue);

        final searchNode = _findNodeByIdentifier(tester, 'sliver-search-demo');
        expect(searchNode, isNotNull);
        expect(
          searchNode!.getSemanticsData().flagsCollection.isTextField,
          isTrue,
        );

        final sectionNode = _findNodeByIdentifier(
          tester,
          'sliver-section-nodes',
        );
        expect(sectionNode, isNotNull);
        final secData = sectionNode!.getSemanticsData();
        expect(secData.flagsCollection.isButton, isTrue);
        expect(secData.flagsCollection.isToggled, Tristate.isTrue);
        expect(secData.hasAction(SemanticsAction.tap), isTrue);

        final itemNode = _findNodeByIdentifier(
          tester,
          'sliver-item-node-alpha',
        );
        expect(itemNode, isNotNull);

        searchCtrl.dispose();
        handle.dispose();
      },
    );

    testWidgets('ZylvaniSliverState.loading sets liveRegion and identifier', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();

      await tester.pumpWidget(
        _wrap(
          ZylvaniSliverPage(
            slivers: [
              ZylvaniSliverState.loading(
                label: 'Syncing telemetry',
                semanticsIdentifier: 'sliver-loading-demo',
              ),
            ],
          ),
        ),
      );

      final loadingNode = _findNodeByIdentifier(tester, 'sliver-loading-demo');
      expect(loadingNode, isNotNull);
      expect(
        loadingNode!.getSemanticsData().flagsCollection.isLiveRegion,
        isTrue,
      );
      handle.dispose();
    });
  });
}
