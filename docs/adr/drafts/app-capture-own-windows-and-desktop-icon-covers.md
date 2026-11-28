# NNNN. Our own windows are excluded from captures, except the desktop-icon covers

- Status: Accepted
- Date: 2026-11-28
- Code: `App/AppDelegate.swift` (`AppDelegate`, `CaptureService(includedOwnWindows:)`), `App/DesktopIcons/DesktopIconsController.swift` (`coverWindowIDs`), `App/Capture/SelfTimer.swift` (`CountdownBadgeView`), `App/Capture/Overlay/MagnifierSource.swift` (`ScreenPixelSampler`)

## Context
Capture runs through ScreenCaptureKit with this app's windows excluded so the selection overlay, countdown badge and live magnifier sampler never appear in a screenshot. The desktop-icon covers (see the desktop-icons ADR) are also our windows but stand in for the desktop and must be in the picture.

## Decision
Capture filters exclude our own windows, with `includedOwnWindows` handing back `desktopIcons.coverWindowIDs` so the covers stay in. The countdown badge relies on the exclusion and has no other protection. `ScreenPixelSampler` excludes this app's windows (the overlay itself) and fetches shareable content once per session.

## Consequences
Dropping `includedOwnWindows` makes "hide desktop icons while capturing" capture the real icons. Dropping the exclusion puts the overlay, badge and magnifier in screenshots.
