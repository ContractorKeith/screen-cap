# 0049. Annotations composite through per-annotation transparency layers, except highlights

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Render/AnnotationPainter.swift` (`AnnotationPainter.draw`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Effects/BackgroundCompositor.swift` (`BackgroundCompositor`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Render/Renderer.swift` (`BackgroundPainter.draw`)

## Context
Core Graphics applies alpha and shadow to every primitive separately unless the drawing is grouped.

## Decision
- Each annotation is drawn inside one transparency layer so opacity and shadow apply to the shape as a whole (an arrow's shaft and head do not double up where they overlap).
- Highlights are the exception: they set the multiply blend mode and draw directly, because a transparency layer would composite normally and lose the multiply onto what is below.
- The background painter and compositor also wrap the clipped, rounded base image in a transparency layer so the shadow follows the clipped shape rather than the unclipped rectangle.

## Consequences
Removing the layer makes overlapping strokes darker and shadows ignore rounded corners; wrapping highlights in a layer makes them stop darkening the text beneath.
