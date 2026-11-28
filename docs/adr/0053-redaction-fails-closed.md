# 0053. A failed redaction effect blacks out the rect

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Render/EffectsRedactionRenderer.swift` (`EffectsRedactionRenderer.redact`)

## Context
If a blur or pixelate throws (bitmap allocation, Core Image), skipping it would export the secret readable.

## Decision
`redact(_:in:_:)` runs the effect; if it fails, it fills the rect with solid black instead of leaving the canvas untouched. If even that fails it returns nil.

## Consequences
Changing the fallback to "leave the canvas as is" silently leaks redacted content on error.
