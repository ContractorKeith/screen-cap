# 0061. A Quick Access swipe commits only when the fingers end it normally past the threshold

- Status: Accepted
- Date: 2026-11-28
- Code: `App/QuickAccess/QuickAccessGestures.swift` (`SwipeGesture`), `Tests/ScreenCapTests/QuickAccessWindowBackgroundTests.swift`

## Context
Trackpad scroll events include cancelled gestures, momentum after the fingers lift, and plain mouse wheels (#88).

AppKit reports scroll phases Began, Changed and Cancelled as raw values 1, 4 and 16. A cancelled swipe was committing (#88).

## Decision
Only a gesture that ends normally (`.ended`) goes to the classifier for a save, dismiss or nothing decision. A cancelled gesture is discarded and the panel snaps back. Momentum events and mouse wheels never move or commit.

Only a swipe that ends normally (`.ended`) past the threshold commits. A cancelled swipe never commits, in either direction. Momentum after the fingers lift never moves or commits, even if it would carry the total past the threshold: the decision is the finger travel at `.ended`.

## Consequences
Committing on cancel or momentum makes panels save or dismiss by accident. Treating momentum or cancelled phases as input reproduces the #88 harness (Began, Changed +100, Cancelled).
