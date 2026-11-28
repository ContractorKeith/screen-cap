# 0043. Undo history is bounded by distinct base bitmaps, and edits recompute from the original

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Document/UndoStack.swift` (`UndoStack.limitDistinct(_:by:)`), `App/Editor/EditorDocumentModel.swift` (`maxUndoBitmaps`, `perform`), `App/Editor/EditorSnapshot.swift` (`ImageOps.crop`), `App/Editor/CanvasView+Mouse.swift` (`updateResize`)

## Context
Some editor states carry a large shared buffer, the editor's base bitmap. Undo steps that share a buffer cost nothing; steps that introduced a new one are expensive.

Annotation and background steps share the base bitmap. Only crop, rotate, flip and resize make a new one. A 5K Retina capture is about 58 MB. `CGImage.cropping(to:)` keeps the whole source alive, so each undo step would retain every earlier full-size image.

## Decision
- `limitDistinct` drops the oldest undo steps until current, redo and undo states together hold at most `limit` distinct keys. It walks newest to oldest: the first undo state that would exceed the limit, and everything older, go. Only steps that introduced a new buffer count against the limit.
- `EditorDocumentModel.maxUndoBitmaps = 4` bounds undo to roughly 4 x 58 MB; older image steps and every step before them drop off the undo stack.
- `ImageOps.crop` copies into a fresh bitmap instead of using `cropping(to:)`.
- A live resize drag recomputes from the document as it was when the drag began, so shrinking to a sliver and back loses nothing.

## Consequences
A plain step-count cap either keeps too many bitmaps in memory or discards cheap steps for no reason. Removing the cap or the copy lets memory grow with every image edit. Guarded by the undo history tests.
