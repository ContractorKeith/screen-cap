# 0019. Typed sizes and size labels never trap

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Capture/SelectionMath.swift` (`maximumFixedSide`, `fixedRect`, `parseSize`, `sizeLabel`, `wholeNumber`)

## Context
Typed ⌘K sizes could be `inf`, `nan`, `1e309` or negative and overflowed `Int` (#85).

## Decision
The largest typed side is 32768 points: well past any display, far below anything that overflows. `fixedRect` is total: non-finite or negative sides become 0, oversized ones are capped, and a non-finite point falls back to the middle of the bounds. `parseSize` returns nil unless both sides are finite and, once rounded, between 1 and the maximum. `sizeLabel` and `wholeNumber` map non-finite to 0 and cap magnitude.

## Consequences
Tests cover the hostile inputs.
