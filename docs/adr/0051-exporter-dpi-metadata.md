# 0051. Exports carry DPI metadata of 72 x scale

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Render/Exporter.swift` (`Exporter`)

## Context
A 2x capture has twice the pixels of its point size. Without metadata it opens in other apps at double size.

## Decision
`scale` is the image's pixels per point. It sets the DPI metadata to 72 x scale, so a 2x export opens at its point size, and the PDF page size to pixels / scale points.

## Consequences
Dropping the metadata makes Retina exports look twice as large when opened or pasted elsewhere.
