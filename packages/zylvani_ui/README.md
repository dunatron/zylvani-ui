# zylvani_ui

Zylvani's shared Flutter design system: canonical design tokens compiled from W3C DTCG sources, the `ZylvaniTheme` architecture, and curated general-purpose widgets for dashboards, data views, forms, overlays, charts, and telemetry.

## Features

- `ZylvaniThemeData`, `ZylvaniTheme`, and `ZylvaniThemeConfig` for consistent light and dark theming, with `ZylvaniProductPresets` for per-product configuration.
- Semantic colour, spacing, radius, typography, and motion tokens, with WCAG AA contrast checks in the token pipeline.
- Widgets for navigation shells, buttons, inputs, tables, charts, split panes, drawers, command palettes, and status displays.
- Bundled Inter and JetBrains Mono fonts.

## Install

```yaml
dependencies:
  zylvani_ui: ^0.26.0
```

## Usage

```dart
import 'package:flutter/material.dart';
import 'package:zylvani_ui/zylvani_ui.dart';

final theme = ZylvaniThemeData.preset(
  ZylvaniProduct.build,
  brightness: Brightness.dark,
);

MaterialApp(
  theme: theme.toMaterialTheme(),
  home: ZylvaniTheme(
    data: theme,
    child: Scaffold(
      body: Center(
        child: AppButton(label: 'Continue', onPressed: () {}),
      ),
    ),
  ),
);
```

## Example

See [`example/`](example/) for a runnable app that switches between light and dark themes and shows buttons, inputs, metric tiles, and tooltips.

```bash
cd example
flutter pub get
flutter run -d chrome
```

## Source

The design system lives in the [zylvani-ui repository](https://github.com/dunatron/zylvani-ui), alongside the `@zylvani/tokens` CSS custom properties and `@zylvani/react` primitives used by web apps.

## License

Apache-2.0
