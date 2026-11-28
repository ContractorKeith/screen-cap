# NNNN. With Quick Access off, the coordinator saves itself

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Capture/CaptureCoordinator.swift` (`showsQuickAccess`, `deliver`)

## Context
If Quick Access is disabled, `.overlay` has nowhere to go (#75).

## Decision
`deliver` turns `.overlay` into `.save` in the coordinator, so a failure gets the failure HUD and a failed outcome.

## Consequences
Routing to the sink would lose the HUD and the exit status.
