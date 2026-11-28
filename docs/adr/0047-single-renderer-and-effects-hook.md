# 0047. One Renderer draws the canvas and the export, with a pixel-effects hook

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Render/Renderer.swift` (`Renderer`, `draw`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Render/RenderSupport.swift` (`RedactionRenderer`, `NoOpRedactionRenderer`)

## Context
PLAN §4: what you see in the editor must be what gets saved. Blur, pixelate and spotlight need pixels they can read back, which vector drawing cannot provide.

## Decision
- The editor canvas and the exporter both draw through `Renderer`. Model geometry is image pixels, top-left origin; the renderer sets up the flip and scale itself, so callers hand it an unflipped context. `draw` into a caller-provided context expects base space of `pixelSize(for:options:)` pixels with the usual bottom-left origin (any bitmap or PDF context) and restores graphics state.
- Redaction effects only apply in bitmap contexts, since they must read pixels back.
- `RedactionRenderer.apply` receives a snapshot of everything drawn so far, with the annotation's geometry already mapped to that snapshot's pixels (top-left origin, render scale and background offset applied). Lengths that are not points (blur radius, block size) are not scaled; the hook multiplies by `scale` if it wants to. Returning nil leaves the canvas untouched. `Renderer` draws the result back 1:1.
- `NoOpRedactionRenderer` leaves effects undrawn so tests can isolate vector drawing; the default is `EffectsRedactionRenderer`.

## Consequences
A second drawing path for export would drift from the canvas. Applying effects in a PDF context would draw nothing.
