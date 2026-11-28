# NNNN. The canvas clips to its bounds and checkerboard tiles are clamped (#118)

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Editor/CanvasView.swift` (`CanvasView.init`, `checkerTiles(in:tile:dirty:)`)

## Context
macOS 14 stopped clipping views to their bounds by default. Anything drawn past the canvas edge showed over the scroll view's background (#118). At fractional zoom the checkerboard squares also spilled past the right and bottom edge.

## Decision
The canvas sets `clipsToBounds = true`, and `checkerTiles` clips every tile to `bounds` and returns only tiles touching the dirty rect.

## Consequences
Removing either brings back the checkerboard bleed past the image edge. Guarded by the `checkerTiles` tests.
