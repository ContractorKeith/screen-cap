# 0011. SDK image and ScreenCaptureKit objects cross tasks through @unchecked Sendable wrappers

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Capture/CapturedImage.swift` (`CapturedImage`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Capture/ScreenCaptureKitBackend.swift` (`Unchecked`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Capture/ScreenCaptureBackend.swift` (`StillImage`)

## Context
Swift 6 strict concurrency is on. `CGImage` is immutable and thread-safe but not annotated `Sendable` in every SDK. ScreenCaptureKit objects are immutable snapshots but not marked `Sendable` either.

## Decision
`CapturedImage` is `@unchecked Sendable`, and `ScreenCaptureKitBackend` carries `SCShareableContent` across tasks in the `Unchecked<Value>` wrapper, and the backend seam returns stills as `StillImage` (an `@unchecked Sendable` `CGImage` holder). Both rely on the objects being immutable snapshots.

## Consequences
Mutating either after capture, or storing a mutable type in them, is a data race the compiler will not catch. Revisit when the SDKs annotate these types `Sendable`.

The app target's other wrappers are gone (#171): `CGImage` is `Sendable` from the macOS 14 SDK, so `EditorSnapshot` and the OCR request are plain `Sendable`, and `QuickAccessController.observe` copies the userInfo values into a `Sendable` request.

`ScreenPixelSampler` keeps a private `UncheckedSendable<SCShareableContent>` and builds and consumes the `SCContentFilter` in one nonisolated context. ScreenCaptureKit objects are not `Sendable` in any SDK (the macOS 15 and 26.5 headers mark only `SCScreenshotManager` in 26.5). Doing the work inside the actor compiles on Swift 6.3 but fails on CI's `macos-15` toolchain:
- `MagnifierSource.swift: error: non-sendable result type 'SCShareableContent' cannot be sent from nonisolated context in call to class method 'excludingDesktopWindows(_:onScreenWindowsOnly:)'` (fixed with a `sending` helper)
- `MagnifierSource.swift:80: error: sending 'filter' risks causing data races` at `SCScreenshotManager.captureImage(contentFilter:configuration:)` (no fix without an unchecked wrapper or a single-task sampler loop)

Revisit when the CI toolchain's SDK marks `SCShareableContent`, `SCDisplay`, `SCRunningApplication` and `SCContentFilter` `Sendable`.
