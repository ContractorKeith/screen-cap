# NNNN. Redactions are baked on save and opaque shapes are warned about (#74, #99)

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Editor/EditorDocumentModel+Redaction.swift`, `App/Editor/EditorDocumentModel.swift` (`renderLayers`, `renderedImage`, `saveProject`), `App/Editor/EditorWindowController+Files.swift` (`warnAboutOpaqueShapes`, `confirmRedactionBake`), `App/Editor/InspectorView.swift` (`RedactionToggle`)

## Context
Opaque shapes can hide text on screen, but a `.screencap` project keeps the pixels beneath them. Blur, pixelate and "Use as redaction" shapes must not leak the original pixels (#74). A near-opaque bar over text must look solid in the canvas, exports and the preview, as it is baked on save (#99).

## Decision
- "Use as redaction" is automatic until toggled: on for an opaque shape over text Vision found in the image. `detectedTextLines()` resolves it; await it before saving.
- Rendering resolves automatic flags first, so the canvas, exports and preview match what is saved.
- `saveProject` bakes redactions and everything beneath them into `base.png` via `ProjectFile`; other objects stay editable.
- Saving warns about opaque shapes that hide something but are not redactions, and offers to make them redactions or keep them as plain shapes.
- A one-time confirmation tells the user that saving flattens redactions so they cannot be edited later; the answer is stored under `redactionBakeConfirmedKey`.

## Consequences
Skipping the bake leaks hidden pixels in saved projects. Guarded by the redaction and project save tests.
