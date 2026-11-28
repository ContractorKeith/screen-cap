# 0030. Launch arguments: --quit exit statuses, and a bad --region with --quit is a usage error, never the overlay

- Status: Accepted
- Date: 2026-11-28
- Code: `App/LaunchArguments.swift` (`LaunchArguments`, `parse`, `report`), `App/Capture/LaunchCapture.swift` (`runLaunchCapture`, `start`, `quit`), `App/Capture/CaptureCoordinator+Flows.swift` (`scroll`), `Tests/ScreenCapTests/CaptureLogicTests.swift`

## Context
CI smoke tests and scripts launch `ScreenCap --capture <kind> [--action ...] [--window <app>] [--region x,y,w,h] [--quit]`. `NSApp.terminate` always exits 0 (#119 covers bad `--region`).

Headless CI smoke runs use `--quit`. Falling into the interactive overlay would hang them (#119).

## Decision
`--window` skips the picker and captures that app's frontmost window (name or bundle ID). `--region` is read by `ScrollingLaunchOptions`; here it is only validated: with `--quit` a bad value is a usage error (exit 3, never the overlay); without `--quit` it warns and falls back to interactive selection. The bad value is held until every option is read because `--quit` may come later. Unknown options are ignored so system arguments like `-NSDocumentRevisionsDebugMode` pass; a value starting with `--` is never consumed, so `--capture --quit` still quits. With `--quit` the process exits once the capture is fully delivered (OCR and scrolling included, because they run inside the capture task): 0 delivered, 1 failed, 2 cancelled, 3 not started. It terminates normally so cleanup runs, then a `willTerminate` observer sets the real status after the delegate's cleanup.

With `--quit`, a malformed region (`nan`, `inf`, `1e3`, `0x10`, ...) exits 3. Without `--quit` a bad region only warns and the capture runs interactively. Tests assert on `start`, the decision `runLaunchCapture` switches on (#135).

## Consequences
Changing the statuses breaks CI smoke tests. Calling `exit` directly skips cleanup. See ADR 0008: the CI smoke test relies on this exit code.
