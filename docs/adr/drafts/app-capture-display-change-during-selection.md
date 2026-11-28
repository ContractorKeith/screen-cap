# NNNN. Displays can change under the selection overlay

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Capture/Overlay/SelectionOverlay.swift` (`displaysChanged`, `stills`), `App/Capture/Overlay/OverlayDisplayRefresh.swift` (`OverlayDisplayRefresh`), `App/Capture/CaptureCoordinator+Flows.swift` (selection)

## Context
A resolution or scale change, display added or removed, or clamshell mid-selection leaves stills stretched and shifted, and cutting them would capture a screen that no longer exists (#131).

## Decision
The overlay rebuilds its panels on the new arrangement. Stills are kept only if they still match their displays exactly (one per display, same frame and pixel size); otherwise frozen mode ends, the overlay dims the live screen and the capture is taken live. A selection or previous area that no longer lies entirely on a display is cleared. The coordinator cuts with the geometry and stills the overlay ended on.

## Consequences
The logic is pure and tested with synthetic layouts.
