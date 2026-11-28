# NNNN. Frame alignment resolves ties by evidence, holds frames it cannot place, and trusts the measured step

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Scrolling/FrameAligner.swift` (`FrameAligner`, `choose`, `visionOffset`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Scrolling/Stitcher.swift` (`Stitcher`, `appendJump`, `overlap`, `solidEdges`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Scrolling/StepGauge.swift` (`StepGauge`)

## Context
Repetitive content (Terminal output, tables) makes several scroll offsets match equally well. Vision's
translational estimate aliases to the wrong period on such content. Guessing silently drops or repeats
rows (#112, #126).

## Decision
- `FrameAligner` searches every offset by matching windows of 4 line hashes (single lines repeat too
  often in blank-ish text rows). When several offsets tie, only real evidence picks one, in this order:
  1. the offset the measured auto-scroll step predicts (first predicted offset lying in a tied cluster,
     #112) — unless another cluster scores better (#126: a jump of whole periods, where only marker rows
     like `-- step 30 --` vs `-- step 40 --` tell), in which case the frame is held; below
     `measuredConfidence` the step's offset only lines up as well as any whole number of text lines
     would, which is no evidence the page moved by the step;
  2. anchors: windows that occur exactly once in each frame and line up at one offset (Vision only
     arbitrates between clusters anchors already support);
  3. before any step is measured, the posted auto-scroll distance, if exactly one cluster lies within
     `stepTolerance` of it (`Prior.expectedStep`).
  Otherwise the result is `.ambiguous` and the caller marks a gap instead of guessing.
- Vision's offset sign is not relied on: hash confirmation decides. Once a step is measured on a page,
  Vision is not consulted at all.
- `StepGauge` learns content pixels moved per posted pixel from unambiguous frames (Terminal moves about
  1.5× what is posted) and uses the median so one mismeasured frame cannot take over.
- `Stitcher` holds a frame it cannot place (`.unrelated` or `.ambiguous`). If the next frame lines up
  with the last placed one, the held frame was a transient (animation, lazy load, in-between scroll
  position) and is dropped. Otherwise it is appended after a dashed seam marker and reported as
  `.gapDetected`. A held frame kept after a seam goes where the measured step puts it if it matches the
  last placed frame there, else where it overlaps that frame most, so rows may be missing at a seam but
  none are appended twice.
- Before edges are known, a pair uses the edges it shares, capped so repetitive content that happens to
  line up cannot hide the whole frame; `solidEdges` cuts them back to their last line with detail,
  since a real header or footer has some while blank space matching by chance has none.

## Consequences
Replacing the tie-break order or letting Vision decide on repeating rows reintroduces duplicated or
dropped rows (#112, #126). `FrameAlignerTests` and `StitcherTests` cover the repeating-row cases.
