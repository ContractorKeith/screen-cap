# NNNN. Auto Balance centers content and shifts against the shadow

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Effects/AutoBalance.swift` (`AutoBalance.contentBounds(in:)`, `padding(for:shadow:minimum:)`)

## Context
PLAN §5.5: window captures carry soft, semi-transparent shadows that are not content, and an added or baked shadow pulls visual weight towards its offset (usually down).

## Decision
- If the dominant border color is mostly transparent, content is any pixel with alpha at least `alphaThreshold`; the default skips soft window shadows. Otherwise content is any pixel differing from the dominant border color by more than `tolerance` (0...255) in some channel. Border colors are quantized to absorb noise.
- `padding(for:shadow:minimum:)` gives every edge at least `minimum` of total space around the content. When the final composite shows a shadow, the content shifts against the shadow offset by half of it.

## Consequences
Tests with fixture screenshots guard the thresholds. Raising `alphaThreshold` clips the content; lowering it counts the shadow as content and misplaces the window.
