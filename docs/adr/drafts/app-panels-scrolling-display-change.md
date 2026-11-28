# NNNN. A display change ends a scrolling capture and keeps what was stitched

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Scrolling/ScrollingCaptureController+Displays.swift` (`watchDisplays`), `App/Scrolling/ScrollingCaptureController.swift` (`displaysChanged`), `App/Scrolling/ScrollingSession.swift` (`displayChanged`)

## Context
A resolution or scale change, or a display added or removed, moves the region off the pixels it covered. Frames stop lining up and auto-scroll would run forever (#127).

## Decision
The controller observes screen-parameter changes. During a capture it stops, keeping the stitched image; before Start it cancels.

## Consequences
Ignoring the notification can hang an auto-scroll.
