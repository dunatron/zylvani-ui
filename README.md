# Zylvani UI (`zylvani-ui`)

Zylvani's shared design system: canonical 3-tier W3C DTCG tokens, first-class Flutter `ZylvaniTheme` architecture, curated general-purpose Flutter UI primitives, and generated CSS custom properties for web apps.

## Structure

- `tokens/zylvani.tokens.json` — Single source of truth (Tier 1 Primitives, Tier 2 Semantic Roles for Mono Dark & Light, Tier 3 Component Defaults).
- `tool/generate_tokens.dart` — Pure Dart token compiler (zero external dependencies) with alias resolution, dark/light parity checks, and WCAG AA (>= 4.5:1) contrast enforcement.
- `tool/check_tokens.sh` — CI check verifying generated artifacts are up to date and brand hygiene is clean.
- `packages/zylvani_ui/` — Flutter design system package (`ZylvaniThemeData`, `ZylvaniTheme`, `ZylvaniThemeConfig`, `ZylvaniProductPresets`, component theme specs, Zeta brand mark, and curated general-purpose widgets).
- `packages/web/` — `@zylvani/tokens` generated CSS custom properties (`zylvani-tokens.css`) for Next.js / React apps.
- `packages/react/` — `@zylvani/react` primitives that consume the generated CSS custom properties.

## Product presets and button shape

`ZylvaniProductPresets` gives each product a curated `ZylvaniThemeConfig`. Button shape is an intentional per-product choice controlled by `radiusScale`:

- `ZylvaniRadiusScale.sharp` — slightly rounded 8px button corners, for technical control-plane surfaces such as Zylvani Build.
- `ZylvaniRadiusScale.standard` / `ZylvaniRadiusScale.rounded` — full-pill 999px buttons, for Zylvani Desk, Vault, Media and marketing surfaces.

Different products showing different button shapes is expected and should not be "unified" without a product decision.

## CI

GitHub Actions runs on pull requests and pushes to `main`:

- Token generation check, brand/color hygiene, and token-generator analysis
- `flutter analyze --fatal-infos` and `flutter test` for `packages/zylvani_ui` and `packages/zylvani_ui_showcase`
- `npm run typecheck`, `npm run build`, `npm pack --dry-run`, and `npm test` (Vitest + Testing Library) for `packages/react`
- `npm pack --dry-run` for `packages/web` (`@zylvani/tokens`)

## Quick Start

```bash
# Regenerate Dart & CSS tokens from tokens/zylvani.tokens.json
dart run tool/generate_tokens.dart

# Verify tokens + brand hygiene
./tool/check_tokens.sh

# Analyze & test Flutter package
cd packages/zylvani_ui
flutter pub get
flutter analyze
flutter test

# Showcase (depends on zylvani_ui from pub.dev; for local side-by-side
# changes add a gitignored pubspec_overrides.yaml with a path override to ../zylvani_ui)
cd ../zylvani_ui_showcase
flutter pub get
flutter analyze
flutter test

# React typecheck, build, and package contents
cd ../react
npm install --no-fund --no-audit --package-lock=false
npm run typecheck
npm run build   # ESM + .d.ts + styles.css into dist/
npm test
npm pack --dry-run
```
