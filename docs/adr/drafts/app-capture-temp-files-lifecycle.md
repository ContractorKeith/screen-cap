# NNNN. Temp files live in a per-launch folder and are removed as soon as unneeded

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Capture/TempFiles.swift` (`TempFiles`), `App/Capture/CaptureOutput.swift` (`writeTemporaryFile`), `App/Automation/AppAutomationHandler.swift` (`ClipboardImage`), `App/AppDelegate.swift` (launch purge, `applicationWillTerminate`)

## Context
Drag-out copies, copy-as-file, share and clipboard imports all need real files (#114). Left alone they pile up in `$TMPDIR`.

## Decision
Every temp file lives in `$TMPDIR/ScreenCap/launch-<pid>/` and is tracked in `TempFiles`. It is removed when its owner goes: the panel closes, its history record is deleted or expires, a newer copy replaces it on the clipboard, or the app quits (`removeAll`). Launch runs `purgeStale`, which removes folders from earlier runs that didn't quit cleanly and loose files from older builds, but leaves another running copy's folder. Copy-as-file is tracked as the clipboard file: the next copy-as-file replaces it. Clipboard images opened in the editor are removed at quit because the editor may still be reading them.

## Consequences
Writing temp files outside `TempFiles` leaks them. Releasing too early breaks drag-out and the editor.
