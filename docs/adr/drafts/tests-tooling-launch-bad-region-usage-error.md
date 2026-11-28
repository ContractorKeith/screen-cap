# NNNN. A bad --region with --quit is a usage error, never the interactive overlay

- Status: Accepted
- Date: 2026-11-28
- Code: `App` `LaunchArguments` and `runLaunchCapture`, tests in `Tests/ScreenCapTests/CaptureLogicTests.swift`

## Context
Headless CI smoke runs use `--quit`. Falling into the interactive overlay would hang them (#119).

## Decision
With `--quit`, a malformed region (`nan`, `inf`, `1e3`, `0x10`, ...) exits 3. Without `--quit` a bad region only warns and the capture runs interactively. Tests assert on `start`, the decision `runLaunchCapture` switches on (#135).

## Consequences
See `ci-bundle-before-tests`: the CI smoke test relies on this exit code.
