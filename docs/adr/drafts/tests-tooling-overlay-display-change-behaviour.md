# NNNN. The selection overlay re-lays out when displays change

- Status: Accepted
- Date: 2026-11-28
- Code: `App` selection overlay display refresh, tests in `Tests/ScreenCapTests/OverlayDisplayRefreshTests.swift`

## Context
Changing resolution (1470 x 956 to 1280 x 832) under the frozen overlay stretches the old still, and its right 190 pt and top 124 pt become unreachable (#131).

## Decision
On a display change the overlay re-lays out on the new arrangement, ends frozen mode when stills no longer cover every display or match its frame (resolution change, display added, display moved), and drops selections no longer fully on-screen. A display removed keeps the remaining matching stills. Live mode has no stills and stays live. A selection spanning two displays that are both still present stays.

## Consequences
Keeping a stale still shows stretched pixels and unreachable areas.
