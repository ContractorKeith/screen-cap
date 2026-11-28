# NNNN. Very tall or wide capture thumbnails show only the start (#133)

- Status: Accepted
- Date: 2026-11-28
- Code: `App/History/HistoryView.swift` (`HistoryCell.elongation`)

## Context
Scrolling captures are very tall or wide, so a fitted thumbnail is a sliver (#133).

## Decision
Elongated thumbnails fill the cell from the top (or leading edge). Older, uncropped thumbnails of long captures then read the same as new cropped ones.

## Consequences
Reverting to fit-to-cell brings back unreadable slivers.
