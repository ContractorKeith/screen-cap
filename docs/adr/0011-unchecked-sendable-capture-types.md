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

Removing these wrappers is tracked in #171.
