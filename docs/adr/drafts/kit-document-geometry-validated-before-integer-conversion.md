# NNNN. Validate geometry limits before any float-to-integer conversion

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Document/DocumentValidation.swift` (`DocumentLimits`, `Document.validateGeometry()`)

## Context
Sizes, padding, radii and stroke widths arrive as `Double` from files and from the editor. Converting a huge, NaN or infinite value to an integer (bitmap sizes, array sizes) traps.

## Decision
`DocumentLimits` bounds every length, size, scale, coordinate and shadow before any floating-point to integer conversion. The same limits serve file decoding and rendering: `Document.validateGeometry()` also runs on mutable, in-memory documents at the rendering boundary, so an editor bug cannot reach Core Graphics with an unbounded value.

## Consequences
Removing the call at the rendering boundary lets a bad in-memory document crash the render. Oversized output sizes report `(0, 0)` from `Renderer.pixelSize`.
