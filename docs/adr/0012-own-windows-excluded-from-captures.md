# 0012. Captures exclude the app's own windows except the desktop-icon covers, and never keep a stream open

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Capture/CaptureService.swift` (`CaptureService`, `includedOwnWindows`), `App/AppDelegate.swift` (`AppDelegate`, `CaptureService(includedOwnWindows:)`), `App/DesktopIcons/DesktopIconsController.swift` (`coverWindowIDs`), `App/Capture/SelfTimer.swift` (`CountdownBadgeView`), `App/Capture/Overlay/MagnifierSource.swift` (`ScreenPixelSampler`)

## Context
Overlays, Quick Access and pins are the app's own windows and must never appear in a screenshot. The selection overlay, countdown badge and live magnifier sampler are windows too, and capture runs through ScreenCaptureKit. The desktop-icon covers (see ADR 0013) are also our windows but stand in for the desktop and must be in the picture.

## Decision
- `CaptureService` uses `SCScreenshotManager` one-shot captures and never keeps a stream open.
- Capture filters always exclude our own windows, except the IDs that `includedOwnWindows` returns; `AppDelegate` passes `desktopIcons.coverWindowIDs` so the covers stay in.
- Live captures never wait for an overlay to disappear: an overlay, badge or selection window is excluded from the capture whether or not the window server has redrawn (#167). The one wait is for the desktop-icon covers to report themselves visible (ADR 0013).
- The countdown badge relies on the exclusion and has no other protection. `ScreenPixelSampler` excludes this app's windows (the overlay itself) and fetches shareable content once per session.

## Consequences
Removing the exclusion puts overlays, the badge and the magnifier in screenshots; removing the exception hides the desktop-icon covers, so "hide desktop icons while capturing" captures the real icons the user chose to hide.
