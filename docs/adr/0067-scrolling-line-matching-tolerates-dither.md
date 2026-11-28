# 0067. Line matching during auto-scroll tolerates screen dither and ignores the scroll bar

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Scrolling/ScrollPixels.swift` (`LineProfiles`, `PixelFrame.lineProfiles(along:trailingMargin:)`, `classify`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Scrolling/Stitcher.swift` (`scrollBarMargin`), `Packages/ScreenCapKit/Tests/ScreenCapKitTests/Scrolling/AutoScrollStitchTests.swift`

## Context
Live captures carry screen-fixed dither (low 1-2 bits per channel, a 64x64 tile), ±1 and fixed to the screen, not the content, so once content moves no line is byte-identical to where it came from and exact hashes only match by coincidence (#112). Terminal's overlay scroll-bar knob sits inside the region's right edge, fixed on screen while the content moves under it, and creeps a little each step, so with the bar included no line matches its moved copy (#126).

## Decision
- `LineProfiles` summarises each line as luminance sums over a few bins. Two lines are the same when every bin agrees within `tolerance` (dither moves a bin by at most two per sample; a different glyph moves it far more). Comparison ignores the low bits.
- `classify` gives lines that match within `tolerance` one class, transitively: a line matching several classes merges them. Picking only the closest class (the behaviour before #126) split lines noise cannot tell apart, such as the top and bottom rows of an `o`: a dithered copy joined one class in one frame and the other in the next, so about 4% of lines never matched at the true offset and offsets a few text lines off scored as well on repeating output. Roots are only final once every line is in, because a later line can merge two earlier classes; a line that is not an exact copy also represents its class (up to `maxRepresentatives`), since a dithered copy may be within tolerance of it but not of the first line of the class.
- The last `scrollBarMargin` pixels of each line (16 pt scaled) are left out of noise-tolerant matching: the knob strip is excluded from matching (#126).
- The profile loops use unsafe buffers: they run on every frame and debug builds (tests) check every index.

## Consequences
Matching exact hashes, picking only the nearest class, or including the scroll bar column breaks alignment on live captures while passing synthetic tests. The unsafe buffers are a deliberate performance trade-off; keep the indexing in range.
