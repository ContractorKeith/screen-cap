# 0010. The Homebrew cask is kept here and copied to the tap

- Status: Accepted
- Date: 2026-11-28
- Code: `Casks/screen-cap.rb`

## Context
Homebrew installs casks from the `ContractorKeith/homebrew-tap` repo, not from this repo.

## Decision
`Casks/screen-cap.rb` here is the source; copy it to `Casks/screen-cap.rb` in the tap. Per release, set `version` and set `sha256` from the release's `ScreenCap-<version>.dmg.sha256` asset.

## Consequences
The cask's sha256 is a placeholder until that edit is done (tracked as a comment-debt issue).
