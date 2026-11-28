# 0079. CaptureKind is an open string and the app's own kind is CaptureMode

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/History/CaptureRecord.swift` (`CaptureKind`), `Packages/ScreenCapKit/Sources/ScreenCapKit/History/HistoryKind.swift` (`HistoryKind`), `App/Capture/CaptureMode.swift` (`CaptureMode`)

## Context
Phase 2 adds screen recordings (PLAN §10). An older build reading a newer history index must not fail on a kind it has never seen. The app used to declare its own `CaptureKind` (what to capture), which shadowed the history kind inside the app target (#169).

## Decision
`CaptureKind` is a string-backed struct, not an enum, so new kinds decode in older builds. The app's "what to capture" enum is `CaptureMode`, so both names resolve in app code. App code may spell the history kind `CaptureKind` or `HistoryKind`; the alias is kept for readability at history call sites.

## Consequences
Turning `CaptureKind` into an enum makes older builds fail to decode the index. Naming an app type `CaptureKind` again reintroduces the shadowing.
