# NNNN. Text lines come from fast recognition, and blocking Vision work runs off the concurrency pool

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Vision/TextLineDetector.swift` (`lines(in:)`, `snapHeight`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Vision/VisionGeometry.swift` (`perform`)

## Context
The highlighter snaps its height to the text line under the stroke. `VNDetectTextRectanglesRequest`
splits lines into word-ish regions, while recognition observations are whole lines. Vision requests block
their caller.

## Decision
- `TextLineDetector` uses fast text recognition, not `VNDetectTextRectanglesRequest`.
- A zero-height stroke (a straight drag) still counts as over a line if it lies within it.
- `VisionGeometry.perform` runs blocking Vision work off the Swift concurrency pool so callers don't
  stall it.

## Consequences
Switching to rectangle detection snaps the highlighter to single words; running requests directly in an
async context starves the cooperative pool.
