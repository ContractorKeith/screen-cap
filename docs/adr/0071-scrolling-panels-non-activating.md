# 0071. Scrolling capture panels never take focus and never appear in captures

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Scrolling/ScrollingPanels.swift` (`ScrollingPanel`, `RegionBorderView`, `ScrollingPreviewView`), `App/Scrolling/ScrollingPanelController.swift`

## Context
The scrolled app must keep focus to receive scroll events and Esc. The panels sit beside or inside the capture region. A 2x image would be shown at double size if fitted in points.

## Decision
`ScrollingPanel` takes clicks without activating the app. The region border is click-through; ScreenCap's own windows never appear in captures. The preview fits in pixel space, not points.

## Consequences
An activating panel breaks auto-scroll and Esc. Fitting in points shows Retina previews oversized.
