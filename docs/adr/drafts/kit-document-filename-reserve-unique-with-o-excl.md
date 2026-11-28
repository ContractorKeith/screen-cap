# NNNN. Concurrent saves reserve filenames with O_EXCL

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Settings/FilenameTemplate.swift` (`FilenameTemplate.uniqueURL`, `reserveUniqueURL`, `createExclusively`)

## Context
`uniqueURL(in:)` only probes: another writer can take the name before you write. Writers that suspend between choosing a name and writing (async saves) can pick the same name and overwrite each other.

## Decision
`reserveUniqueURL(in:context:)` claims a name by creating an empty file with `O_CREAT | O_EXCL` (`Data().write(options: .withoutOverwriting)`, `fileWriteFileExists` meaning taken), so two concurrent saves can never choose the same name. The caller writes the real data over the returned URL (an `.atomic` write replaces the placeholder) and removes it if the write fails. After `maxAttempts` names a UUID-suffixed name is tried for a pathological folder.

## Consequences
Using `uniqueURL` for async writers brings back lost screenshots under rapid captures.
