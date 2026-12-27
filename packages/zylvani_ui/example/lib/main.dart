import 'package:flutter/material.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

void main() => runApp(const ZylvaniUiExampleApp());

/// Minimal example: light/dark [ZylvaniTheme] with buttons, an input,
/// metric tiles, and tooltips.
class ZylvaniUiExampleApp extends StatefulWidget {
  const ZylvaniUiExampleApp({super.key});

  @override
  State<ZylvaniUiExampleApp> createState() => _ZylvaniUiExampleAppState();
}

class _ZylvaniUiExampleAppState extends State<ZylvaniUiExampleApp> {
  Brightness _brightness = Brightness.dark;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniThemeData.preset(
      ZylvaniProduct.build,
      brightness: _brightness,
    );
    return MaterialApp(
      title: 'zylvani_ui example',
      debugShowCheckedModeBanner: false,
      theme: theme.toMaterialTheme(),
      home: ZylvaniTheme(
        data: theme,
        child: _ExampleHome(
          brightness: _brightness,
          onToggleBrightness: () => setState(() {
            _brightness = _brightness == Brightness.dark
                ? Brightness.light
                : Brightness.dark;
          }),
        ),
      ),
    );
  }
}

class _ExampleHome extends StatefulWidget {
  const _ExampleHome({
    required this.brightness,
    required this.onToggleBrightness,
  });

  final Brightness brightness;
  final VoidCallback onToggleBrightness;

  @override
  State<_ExampleHome> createState() => _ExampleHomeState();
}

class _ExampleHomeState extends State<_ExampleHome> {
  int _deploys = 0;

  @override
  Widget build(BuildContext context) {
    final theme = ZylvaniTheme.of(context);
    final colors = theme.colors;
    final type = theme.typography;
    final isDark = widget.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: colors.bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const ZylvaniMark(size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'zylvani_ui example',
                          style: type.heading.copyWith(color: colors.text),
                        ),
                      ),
                      AppIconButton(
                        tooltip: isDark
                            ? 'Theme: Dark (click to change)'
                            : 'Theme: Light (click to change)',
                        icon: isDark
                            ? Icons.dark_mode_outlined
                            : Icons.light_mode_outlined,
                        onPressed: widget.onToggleBrightness,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const AppTextField(
                    label: 'Project name',
                    hint: 'my-first-project',
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      AppButton(
                        label: 'Deploy',
                        onPressed: () {
                          setState(() => _deploys++);
                          showAppToast(
                            context: context,
                            title: 'Deployment queued',
                            tone: AppToastTone.success,
                          );
                        },
                      ),
                      AppButton(
                        label: 'Secondary',
                        variant: AppButtonVariant.secondary,
                        onPressed: () {},
                      ),
                      const AppTooltip(
                        message: 'Tooltips stay compact and on screen',
                        child: AppBadge(label: 'Hover me'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: [
                      SizedBox(
                        width: 220,
                        child: AppMetricTile(
                          label: 'Deployments',
                          value: '$_deploys',
                          delta: '+1',
                          trend: AppMetricTrend.up,
                        ),
                      ),
                      const SizedBox(
                        width: 220,
                        child: AppMetricTile(
                          label: 'p95 latency',
                          value: '184',
                          unit: 'ms',
                          delta: '-12 ms',
                          trend: AppMetricTrend.down,
                          polarity: AppMetricPolarity.lowerIsBetter,
                          sparklineValues: [220, 210, 198, 190, 184],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
