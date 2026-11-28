# 0088. Tests use a path-named UserDefaults suite in a temporary folder

- Status: Accepted
- Date: 2026-11-28
- Code: `Tests/ScreenCapTests/TemporaryDefaults.swift` (`TemporaryDefaults`), `Packages/ScreenCapKit/Tests/ScreenCapKitTests/Settings/TemporaryDefaults.swift` (copy), `Tests/ScreenCapTests/TemporaryDefaultsTests.swift`

## Context
Named UserDefaults suites leave plists in `~/Library/Preferences`: cfprefsd rewrites them even after `removePersistentDomain` and a file delete (#120).

## Decision
The suite name is an absolute path in a temporary folder, so cfprefsd writes `<folder>/suite.plist` instead. `remove()` clears the domain and deletes the folder; call it in a `defer`. Pass `name` to `UserDefaults(suiteName:)` or `UserDefaultsSettingsStore(suiteName:)` for the same domain. `TemporaryDefaultsTests` checks where cfprefsd actually writes through a write, flush, remove lifecycle (#135), including that a later read may recreate the folder.

## Consequences
Using a named suite in a test pollutes `~/Library/Preferences`. There are two copies because the test targets share no code.
