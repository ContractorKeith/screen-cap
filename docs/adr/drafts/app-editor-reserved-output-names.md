# NNNN. Editor outputs claim their file name with an exclusive create (#48)

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Editor/EditorWindowController+Files.swift` (`EditorFileWriter`, `saveToDesktop`, `share`)

## Context
Two editors, or another process, can suggest the same file name at the same time and overwrite each other's file.

## Decision
Save to Desktop and Share write through `FilenameTemplate.reserveUniqueURL`, the same exclusive create capture saves use (#48), so a name is claimed before the data is written. The placeholder is removed if the write fails. Share writes into its own temp folder under a reserved name.

## Consequences
A plain write can overwrite another save. Guarded by the `EditorFileWriter` tests.
