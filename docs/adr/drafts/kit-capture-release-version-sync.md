# NNNN. ScreenCapKit.version must match CFBundleShortVersionString

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/ScreenCapKit.swift` (`ScreenCapKit.version`)

## Context
The marketing version lives in two places: `ScreenCapKit.version` and `CFBundleShortVersionString` in
`App/Resources/Info.plist`.

## Decision
Bump both together on a release. `scripts/dmg.sh` and a test fail on a mismatch; `stamp-version.sh`
writes the plist value from `ScreenCapKit.version` at bundle time.

## Consequences
Bumping one only breaks the DMG build and the version test.
