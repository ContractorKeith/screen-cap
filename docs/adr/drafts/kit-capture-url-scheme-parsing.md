# NNNN. The URL scheme parser is strict about numbers, keys, values and settings tabs

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Automation/URLSchemeParser.swift` (`URLSchemeParser`, `Params`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Automation/StrictNumber.swift` (`StrictNumber`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Automation/AutomationCommand.swift` (`SettingsTab`)

## Context
`screencap://` URLs are typed by hand and by scripts, and the hidden launch options share the same
number rules (#102, #105). `Double(_:)` accepts input no one meant: signs, hex, exponents, `_`,
`inf`/`nan` and whitespace.

## Decision
- Command names and parameter keys are case-insensitive; values are case-sensitive.
- `StrictNumber.decimal` accepts plain decimals only (`12`, `12.5`, `.5`); `signedDecimal` allows one
  leading `-` because global coordinates can be negative.
- Empty and repeated parameter values are rejected: always a mistake in a hand-written URL.
- `filepath` and a region are mutually exclusive for `capture-text`.
- A region needs all of x, y, width, height or none; `display` defaults to 1 and needs a region. Width and
  height under one point are rejected here, rather than surfacing later as "off screen".
- `SettingsTab` raw values are both the URL spelling and the persisted last-used tab, so renaming one
  breaks stored settings. There is no `history` tab: retention lives under Advanced and the History window
  opens with `open-history`.

## Consequences
Loosening any of these makes ambiguous URLs silently do something. `URLSchemeParserTests` and the
round-trip tests cover the rules; user-facing grammar is in `docs/url-scheme.md`.
