#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")/.."

if [ "$#" -ne 3 ]; then
  echo "usage: scripts/fill-cask.sh <version> <ScreenCap-version.dmg.sha256> <output cask>" >&2
  exit 2
fi
version="$1"
checksum_file="$2"
output="$3"

[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+([-.][0-9A-Za-z.]+)?$ ]] || { echo "Bad version: $version" >&2; exit 1; }

read -r sha name < "$checksum_file"
[[ "$sha" =~ ^[0-9a-f]{64}$ ]] || { echo "No sha256 in $checksum_file" >&2; exit 1; }
[[ "$sha" =~ [1-9a-f] ]] || { echo "sha256 in $checksum_file is all zeros" >&2; exit 1; }
[ "${name#\*}" = "ScreenCap-$version.dmg" ] || { echo "$checksum_file is not for ScreenCap-$version.dmg: $name" >&2; exit 1; }

sed -E -e "s/^  version \".*\"$/  version \"$version\"/" \
       -e "s/^  sha256 \".*\"$/  sha256 \"$sha\"/" Casks/screen-cap.rb > "$output"

grep -qxF "  version \"$version\"" "$output" || { echo "version not written to $output" >&2; exit 1; }
grep -qxF "  sha256 \"$sha\"" "$output" || { echo "sha256 not written to $output" >&2; exit 1; }
