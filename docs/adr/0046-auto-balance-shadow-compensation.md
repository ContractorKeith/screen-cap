# 0046. Auto Balance centers content and shifts against the shadow, fitted to the model's padding and alignment

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Effects/AutoBalance.swift` (`AutoBalance.contentBounds(in:)`, `padding(for:shadow:minimum:)`), `App/Editor/EditorSnapshot.swift` (`BackgroundMath.balanced`)

## Context
PLAN §5.5: window captures carry soft, semi-transparent shadows that are not content, and an added or baked shadow pulls visual weight towards its offset (usually down).

## Decision
- If the dominant border color is mostly transparent, content is any pixel with alpha at least `alphaThreshold`; the default skips soft window shadows. Otherwise content is any pixel differing from the dominant border color by more than `tolerance` (0...255) in some channel. Border colors are quantized to absorb noise.
- `padding(for:shadow:minimum:)` gives every edge at least `minimum` of total space around the content. When the final composite shows a shadow, the content shifts against the shadow offset by half of it.
- The editor's Auto Balance (`BackgroundMath.balanced`) fits per-edge insets to the model's uniform padding plus alignment (which place the image) and per-edge padding (which sizes the canvas). It is exact when only one axis is unbalanced (the usual window shadow), and every edge is at least `padding` so the renderer's padding-plus-alignment placement always fits inside the canvas.

## Consequences
Tests with fixture screenshots guard the thresholds. Raising `alphaThreshold` clips the content; lowering it counts the shadow as content and misplaces the window. Changing `balanced` to a non-clamped fit lets the image fall outside the canvas.
