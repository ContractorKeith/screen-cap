# 0044. Resize is capped at 16 384 px or 64 MP, and image edits carry the pixels-per-point scale

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Editor/ResizeLimits.swift` (`ResizeLimits`), `App/Editor/EditorSnapshot.swift` (`EditorSnapshot.replaceBase`, `ImageOps.load`)

## Context
A typo such as an extra zero could start an allocation the Mac cannot satisfy (#110).

Crop, rotate, flip and resize replace the base pixels. A 2x image resized to half width must open at the same point size and export at 72 dpi.

## Decision
The dialog refuses sizes over 16 384 px per side or 64 MP total, about 256 MB per RGBA bitmap.

`replaceBase(with:scale:)` takes the resample factor (1 for crop, rotate and flip), carries it into the pixels-per-point scale, and never lets the scale fall below 1x, matching how `ImageOps.load` reads DPI (144 dpi is 2x).

## Consequences
Raising the limits risks out-of-memory crashes. Guarded by `ResizeLimits` tests. Dropping the floor makes resized images open at a different size than they were edited at.
