# NNNN. Region numbers from the command line and URL scheme are plain decimals only

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Scrolling/ScrollingSession.swift` (`ScrollingLaunchOptions.parseRect`)

## Context
Swift's number parsing accepts `nan`, `inf`, `1e309` and hex, which become invalid or infinite rects (#105).

## Decision
`--region x,y,w,h` accepts plain decimals only (x and y may be negative) with a positive size, matching the URL scheme's region parsing.

## Consequences
Loosening the parser lets malformed input create bad regions.
