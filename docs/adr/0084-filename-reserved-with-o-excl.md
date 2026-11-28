# 0084. Saves claim their file name with an exclusive create (O_EXCL) before writing (#48)

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Settings/FilenameTemplate.swift` (`FilenameTemplate.uniqueURL`, `reserveUniqueURL`, `createExclusively`), `App/Editor/EditorWindowController+Files.swift` (`EditorFileWriter`, `saveToDesktop`, `share`)

## Context
`uniqueURL(in:)` only probes: another writer can take the name before you write. Writers that suspend between choosing a name and writing (async saves) can pick the same name and overwrite each other.

Two editors, or another process, can suggest the same file name at the same time and overwrite each other's file.

## Decision
`reserveUniqueURL(in:context:)` claims a name by creating an empty file with `O_CREAT | O_EXCL` (`Data().write(options: .withoutOverwriting)`, `fileWriteFileExists` meaning taken), so two concurrent saves can never choose the same name. The caller writes the real data over the returned URL (an `.atomic` write replaces the placeholder) and removes it if the write fails. After `maxAttempts` names a UUID-suffixed name is tried for a pathological folder.

Save to Desktop and Share write through `FilenameTemplate.reserveUniqueURL`, the same exclusive create capture saves use (#48), so a name is claimed before the data is written. The placeholder is removed if the write fails. Share writes into its own temp folder under a reserved name.

## Consequences
Using `uniqueURL` for async writers brings back lost screenshots under rapid captures. A plain write can overwrite another save. Guarded by the `EditorFileWriter` tests.
