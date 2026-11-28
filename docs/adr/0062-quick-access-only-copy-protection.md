# 0062. A capture History could not store is kept until saved: the panel never auto-closes and quit asks first

- Status: Accepted
- Date: 2026-11-28
- Code: `App/QuickAccess/QuickAccessController+Commands.swift` (`close`, `onlyCopies`, `saveOnlyCopies`, `QuickAccessClosePrompt`), `App/QuickAccess/QuickAccessController.swift` (`show`), `App/QuickAccess/QuickAccessItem.swift` (`isOnlyCopy`), `App/AppDelegate.swift` (`applicationShouldTerminate`, `applicationWillTerminate`, `openHistory`), `App/Capture/CaptureCoordinator.swift` (`historyOpenError`, `addToHistory`)

## Context
When History cannot store a capture (#113) and the user has not saved it, the panel is the only copy of that image. Closing, auto-closing or quitting would destroy it.

If History fails to open or a write fails, the capture exists nowhere else (#113). Unsaved editor windows already ask before quitting (#73). Restore Recently Closed needs to see panels that are open at quit (#103).

## Decision
Such a panel (`isOnlyCopy`) never auto-closes. Close and the dismiss swipe ask first: Save, Close Without Saving, or Cancel (`QuickAccessClosePrompt`). On quit, `onlyCopies` are saved first (`saveOnlyCopies`, true when all saved).

A failed History write, or History that couldn't open, marks the result `historyWriteFailed` so Quick Access keeps it until it is saved. The open failure is kept (`historyOpenError`) and the reason is shown once per session (`hasWarnedAboutHistory`). Quit asks Save / Don't Save / Cancel for unsaved editor windows and for Quick Access captures History couldn't store. Open Quick Access panels count as closed at quit so Restore Recently Closed finds them.

## Consequences
Simplifying close or auto-close to treat every panel alike loses captures when History is full or failing. Removing the flag loses captures silently when History is unavailable.
