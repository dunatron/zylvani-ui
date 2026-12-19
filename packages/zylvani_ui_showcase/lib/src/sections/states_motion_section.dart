import 'package:flutter/material.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

import '../showcase_controller.dart';

/// Dedicated Interactive States & Motion showcase section:
/// - Live interactive feel strip (hover, press, focus, disabled)
/// - Side-by-side State Matrix (Resting / Hover / Pressed / Focus / Disabled)
/// - Motion & Transition Playground (tactile cards, animated tabs, smooth
///   collapsible sliver section, live theme/preset morphing, overlay triggers)
class StatesMotionShowcaseSection extends StatefulWidget {
  const StatesMotionShowcaseSection({
    super.key,
    required this.controller,
  });

  final ZylvaniShowcaseController controller;

  @override
  State<StatesMotionShowcaseSection> createState() =>
      _StatesMotionShowcaseSectionState();
}

class _StatesMotionShowcaseSectionState
    extends State<StatesMotionShowcaseSection> {
  String _lastAction = 'Hover, press, or Tab through controls to feel the states';
  int _selectedCard = 0;
  int _activeTab = 0;
  bool _chipSelected = true;

  static const _tabLabels = ['Overview', 'Tokens', 'Transitions', 'Accessibility'];

  static const _tactileCards = [
    (
      title: 'Tactile Surface',
      subtitle: '100ms hover border shift + 0.985 press scale + dark topHighlight',
      tag: 'Surface',
    ),
    (
      title: 'Keyboard Focus-Visible',
      subtitle: '2px outside cobalt ring via KeyboardFocusRing — never Material ink floods',
      tag: 'WCAG 2.4.7',
    ),
    (
      title: 'Reduced Motion Safe',
      subtitle: 'Every AnimatedContainer & overlay honors MediaQuery.disableAnimationsOf',
      tag: 'A11y',
    ),
  ];

  void _record(String message) {
    setState(() => _lastAction = message);
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final radii = theme.radii;
    final card = theme.card;
    final duration = context.zylvaniDuration(theme.motion.base);

    return ZylvaniSliverPage(
      topPadding: 16,
      header: const ZylvaniSliverHeader(
        title: 'Interactive States & Motion',
        subtitle:
            'Side-by-side Resting, Hover, Pressed, Focus-Visible, and Disabled state matrix plus live transition and theme-morph playgrounds.',
      ),
      slivers: [
        // 1. Live Interactive Feel Strip
        ZylvaniSliverSection(
          title: 'Live Interaction Feel',
          subtitle: 'Pointer hover, press scale, Tab focus ring, and cursor states',
          sticky: false,
          sliver: SliverToBoxAdapter(
            child: Container(
              padding: EdgeInsets.all(card.padding),
              decoration: BoxDecoration(
                color: card.backgroundColor,
                borderRadius: BorderRadius.circular(card.radius),
                border: Border.all(color: card.borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      AppButton(
                        label: 'Primary Action',
                        variant: AppButtonVariant.primary,
                        onPressed: () => _record('Activated Primary button'),
                      ),
                      AppButton(
                        label: 'Secondary',
                        variant: AppButtonVariant.secondary,
                        onPressed: () => _record('Activated Secondary button'),
                      ),
                      AppButton(
                        label: 'Ghost',
                        variant: AppButtonVariant.ghost,
                        onPressed: () => _record('Activated Ghost button'),
                      ),
                      AppButton(
                        label: 'Danger',
                        variant: AppButtonVariant.danger,
                        onPressed: () => _record('Activated Danger button'),
                      ),
                      const AppButton(
                        label: 'Disabled',
                        variant: AppButtonVariant.secondary,
                        onPressed: null,
                      ),
                      AppIconButton(
                        icon: AppIcons.add,
                        outlined: true,
                        tooltip: 'Outlined icon button',
                        onPressed: () => _record('Activated Outlined IconButton'),
                      ),
                      AppSelectableChip(
                        label: Text(_chipSelected ? 'Selected Pill' : 'Filter Pill'),
                        selected: _chipSelected,
                        onSelected: (v) {
                          setState(() => _chipSelected = v);
                          _record('Toggled chip -> ${v ? "Selected" : "Resting"}');
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: colors.bg,
                      borderRadius: BorderRadius.circular(radii.sm),
                      border: Border.all(color: colors.border),
                    ),
                    child: Text(
                      _lastAction,
                      style: type.caption.copyWith(color: colors.textMuted),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // 2. Side-by-Side State Matrix
        ZylvaniSliverSection(
          title: 'State Matrix',
          subtitle: 'Deterministic comparison of Resting / Hover / Pressed / Focus / Disabled',
          sticky: false,
          sliver: SliverToBoxAdapter(
            child: Container(
              padding: EdgeInsets.all(card.padding),
              decoration: BoxDecoration(
                color: card.backgroundColor,
                borderRadius: BorderRadius.circular(card.radius),
                border: Border.all(color: card.borderColor),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _MatrixHeaderRow(colors: colors, type: type),
                    const SizedBox(height: 10),
                    _ButtonMatrixRow(
                      label: 'Primary',
                      variant: AppButtonVariant.primary,
                      colors: colors,
                      type: type,
                    ),
                    const SizedBox(height: 10),
                    _ButtonMatrixRow(
                      label: 'Secondary',
                      variant: AppButtonVariant.secondary,
                      colors: colors,
                      type: type,
                    ),
                    const SizedBox(height: 10),
                    _ButtonMatrixRow(
                      label: 'Ghost',
                      variant: AppButtonVariant.ghost,
                      colors: colors,
                      type: type,
                    ),
                    const SizedBox(height: 10),
                    _ButtonMatrixRow(
                      label: 'Danger',
                      variant: AppButtonVariant.danger,
                      colors: colors,
                      type: type,
                    ),
                    const SizedBox(height: 10),
                    _ChipMatrixRow(colors: colors, type: type),
                  ],
                ),
              ),
            ),
          ),
        ),

        // 3. Motion & Transition Playground
        ZylvaniSliverSection(
          title: 'Motion & Transition Playground',
          subtitle: 'Interactive cards, gliding tabs, live theme morphing, and overlays',
          sticky: false,
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Interactive Tactile Cards
                LayoutBuilder(
                  builder: (context, constraints) {
                    final cols = constraints.maxWidth >= 760 ? 3 : 1;
                    if (cols == 1) {
                      return Column(
                        children: [
                          for (var i = 0; i < _tactileCards.length; i++) ...[
                            _TactileCardTile(
                              title: _tactileCards[i].title,
                              subtitle: _tactileCards[i].subtitle,
                              tag: _tactileCards[i].tag,
                              selected: _selectedCard == i,
                              onTap: () {
                                setState(() => _selectedCard = i);
                                _record('Selected card: ${_tactileCards[i].title}');
                              },
                            ),
                            if (i < _tactileCards.length - 1)
                              const SizedBox(height: 10),
                          ],
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < _tactileCards.length; i++) ...[
                          Expanded(
                            child: _TactileCardTile(
                              title: _tactileCards[i].title,
                              subtitle: _tactileCards[i].subtitle,
                              tag: _tactileCards[i].tag,
                              selected: _selectedCard == i,
                              onTap: () {
                                setState(() => _selectedCard = i);
                                _record('Selected card: ${_tactileCards[i].title}');
                              },
                            ),
                          ),
                          if (i < _tactileCards.length - 1)
                            const SizedBox(width: 12),
                        ],
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),

                // Smooth Theme Morph & Animated Tabs Card
                Container(
                  padding: EdgeInsets.all(card.padding),
                  decoration: BoxDecoration(
                    color: card.backgroundColor,
                    borderRadius: BorderRadius.circular(card.radius),
                    border: Border.all(color: card.borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Animated Tab Indicator & Smooth Theme Morph',
                        style: type.label.copyWith(
                          color: colors.text,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Switch tabs, flip Mono Dark/Light, or pick a product preset — AnimatedZylvaniTheme smoothly interpolates colors, borders, and radii.',
                        style: type.caption.copyWith(color: colors.textMuted),
                      ),
                      const SizedBox(height: 12),
                      // Smooth sliding tab bar
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: colors.bg,
                          borderRadius: BorderRadius.circular(radii.md),
                          border: Border.all(color: colors.border),
                        ),
                        child: Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: [
                            for (var i = 0; i < _tabLabels.length; i++)
                              ZylvaniInteractiveSurface(
                                key: ValueKey('motion-tab-$i'),
                                selected: _activeTab == i,
                                onTap: () => setState(() => _activeTab = i),
                                borderRadius: BorderRadius.circular(radii.sm),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                restingColor: Colors.transparent,
                                hoverColor: colors.surface,
                                selectedColor: colors.accent,
                                restingBorderColor: Colors.transparent,
                                hoverBorderColor: colors.border,
                                selectedBorderColor: colors.accent,
                                pressScale: 0.97,
                                child: AnimatedDefaultTextStyle(
                                  duration: duration,
                                  curve: Curves.easeOutCubic,
                                  style: type.caption.copyWith(
                                    color: _activeTab == i
                                        ? colors.accentInk
                                        : colors.textMuted,
                                    fontWeight: _activeTab == i
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                  ),
                                  child: Text(_tabLabels[i]),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          AppButton(
                            label: widget.controller.brightness == Brightness.dark
                                ? 'Morph to Mono Light'
                                : 'Morph to Mono Dark',
                            size: AppButtonSize.sm,
                            variant: AppButtonVariant.primary,
                            onPressed: () {
                              widget.controller.setBrightness(
                                widget.controller.brightness == Brightness.dark
                                    ? Brightness.light
                                    : Brightness.dark,
                              );
                            },
                          ),
                          for (final product in ZylvaniProduct.values)
                            AppSelectableChip(
                              label: Text(
                                product.name[0].toUpperCase() +
                                    product.name.substring(1),
                              ),
                              selected:
                                  widget.controller.activePreset == product,
                              onSelected: (_) =>
                                  widget.controller.applyPreset(product),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          AppButton(
                            label: 'Preview Dialog Transition',
                            size: AppButtonSize.sm,
                            variant: AppButtonVariant.secondary,
                            onPressed: () {
                              showAppDialog<void>(
                                context: context,
                                title: 'Smooth Dialog Transition',
                                body: const Text(
                                  'Enters with a 240ms easeOutCubic fade, 0.96 -> 1.0 scale, subtle lift, and crisp dark-mode top highlight.',
                                ),
                                actions: [
                                  AppButton(
                                    label: 'Close',
                                    size: AppButtonSize.sm,
                                    onPressed: () => Navigator.of(
                                      context,
                                      rootNavigator: true,
                                    ).pop(),
                                  ),
                                ],
                              );
                            },
                          ),
                          AppButton(
                            label: 'Preview Drawer Transition',
                            size: AppButtonSize.sm,
                            variant: AppButtonVariant.secondary,
                            onPressed: () {
                              showZylvaniDrawer<void>(
                                context: context,
                                title: 'Smooth Drawer Transition',
                                subtitle: 'Slide + fade + Escape dismiss',
                                body: const Text(
                                  'Slides smoothly from the edge with a scrim fade, focus trap, and reduced-motion fallback.',
                                ),
                              );
                            },
                          ),
                          AppButton(
                            label: 'Show Toast',
                            size: AppButtonSize.sm,
                            variant: AppButtonVariant.ghost,
                            onPressed: () => showZylvaniToast(
                              context,
                              message: 'Motion tokens active (fast 100ms / base 160ms / moderate 240ms)',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // 4. Collapsible Sliver Section Demo
        ZylvaniSliverSection(
          title: 'Collapsible Sliver Transition',
          subtitle: 'Click header to collapse/expand with smooth chevron rotation & fade',
          collapsible: true,
          sticky: false,
          count: 3,
          sliver: SliverToBoxAdapter(
            child: Container(
              padding: EdgeInsets.all(card.padding),
              decoration: BoxDecoration(
                color: card.backgroundColor,
                borderRadius: BorderRadius.circular(card.radius),
                border: Border.all(color: card.borderColor),
              ),
              child: Text(
                'ZylvaniSliverSection animates its chevron with Curves.easeOutCubic and smoothly fades its body slivers on collapse/expand while staying 100% compatible with SliverList and SliverGrid.',
                style: type.body.copyWith(color: colors.textMuted),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MatrixHeaderRow extends StatelessWidget {
  const _MatrixHeaderRow({required this.colors, required this.type});

  final ZylvaniSemanticColors colors;
  final ZylvaniTypography type;

  static const _cols = ['Resting', 'Hover', 'Pressed', 'Focus', 'Disabled'];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const SizedBox(width: 96),
        for (final col in _cols)
          SizedBox(
            width: 156,
            child: Text(
              col,
              style: type.caption.copyWith(
                color: colors.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }
}

class _ButtonMatrixRow extends StatelessWidget {
  const _ButtonMatrixRow({
    required this.label,
    required this.variant,
    required this.colors,
    required this.type,
  });

  final String label;
  final AppButtonVariant variant;
  final ZylvaniSemanticColors colors;
  final ZylvaniTypography type;

  static const _states = <Set<WidgetState>>[
    <WidgetState>{},
    <WidgetState>{WidgetState.hovered},
    <WidgetState>{WidgetState.pressed},
    <WidgetState>{WidgetState.focused},
    <WidgetState>{WidgetState.disabled},
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 96,
          child: Text(
            label,
            style: type.caption.copyWith(
              color: colors.text,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        for (final st in _states)
          SizedBox(
            width: 156,
            child: Align(
              alignment: Alignment.centerLeft,
              child: AppButton(
                label: label,
                variant: variant,
                size: AppButtonSize.sm,
                forcedStates: st,
                onPressed: st.contains(WidgetState.disabled) ? null : () {},
              ),
            ),
          ),
      ],
    );
  }
}

class _ChipMatrixRow extends StatelessWidget {
  const _ChipMatrixRow({required this.colors, required this.type});

  final ZylvaniSemanticColors colors;
  final ZylvaniTypography type;

  static const _states = <Set<WidgetState>>[
    <WidgetState>{},
    <WidgetState>{WidgetState.hovered},
    <WidgetState>{WidgetState.pressed},
    <WidgetState>{WidgetState.focused},
    <WidgetState>{WidgetState.disabled},
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 96,
          child: Text(
            'Chip',
            style: type.caption.copyWith(
              color: colors.text,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        for (final st in _states)
          SizedBox(
            width: 156,
            child: Align(
              alignment: Alignment.centerLeft,
              child: AppSelectableChip(
                label: const Text('Filter'),
                selected: false,
                enabled: !st.contains(WidgetState.disabled),
                forcedStates: st,
                onSelected: (_) {},
              ),
            ),
          ),
      ],
    );
  }
}

class _TactileCardTile extends StatelessWidget {
  const _TactileCardTile({
    required this.title,
    required this.subtitle,
    required this.tag,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String tag;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final card = theme.card;
    final radii = theme.radii;

    return ZylvaniInteractiveSurface(
      selected: selected,
      onTap: onTap,
      showTopHighlight: true,
      borderRadius: BorderRadius.circular(card.radius),
      padding: EdgeInsets.all(card.padding),
      restingColor: card.backgroundColor,
      hoverColor: colors.raised,
      selectedColor: colors.raised,
      restingBorderColor: card.borderColor,
      hoverBorderColor: colors.borderStrong,
      selectedBorderColor: colors.accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: type.label.copyWith(
                    color: colors.text,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: selected ? colors.accent : colors.bg,
                  borderRadius: BorderRadius.circular(radii.full),
                  border: Border.all(
                    color: selected ? colors.accent : colors.border,
                  ),
                ),
                child: Text(
                  tag,
                  style: type.caption.copyWith(
                    color: selected ? colors.accentInk : colors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: type.caption.copyWith(color: colors.textMuted),
          ),
        ],
      ),
    );
  }
}
