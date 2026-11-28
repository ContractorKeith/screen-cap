# 0052. Blur and pixelate are destructive, with secure modes that resist recovery

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Effects/Redaction.swift` (`Redaction`, `secureBlockSize`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Effects/EffectsTypes.swift` (`EffectsRandom`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Render/EffectsRedactionRenderer.swift` (`EffectsRedactionRenderer`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Document/Annotation.swift` (`Annotation.BlurMode`), `Packages/ScreenCapKit/Tests/ScreenCapKitTests/Render/RedactionOCRMatrixTests.swift`

## Context
PLAN §5.6: a blur drawn over intact pixels, or a plain Gaussian, can be undone or read by OCR. Large text and 2x exports weaken fixed small blocks.

## Decision
- Pixelate and blur replace pixels in a new image; they never filter intact pixels.
- `BlurMode.smooth` is a plain Gaussian blur and cosmetic only: OCR can read text through it (the inspector labels it "not for secrets").
- `BlurMode.secure` is the default: it pixelates first, then blurs, so the original cannot be recovered. It runs two passes of randomized pixelate on offset grids. Each pass jitters the grid phase, each block's sampling window and each block's color (up to `colorJitter`, 32 per channel) from a seed, so the output carries no exact average of the source and averaging or deconvolution cannot recover text. The final Gaussian blur only softens block edges so it reads as a blur; the blocks already hold no glyph detail, and the blur samples only pixels inside the rect.
- Secure blocks are at least `secureBlockFraction` (0.4) of the rect's shorter side and at least `minimumSecureBlock` (8) output pixels. A user draws the rect around the text, so text height is bounded by it, and blocks this big leave about two per glyph.
- The noise comes from `EffectsRandom` (SplitMix64), a seedable PRNG, so output is reproducible for a given seed. `EffectsRedactionRenderer` keeps one seed per renderer, so every redraw gives identical output and the editor canvas does not shimmer while you work. Blur radius and block size are document pixels and are multiplied by the render scale so 1x and 2x look the same.
- Secure block size: a floor for small rects, a share of the shorter side for big ones, the requested size when larger. A 2x export doubles the rect, so the block doubles too: bigger exports are not weaker.
- The OCR matrix covers every inspector setting at text from 12 to 72 px, exported at 1x and 2x through the real `Renderer` and `Exporter`, and asserts Vision reads nothing back.

## Consequences
Lowering the block fraction or dropping a pass reintroduces text recovery at large sizes. PLAN §5.6 describes a test matrix (text 12-72 px, lowest slider values, 1x and 2x PNG export) that asserts Vision reads nothing back.
