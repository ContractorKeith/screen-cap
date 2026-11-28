# 0078. Copy and export report the real outcome (#78)

- Status: Accepted
- Date: 2026-11-28
- Code: `App/History/HistoryWindowController.swift` (`export`), `App/Pin/PinController.swift` (`copyMessage`)

## Context
Copy HUDs must not claim success when the copy failed, and an export must not damage an existing destination file (#78).

## Decision
Export copies to a temp file beside the destination and swaps it in only once the copy exists; a failed copy leaves the destination alone. The Copy HUD says "Copied" only when the copy worked.

## Consequences
Reverting shows false success or loses an existing file. Guarded by the export and `copyMessage` tests.
