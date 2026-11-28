# 0017. Displays can change under the selection overlay: it re-lays out and drops stale stills

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Capture/Overlay/SelectionOverlay.swift` (`displaysChanged`, `stills`), `App/Capture/Overlay/OverlayDisplayRefresh.swift` (`OverlayDisplayRefresh`), `App/Capture/CaptureCoordinator+Flows.swift` (selection), `Tests/ScreenCapTests/OverlayDisplayRefreshTests.swift`

## Context
A resolution or scale change, display added or removed, or clamshell mid-selection leaves stills stretched and shifted, and cutting them would capture a screen that no longer exists (#131). Changing resolution (1470 x 956 to 1280 x 832) under the frozen overlay stretches the old still, and its right 190 pt and top 124 pt become unreachable.

## Decision
On a display change the overlay rebuilds its panels and re-lays out on the new arrangement.
- Stills are kept only if they still match their displays exactly (one per display, same frame and pixel size). Otherwise frozen mode ends (a resolution change, a display added, a display moved), the overlay dims the live screen and the capture is taken live. A display removed keeps the remaining matching stills. Live mode has no stills and stays live.
- A selection or previous area that no longer lies entirely on a display is cleared. A selection spanning two displays that are both still present stays.
- The coordinator cuts with the geometry and stills the overlay ended on.

## Consequences
Keeping a stale still shows stretched pixels and unreachable areas. The logic is pure and tested with synthetic layouts.
