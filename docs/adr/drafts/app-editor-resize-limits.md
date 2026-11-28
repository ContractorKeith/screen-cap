# NNNN. Resize dialog limits (#110)

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Editor/ResizeLimits.swift` (`ResizeLimits`)

## Context
A typo such as an extra zero could start an allocation the Mac cannot satisfy (#110).

## Decision
The dialog refuses sizes over 16 384 px per side or 64 MP total, about 256 MB per RGBA bitmap.

## Consequences
Raising the limits risks out-of-memory crashes. Guarded by `ResizeLimits` tests.
