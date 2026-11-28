# NNNN. Shortening history retention asks before deleting captures

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Settings/AdvancedSettingsPane.swift` (`retentionBinding`, `pendingRetention`)

## Context
Choosing a shorter retention window deletes older captures (#101).

## Decision
The retention picker writes through a binding that holds a shorter value as pending and shows a confirmation dialog before applying it.

## Consequences
Writing the setting directly deletes captures without asking.
