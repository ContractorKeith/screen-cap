# 0025. Temp files are tracked in TempFiles and released with their owner or at quit

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Capture/TempFiles.swift` (`TempFiles`), `App/Capture/CaptureOutput.swift` (`writeTemporaryFile`), `App/Automation/AppAutomationHandler.swift` (`ClipboardImage`), `App/AppDelegate.swift` (launch purge, `applicationWillTerminate`), `App/Editor/EditorWindowController+Files.swift` (`share`), `App/History/HistoryViewModel.swift` (`delete`, `purge`), `App/History/HistoryRetention.swift` (`enqueue`)

## Context
Drag-out copies, copy-as-file, share and clipboard imports all need real files (#114). Left alone they pile up in `$TMPDIR`.

Share sheets and history actions create temp copies of captures. Without cleanup they stay on disk after the capture is gone (#114).

## Decision
Every temp file lives in `$TMPDIR/ScreenCap/launch-<pid>/` and is tracked in `TempFiles`. It is removed when its owner goes: the panel closes, its history record is deleted or expires, a newer copy replaces it on the clipboard, or the app quits (`removeAll`). Launch runs `purgeStale`, which removes folders from earlier runs that didn't quit cleanly and loose files from older builds, but leaves another running copy's folder. Copy-as-file is tracked as the clipboard file: the next copy-as-file replaces it. Clipboard images opened in the editor are removed at quit because the editor may still be reading them.

The Share temp folder is registered with `TempFiles.shared` and removed at quit. Deleting or purging history records calls `TempFiles.shared.release(records:)` for the records actually removed, including expired captures from retention.

## Consequences
Writing temp files outside `TempFiles` leaks them. Releasing too early breaks drag-out and the editor. Skipping `release` leaves deleted screenshots on disk in the temp folder.
