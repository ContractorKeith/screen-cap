# NNNN. A Quick Access swipe commits only when the gesture ends normally

- Status: Accepted
- Date: 2026-11-28
- Code: `App/QuickAccess/QuickAccessGestures.swift` (`SwipeGesture`)

## Context
Trackpad scroll events include cancelled gestures, momentum after the fingers lift, and plain mouse wheels (#88).

## Decision
Only a gesture that ends normally (`.ended`) goes to the classifier for a save, dismiss or nothing decision. A cancelled gesture is discarded and the panel snaps back. Momentum events and mouse wheels never move or commit.

## Consequences
Committing on cancel or momentum makes panels save or dismiss by accident.
