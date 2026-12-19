import 'package:flutter/material.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

import 'sections/controls_data_section.dart';
import 'sections/layouts_overlays_section.dart';
import 'sections/overview_section.dart';
import 'sections/sliver_demo_section.dart';
import 'sections/states_motion_section.dart';
import 'showcase_controller.dart';
import 'theme_configurator_panel.dart';

/// Mountable Zylvani Design System showcase with live interactive
/// [ZylvaniThemeOverride] configurator, WCAG AA contrast inspector, and
/// interactive demos for Brand, Slivers, Layouts/Overlays, Controls, and
/// States & Motion.
class ZylvaniDesignSystemPage extends StatefulWidget {
  const ZylvaniDesignSystemPage({
    super.key,
    this.initialSection = ZylvaniShowcaseSection.overview,
    this.controller,
  });

  final ZylvaniShowcaseSection initialSection;
  final ZylvaniShowcaseController? controller;

  @override
  State<ZylvaniDesignSystemPage> createState() =>
      _ZylvaniDesignSystemPageState();
}

class _ZylvaniDesignSystemPageState extends State<ZylvaniDesignSystemPage> {
  late ZylvaniShowcaseSection _section;
  ZylvaniShowcaseController? _ownedController;
  bool _configuratorOpen = true;

  ZylvaniShowcaseController get _controller =>
      widget.controller ?? _ownedController!;

  @override
  void initState() {
    super.initState();
    _section = widget.initialSection;
    if (widget.controller == null) {
      _ownedController = ZylvaniShowcaseController();
    }
  }

  @override
  void didUpdateWidget(covariant ZylvaniDesignSystemPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSection != widget.initialSection) {
      _section = widget.initialSection;
    }
  }

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  void _openMobileConfigurator(BuildContext context) {
    showZylvaniDrawer<void>(
      context: context,
      title: 'Theme Configurator',
      subtitle: 'Live ZylvaniThemeOverride preview',
      semanticsIdentifier: 'showcase-configurator-drawer',
      scrollable: false,
      body: ZylvaniThemeConfiguratorPanel(controller: _controller),
    );
  }

  Widget _buildSection() => switch (_section) {
    ZylvaniShowcaseSection.overview => const OverviewShowcaseSection(),
    ZylvaniShowcaseSection.slivers => const SliverDemoShowcaseSection(),
    ZylvaniShowcaseSection.layouts => const LayoutsOverlaysShowcaseSection(),
    ZylvaniShowcaseSection.controls => const ControlsDataShowcaseSection(),
    ZylvaniShowcaseSection.statesMotion => StatesMotionShowcaseSection(
      controller: _controller,
    ),
  };

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final previewTheme = _controller.themeData;

        return ZylvaniThemeOverride(
          animate: true,
          apply: (_) => previewTheme,
          child: Builder(
            builder: (themedContext) {
              final theme = ZylvaniTheme.of(themedContext);
              final colors = theme.colors;
              final type = theme.typography;
              final radii = theme.radii;
              final panelDuration = themedContext.zylvaniDuration(
                theme.motion.moderate,
              );
              final tabDuration = themedContext.zylvaniDuration(
                theme.motion.base,
              );

              return LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 1100;

                  return ColoredBox(
                    color: colors.bg,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Top showcase bar with smooth animated section tabs + configurator toggle
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surface,
                            border: Border(
                              bottom: BorderSide(color: colors.border),
                            ),
                          ),
                          child: Row(
                            children: [
                              const ZylvaniMark(size: 20, semanticsIdentifier: 'showcase-brand-mark'),
                              const SizedBox(width: 10),
                              Text(
                                'Design System',
                                style: type.label.copyWith(
                                  color: colors.text,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    children: [
                                      for (final s
                                          in ZylvaniShowcaseSection.values)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            right: 6,
                                          ),
                                          child: ZylvaniInteractiveSurface(
                                            key: ValueKey(
                                              'showcase-tab-${s.slug}',
                                            ),
                                            semanticsIdentifier:
                                                'showcase-tab-${s.slug}',
                                            semanticLabel: s.label,
                                            selected: _section == s,
                                            onTap: () =>
                                                setState(() => _section = s),
                                            borderRadius:
                                                BorderRadius.circular(radii.full),
                                            borderWidth: 0,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 6,
                                            ),
                                            restingColor: Colors.transparent,
                                            hoverColor: colors.text.withValues(
                                              alpha: theme.isDark ? 0.06 : 0.05,
                                            ),
                                            selectedColor: Color.alphaBlend(
                                              colors.text.withValues(
                                                alpha: theme.isDark ? 0.12 : 0.09,
                                              ),
                                              colors.surface,
                                            ),
                                            pressScale: 0.98,
                                            child: AnimatedDefaultTextStyle(
                                              duration: tabDuration,
                                              curve: ZylvaniPrimitiveMotion.emphasizedCurve,
                                              style: type.caption.copyWith(
                                                color: _section == s
                                                    ? colors.text
                                                    : colors.textMuted,
                                                fontWeight: FontWeight.w500,
                                              ),
                                              child: Text(s.label),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              AppButton(
                                label: wide
                                    ? (_configuratorOpen
                                          ? 'Hide Configurator'
                                          : 'Configurator')
                                    : 'Configure',
                                size: AppButtonSize.sm,
                                variant: AppButtonVariant.secondary,
                                semanticsIdentifier:
                                    'showcase-configurator-toggle',
                                onPressed: wide
                                    ? () => setState(
                                        () => _configuratorOpen =
                                            !_configuratorOpen,
                                      )
                                    : () => _openMobileConfigurator(
                                        themedContext,
                                      ),
                              ),
                            ],
                          ),
                        ),
                        // Main content + smoothly animated persistent right configurator
                        Expanded(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: _buildSection()),
                              if (wide)
                                AnimatedContainer(
                                  duration: panelDuration,
                                  curve: Curves.easeOutCubic,
                                  width: _configuratorOpen ? 321 : 0,
                                  clipBehavior: Clip.hardEdge,
                                  decoration: const BoxDecoration(),
                                  child: _configuratorOpen
                                      ? Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            VerticalDivider(
                                              width: 1,
                                              color: colors.border,
                                            ),
                                            SizedBox(
                                              width: 320,
                                              child: ColoredBox(
                                                color: colors.surface,
                                                child:
                                                    ZylvaniThemeConfiguratorPanel(
                                                      controller: _controller,
                                                    ),
                                              ),
                                            ),
                                          ],
                                        )
                                      : const SizedBox.shrink(),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}
