# 0091. The scrolling preview is a bounded downscale sampled from the canvas, not a copy of it

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Scrolling/Stitcher.swift` (`preview(fitting:)`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Scrolling/GrowingCanvas.swift` (`makePreview`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Scrolling/StitchPreview.swift`, `App/Scrolling/ScrollingCaptureController.swift` (`refreshPreview`), `Packages/ScreenCapKit/Tests/ScreenCapKitTests/Scrolling/StitcherPreviewTests.swift`

## Context
The preview panel redrew `Stitcher.currentImage()` after every frame. That copies the whole canvas, so each refresh cost grew with the capture and the controller had to space refreshes by `200 + length/40` ms (#175). The panel only shows a few hundred pixels.

## Decision
`Stitcher.preview(fitting:)` samples the canvas straight into an image no larger than the panel's pixel box (a 3 by 3 tap average per output pixel), and reports the true captured pixel size separately for the readout. Its cost depends on the box, not the capture length, so the controller refreshes after every accepted frame with no length-based spacing. `currentImage()` and `finish()` still compose the full-resolution image. A capture that fits the box is previewed pixel for pixel.

## Consequences
A very long capture is previewed with sampled, slightly aliased detail; only the final image is exact. A larger preview panel must pass its real pixel box, or the preview is blurrier than it needs to be.
