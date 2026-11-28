# NNNN. Quick Access shows a capped stack and counts the rest in a "+N" badge

- Status: Accepted
- Date: 2026-11-28
- Code: `App/QuickAccess/QuickAccessLayout.swift` (`maxVisible`, `stack`), `App/QuickAccess/QuickAccessItem.swift` (`isOverflowed`)

## Context
Many captures in a row filled the screen and pushed panels off it (#116).

## Decision
At most `maxVisible` panels show. A panel whose column would leave the screen is hidden instead, and every frame is clamped inside the screen's visible frame; the newest panel always shows, clamped if larger than the screen. Hidden panels (`isOverflowed`) are ordered out, their timers paused, and counted in the "+N" badge. They come back newest first as visible ones close.

## Consequences
Removing the cap or the clamp lets panels cover the screen or sit off it.
