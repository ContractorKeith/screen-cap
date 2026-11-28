# NNNN. Background tool presets and Auto Balance keep their images and invariants

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Editor/BackgroundPresetImages.swift` (`BackgroundPresetImages`), `App/Editor/EditorPreferences.swift` (`saveBackgroundPreset`), `App/Editor/EditorDocumentModel+Image.swift` (`applyPreset`), `App/Editor/EditorSnapshot.swift` (`BackgroundMath.balanced`)

## Context
Background presets can carry a custom image. Preferences are plain JSON in the settings store, and a preset can outlive the layer or user-visible name it was made from. Presets written by older builds can point at images that are now missing.

## Decision
- Preset bitmaps live outside preferences, keyed only by the preset UUID, never by a layer name or a user-chosen name.
- Saving a preset persists the image before the preset is published, so a failed write leaves no broken entry.
- Applying a preset loads its image before editing the document, so a legacy or missing image never leaves a dangling layer reference.
- Auto Balance fits per-edge insets to the model's uniform padding plus alignment (which place the image) and per-edge padding (which sizes the canvas). It is exact when only one axis is unbalanced (the usual window shadow), and every edge is at least `padding` so the renderer's padding-plus-alignment placement always fits inside the canvas.

## Consequences
Keying by name or publishing before persisting brings back broken presets and dangling layers. Changing `balanced` to a non-clamped fit lets the image fall outside the canvas. Guarded by the editor preset and background tests.
