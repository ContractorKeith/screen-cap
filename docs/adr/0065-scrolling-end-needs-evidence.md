# 0065. A scrolling capture ends only on evidence: settled frames, noise-tolerant comparison, a confirming probe

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Scrolling/AutoScroller.swift` (`AutoScrollStopRule`), `App/Scrolling/ScrollingFrameCollector.swift` (`settle`, `differ`, `isBlank`), `App/Scrolling/ScrollingFrameLoop.swift` (`ScrollingFrameLoop`, `moved`), `App/Scrolling/ScrollingSession.swift` (`record`), `Packages/ScreenCapKit/Tests/ScreenCapKitTests/Scrolling/AutoScrollerTests.swift`, `Tests/ScreenCapTests/ScrollingFrameLoopTests.swift`

## Context
Early builds treated any unplaceable frame as the end of the content, which cut captures short on repeating rows (#98). Live captures vary by a level or two between grabs of a still page. Terminal animates its scrolling, so a frame taken mid-animation shows the page between two positions. A blinking cursor or fading scroll bar changes pixels without the content moving. Blank space looks still while the page scrolls through it, e.g. the scrollback a region starts on (#126).

## Decision
- Frames are compared within capture noise. The end of an auto-scroll is decided only by changed-or-not frames, not by the stitcher's guess on repeating rows (#98). The first frame is taken before anything moves.
- After a scroll, the collector grabs until two grabs in a row match, up to a limit: the loop waits for the page to settle with extra grabs, not extra scrolls (#126). A late redraw is not the end, and a blinking cursor still ends the run.
- A frame counts as moved only when its pixels changed beyond noise and the stitcher did not find it in place. `AutoScrollStopRule` needs real evidence: consecutive frames where the content did not move (`frameChanged: false`: byte-identical, or found in place). A frame whose content changed is progress even when the stitcher could not place it (repeating rows), so it never counts toward the end.
- Still, flat-colour frames are passed over as if they moved and only end the run after `blankFramesToEnd` steps: blank scrollback at the start is not the end.
- The end is confirmed by a probe that scrolls back one step and returns to the same place (same pixels). The probe waits at least 100 ms for the page to redraw.
- In the session, max length stops either mode, while still frames end only an auto-scroll, because a manual user may pause.

## Consequences
Exact pixel equality or immediate stops end captures early on terminals, blank scrollback, cursors and scroll bars; counting unplaceable frames as "no movement" ends captures early on repeating content (#98). `AutoScrollStopRule` is pure and unit-tested for exactly these cases.
