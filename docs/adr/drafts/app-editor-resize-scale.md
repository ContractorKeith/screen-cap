# NNNN. Image resize carries the pixels-per-point scale and never drops below 1x

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Editor/EditorSnapshot.swift` (`EditorSnapshot.replaceBase`, `ImageOps.load`)

## Context
Crop, rotate, flip and resize replace the base pixels. A 2x image resized to half width must open at the same point size and export at 72 dpi.

## Decision
`replaceBase(with:scale:)` takes the resample factor (1 for crop, rotate and flip), carries it into the pixels-per-point scale, and never lets the scale fall below 1x, matching how `ImageOps.load` reads DPI (144 dpi is 2x).

## Consequences
Dropping the floor makes resized images open at a different size than they were edited at.
