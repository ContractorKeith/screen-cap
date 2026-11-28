# 0068. A display change mid-capture ends a scrolling capture and keeps what was stitched

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Scrolling/ScrollingCaptureController+Displays.swift` (`watchDisplays`), `App/Scrolling/ScrollingCaptureController.swift` (`displaysChanged`), `App/Scrolling/ScrollingSession.swift` (`displayChanged`), `Tests/ScreenCapTests/ScrollingDisplayChangeTests.swift`

## Context
A resolution or scale change, or a display added or removed, moves the region off the pixels it covered. Frames stop lining up and auto-scroll would run forever (#127).

After a resolution change the frames come from stale geometry: nothing lines up or stays still, so auto-scroll never ends by itself (#127).

## Decision
The controller observes screen-parameter changes. During a capture it stops, keeping the stitched image; before Start it cancels.

A display change while capturing stops the capture at once, delivers what was stitched, and the outcome is a failure, so `--quit` exits 1 instead of hanging until Stop. Before Start (still selecting) it cancels: there is nothing to keep yet.

## Consequences
Ignoring the notification can hang an auto-scroll. Without it a headless run hangs forever after a display change.
