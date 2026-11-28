# 0050. Spotlight dims everything outside the union of its shapes by clearing a dim layer

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Effects/Spotlight.swift` (`Spotlight.apply`)

## Context
A spotlight can have several shapes that overlap.

## Decision
Build the full dim layer, then punch out every shape with the `.clear` blend mode. Clearing per shape gives a true union; an even-odd fill would re-dim the overlap.

## Consequences
Switching to one even-odd path makes overlapping spotlights leave a dim hole.
