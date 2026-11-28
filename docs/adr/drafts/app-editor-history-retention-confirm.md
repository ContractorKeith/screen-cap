# NNNN. Shortening the retention setting asks first (#101)

- Status: Accepted
- Date: 2026-11-28
- Code: `App/History/RetentionChange.swift` (`RetentionChange`), `AdvancedSettingsPane`

## Context
Shortening "Keep captures for" deletes captures at once (#101).

## Decision
`RetentionChange` decides whether to apply the new value directly (nothing would be deleted) or ask first. Cancel keeps the old value.

## Consequences
Dropping the confirmation lets one slip delete a user's history. Guarded by the `RetentionChange` tests.
