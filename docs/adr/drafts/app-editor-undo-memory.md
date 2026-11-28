# NNNN. Undo keeps at most four base bitmaps, and edits recompute from the original

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Editor/EditorDocumentModel.swift` (`maxUndoBitmaps`, `perform`), `App/Editor/EditorSnapshot.swift` (`ImageOps.crop`), `App/Editor/CanvasView+Mouse.swift` (`updateResize`)

## Context
Annotation and background steps share the base bitmap. Only crop, rotate, flip and resize make a new one. A 5K Retina capture is about 58 MB. `CGImage.cropping(to:)` keeps the whole source alive, so each undo step would retain every earlier full-size image.

## Decision
- `EditorDocumentModel.maxUndoBitmaps = 4` bounds undo to roughly 4 x 58 MB; older image steps and every step before them drop off the undo stack.
- `ImageOps.crop` copies into a fresh bitmap instead of using `cropping(to:)`.
- A live resize drag recomputes from the document as it was when the drag began, so shrinking to a sliver and back loses nothing.

## Consequences
Removing the cap or the copy lets memory grow with every image edit. Guarded by the undo history tests.
