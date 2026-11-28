# 0003. CFBundleVersion is the git commit count, and the marketing version is bumped in two places

- Status: Accepted
- Date: 2026-11-28
- Code: `scripts/stamp-version.sh`, `scripts/check-bundle.sh`, `scripts/dmg.sh`, `.github/workflows/ci.yml` and `.github/workflows/release.yml` (`fetch-depth: 0`), `Packages/ScreenCapKit/Sources/ScreenCapKit/ScreenCapKit.swift` (`ScreenCapKit.version`), `App/Resources/Info.plist` (`CFBundleShortVersionString`), `Tests/ScreenCapTests/RegressionTests.swift`

## Context
`CFBundleVersion` is the build number Sparkle compares (`sparkle:version`), so it must increase every release. The source Info.plist carries `1`, which must never ship (#77).

The marketing version lives in two places: `ScreenCapKit.version` and `CFBundleShortVersionString` in `App/Resources/Info.plist`.

## Decision
`stamp-version.sh` (called by `bundle.sh`) sets `CFBundleVersion` to `git rev-list --count HEAD` (override with `BUILD_NUMBER`) and `CFBundleShortVersionString` from `ScreenCapKit.version`. A build number of 1 is refused. `check-bundle.sh` fails the bundle if the source value shipped.

Bump both together on a release. `scripts/dmg.sh` and a test fail on a mismatch; `stamp-version.sh` writes the plist value from `ScreenCapKit.version` at bundle time.

## Consequences
CI and release checkouts need full history (`fetch-depth: 0`); a shallow clone yields a wrong, non-increasing number. Tests: `RegressionTests` (build number suite). Bumping one only breaks the DMG build and the version test.
