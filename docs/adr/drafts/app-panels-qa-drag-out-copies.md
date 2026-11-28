# NNNN. Quick Access drag-out carries a real file and PNG data at the output scale, and cleans up its temp copies

- Status: Accepted
- Date: 2026-11-28
- Code: `App/QuickAccess/QuickAccessThumbnailView.swift` (`QuickAccessDragContents`), `App/QuickAccess/QuickAccessItem.swift` (`dragContents`, `prepareDrag`), `App/QuickAccess/QuickAccessController.swift` (`prepareDrag`), `App/QuickAccess/QuickAccessController+Commands.swift` (`delete`)

## Context
Drop targets differ: Finder, Mail, Slack and browser uploads want a file, other apps take only image data. Dragged images must honor the Retina 1x/2x output scale like Save does (#87). Temp files for drags leaked when a panel closed (#114).

## Decision
A drag carries a real file plus PNG data. It prefers the saved file; otherwise it uses the copy prepared in the background, or encodes PNG on the spot if preparation has not finished. The copy is named by the filename template, in the save format and at the output scale, in a new folder under a root, and the folder is tracked in `TempFiles` under the panel. The panel and History keep the full-resolution capture. A panel that closes before preparation finishes (task cancelled) has its copy removed at once, and deleting a capture also removes its copy-as-file copies.

## Consequences
Dropping the cleanup leaks temp folders. Dropping the output scale makes dragged images differ from saved ones.
