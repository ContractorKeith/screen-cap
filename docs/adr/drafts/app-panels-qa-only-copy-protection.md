# NNNN. A Quick Access capture that History could not store is never lost silently

- Status: Accepted
- Date: 2026-11-28
- Code: `App/QuickAccess/QuickAccessController+Commands.swift` (`close`, `onlyCopies`, `saveOnlyCopies`, `QuickAccessClosePrompt`), `App/QuickAccess/QuickAccessController.swift` (`show`), `App/QuickAccess/QuickAccessItem.swift` (`isOnlyCopy`)

## Context
When History cannot store a capture (#113) and the user has not saved it, the panel is the only copy of that image. Closing, auto-closing or quitting would destroy it.

## Decision
Such a panel (`isOnlyCopy`) never auto-closes. Close and the dismiss swipe ask first: Save, Close Without Saving, or Cancel (`QuickAccessClosePrompt`). On quit, `onlyCopies` are saved first (`saveOnlyCopies`, true when all saved).

## Consequences
Simplifying close or auto-close to treat every panel alike loses captures when History is full or failing.
