# NNNN. SwiftPM resource bundles are redirected into Contents/Resources

- Status: Accepted
- Date: 2026-11-28
- Code: `App/ResourceBundles.swift` (`ResourceBundles`, `redirect`, `install`), `App/main.swift`

## Context
SwiftPM's generated `Bundle.module` for a dependency (KeyboardShortcuts) looks only at `ScreenCap.app/<Name>.bundle`, then at the build machine's absolute `.build` path. codesign refuses anything in the app root, so `bundle.sh` puts the bundles in `Contents/Resources`. Without a redirect Settings ▸ Shortcuts traps on any other Mac (#92).

## Decision
`ResourceBundles.install()` runs first in `main.swift`, before any dependency touches `Bundle.module`. It wraps `-[NSBundle initWithPath:]` once and redirects a missing `<app>/<Name>.bundle` to its twin in `Contents/Resources`. It only acts when running from an .app (not `swift run`). The replacement block uses `Unmanaged` to pass self (consumed) and the result (+1) straight through, matching init ARC rules.

## Consequences
Moving `install()` later, or changing the ARC handling, crashes at the first `Bundle.module` access. `redirect` is pure and tested.
