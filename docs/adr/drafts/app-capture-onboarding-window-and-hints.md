# NNNN. Onboarding window placement, first capture and unnotarized hint

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Onboarding/PermissionOnboarding.swift` (`WelcomePolicy.blockedAppHint`, `PermissionOnboardingController`, `startFirstCapture`)

## Context
Unnotarized builds are blocked once per download, and macOS 15 removed right-click → Open (#128). A window shown before sizing opened off-centre or off-screen (#115). Capturing while the welcome window is open freezes it into the selection overlay.

## Decision
The blocked-app hint tells users how to approve the app in System Settings instead of right-click → Open. The window is sized to its content before centering (`WindowPlacement.placeNew`). `startFirstCapture` closes the window before running the area capture.

## Consequences
Reordering sizing and placement brings back the off-screen window. Capturing before closing puts the window in the shot.
