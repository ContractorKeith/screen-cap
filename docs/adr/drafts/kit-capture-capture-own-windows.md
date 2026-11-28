# NNNN. Captures exclude the app's own windows except the desktop-icon covers, with no persistent streams

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Capture/CaptureService.swift` (`CaptureService`, `includedOwnWindows`)

## Context
Overlays, Quick Access and pins are the app's own windows and must never appear in a screenshot. The
desktop-icon covers (hide-desktop-icons) are also our windows but must show up in captures.

## Decision
- `CaptureService` uses `SCScreenshotManager` one-shot captures and never keeps a stream open.
- Our app's windows are always excluded, except the IDs that `includedOwnWindows` returns.

## Consequences
Removing the exclusion puts overlays in screenshots; removing the exception hides the desktop-icon covers
and captures show the icons the user chose to hide.
