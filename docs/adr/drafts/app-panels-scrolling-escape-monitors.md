# NNNN. Esc stops a scrolling capture through a global and a local key monitor

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Scrolling/ScrollingCaptureController.swift` (`installEscapeMonitors`)

## Context
Scrolling capture keeps focus on the scrolled app, so Esc goes to that app, not to ScreenCap. A global key monitor sees keys sent to other apps only once Accessibility is granted.

## Decision
Two monitors: a global one for keys sent to the scrolled app (works once Accessibility is granted) and a local one for ScreenCap's own panels. Esc stops the capture and keeps what was stitched.

## Consequences
Removing either monitor makes Esc unreliable depending on focus and permission.
