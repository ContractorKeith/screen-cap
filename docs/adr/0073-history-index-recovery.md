# 0073. The history index is kept in memory and rebuilt from disk when corrupt

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/History/HistoryStore.swift` (`HistoryStore`, `loadIndex`, `rebuildRecords`, `writeIndex`)

## Context
PLAN §3.4: History is `<id>.png`, `<id>-thumb.png` and an `index.json` in one directory. A truncated or hand-edited index must not lose the captures.

## Decision
- The index loads once at init and stays in memory; every mutation rewrites it atomically, serialized by the actor.
- A missing index is rebuilt from the directory. An unreadable one is first renamed to `index.json.corrupt-<timestamp>` so it can be inspected later, then rebuilt.
- Rebuilding turns every `<uuid>.png` into a record of unknown kind, regenerating missing thumbnails and taking creation date from the file.

## Consequences
Rebuilt records lose OCR text, kind and app metadata, which is why the corrupt index is kept.
