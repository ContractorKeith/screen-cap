# NNNN. URL scheme parsing: names are case-insensitive, region numbers are plain decimals

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit` URL scheme parser (`Automation`), tests in `Automation/URLSchemeParserTests.swift`

## Context
Swift's `Double(String)` accepts hex, signs, `_`, exponents and spaces, which would let `x=0x10` or `1e2` through as a region (#102).

## Decision
The scheme, command names and parameter keys are case-insensitive; values are not. Region values accept plain decimals only. A region under one point is a size error at parse time, not "off screen" later.

## Consequences
Replacing the plain-decimal check with `Double(_:)` silently accepts inputs the URL contract rejects.
