# NNNN. Scrolling capture ends only on evidence: settled frames, noise-tolerant comparison, a confirming probe

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Scrolling/ScrollingFrameCollector.swift` (`settle`, `differ`, `isBlank`), `App/Scrolling/ScrollingFrameLoop.swift` (`ScrollingFrameLoop`, `moved`), `App/Scrolling/ScrollingSession.swift` (`record`)

## Context
Live captures vary by a level or two between grabs of a still page. Terminal animates its scrolling, so a frame taken mid-animation shows the page between two positions. A blinking cursor or fading scroll bar changes pixels without the content moving. Blank space looks still while the page scrolls through it, e.g. the scrollback a region starts on (#126).

## Decision
Frames are compared within capture noise. After a scroll, the collector grabs until two grabs in a row match, up to a limit. A frame counts as moved only when its pixels changed beyond noise and the stitcher did not find it in place. Still, flat-colour frames are passed over as if they moved and only end the run after `blankFramesToEnd` steps. The end is confirmed by a probe that scrolls back one step and returns to the same place. A frame that changed but could not be placed (repeating rows) is progress, never the end. In the session, max length stops either mode, while still frames end only an auto-scroll, because a manual user may pause.

## Consequences
Exact pixel equality or immediate stops end captures early on terminals, blank scrollback, cursors and scroll bars.
