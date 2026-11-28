# 0010. The Homebrew cask is kept here and copied to the tap

- Status: Accepted
- Date: 2026-11-28
- Code: `Casks/screen-cap.rb`, `scripts/fill-cask.sh`, `.github/workflows/release.yml` (`Fill cask`, `Verify published cask`)

## Context
Homebrew installs casks from the `ContractorKeith/homebrew-tap` repo, not from this repo.

## Decision
`Casks/screen-cap.rb` here is the template; its `version` and `sha256` are placeholders that never ship. `release.yml` runs `scripts/fill-cask.sh` to write the tag's version and the DMG's sha256 (from `ScreenCap-<version>.dmg.sha256`) into a copy, attaches it to the GitHub Release as `screen-cap.rb`, and then downloads both assets to check the cask's sha256 equals the published checksum. Copy the release's `screen-cap.rb` to `Casks/screen-cap.rb` in the tap.

## Consequences
The copy in this repo cannot be installed from; only the release asset can. `fill-cask.sh` refuses a checksum file for another version or an all-zero sha256, so a placeholder cannot be published.
