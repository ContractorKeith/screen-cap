# NNNN. VoiceOver reads human names, never SF Symbol names

- Status: Accepted
- Date: 2026-11-28
- Code: `App/A11y.swift`, `Tests/ScreenCapTests/AccessibilityLabelTests.swift`

## Context
Icon-only controls without a label fall back to the SF Symbol name (`arrow.up.right`, `pencil.tip`), which VoiceOver reads aloud (#117). The Resize sheet fields, retention popup (#132) and Quick Access unsaved-delete alert (#147) each lacked a label.

## Decision
Labels come from `App/A11y.swift`. A test rejects any label that looks like a lowercase dotted symbol identifier.

## Consequences
Passing a symbol name to `.accessibilityLabel` fails `AccessibilityLabelTests`.
