# 0088. Tests use a path-named UserDefaults suite in a temporary folder

- Status: Accepted
- Date: 2026-11-28
- Code: `Tests/ScreenCapTestSupport/TemporaryDefaults.swift` (`TemporaryDefaults`), `Tests/ScreenCapTests/TemporaryDefaultsTests.swift`

## Context
Named UserDefaults suites leave plists in `~/Library/Preferences`: cfprefsd rewrites them even after `removePersistentDomain` and a file delete (#120).

## Decision
The suite name is an absolute path in a temporary folder, so cfprefsd writes `<folder>/suite.plist` instead. `remove()` clears the domain and deletes the folder; call it in a `defer`. Pass `name` to `UserDefaults(suiteName:)` or `UserDefaultsSettingsStore(suiteName:)` for the same domain. `TemporaryDefaultsTests` checks where cfprefsd actually writes through a write, flush, remove lifecycle (#135), including that a later read may recreate the folder. After the removal it makes a synchronous round trip to cfprefsd (a read and `CFPreferencesSynchronize`) before checking `~/Library/Preferences`, instead of sleeping.

The one `TemporaryDefaults` lives in the `ScreenCapTestSupport` target (`Tests/ScreenCapTestSupport`), which both test targets import. It is a plain target that is in no product, so the app and DMG do not contain it. Its `init` throws instead of force-unwrapping, so tests call `try TemporaryDefaults()`.

## Consequences
Using a named suite in a test pollutes `~/Library/Preferences`. A new test-support type goes in `ScreenCapTestSupport`, not into a copy per test target.
