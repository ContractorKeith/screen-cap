# NNNN. The document model stays Sendable and free of AppKit

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Document/RGBAColor.swift` (`RGBAColor`)

## Context
The model and renderer live in the `ScreenCapKit` package so they can be unit-tested headless and used from any actor.

## Decision
`RGBAColor` is a plain value type, an sRGB color with straight (non-premultiplied) alpha and 0...1 components. It does not wrap `NSColor` or `Color`, which keeps the whole model `Sendable` and free of AppKit. Conversion to `CGColor` lives in `Render/RenderSupport.swift`.

## Consequences
Putting AppKit types in the model breaks the headless tests and Swift 6 `Sendable` checking.
