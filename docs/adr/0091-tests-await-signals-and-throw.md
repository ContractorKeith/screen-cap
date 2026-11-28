# 0091. Tests wait on completion signals and build fixtures with throwing helpers

- Status: Accepted
- Date: 2026-11-28
- Code: `Tests/ScreenCapTestSupport/FixtureImages.swift` (`FixtureImages`), `Tests/ScreenCapTests/ReleaseWatch.swift` (`ReleaseWatch`), `App/History/HistoryRetention.swift` (`settled`), `App/QuickAccess/QuickAccessController+Commands.swift` (`deletionSettled`)

## Context
Fixtures force-unwrapped CGImage and CGContext construction behind lint disables, and tests slept or polled the run loop (50 ms to 3 s) for a task, a purge or ARC to finish. Both hid real failures behind timing and `!` (comment-debt #185, #187).

## Decision
- Fixture builders throw (`FixtureImages` in `ScreenCapTestSupport`) and tests call them with `try`. A fixture that is expensive or used as a `static let` is a `Result` computed once, exposed as a throwing `static var`.
- A test awaits the thing it needs: `HistoryRetention.settled()`, `QuickAccessController.deletionSettled()`, or `ReleaseWatch`, which attaches a probe to each object and resumes when every probe deinits, so a release test waits for ARC itself and carries a `.timeLimit`.
- The one exception is the cfprefsd check in `TemporaryDefaultsTests`: the daemon offers no completion signal, so it makes a synchronous round trip (see 0088).

## Consequences
A new `Task.sleep`, `Thread.sleep` or `RunLoop.main.run` in a test, or a `!` in a fixture, is a regression of this decision. A test that waits on a signal nothing sends hangs until its time limit instead of passing by luck.
