# NNNN. Sparkle runs only with a feed and a real EdDSA public key

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Updates/UpdaterController.swift` (`UpdaterConfiguration`, `UpdaterController`)

## Context
Sparkle refuses unsigned updates. Info.plist ships a placeholder `SUPublicEDKey` until a real key is generated with Sparkle's `generate_keys`.

## Decision
`UpdaterConfiguration.isEnabled` requires a feed URL and a non-placeholder key. When disabled (dev builds, placeholder key) Sparkle never starts and "Check for Updates…" opens the GitHub releases page instead.

## Consequences
Starting Sparkle without a key shows errors on every launch.
