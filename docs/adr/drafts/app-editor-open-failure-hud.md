# NNNN. Open failures show a HUD, not an app-modal alert (#105)

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Editor/EditorCoordinator.swift` (`open(_:)`)

## Context
Opened from Finder or `open -a`, the menu-bar app is not active, so a modal alert could open hidden behind other windows and block the run loop (#105).

## Decision
A failed open logs the error and shows `HUDPanel.show(...)` instead of an `NSAlert` modal.

## Consequences
Switching back to a modal alert can hang the app invisibly.
