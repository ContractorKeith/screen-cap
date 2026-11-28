# NNNN. Captures that could not be deleted stay available for retry

- Status: Accepted
- Date: 2026-11-28
- Code: `App/History/HistoryViewModel.swift` (`filter`)

## Context
Retention and delete can fail partway (`HistoryError.filesNotRemoved`).

## Decision
The store enforces retention and keeps captures it could not delete in the list so they can be retried; `filter` shows every record that is not deleted.

## Consequences
Hiding failed deletions strands files on disk with no way to retry.
