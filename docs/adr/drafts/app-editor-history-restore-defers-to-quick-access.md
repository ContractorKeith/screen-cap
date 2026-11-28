# NNNN. Restore does not touch the history store

- Status: Accepted
- Date: 2026-11-28
- Code: `App/History/HistoryViewModel.swift` (`restorable`), `App/History/HistoryWindowController.swift` (`restore`)

## Context
Quick Access clears `closedAt` once its panel is on screen.

## Decision
`restorable` only filters closed records. `restore` hands them to Quick Access, which marks them open once shown. A failed restore therefore stays in Restore Recently Closed.

## Consequences
Clearing `closedAt` earlier loses captures whose restore failed.
