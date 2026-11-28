# NNNN. Panels still open at quit are recorded as closed so Restore Recently Closed brings them back

- Status: Accepted
- Date: 2026-11-28
- Code: `App/QuickAccess/QuickAccessQuit.swift` (`QuickAccessQuit.recordClosed`, `recordClosedBeforeExit`), `App/QuickAccess/QuickAccessController.swift` (`openRecordIDs`)

## Context
Captures still on screen at quit were lost to the user after relaunch (#103). `applicationWillTerminate` cannot await, and the history store is an actor.

## Decision
On quit each open panel's history record is marked closed, oldest first (ids arrive newest first), so the newest panel is restored first. Failures are skipped and never block quitting. `recordClosedBeforeExit` blocks the main thread for at most `timeout` waiting for the store; this cannot deadlock because the store is an actor off the main thread. It returns false on timeout.

## Consequences
Removing the blocking wait lets the process exit before records are written.
