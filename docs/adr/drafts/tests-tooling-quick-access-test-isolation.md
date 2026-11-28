# NNNN. Quick Access tests isolate their folders and panels

- Status: Accepted
- Date: 2026-11-28
- Code: `Tests/ScreenCapTests/QuickAccessWindowBackgroundTests.swift` (drag-out scale suite), `Tests/ScreenCapTests/HistoryTempWindowTests.swift` (`closeAll`)

## Context
`QuickAccessController` empties its shared temp folder when other suites create it, and URL-scheme tests running alongside can open panels through notifications.

## Decision
The drag-out suite uses its own folder. `closeAll` closes every panel, including those opened by concurrent URL-scheme tests, and waits for their drag copies before asserting.

## Consequences
Sharing the folder or skipping `closeAll` makes these suites flaky under parallel test runs.
