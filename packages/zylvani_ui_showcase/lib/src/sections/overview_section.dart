import 'package:flutter/material.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

import '../showcase_controller.dart';

/// Overview & Brand section: Zeta mark/lockup, typography scale, and semantic
/// token swatches reacting live to [ZylvaniTheme].
class OverviewShowcaseSection extends StatelessWidget {
  const OverviewShowcaseSection({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final radii = theme.radii;

    final swatches = <(String, Color)>[
      ('bg', colors.bg),
      ('surface', colors.surface),
      ('raised', colors.raised),
      ('muted', colors.muted),
      ('border', colors.border),
      ('borderStrong', colors.borderStrong),
      ('text', colors.text),
      ('textMuted', colors.textMuted),
      ('textSubtle', colors.textSubtle),
      ('accent', colors.accent),
      ('accentHover', colors.accentHover),
      ('accentInk', colors.accentInk),
      ('success', colors.success),
      ('warn', colors.warn),
      ('error', colors.error),
      ('info', colors.info),
    ];

    final typeScale = <(String, String, TextStyle)>[
      ('Display', '28px · SemiBold', type.display),
      ('Heading', '20px · SemiBold', type.heading),
      ('Title', '16px · SemiBold', type.title),
      ('Body', '14px · Regular', type.body),
      ('Label', '13px · Medium', type.label),
      ('Caption', '12px · Regular', type.caption),
      ('Mono', '13px · JetBrains Mono', type.mono),
    ];

    return ZylvaniSliverPage(
      topPadding: 16,
      semanticsIdentifier: 'showcase-overview-page',
      header: const ZylvaniSliverHeader(
        title: 'Overview & Brand',
        subtitle:
            'Monochrome Obsidian palette, Zeta mark, Inter + JetBrains Mono type scale, and live semantic tokens.',
        semanticsIdentifier: 'showcase-overview-header',
      ),
      slivers: [
        ZylvaniSliverSection(
          title: 'Zeta Mark & Lockups',
          subtitle: 'Matches zylvani.com canonical SVG geometry',
          sticky: false,
          sliver: SliverToBoxAdapter(
            child: _SurfaceCard(
              child: Wrap(
                spacing: 28,
                runSpacing: 20,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: const [
                  ZylvaniMark(size: 20),
                  ZylvaniMark(size: 32),
                  ZylvaniMark(size: 44),
                  ZylvaniLogo(size: 24),
                  ZylvaniLogo(size: 24, productName: 'Desk'),
                  ZylvaniLogo(size: 24, productName: 'Build'),
                  ZylvaniLogo(size: 24, productName: 'Media'),
                  ZylvaniLogo(size: 24, productName: 'Vault'),
                ],
              ),
            ),
          ),
        ),
        ZylvaniSliverSection(
          title: 'Semantic Token Swatches',
          count: swatches.length,
          subtitle: 'Mode: ${theme.brightness.name} · Accent: ${theme.config.accent.name}',
          sticky: false,
          sliver: ZylvaniSliverCardGrid<(String, Color)>(
            items: swatches,
            mediumColumns: 3,
            expandedColumns: 4,
            largeColumns: 4,
            // Grow tiles with the text scale so 2x text never clips vertically.
            mainAxisExtent:
                62 +
                24 *
                    MediaQuery.textScalerOf(
                      context,
                    ).scale(1).clamp(1.0, double.infinity),
            itemBuilder: (context, item, _) {
              final (name, color) = item;
              return Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(radii.md),
                  border: Border.all(color: colors.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(radii.sm),
                        border: Border.all(color: colors.borderStrong),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: type.label.copyWith(color: colors.text),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            ZylvaniContrastCalculator.hex(color),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: type.monoSm.copyWith(
                              color: colors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        ZylvaniSliverSection(
          title: 'Testing & Semantics Instrumentation',
          subtitle: 'Unified Maestro & Marionette locator contract',
          semanticsIdentifier: 'showcase-overview-instrumentation',
          sticky: false,
          sliver: SliverToBoxAdapter(
            child: _SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'AUTOMATION CONTRACT',
                    style: type.caption.copyWith(
                      color: colors.textMuted,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Every interactive, overlay, table, and sliver primitive accepts a kebab-case semanticsIdentifier exposed via ZylvaniTestSemantics.',
                    style: type.body.copyWith(color: colors.text),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _SpecPill(
                        label: 'Web: flt-semantics-identifier',
                        colors: colors,
                        type: type,
                        radii: radii,
                      ),
                      _SpecPill(
                        label: 'iOS: accessibilityIdentifier',
                        colors: colors,
                        type: type,
                        radii: radii,
                      ),
                      _SpecPill(
                        label: 'Android: resource-id',
                        colors: colors,
                        type: type,
                        radii: radii,
                      ),
                      _SpecPill(
                        label: 'Inputs: native focus & tap preserved',
                        colors: colors,
                        type: type,
                        radii: radii,
                      ),
                      _SpecPill(
                        label: 'Toasts & Errors: liveRegion = true',
                        colors: colors,
                        type: type,
                        radii: radii,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        ZylvaniSliverSection(
          title: 'Typography Scale',
          semanticsIdentifier: 'showcase-overview-typography',
          count: typeScale.length,
          sticky: false,
          sliver: SliverToBoxAdapter(
            child: _SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (int i = 0; i < typeScale.length; i++) ...[
                    if (i > 0) Divider(height: 20, color: colors.border),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        SizedBox(
                          width: 140,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                typeScale[i].$1,
                                style: type.label.copyWith(color: colors.text),
                              ),
                              Text(
                                typeScale[i].$2,
                                style: type.caption.copyWith(
                                  color: colors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Text(
                            'The quick brown fox ships Zylvani UI 0123456789',
                            style: typeScale[i].$3.copyWith(color: colors.text),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SurfaceCard extends StatelessWidget {
  const _SurfaceCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final card = theme.card;
    return Container(
      padding: EdgeInsets.all(card.padding),
      decoration: BoxDecoration(
        color: card.backgroundColor,
        borderRadius: BorderRadius.circular(card.radius),
        border: theme.config.surfaceStyle == ZylvaniSurfaceStyle.flat
            ? null
            : Border.all(color: card.borderColor),
        boxShadow: theme.config.surfaceStyle == ZylvaniSurfaceStyle.elevated
            ? theme.elevation.e1
            : const [],
      ),
      child: child,
    );
  }
}

class _SpecPill extends StatelessWidget {
  const _SpecPill({
    required this.label,
    required this.colors,
    required this.type,
    required this.radii,
  });

  final String label;
  final ZylvaniSemanticColors colors;
  final ZylvaniTypography type;
  final ZylvaniRadii radii;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.raised,
        borderRadius: BorderRadius.circular(radii.full),
        border: Border.all(color: colors.border),
      ),
      child: Text(
        label,
        style: type.monoSm.copyWith(color: colors.textMuted),
      ),
    );
  }
}
