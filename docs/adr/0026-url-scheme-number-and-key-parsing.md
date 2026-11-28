# 0026. The URL scheme parser and --region accept plain decimals only, and are strict about keys, values and settings tabs

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Automation/URLSchemeParser.swift` (`URLSchemeParser`, `Params`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Automation/StrictNumber.swift` (`StrictNumber`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Automation/AutomationCommand.swift` (`SettingsTab`), `App/Scrolling/ScrollingSession.swift` (`ScrollingLaunchOptions.parseRect`), `Packages/ScreenCapKit/Tests/ScreenCapKitTests/Automation/URLSchemeParserTests.swift`

## Context
`screencap://` URLs are typed by hand and by scripts, and the hidden launch options (`--region`) share the same number rules (#102, #105). Swift's `Double(_:)` accepts input no one meant: signs, hex (`x=0x10`), exponents (`1e2`, `1e309`), `_`, `inf`/`nan` and whitespace, which become invalid or infinite rects.

## Decision
- The scheme, command names and parameter keys are case-insensitive; values are case-sensitive.
- `StrictNumber.decimal` accepts plain decimals only (`12`, `12.5`, `.5`); `signedDecimal` allows one leading `-` because global coordinates can be negative.
- `--region x,y,w,h` takes plain decimals only (x and y may be negative) with a positive size, matching the URL scheme's region parsing.
- Empty and repeated parameter values are rejected: always a mistake in a hand-written URL.
- `filepath` and a region are mutually exclusive for `capture-text`.
- A region needs all of x, y, width, height or none; `display` defaults to 1 and needs a region. Width and height under one point are rejected here, as a size error at parse time, rather than surfacing later as "off screen".
- `SettingsTab` raw values are both the URL spelling and the persisted last-used tab, so renaming one breaks stored settings. There is no `history` tab: retention lives under Advanced and the History window opens with `open-history`.

## Consequences
Loosening any of these (for example replacing the plain-decimal check with `Double(_:)`) makes ambiguous or malformed URLs silently do something the URL contract rejects. the URL scheme parser tests (`URLSchemeCommandTests`, `URLSchemeErrorTests`, `URLSchemeCaseTests`) and the round-trip tests cover the rules; user-facing grammar is in `docs/url-scheme.md`.
