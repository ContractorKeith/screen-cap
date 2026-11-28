# 0074. History removal failures stay indexed and are reported, so a capture is never half-deleted

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/History/HistoryStore.swift` (`HistoryStore.init`, `purge(olderThan:)`, `purgeExpired`, `purgeExpiredQuietly`, `removeFiles`, `removeExpired`), `App/History/HistoryViewModel.swift` (`filter`)

## Context
Capture files can be locked or in use. Deleting the index entry while the file survives loses the capture from the UI but leaves it on disk; the reverse leaks space. Issues #86 (reads should not show expired captures), #101 (confirm before purging) and #113 (surface failures).

Retention and delete can fail partway (`HistoryError.filesNotRemoved`).

## Decision
- `retentionDays` nil keeps everything. Otherwise opening the store and every read (`record`, `records`, `recentlyClosed`) first purge older records.
- `removeFiles` treats a missing file as already removed (`NSFileNoSuchFileError`); any other failure throws and keeps the record indexed so it can be retried.
- `removeExpired` continues past locked captures and removes only successfully deleted records from the index. `purge(olderThan:)` throws `filesNotRemoved(paths:removedIDs:)` so the caller knows both what failed and what went; startup and read-time failures go to `onRemovalFailure`. A read-time purge whose index write fails reports `HistoryError.indexNotWritten` there too, so the "History isn't being saved" HUD shows it instead of the failure being swallowed.
- `purgeExpired` runs periodically while the app stays open; failed removals remain available for retry.
- `count(olderThan:)` exists so the UI can confirm a purge before running it (#101).
- `setRetention(days:)` changes the window and purges immediately.
- The store enforces retention and keeps captures it could not delete in the list so they can be retried; `filter` shows every record that is not deleted.

## Consequences
Dropping index entries for files that failed to delete hides them from the user and from retry. Hiding failed deletions strands files on disk with no way to retry. Catching and ignoring a non-`HistoryError` in `purgeExpiredQuietly` makes a failing History folder silent on read paths.
