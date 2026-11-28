# NNNN. VoiceOver labels live in A11y and are never SF Symbol names

- Status: Accepted
- Date: 2026-11-28
- Code: `App/A11y.swift` (`A11y`, `toolLabel`, `resizeWidth`, `spokenShortcut`)

## Context
Icon-only controls would otherwise read their SF Symbol name aloud (#117). The resize sheet's visible "Width (px)" captions are not attached to their fields, so VoiceOver had nothing to say for them (#132). Modifier glyphs such as ⌃⇧4 are read badly by VoiceOver.

## Decision
All VoiceOver labels are defined in one place, `A11y`, so tests can check that none read as SF Symbol names. A tool's spoken name is its tooltip title, never `tool.symbol`. Resize sheet fields get explicit labels (`Width in pixels`). Shortcuts are spelled out ("Control Shift 4") instead of glyphs.

## Consequences
Moving a label inline, or using `tool.symbol` as a label, makes VoiceOver announce symbol names. The A11y tests guard the no-symbol-name rule.
