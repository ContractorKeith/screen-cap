# NNNN. Reset All Settings resets every app-side key except retention and non-settings state

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Settings/SettingsKeys.swift` (`SettingsKeys`, `SettingsReset.resetAll`), `App/Settings/AdvancedSettingsPane.swift` (`retentionBinding`)

## Context
Preferences live in `AppSettings` and in separate UserDefaults keys. A missed key survives Reset. Resetting history retention would delete older captures (#125). The redaction-bake confirmation is a one-time prompt (#80). Setters on live objects write their defaults back.

## Decision
`SettingsKeys` lists every app-side key in one place and a test fails when one is missing; a new app-side preference adds its key there. Not listed because they are not settings: keyboard shortcuts (KeyboardShortcuts), Sparkle's update-check keys, and the welcome window's "don't show again". Reset resets live objects first, then removes every key so stored state matches a fresh install. Retention is not reset, and neither are shortcuts, saved captures, update checks or Launch at Login. The redaction-bake confirmation is reset, so it asks again.

## Consequences
Forgetting a key leaves stale state after Reset. Resetting retention silently deletes captures.
