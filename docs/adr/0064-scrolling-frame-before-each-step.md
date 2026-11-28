# 0064. Auto-scroll grabs a frame first, then posts exactly one step per frame, at most half the region

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Scrolling/AutoScroller.swift` (`SystemScrollEventPoster`, `AutoScroller`), `App/Scrolling/ScrollingCaptureController.swift` (`captureFrames`), `App/Scrolling/ScrollingFrameLoop.swift` (`ScrollingFrameLoop`), `Packages/ScreenCapKit/Tests/ScreenCapKitTests/Scrolling/AutoScrollerTests.swift`

## Context
Scrolling capture can drive the page itself with synthetic scroll-wheel events (needs Accessibility permission). Scrolling before the first capture lost the top of the region, and frames taken at unknown offsets made stitching unreliable (#98).

## Decision
- `ScrollEventPosting.postScroll(at:axis:delta:)` takes a positive `delta` to reveal content further down (vertical) or right (horizontal). `CGEvent` scroll wheels use the opposite sign (negative values scroll toward the end of the content), so `SystemScrollEventPoster` negates `delta` before posting.
- `AutoScroller.start(at:)` only arms it. Nothing is posted until the caller has captured a frame and calls `advance()`, so the first frame shows the region as the user left it. Each iteration captures and stitches one frame, lets the caller record it, and only then posts the next scroll step, so each frame is followed by exactly one step and the distance posted per frame is known.
- The scroll step is capped at half the region length (minimum 10 points) so consecutive frames always overlap enough to align.
- Scrolling stops at the end of the content, at the length cap or on `cancel()`. What counts as the end is ADR 0065.

## Consequences
Dropping the negation scrolls the wrong way. Posting before the first frame, reordering to scroll first, or allowing larger steps, breaks alignment.
