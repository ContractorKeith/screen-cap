# NNNN. Frozen stills versus live magnifier sampling

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Capture/Overlay/MagnifierSource.swift` (`MagnifierSource`, `OverlaySources`), `App/Capture/CaptureCoordinator+Flows.swift` (`areaImage`, selection setup)

## Context
Grabbing every display up front is costly and wrong for modes that capture later (#62, #90).

## Decision
Frozen stills are taken only when they are shown and used. Live mode and the self-timer (which captures live after the countdown) never freeze; their magnifier samples a small region under the pointer, throttled, with no full-display grab. Frozen mode cuts the stills taken at shortcut time (composited across displays); live mode re-captures after the overlay hides.

## Consequences
Freezing in the self-timer would capture a stale screen.
