import 'package:flutter/material.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

/// Showcase demos for the primitives added in zylvani_ui 0.27.0:
/// [AppDropdownField] (compact filter-bar and form variants) and
/// [AppProgressMetricBar] (multi-tone progress metrics).
class Primitives027Showcase extends StatefulWidget {
  const Primitives027Showcase({super.key});

  @override
  State<Primitives027Showcase> createState() => _Primitives027ShowcaseState();
}

class _Primitives027ShowcaseState extends State<Primitives027Showcase> {
  static const _agreements = [
    AppDropdownOption(value: 'all', label: 'All agreements'),
    AppDropdownOption(
      value: 'north',
      label:
          'Northern paddock rotational grazing agreement for the 2026 season',
    ),
    AppDropdownOption(value: 'river', label: 'Riverside block'),
    AppDropdownOption(
      value: 'closed',
      label: 'Closed agreements',
      enabled: false,
    ),
  ];

  String? _status = 'all';
  String? _region = 'north';
  String? _plan;
  double _delivered = 0.62;
  final _formKey = GlobalKey<FormState>();
  String _formResult = 'Not submitted yet.';

  Widget _card(BuildContext context, String title, String body, Widget child) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(ZylvaniPrimitiveRadius.card),
        border: Border.all(
          color: isDark ? Colors.transparent : colors.borderSubtle,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: type.title.copyWith(color: colors.text)),
          const SizedBox(height: 6),
          Text(body, style: type.body.copyWith(color: colors.textMuted)),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Primitives added in 0.27',
          style: type.heading.copyWith(color: colors.text),
        ),
        const SizedBox(height: 8),
        Text(
          'Responsive dropdown fields for forms and filter bars, and progress metric bars for fulfilment, completion, and quota tracking.',
          style: type.body.copyWith(color: colors.textMuted),
        ),
        const SizedBox(height: 16),
        _card(
          context,
          'AppDropdownField (0.27)',
          'Dropdown form field with isExpanded on by default, so long labels ellipsize in compact filter rows and on narrow screens. Dense variant for filter bars.',
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 180,
                    child: AppDropdownField<String>.options(
                      options: _agreements,
                      value: _status,
                      dense: true,
                      hint: 'Status',
                      semanticLabel: 'Agreement status filter',
                      prefixIcon: const Icon(Icons.filter_list, size: 18),
                      onChanged: (v) => setState(() => _status = v),
                      semanticsIdentifier: 'showcase-dropdown-filter-status',
                    ),
                  ),
                  SizedBox(
                    width: 140,
                    child: AppDropdownField<String>.options(
                      options: _agreements,
                      value: _region,
                      dense: true,
                      semanticLabel: 'Region filter',
                      onChanged: (v) => setState(() => _region = v),
                      semanticsIdentifier: 'showcase-dropdown-filter-region',
                    ),
                  ),
                  SizedBox(
                    width: 160,
                    child: AppDropdownField<String>.options(
                      options: _agreements,
                      value: 'river',
                      dense: true,
                      enabled: false,
                      semanticLabel: 'Disabled filter',
                      onChanged: (_) {},
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppDropdownField<String>.options(
                      options: _agreements,
                      value: _plan,
                      label: 'Agreement',
                      hint: 'Choose an agreement',
                      helperText:
                          'Required before the booking can be confirmed.',
                      prefixIcon: const Icon(Icons.handshake_outlined),
                      validator: (v) =>
                          v == null ? 'Choose an agreement' : null,
                      onChanged: (v) => setState(() => _plan = v),
                      semanticsIdentifier: 'showcase-dropdown-form',
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        AppButton(
                          label: 'Validate',
                          onPressed: () {
                            final ok = _formKey.currentState!.validate();
                            setState(() {
                              _formResult = ok
                                  ? 'Agreement selected.'
                                  : 'Please fix the highlighted field.';
                            });
                          },
                        ),
                        Text(
                          _formResult,
                          style: type.body.copyWith(color: colors.textMuted),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _card(
          context,
          'AppProgressMetricBar (0.27)',
          'Labelled progress metrics with semantic tones, custom value labels, subtitles, and trailing notes. Drag the slider to update the delivery metric.',
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppProgressMetricBar(
                label: 'Contract fulfilment',
                value: _delivered,
                subtitle: 'Northern paddock rotational grazing agreement',
                trailingNote:
                    '${(20 * _delivered).round()} of 20 head delivered',
                tone: AppProgressBarTone.accent,
                semanticsIdentifier: 'showcase-progress-fulfilment',
              ),
              Slider(
                value: _delivered,
                onChanged: (v) => setState(() => _delivered = v),
              ),
              const SizedBox(height: 8),
              AppProgressMetricBar.fraction(
                label: 'Agistment progress',
                current: 18,
                total: 24,
                valueLabel: '18 / 24 weeks',
                tone: AppProgressBarTone.success,
                trailingNote: '6 weeks remaining',
              ),
              const SizedBox(height: 16),
              const AppProgressMetricBar(
                label: 'Usage quota',
                value: 0.86,
                valueLabel: '8,600 / 10,000 events',
                tone: AppProgressBarTone.warning,
              ),
              const SizedBox(height: 16),
              const AppProgressMetricBar(
                label: 'Milestone completion',
                value: 1.2,
                tone: AppProgressBarTone.danger,
                subtitle: 'Values above 1.0 are clamped',
                compact: true,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
