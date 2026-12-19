# @zylvani/tokens

Generated CSS custom properties for Zylvani's **Mono Dark** and **Mono Light** themes, compiled directly from `tokens/zylvani.tokens.json`.

## Usage in Next.js / React apps

Import the stylesheet once at the root of your app (for example, in `app/layout.tsx` or `app/globals.css`):

```css
@import "@zylvani/tokens/zylvani-tokens.css";
```

Toggle light or dark mode via the `data-theme` attribute on `<html>`:

```html
<html data-theme="dark">
<html data-theme="light">
```

If `data-theme` is omitted, the stylesheet defaults to Mono Dark and respects `@media (prefers-color-scheme: light)`.

## Regenerating

Never edit `zylvani-tokens.css` by hand. Update `tokens/zylvani.tokens.json` and run:

```bash
dart run tool/generate_tokens.dart
```
