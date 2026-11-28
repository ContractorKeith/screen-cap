# NNNN. SwiftPM resource bundles ship in Contents/Resources

- Status: Accepted
- Date: 2026-11-28
- Code: `scripts/bundle.sh`, `scripts/check-bundle.sh`, `App/ResourceBundles.swift`

## Context
SwiftPM's generated `Bundle.module` looks for resource bundles (KeyboardShortcuts' localizations) in the app root, which codesign forbids. Without them the Shortcuts pane traps on any Mac that lacks the build checkout (#92).

## Decision
`bundle.sh` copies each `*.bundle` into `Contents/Resources`, and `App/ResourceBundles.swift` redirects `Bundle.module` there at launch. `check-bundle.sh` verifies that Sparkle.framework is embedded and that every `*.bundle` in the swift build output, plus `KeyboardShortcuts_KeyboardShortcuts.bundle`, is in `Contents/Resources`. It also checks that `CFBundleVersion` is a real build number and `CFBundleShortVersionString` matches `ScreenCapKit.version` (#77).

## Consequences
Dropping the copy or the redirect makes the Shortcuts pane crash on user machines while working on the developer's.
