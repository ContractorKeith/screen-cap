# NNNN. Undo history is bounded by distinct shared buffers, not step count alone

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Document/UndoStack.swift` (`UndoStack.limitDistinct(_:by:)`)

## Context
Some editor states carry a large shared buffer, the editor's base bitmap. Undo steps that share a buffer cost nothing; steps that introduced a new one are expensive.

## Decision
`limitDistinct` drops the oldest undo steps until current, redo and undo states together hold at most `limit` distinct keys. It walks newest to oldest: the first undo state that would exceed the limit, and everything older, go. Only steps that introduced a new buffer count against the limit.

## Consequences
A plain step-count cap either keeps too many bitmaps in memory or discards cheap steps for no reason.
