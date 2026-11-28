# NNNN. Opaque shapes act as redactions, and saving bakes them into base.png

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Document/AnnotationRedaction.swift` (`solidCover`, `Document.resolvingRedactions(textLines:)`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Document/Annotation.swift` (`Annotation.redaction`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Document/ProjectFile.swift` (`ProjectFile.bakingRedactions`, `containsRedactions`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Render/Renderer.swift` (`Renderer` draw loop)

## Context
Issue #74 made opaque rectangles, ellipses, highlights and the two background text presets usable as redaction bars (the inspector offers "Use as redaction" for them). Issue #99 found that near-opaque bars are not safe: at 90% opacity or more, a curves or levels stretch brings the covered text back. Highlights multiply onto what is below, so only a dark highlight hides anything.

A project package is a file people share. If it keeps the original pixels or a hidden object's data, the redaction did nothing.

## Decision
- `Annotation.redaction` is tri-state: `true` bakes the object into `base.png` on save, `false` keeps it editable, `nil` lets the editor decide.
- The automatic resolution turns the flag on for an opaque cover that sits over detected text: a shape that hides most of some text line, or whose area is mostly over text lines (a bar drawn over one word of a long line counts). Near-opaque (90% or more) counts as opaque.
- A shape used as a redaction renders fully opaque, with highlights painted as a solid fill instead of multiplied (`solidCover`), in the renderer and in the export, so nothing beneath survives a curves or levels adjustment.
- Opaque shapes left on automatic that do not resolve to a redaction still hide pixels in the render, but the project file would hold them; saving resolves every automatic flag that resolves to on and sets it to `true`.
- `ProjectFile.write` bakes by default (`bakeRedactions: true`; only tests turn it off): every blur, pixelate and object marked `redaction == true` is flattened into `base.png`, together with any object drawn beneath one and overlapping it (directly or through another baked object). Objects above the redactions stay editable. Layers no longer referenced are dropped. Automatic flags (`redaction == nil`) are not baked by `containsRedactions`; resolve them first.

## Consequences
Baked objects cannot be moved or removed after the project is reopened, and the parts of them outside the base image (over background padding) are clipped. The editor confirms this once before the first such save. Do not "simplify" the opaque rendering or skip the resolve step before saving: the package would again hold the hidden pixels. See `docs/PLAN.md` §5.6 and `docs/file-format.md`.
