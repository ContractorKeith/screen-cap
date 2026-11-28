# 0080. Persisted setting names are part of the contract, and Reset All Settings has fixed exceptions

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Settings/AppSettings.swift` (`AppSettings.Key`, `resetToDefaults`, `launchAtLogin`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Settings/SettingsStore.swift` (`UserDefaultsSettingsStore`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Settings/SettingsTypes.swift` (`AfterCaptureAction`), `App/Scrolling/ScrollingSettingsPane.swift`, `App/Settings/SettingsKeys.swift` (`SettingsKeys`, `SettingsReset.resetAll`), `App/Settings/AdvancedSettingsPane.swift` (`retentionBinding`), `Packages/ScreenCapKit/Tests/ScreenCapKitTests/Settings/AppSettingsTests.swift`, `Tests/ScreenCapTests/SettingsResetTests.swift`

## Context
Settings persist in `UserDefaults` across versions, and some values are also public interface. Preferences live in `AppSettings` (scrolling options included, #176) and, for the editor and a few one-off flags, in separate UserDefaults keys. Scrolling options were once stored as plain `Bool`/`Int` defaults under `scrolling.*`; those keys keep their names. A missed key survives Reset. Resetting history retention would delete older captures (#125): it governs stored captures, and dropping a 60 or 90 day setting back to 30 would delete the older ones at the next purge. The redaction-bake confirmation is a one-time prompt (#80). Setters on live objects write their defaults back.

## Decision
- `AppSettings.Key` raw values are the persisted key names; do not rename them. `AfterCaptureAction` raw values match the URL scheme's `action` values.
- `UserDefaultsSettingsStore.data(forKey:)` hands a plain stored number or Bool back as its JSON text, so values written as plain defaults by earlier builds (the `scrolling.*` keys) load without a migration step; the next write stores them as JSON data under the same key. A non-positive scrolling number falls back to its default.
- `SettingsKeys` lists every app-side key in one place and a test fails when one is missing; a new app-side preference adds its key there. Not listed because they are not settings: keyboard shortcuts (KeyboardShortcuts), Sparkle's update-check keys, and the welcome window's "don't show again".
- Reset resets live objects first, then removes every key so stored state matches a fresh install. Retention is not reset (#125), and neither are shortcuts, saved captures, update checks or Launch at Login. The redaction-bake confirmation is reset, so it asks again.
- `launchAtLogin` only mirrors the `SMAppService.mainApp` status for the UI; the app shell owns the real toggle, so `resetToDefaults` leaves it alone.
- The production `UserDefaults` store uses standard defaults by default. A suite name must not equal the app's bundle identifier: macOS rejects that and silently drops every write.

## Consequences
Renaming a key or enum raw value silently resets users' settings or breaks `screencap://` URLs. Forgetting a key in `SettingsKeys` leaves stale state after Reset. Resetting retention silently deletes captures.
