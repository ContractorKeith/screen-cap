# 0095. Core Image blurs use the software renderer only when headless

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Effects/Redaction.swift` (`blurContextOptions`, `softwareRendererVariable`), `Makefile` (`test`, `test-slow`), `Packages/ScreenCapKit/Tests/ScreenCapKitTests/Effects/RedactionTests.swift`

## Context
The Core Image GPU path hangs on GitHub's headless macOS VMs (see also 0086). The blur is a small rect, so the CPU renderer is cheap, but the shipping app has a GPU and should not pay for a CI limitation.

## Decision
`Redaction.blurContextOptions` adds `.useSoftwareRenderer` only when the environment variable `SCREENCAP_SOFTWARE_RENDERER` is `1` or `CI` is set. `make test` and `make test-slow` export `SCREENCAP_SOFTWARE_RENDERER=1`, so local and CI test runs stay on the software renderer; GitHub Actions also sets `CI`. The app sets neither and uses the default renderer.

## Consequences
Running tests with bare `swift test` on a headless VM without `CI` set can hang in Core Image; use `make test`. Setting `CI` in a user's shell makes the app blur on the CPU, which is slower but correct.
