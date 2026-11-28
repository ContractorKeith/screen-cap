# NNNN. Quick Access saves a capture once, even when saves overlap

- Status: Accepted
- Date: 2026-11-28
- Code: `App/QuickAccess/QuickAccessSaveGate.swift` (`QuickAccessSaveGate`, `QuickAccessSaveKey`), `App/QuickAccess/QuickAccessController+Commands.swift` (`save`)

## Context
Double-clicking Save, Save plus the save swipe, or Reveal during a save each started a save and wrote `X 2.png` next to `X.png` (#78).

## Decision
`QuickAccessSaveGate` runs one save per key; concurrent callers share the first save's resulting URL. The key is the history record ID when there is one, so two panels of one record also share it, otherwise the panel itself. A finished save returns the existing file on later calls, and the Save button is disabled until the running save finishes.

## Consequences
Bypassing the gate brings back duplicate files.
