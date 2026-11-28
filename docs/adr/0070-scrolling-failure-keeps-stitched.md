# 0070. A failed frame capture does not discard what was already stitched

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Scrolling/ScrollingFrameCollector.swift` (`ScrollingFrameCollector`, `ScrollingCaptureEnd`)

## Context
Permission can be revoked or a display can disappear mid-capture (#76).

## Decision
The collector records the first capture error and takes no more frames. The controller still delivers the stitched image and reports the problem, so a late failure does not lose the work.

## Consequences
Throwing on the first error discards a long capture.
