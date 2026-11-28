# NNNN. A display change mid-capture ends a scrolling capture

- Status: Accepted
- Date: 2026-11-28
- Code: `App` scrolling controller (display change observer), tests in `Tests/ScreenCapTests/ScrollingDisplayChangeTests.swift`

## Context
After a resolution change the frames come from stale geometry: nothing lines up or stays still, so auto-scroll never ends by itself (#127).

## Decision
A display change while capturing stops the capture at once, delivers what was stitched, and the outcome is a failure, so `--quit` exits 1 instead of hanging until Stop. Before Start (still selecting) it cancels: there is nothing to keep yet.

## Consequences
Without it a headless run hangs forever after a display change.
