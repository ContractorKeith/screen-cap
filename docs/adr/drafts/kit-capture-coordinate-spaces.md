# NNNN. Global geometry is AppKit points; image pixels and Vision results are converted at the edges

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Capture/DisplayGeometry.swift` (`DisplayInfo`, `pixelRect(forGlobalPoints:)`, `appKitRect(fromQuartz:)`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Capture/AreaCompositor.swift` (`image(of:geometry:stills:)`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Capture/ImageCropper.swift` (`crop`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Capture/WindowShadow.swift` (`trimmed`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Vision/VisionGeometry.swift` (`VisionGeometry`)

## Context
Four spaces meet in the capture layer: global AppKit points (origin bottom-left of the primary display,
y up), a display's captured image (origin top-left, y down, pixels), Quartz global space (top-left of the
primary display, y down; used by `SCWindow.frame`, `SCDisplay.frame` and `CGWindowListCopyWindowInfo`),
and Vision's normalized 0...1 boxes with a bottom-left origin.

## Decision
- Everything above the capture layer works in global AppKit points. A display image is converted with
  `DisplayGeometry.pixelRect(forGlobalPoints:)`, which flips y (AppKit y grows up from the display's
  bottom, image rows grow down from its top).
- Quartz rects convert with `appKitRect(fromQuartz:)`; the flip is its own inverse, so
  `quartzRect(fromAppKit:)` calls it.
- `CGContext` has a bottom-left origin like AppKit's global space, so `AreaCompositor` draws slices
  without a flip. `CGImage.cropping(to:)` treats y = 0 as the first (top) row of the image data, so
  `ImageCropper` passes top-left pixel rects straight through. In `WindowShadow.trimmed`, CG y is
  bottom-up, so image row `frame.minY` (top-down) lands on the canvas's top row.
- Every Vision result passes through `VisionGeometry`, which turns normalized bottom-left boxes into
  pixel rects with a top-left origin.

## Consequences
Skipping or doubling a flip mirrors selections vertically on one display and mispositions slices on
multi-display setups. `DisplayGeometryTests` cover mixed DPI, displays above/below/left of the primary
one and negative origins.
