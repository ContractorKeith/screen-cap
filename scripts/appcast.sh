#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

TOOL=".build/artifacts/sparkle/Sparkle/bin/generate_appcast"
[[ -x "$TOOL" ]] || swift package resolve
[[ -x "$TOOL" ]] || { echo "generate_appcast not found at $TOOL" >&2; exit 1; }

KEY="$(/usr/libexec/PlistBuddy -c 'Print :SUPublicEDKey' App/Resources/Info.plist)"
if [[ "$KEY" == REPLACE_WITH_* ]]; then
  echo "SUPublicEDKey is still the placeholder; run generate_keys first (see the top of this script)." >&2
  exit 1
fi

ls dist/*.dmg >/dev/null 2>&1 || { echo "No DMGs in dist/; run make dmg first." >&2; exit 1; }

"$TOOL" --download-url-prefix "https://github.com/ContractorKeith/screen-cap/releases/download/v$(
  sed -nE 's/.*static let version = "([^"]+)".*/\1/p' Packages/ScreenCapKit/Sources/ScreenCapKit/ScreenCapKit.swift
)/" "$@" dist/
echo "Wrote $ROOT/dist/appcast.xml"
