# 0072. A scrolling-capture request that cannot run is dropped, not queued

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Scrolling/ScrollingCaptureController.swift` (the `start` region entry point and URL region observer)

## Context
A pre-chosen region from `--region` or the URL scheme sets `startsImmediately` and `autoScrollOverride` for the next capture.

## Decision
When there is no permission or another capture is running, the request and its overrides are dropped instead of left pending. Otherwise they would leak into the next interactive scrolling capture.

## Consequences
Keeping the pending request makes the next hotkey capture start on an old region.
