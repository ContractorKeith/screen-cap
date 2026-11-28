# 0007. SwiftPM resource bundles ship in Contents/Resources and Bundle.module is redirected there

- Status: Accepted
- Date: 2026-11-28
- Code: `scripts/bundle.sh`, `scripts/check-bundle.sh`, `App/ResourceBundles.swift` (`ResourceBundles`, `redirect`, `install`), `App/main.swift`

## Context
SwiftPM's generated `Bundle.module` for a dependency (KeyboardShortcuts, for its localizations) looks only at `ScreenCap.app/<Name>.bundle`, then at the build machine's absolute `.build` path. codesign refuses anything in the app root, so the bundles cannot ship there. Without a fix, Settings ▸ Shortcuts traps on any Mac that lacks the build checkout (#92).

## Decision
- `bundle.sh` copies each `*.bundle` into `Contents/Resources`.
- `ResourceBundles.install()` runs first in `main.swift`, before any dependency touches `Bundle.module`. It wraps `-[NSBundle initWithPath:]` once and redirects a missing `<app>/<Name>.bundle` to its twin in `Contents/Resources`. It only acts when running from an .app (not `swift run`). The replacement block uses `Unmanaged` to pass self (consumed) and the result (+1) straight through, matching init ARC rules.
- `check-bundle.sh` verifies that Sparkle.framework is embedded and that every `*.bundle` in the swift build output, plus `KeyboardShortcuts_KeyboardShortcuts.bundle`, is in `Contents/Resources`. It also checks that `CFBundleVersion` is a real build number and `CFBundleShortVersionString` matches `ScreenCapKit.version` (#77).

## Consequences
Dropping the copy or the redirect makes the Shortcuts pane crash on user machines while working on the developer's. Moving `install()` later, or changing the ARC handling, crashes at the first `Bundle.module` access. `redirect` is pure and tested.
