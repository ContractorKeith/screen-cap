# NNNN. Default global shortcuts use ⌃⇧ so they never clash with the macOS screenshot shortcuts

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Shortcuts/ShortcutCatalog.swift` (`KeyboardShortcuts.Name` defaults, `ShortcutCatalog.systemShortcuts`)

## Context
macOS owns ⇧⌘3, ⇧⌘4, ⇧⌘5 and ⇧⌘6 (PLAN §9).

## Decision
Every default is ⌃⇧ plus a key. Users can rebind them in Settings → Shortcuts. `systemShortcuts` lists the macOS shortcuts the defaults must avoid.

## Consequences
A default on ⇧⌘ plus a number fights the system.
