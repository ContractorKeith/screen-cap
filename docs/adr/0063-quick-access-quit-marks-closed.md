# 0063. Panels open at quit are recorded as closed, blocking from a plain thread, so Restore Recently Closed finds them

- Status: Accepted
- Date: 2026-11-28
- Code: `App/QuickAccess/QuickAccessQuit.swift` (`QuickAccessQuit.recordClosed`, `recordClosedBeforeExit`), `App/QuickAccess/QuickAccessController.swift` (`openRecordIDs`), `App/AppDelegate.swift` (`applicationWillTerminate`), `Tests/ScreenCapTests/QuickAccessQuitTests.swift`

## Context
Captures still on screen at quit were lost to the user after relaunch (#103). `applicationWillTerminate` cannot await, and the history store is an actor.

Quick Access panels open at quit are recorded as closed (#103) so Restore Recently Closed finds the newest panel. `applicationWillTerminate` runs on main and must block until the write finishes. Blocking a Swift concurrency pool thread instead can starve the task it waits for.

## Decision
On quit each open panel's history record is marked closed, oldest first (ids arrive newest first), so the newest panel is restored first. Failures are skipped and never block quitting. `recordClosedBeforeExit` blocks the main thread for at most `timeout` waiting for the store; this cannot deadlock because the store is an actor off the main thread. It returns false on timeout.

The blocking variant is called from a plain thread, as at quit. Tests use a long timeout to absorb a busy parallel test run; at quit the pool is idle.

## Consequences
Removing the blocking wait lets the process exit before records are written. Calling the blocking variant from an async context can deadlock at quit.
