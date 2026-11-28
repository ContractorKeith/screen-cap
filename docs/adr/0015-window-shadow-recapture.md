# 0015. Window captures with a shadow are captured twice and trimmed symmetric

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Capture/WindowShadow.swift` (`WindowShadow`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Capture/CaptureService.swift` (`CaptureService`, window capture path), `Packages/ScreenCapKit/Sources/ScreenCapKit/Capture/ScreenCaptureKitBackend.swift` (`windowImage`)

## Context
ScreenCaptureKit reports a window's frame without its shadow, and scales window plus shadow to fit whatever output size is configured, so the window body is resampled (#100).

## Decision
- Capture once, measure the opaque window body, then capture again at the enlarged size so the body stays one pixel per pixel, then trim so the shadow margins are symmetric and the window sits centered (#100).
- `opaqueBounds` does a full scan of every fully opaque pixel, not a line through the center: translucent sidebars and toolbars on that line would shrink the body and inflate the re-capture canvas.
- `fullSize` rounds sizes up to even values, because ScreenCaptureKit can leave the last row of an odd-height image unfilled.

## Consequences
A single capture at the frame size blurs the window; a centre-line measurement over-sizes the canvas; odd sizes leave a blank last row. `WindowShadowTests` cover the measuring and trimming.
