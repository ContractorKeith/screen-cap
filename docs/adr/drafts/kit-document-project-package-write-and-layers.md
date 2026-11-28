# NNNN. Project packages are written atomically and layer names are one safe path component

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Document/ProjectFile.swift` (`ProjectFile.write`, `isValidLayerName`, `ProjectContents.layers`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Document/Document.swift` (`BackgroundFill.customImage`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Document/Annotation.swift` (`Kind.imageLayer`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Render/Renderer.swift` (`BackgroundPainter.draw`)

## Context
A `.screencap` package is a directory the user may be overwriting, so a crash mid-write must not destroy the existing file. Layer images are stored as `layers/<layerName>.png`, so a layer name is also a file name.

## Decision
- `ProjectFile.write` builds the whole package in a temporary item-replacement directory on the same volume, then replaces (or becomes) `url`. A failed write leaves `url` untouched.
- `bakeRedactions` is on by default so the package never holds the pixels a redaction hides; only tests turn it off (see the redaction ADR).
- A layer name must be one safe path component: not empty, no leading `.`, no `/` or `:`. `write` throws `invalidLayerName`, and a layer the document references without an image throws `missingLayer`.
- `ProjectContents.layers` is keyed by layer name, the file name without `.png`. A custom background image is a layer too, and callers also pass bundled backgrounds in `layers` (they live in the app, not in the package), so the renderer finds every fill image in one map.
- `preview` is the flattened Quick Look render; without one, a base image downscaled to `previewMaxPixels` is used.

## Consequences
Writing straight into `url`, or accepting names with path characters, risks a half-written package or a write outside `layers/`.
