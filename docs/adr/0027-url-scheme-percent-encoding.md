# 0027. URL query values are percent-encoded beyond URLComponents' defaults

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Automation/URLSchemeBuilder.swift` (`url(for:)`, `valueAllowed`, `encode`)

## Context
`URLComponents` keeps `&`, `=` and `+` literal in query values, which would split or alter a value (paths with those characters). `#` and `%` are already encoded.

## Decision
`valueAllowed` is `urlQueryAllowed` minus `&=+#%`, so every value parses back unchanged. With a fixed scheme, a known host and fully encoded query items the URL always forms, so `url(for:)` ends in `preconditionFailure` rather than returning an optional.

## Consequences
Dropping an encoded character breaks the builder/parser round trip for file paths containing it; the round-trip tests guard it.
