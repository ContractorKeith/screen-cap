# NNNN. A capture History could not store is kept until saved, and quit asks first

- Status: Accepted
- Date: 2026-11-28
- Code: `App/AppDelegate.swift` (`applicationShouldTerminate`, `applicationWillTerminate`, `openHistory`), `App/Capture/CaptureCoordinator.swift` (`historyOpenError`, `addToHistory`)

## Context
If History fails to open or a write fails, the capture exists nowhere else (#113). Unsaved editor windows already ask before quitting (#73). Restore Recently Closed needs to see panels that are open at quit (#103).

## Decision
A failed History write, or History that couldn't open, marks the result `historyWriteFailed` so Quick Access keeps it until it is saved. The open failure is kept (`historyOpenError`) and the reason is shown once per session (`hasWarnedAboutHistory`). Quit asks Save / Don't Save / Cancel for unsaved editor windows and for Quick Access captures History couldn't store. Open Quick Access panels count as closed at quit so Restore Recently Closed finds them.

## Consequences
Removing the flag loses captures silently when History is unavailable.
