# NNNN. CaptureKind is an open string and the app spells it HistoryKind

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/History/CaptureRecord.swift` (`CaptureKind`), `Packages/ScreenCapKit/Sources/ScreenCapKit/History/HistoryKind.swift` (`HistoryKind`)

## Context
Phase 2 adds screen recordings (PLAN §10). An older build reading a newer history index must not fail on a kind it has never seen. The app target has its own `CaptureKind` (what to capture), and inside `ScreenCapKit`, `CaptureKind` resolves to the constants enum of history kinds.

## Decision
`CaptureKind` is a string-backed struct, not an enum, so new kinds decode in older builds. The app refers to the history kind through the `HistoryKind` typealias to avoid the name clash.

## Consequences
Turning it into an enum makes older builds fail to decode the index. Renaming the alias reintroduces the ambiguity in the app target.
