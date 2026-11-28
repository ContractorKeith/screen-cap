# NNNN. Redactions are baked into base.png and must defeat OCR and levels recovery

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit` `ProjectFile`, `RedactionCoverage`, `Redaction.secureBlockSize`, `Renderer`; tests in `Document/ProjectFileTests.swift`, `Document/NearOpaqueRedactionTests.swift`, `Document/OpaqueRedactionTests.swift`, `Render/RedactionOCRMatrixTests.swift`, `Tests/ScreenCapTests/RedactionSaveTests.swift`, `Tests/ScreenCapTests/EditorPrivacyTests.swift`

## Context
PLAN section 5.6: no token of 3+ characters that Vision recognizes in an exported image may match, or be contained in, an original word. A saved project that keeps the original pixels, or a bar that is nearly but not fully opaque, leaks data.

## Decision
- Saving a project with blur or pixelate bakes them into base.png after a one-time confirmation (#40). Annotations beneath and overlapping a redaction bake too (text can hold data); annotations above stay editable. The open editor keeps its redaction editable until closed.
- Opaque shapes used as redaction bars bake like blur and pixelate (#74). Bars that look black but are not fully opaque count as redactions and bake solid, so a levels stretch (0-20 to 0-255) on the saved base.png recovers nothing (#99). An off-text opaque shape does not set the automatic flag, so the save warning lists it.
- Secure blur block size: a floor for small rects, a share of the shorter side for big ones, the requested size when larger. A 2x export doubles the rect, so the block doubles too: bigger exports are not weaker.
- The OCR matrix covers every inspector setting at text from 12 to 72 px, exported at 1x and 2x through the real Renderer and Exporter.

## Consequences
Skipping the bake, or exporting redactions as editable layers, leaks the original pixels in the saved file.
