# NNNN. Model space is top-left and y-down; Core Graphics and Core Image are y-up

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Document/Document.swift` (`BackgroundFill.linearGradient`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Effects/BackgroundCompositor.swift` (`BackgroundCompositor`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Render/Renderer.swift` (`BackgroundPainter.drawGradient`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Render/AnnotationPainter.swift` (`setShadow`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Render/TextPainter.swift`, `Packages/ScreenCapKit/Sources/ScreenCapKit/Effects/Redaction.swift` (`gaussianBlur`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Effects/EffectsTypes.swift` (`EffectsBitmap`)

## Context
The document model uses image pixels with a top-left origin and y pointing down. Core Graphics contexts, CoreText and Core Image are bottom-left, y up. Mixing the two silently flips shadows, gradients and text.

## Decision
- Gradient angle is in degrees, 0 = left to right and 90 = bottom to top, in the model (y down, so the renderer negates the y component) and in the compositor (y-up space). `WallpaperOptions.gradientAngle` passes through unchanged with the same meaning.
- Shadow offsets in the model are y-down; Core Graphics shadows are set in the context's base space, which is unflipped and unscaled, so the painter flips y and multiplies by the render scale.
- CoreText draws y-up: text drawing flips the context with `scaleBy(x: 1, y: -1)`.
- Core Image is bottom-left origin: the blur region flips y against the image height.
- `EffectsBitmap` row 0 is the top row of the image, so `(x, y)` uses top-left pixel coordinates; `cgRect` and `cgPath` convert to Core Graphics space.

## Consequences
A change in one place without the others flips output only on screen, where unit tests may not notice.
