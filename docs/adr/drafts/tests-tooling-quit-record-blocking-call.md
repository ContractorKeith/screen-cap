# NNNN. Recording closed panels at quit blocks from a plain thread

- Status: Accepted
- Date: 2026-11-28
- Code: `App` Quick Access closed-record path (`applicationWillTerminate`), tests in `Tests/ScreenCapTests/QuickAccessQuitTests.swift`

## Context
Quick Access panels open at quit are recorded as closed (#103) so Restore Recently Closed finds the newest panel. `applicationWillTerminate` runs on main and must block until the write finishes. Blocking a Swift concurrency pool thread instead can starve the task it waits for.

## Decision
The blocking variant is called from a plain thread, as at quit. Tests use a long timeout to absorb a busy parallel test run; at quit the pool is idle.

## Consequences
Calling the blocking variant from an async context can deadlock at quit.
