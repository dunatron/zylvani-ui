# Zylvani UI (`zylvani-ui`)

Zylvani's shared design system: canonical 3-tier W3C DTCG tokens, first-class Flutter `ZylvaniTheme` architecture, curated general-purpose Flutter UI primitives, and generated CSS custom properties for web apps.

## Structure

- `tokens/zylvani.tokens.json` — Single source of truth (Tier 1 Primitives, Tier 2 Semantic Roles for Mono Dark & Light, Tier 3 Component Defaults).
- `tool/generate_tokens.dart` — Pure Dart token compiler (zero external dependencies) with alias resolution, dark/light parity checks, and WCAG AA (>= 4.5:1) contrast enforcement.
- `tool/check_tokens.sh` — CI check verifying generated artifacts are up to date and brand hygiene is clean.
- `packages/zylvani_ui/` — Flutter design system package (`ZylvaniThemeData`, `ZylvaniTheme`, `ZylvaniThemeConfig`, `ZylvaniProductPresets`, component theme specs, Zeta brand mark, and curated general-purpose widgets).
- `packages/web/` — `@zylvani/tokens` generated CSS custom properties (`zylvani-tokens.css`) for Next.js / React apps.
- `packages/react/` — `@zylvani/react` primitives that consume the generated CSS custom properties.

## CI

GitHub Actions runs on pull requests and pushes to `main`:

- Token generation check, brand/color hygiene, token-generator analysis, and Dart formatting
- `flutter analyze` and `flutter test` for `packages/zylvani_ui` and `packages/zylvani_ui_showcase`
- `npm run typecheck` for `packages/react`

## Quick Start

```bash
# Regenerate Dart & CSS tokens from tokens/zylvani.tokens.json
dart run tool/generate_tokens.dart

# Verify tokens + brand hygiene
./tool/check_tokens.sh

# Format, analyze, and test Flutter packages
dart format --output=none --set-exit-if-changed $(git ls-files '*.dart' | grep -v '\.g\.dart$')

cd packages/zylvani_ui
flutter pub get
flutter analyze
flutter test

# Showcase
cd ../zylvani_ui_showcase
flutter pub get
flutter analyze
flutter test

# React typecheck
cd ../react
npm install --no-save typescript @types/react @types/react-dom react react-dom
npm run typecheck
```
