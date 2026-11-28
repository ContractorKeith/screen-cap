# 0085. VoiceOver labels live in A11y, are never SF Symbol names, and are set explicitly where SwiftUI leaves a gap

- Status: Accepted
- Date: 2026-11-28
- Code: `App/A11y.swift` (`A11y`, `toolLabel`, `resizeWidth`, `spokenShortcut`, `historySearch`), `App/History/HistoryWindowController.swift` (`labelSearchField`), `Tests/ScreenCapTests/AccessibilityLabelTests.swift`

## Context
Icon-only controls without a label fall back to the SF Symbol name (`arrow.up.right`, `pencil.tip`), which VoiceOver reads aloud (#117). The resize sheet's visible "Width (px)" captions are not attached to their fields, so VoiceOver had nothing to say for them (#132). The retention popup (#132) and the Quick Access unsaved-delete alert (#147) each lacked a label. `.searchable` gives the History search field only a placeholder, which VoiceOver does not read as a label (#117). Modifier glyphs such as ⌃⇧4 are read badly by VoiceOver.

## Decision
- All VoiceOver labels are defined in one place, `App/A11y.swift`, so tests can check that none read as SF Symbol names. A test rejects any label that looks like a lowercase dotted symbol identifier.
- A tool's spoken name is its tooltip title, never `tool.symbol`.
- Resize sheet fields get explicit labels (`Width in pixels`).
- Shortcuts are spelled out ("Control Shift 4") instead of glyphs.
- The History window controller sets the accessibility label (`A11y.historySearch`) on the toolbar search field.

## Consequences
Moving a label inline, using `tool.symbol` as a label, or passing a symbol name to `.accessibilityLabel` makes VoiceOver announce symbol names and fails `AccessibilityLabelTests`. Removing the search-field label leaves it unlabelled for VoiceOver.
