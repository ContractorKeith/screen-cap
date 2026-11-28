# NNNN. Scrolling stitch never guesses: unplaceable frames get a seam, and the end needs proof

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit` `Stitcher`, `AutoScroller` stop rule, `ScrollingFrameLoop`; guarded by `Scrolling/StitcherTests.swift`, `Scrolling/RepetitiveScrollTests.swift`, `Scrolling/AutoScrollStitchTests.swift`, `Scrolling/PeriodTenStitchTests.swift`, `Scrolling/AutoScrollerTests.swift`, `Tests/ScreenCapTests/ScrollingFrameLoopTests.swift`

## Context
Live Terminal output is repetitive (`$ make test` rows, period-25 and period-10 output, table rows). Offsets cannot be decided from pixels alone, and live captures differ from synthetic ones in ways that broke earlier versions (#44, #45, #70, #71, #98, #112, #126).

## Decision
- Seams, not guesses. Frames that cannot be placed (steps larger than the moving band; a jump the measured step does not explain; periodic content with no unique row in the overlap) are kept after a seam, following from where the image ends. Rows may be missing at a seam but none repeat, and a stitched stretch between seams is an exact slice of the page. A seam gap frame must not define fixed header/footer edges.
- Periodic content is resolved only by the auto-scroll distance actually posted; manual scrolling is ambiguous and held. A posted distance that matches no candidate exactly is no evidence. Posted distance carries over frames the stitcher does not place, as in `ScrollingFrameLoop`.
- Live frames carry screen-fixed dither (low 1-2 bits per channel, a 64x64 tile), so moved content never matches byte for byte; comparison ignores the low bits. Terminal's overlay scroll-bar knob sits inside the region's right edge, fixed on screen and creeping each step; the knob strip is excluded from matching (#126). Live Terminal moves the page 1.5x-2x the posted distance, not always a constant multiple.
- The end of an auto-scroll is decided only by changed-or-not frames, not by the stitcher's guess on repeating rows (#98): the first frame is taken before anything moves; after each step the loop waits for the page to settle with extra grabs, not extra scrolls (#126); a late redraw is not the end; a blinking cursor still ends the run; the end is confirmed by a probe that scrolls back one step and returns to the same pixels; blank scrollback at the start is not the end.

## Consequences
Replacing a seam with a guessed offset reproduces the earlier failures: 4710 px with 1264 wrong rows (#70), repeated blocks and dropped lines (#112, #126), runs ending a screen early (#98).
