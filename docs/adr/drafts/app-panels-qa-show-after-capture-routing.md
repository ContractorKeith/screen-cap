# NNNN. "Show after capture" off is handled before Quick Access, not inside it

- Status: Accepted
- Date: 2026-11-28
- Code: `App/QuickAccess/QuickAccessController.swift` (`deliver`), `App/QuickAccess/QuickAccessNotifications.swift` (`QuickAccessPreferences.showAfterCapture`)

## Context
The Quick Access after-capture action can be switched off in settings (default on). Saving surfaces its own failures in a HUD (#75, #105).

## Decision
The capture coordinator turns `.overlay` into `.save` when the preference is off. `QuickAccessController.deliver` therefore always shows the panel.

## Consequences
Adding a second off-switch check inside `deliver` hides save failures. Keep the decision in the coordinator.
