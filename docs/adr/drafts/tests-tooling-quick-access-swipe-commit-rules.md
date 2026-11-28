# NNNN. A Quick Access swipe commits only when the fingers end it past the threshold

- Status: Accepted
- Date: 2026-11-28
- Code: `App` Quick Access swipe handling, tests in `Tests/ScreenCapTests/QuickAccessWindowBackgroundTests.swift`

## Context
AppKit reports scroll phases Began, Changed and Cancelled as raw values 1, 4 and 16. A cancelled swipe was committing (#88).

## Decision
Only a swipe that ends normally (`.ended`) past the threshold commits. A cancelled swipe never commits, in either direction. Momentum after the fingers lift never moves or commits, even if it would carry the total past the threshold: the decision is the finger travel at `.ended`.

## Consequences
Treating momentum or cancelled phases as input reproduces the #88 harness (Began, Changed +100, Cancelled).
