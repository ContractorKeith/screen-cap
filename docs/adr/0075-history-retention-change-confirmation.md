# 0075. Shortening the retention setting asks before deleting captures (#101)

- Status: Accepted
- Date: 2026-11-28
- Code: `App/History/RetentionChange.swift` (`RetentionChange`), `App/Settings/AdvancedSettingsPane.swift` (`retentionBinding`, `pendingRetention`), `Tests/ScreenCapTests/RetentionChangeTests.swift`

## Context
Shortening "Keep captures for" deletes older captures at once (#101).

## Decision
`RetentionChange` decides whether to apply the new value directly (nothing would be deleted) or ask first. The retention picker (`AdvancedSettingsPane`) writes through a binding that holds a shorter value as pending and shows a confirmation dialog before applying it. Cancel keeps the old value.

## Consequences
Dropping the confirmation, or writing the setting directly, lets one slip delete a user's history without asking. Guarded by the `RetentionChange` tests.
