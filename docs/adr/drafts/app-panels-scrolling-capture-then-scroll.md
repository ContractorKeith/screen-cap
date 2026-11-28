# NNNN. Scrolling capture grabs a frame first, then scrolls, in steps of at most half the region

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Scrolling/ScrollingCaptureController.swift` (`captureFrames`), `App/Scrolling/ScrollingFrameLoop.swift` (`ScrollingFrameLoop`)

## Context
Scrolling before the first capture lost the top of the region, and frames taken at unknown offsets made stitching unreliable (#98).

## Decision
Each iteration captures and stitches one frame, lets the caller record it, and only then posts the next scroll step. The first frame shows the region before anything moved, and each frame is one known step on. The scroll step is capped at half the region length (minimum 10 points) so consecutive frames always overlap enough to align. The end-of-content probe waits at least 100 ms for the page to redraw.

## Consequences
Reordering to scroll first, or allowing larger steps, breaks alignment.
