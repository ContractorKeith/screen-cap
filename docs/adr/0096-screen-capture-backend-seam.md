# 0096. CaptureService reaches ScreenCaptureKit through a backend protocol

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Capture/ScreenCaptureBackend.swift` (`ScreenCaptureBackend`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Capture/ScreenCaptureKitBackend.swift` (`ScreenCaptureKitBackend`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Capture/CaptureService.swift` (`CaptureService`), `Packages/ScreenCapKit/Tests/ScreenCapKitTests/Capture/CaptureServiceTests.swift`

## Context
`CaptureService` called `SCShareableContent` and `SCScreenshotManager` directly, which need the real screen and Screen Recording permission, so display, area and window flows (including the shadow recapture of 0015) were untested (#179). ScreenCaptureKit types are not `Sendable` on the macOS 15 SDK that CI uses (0011).

## Decision
- `ScreenCaptureBackend` is an internal protocol over four primitives: list content, capture a display, measure a window, capture a window. Its values (`ScreenContent`, `DisplayShot`, `WindowShot`, `WindowMetrics`) are plain `Sendable` structs; SDK objects never cross it. `ScreenContent.handle` carries the real `SCShareableContent` back to the backend that produced it so one capture does not fetch content twice.
- `ScreenCaptureKitBackend` is the only code that touches ScreenCaptureKit and the window server's z-order. `CaptureService` keeps the geometry, area compositing and shadow logic, and the public initializer still builds the real backend.
- Tests use `@testable` to inject a stub backend through the internal initializer, so they need no permission and no screen.

## Consequences
A new ScreenCaptureKit call goes into `ScreenCaptureKitBackend` and the protocol, not into `CaptureService`. The real backend itself is still untested headless; keep it thin.
