# NNNN. Temp copies are tracked and released with the capture or at quit (#114)

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Editor/EditorWindowController+Files.swift` (`share`), `App/History/HistoryViewModel.swift` (`delete`, `purge`), `App/History/HistoryRetention.swift` (`enqueue`)

## Context
Share sheets and history actions create temp copies of captures. Without cleanup they stay on disk after the capture is gone (#114).

## Decision
The Share temp folder is registered with `TempFiles.shared` and removed at quit. Deleting or purging history records calls `TempFiles.shared.release(records:)` for the records actually removed, including expired captures from retention.

## Consequences
Skipping `release` leaves deleted screenshots on disk in the temp folder.
