import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

import 'showcase_controller.dart';

/// Interactive theme configurator panel with live product presets, constrained
/// theme knobs, WCAG AA contrast inspector, and Dart/JSON config export.
class ZylvaniThemeConfiguratorPanel extends StatelessWidget {
  const ZylvaniThemeConfiguratorPanel({super.key, required this.controller});

  final ZylvaniShowcaseController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final theme = controller.themeData;
        final colors = theme.colors;
        final type = theme.typography;
        final radii = theme.radii;
        final config = controller.config;
        final checks = ZylvaniContrastCalculator.inspectTheme(theme);
        final allPass = checks.every((c) => c.passesAa);

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'THEME CONFIGURATOR',
              style: type.caption.copyWith(
                color: colors.textMuted,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 12),

            // Mode toggle
            _SectionLabel('Mode'),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: _ChoicePill(
                    key: const ValueKey('config-mode-dark'),
                    label: 'Obsidian Dark',
                    semanticsIdentifier: 'showcase-mode-dark',
                    selected: controller.brightness == Brightness.dark,
                    onTap: () => controller.setBrightness(Brightness.dark),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ChoicePill(
                    key: const ValueKey('config-mode-light'),
                    label: 'Precision Light',
                    semanticsIdentifier: 'showcase-mode-light',
                    selected: controller.brightness == Brightness.light,
                    onTap: () => controller.setBrightness(Brightness.light),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Product presets
            _SectionLabel('Product Presets'),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final product in ZylvaniProduct.values)
                  _ChoicePill(
                    key: ValueKey('config-preset-${product.name}'),
                    semanticsIdentifier: 'showcase-preset-${product.name}',
                    label: _capitalize(product.name),
                    selected: controller.activePreset == product,
                    onTap: () => controller.applyPreset(product),
                  ),
              ],
            ),
            const SizedBox(height: 16),

            // Density
            _SectionLabel('Density'),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final d in ZylvaniDensity.values)
                  _ChoicePill(
                    semanticsIdentifier: 'showcase-density-${d.name}',
                    label: _capitalize(d.name),
                    selected: config.density == d,
                    onTap: () => controller.setDensity(d),
                  ),
              ],
            ),
            const SizedBox(height: 14),

            // Radius scale
            _SectionLabel('Radius Scale'),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final r in ZylvaniRadiusScale.values)
                  _ChoicePill(
                    semanticsIdentifier: 'showcase-radius-${r.name}',
                    label: _capitalize(r.name),
                    selected: config.radiusScale == r,
                    onTap: () => controller.setRadiusScale(r),
                  ),
              ],
            ),
            const SizedBox(height: 14),

            // Accent
            _SectionLabel('Approved Accent'),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final a in ZylvaniAccent.values)
                  _ChoicePill(
                    semanticsIdentifier: 'showcase-accent-${a.name}',
                    label: _capitalize(a.name),
                    swatch: a.resolve(controller.brightness).accent,
                    selected: config.accent == a,
                    onTap: () => controller.setAccent(a),
                  ),
              ],
            ),
            const SizedBox(height: 14),

            // Surface style
            _SectionLabel('Surface Style'),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final s in ZylvaniSurfaceStyle.values)
                  _ChoicePill(
                    semanticsIdentifier: 'showcase-surface-${s.name}',
                    label: _capitalize(s.name),
                    selected: config.surfaceStyle == s,
                    onTap: () => controller.setSurfaceStyle(s),
                  ),
              ],
            ),
            const SizedBox(height: 14),

            // Gutter scale
            _SectionLabel('Page Gutters'),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final g in ZylvaniGutterScale.values)
                  _ChoicePill(
                    semanticsIdentifier: 'showcase-gutter-${g.name}',
                    label: '${_capitalize(g.name)} (${g.value.round()}px)',
                    selected: config.gutterScale == g,
                    onTap: () => controller.setGutterScale(g),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Divider(height: 1, color: colors.border),
            const SizedBox(height: 16),

            // WCAG AA Contrast Inspector
            Row(
              children: [
                Expanded(
                  child: Text(
                    'WCAG AA CONTRAST',
                    style: type.caption.copyWith(
                      color: colors.textMuted,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: (allPass ? colors.success : colors.error).withValues(
                      alpha: 0.16,
                    ),
                    borderRadius: BorderRadius.circular(radii.xs),
                  ),
                  child: Text(
                    allPass ? 'ALL PASS' : 'CHECK',
                    style: type.caption.copyWith(
                      color: allPass ? colors.success : colors.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (final check in checks)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Container(
                      width: 24,
                      height: 18,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: check.background,
                        borderRadius: BorderRadius.circular(radii.xs),
                        border: Border.all(color: colors.border),
                      ),
                      child: Text(
                        'Aa',
                        style: TextStyle(
                          color: check.foreground,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        check.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: type.caption.copyWith(color: colors.text),
                      ),
                    ),
                    Text(
                      '${check.ratio.toStringAsFixed(1)}:1',
                      style: type.monoSm.copyWith(
                        color: check.passesAa ? colors.success : colors.error,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      check.passesAaa
                          ? 'AAA'
                          : (check.passesAa ? 'AA' : 'FAIL'),
                      style: type.caption.copyWith(
                        color: check.passesAa ? colors.textMuted : colors.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 20),
            Divider(height: 1, color: colors.border),
            const SizedBox(height: 16),

            // Export Config
            Text(
              'EXPORT CONFIG',
              style: type.caption.copyWith(
                color: colors.textMuted,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Copy Dart',
                    semanticsIdentifier: 'showcase-export-dart',
                    size: AppButtonSize.sm,
                    variant: AppButtonVariant.secondary,
                    onPressed: () {
                      Clipboard.setData(
                        ClipboardData(text: controller.exportDartSnippet()),
                      );
                      showAppToast(
                        context: context,
                        title: 'Copied ZylvaniThemeConfig Dart snippet',
                      );
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppButton(
                    label: 'Copy JSON',
                    semanticsIdentifier: 'showcase-export-json',
                    size: AppButtonSize.sm,
                    variant: AppButtonVariant.ghost,
                    onPressed: () {
                      Clipboard.setData(
                        ClipboardData(text: controller.exportJsonSnippet()),
                      );
                      showAppToast(
                        context: context,
                        title: 'Copied ZylvaniThemeConfig JSON',
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: colors.bg,
                borderRadius: BorderRadius.circular(radii.sm),
                border: Border.all(color: colors.border),
              ),
              child: SelectableText(
                controller.exportDartSnippet(),
                style: type.monoSm.copyWith(color: colors.textMuted),
              ),
            ),
          ],
        );
      },
    );
  }

  static String _capitalize(String s) =>
      s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    return Text(
      text,
      style: theme.typography.label.copyWith(color: theme.colors.text),
    );
  }
}

class _ChoicePill extends StatelessWidget {
  const _ChoicePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.swatch,
    this.semanticsIdentifier,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? swatch;
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final radii = theme.radii;
    final fg = selected ? colors.accentInk : colors.text;

    return ZylvaniInteractiveSurface(
      selected: selected,
      onTap: onTap,
      semanticsIdentifier: semanticsIdentifier,
      semanticLabel: label,
      borderRadius: BorderRadius.circular(radii.sm),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      restingColor: colors.raised,
      hoverColor: colors.surface,
      selectedColor: colors.accent,
      restingBorderColor: colors.border,
      hoverBorderColor: colors.borderStrong,
      selectedBorderColor: colors.accent,
      pressScale: 0.97,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (swatch != null) ...[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: selected ? fg : swatch,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.caption.copyWith(
                color: fg,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
