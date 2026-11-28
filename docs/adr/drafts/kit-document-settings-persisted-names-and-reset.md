# NNNN. Persisted setting names are part of the contract; reset and the store have fixed exceptions

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Settings/AppSettings.swift` (`AppSettings.Key`, `resetToDefaults`, `launchAtLogin`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Settings/SettingsStore.swift` (`UserDefaultsSettingsStore`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Settings/SettingsTypes.swift` (`AfterCaptureAction`)

## Context
Settings persist in `UserDefaults` across versions, and some values are also public interface.

## Decision
- `AppSettings.Key` raw values are the persisted key names; do not rename them.
- `AfterCaptureAction` raw values match the URL scheme's `action` values.
- `launchAtLogin` only mirrors the `SMAppService.mainApp` status for the UI; the app shell owns the real toggle, so `resetToDefaults` leaves it alone.
- `resetToDefaults` also leaves History retention alone (#125): it governs stored captures, and dropping a 60 or 90 day setting back to 30 would delete the older ones at the next purge.
- The production `UserDefaults` store uses standard defaults by default. A suite name must not equal the app's bundle identifier: macOS rejects that and silently drops every write.

## Consequences
Renaming a key or enum raw value silently resets users' settings or breaks `screencap://` URLs.
