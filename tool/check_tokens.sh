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
fi
