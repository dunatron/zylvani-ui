#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

DART_BIN="${DART_BIN:-dart}"
"$DART_BIN" run tool/generate_tokens.dart --check

if command -v rg >/dev/null 2>&1; then
  if rg -i "talaria|newtalaria|heath|dunlop|dunatron|hermes|sandal|v-cube|grok|spacex|xai" --glob "!tool/check_tokens.sh" .; then
    echo "ERROR: Brand-hygiene violation found!" >&2
    exit 1
  fi
  echo "OK: Brand-hygiene check passed (0 matches)."

  if rg -n "\bColors\.(?!transparent\b)[a-zA-Z0-9_]+" -P packages/zylvani_ui/lib/widgets; then
    echo "ERROR: Non-transparent Material Colors.* found in packages/zylvani_ui/lib/widgets! Use ZylvaniTheme tokens instead." >&2
    exit 1
  fi
  if rg -n "\bColor\(0x[0-9a-fA-F]+\)" packages/zylvani_ui/lib/widgets; then
    echo "ERROR: Hardcoded Color(0x...) found in packages/zylvani_ui/lib/widgets! Use ZylvaniTheme tokens instead." >&2
    exit 1
  fi
  echo "OK: Widget color-token hygiene passed (0 non-transparent Colors.*, 0 Color(0x...))."
fi
