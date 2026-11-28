# 0077. Very tall or wide captures get a cropped thumbnail showing only the start (#133)

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/History/Thumbnailer.swift` (`Thumbnailer.cropRect`, `elongation`, `make`), `App/History/HistoryView.swift` (`HistoryCell.elongation`)

## Context
Issue #133: a scrolling capture scaled whole becomes an unreadable sliver in a History grid cell.

Scrolling captures are very tall or wide, so a fitted thumbnail is a sliver (#133).

## Decision
When the long side is more than `longAspect` (3) times the short side, the thumbnail shows only the first screenful: tall images keep the top at `cellAspect` (4:3, close to a History grid cell), wide ones keep the leading edge. Ordinary images keep everything. Thumbnails never upscale, and an uncropped image already narrow enough comes back as is.

Elongated thumbnails fill the cell from the top (or leading edge). Older, uncropped thumbnails of long captures then read the same as new cropped ones.

## Consequences
Changing `cellAspect` without the History grid cell shape distorts or letterboxes thumbnails. Reverting to fit-to-cell brings back unreadable slivers.
