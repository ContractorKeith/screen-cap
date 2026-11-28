# NNNN. Very long captures get a cropped thumbnail

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/History/Thumbnailer.swift` (`Thumbnailer.cropRect`, `elongation`, `make`)

## Context
Issue #133: a scrolling capture scaled whole becomes an unreadable sliver in a History grid cell.

## Decision
When the long side is more than `longAspect` (3) times the short side, the thumbnail shows only the first screenful: tall images keep the top at `cellAspect` (4:3, close to a History grid cell), wide ones keep the leading edge. Ordinary images keep everything. Thumbnails never upscale, and an uncropped image already narrow enough comes back as is.

## Consequences
Changing `cellAspect` without the History grid cell shape distorts or letterboxes thumbnails.
