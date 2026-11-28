# NNNN. Auto-scroll posts pixel wheel events in lockstep with frames and stops only on evidence

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Scrolling/AutoScroller.swift` (`SystemScrollEventPoster`, `AutoScrollStopRule`, `AutoScroller`)

## Context
Scrolling capture can drive the page itself with synthetic scroll-wheel events (needs Accessibility
permission). Early builds scrolled before the first frame was grabbed and treated any unplaceable
frame as the end of the content, which cut captures short on repeating rows (#98).

## Decision
- `ScrollEventPosting.postScroll(at:axis:delta:)` takes a positive `delta` to reveal content further
  down (vertical) or right (horizontal). `CGEvent` scroll wheels use the opposite sign (negative values
  scroll toward the end of the content), so `SystemScrollEventPoster` negates `delta` before posting.
- `AutoScroller.start(at:)` only arms it. Nothing is posted until the caller has captured a frame and
  calls `advance()`, so the first frame shows the region as the user left it. Each frame is followed by
  exactly one step, so the distance posted per frame is known. Scrolling stops at the end of the content,
  at the length cap or on `cancel()`.
- `AutoScrollStopRule` needs real evidence for the end of the content: consecutive frames where the
  content did not move (`frameChanged: false`: byte-identical, or found in place). A frame whose content
  changed is progress even when the stitcher could not place it (repeating rows), so it never counts
  toward the end.

## Consequences
Dropping the negation scrolls the wrong way. Posting before the first frame, or counting unplaceable
frames as "no movement", ends captures early on repeating content (#98). `AutoScrollStopRule` is pure
and unit-tested for exactly these cases.
