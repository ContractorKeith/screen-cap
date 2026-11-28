# NNNN. CFBundleVersion is the git commit count

- Status: Accepted
- Date: 2026-11-28
- Code: `scripts/stamp-version.sh`, `scripts/check-bundle.sh`, `.github/workflows/ci.yml` and `release.yml` (`fetch-depth: 0`)

## Context
`CFBundleVersion` is the build number Sparkle compares (`sparkle:version`), so it must increase every release. The source Info.plist carries `1`, which must never ship (#77).

## Decision
`stamp-version.sh` (called by `bundle.sh`) sets `CFBundleVersion` to `git rev-list --count HEAD` (override with `BUILD_NUMBER`) and `CFBundleShortVersionString` from `ScreenCapKit.version`. A build number of 1 is refused. `check-bundle.sh` fails the bundle if the source value shipped.

## Consequences
CI and release checkouts need full history (`fetch-depth: 0`); a shallow clone yields a wrong, non-increasing number. Tests: `RegressionTests` (build number suite).
