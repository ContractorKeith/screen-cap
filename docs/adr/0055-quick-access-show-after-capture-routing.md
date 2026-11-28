# 0055. With Quick Access off, the coordinator turns the overlay action into a save, not the controller

- Status: Accepted
- Date: 2026-11-28
- Code: `App/QuickAccess/QuickAccessController.swift` (`deliver`), `App/QuickAccess/QuickAccessNotifications.swift` (`QuickAccessPreferences.showAfterCapture`), `App/Capture/CaptureCoordinator.swift` (`showsQuickAccess`, `deliver`)

## Context
The Quick Access after-capture action can be switched off in settings (default on). With it off, `.overlay` has nowhere to go (#75). Saving surfaces its own failures in a HUD (#75, #105).

## Decision
The capture coordinator's `deliver` turns `.overlay` into `.save` when the preference (`showsQuickAccess`) is off, so a failure gets the failure HUD and a failed outcome. `QuickAccessController.deliver` therefore always shows the panel.

## Consequences
Routing to the sink would lose the HUD and the exit status. Adding a second off-switch check inside `QuickAccessController.deliver` hides save failures. Keep the decision in the coordinator.
