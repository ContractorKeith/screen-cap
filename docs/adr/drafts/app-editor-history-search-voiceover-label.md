# NNNN. The History search field gets an explicit VoiceOver label (#117)

- Status: Accepted
- Date: 2026-11-28
- Code: `App/History/HistoryWindowController.swift` (`labelSearchField`)

## Context
`.searchable` gives the field only a placeholder, which VoiceOver does not read as a label (#117).

## Decision
The window controller sets the accessibility label (`A11y.historySearch`) on the toolbar search field.

## Consequences
Removing it leaves the field unlabelled for VoiceOver.
