# 0057. Quick Access Delete asks first for a capture that was never saved

- Status: Accepted
- Date: 2026-11-28
- Code: `App/QuickAccess/QuickAccessDeletion.swift` (`QuickAccessDeletion.step`), `App/QuickAccess/QuickAccessController+Commands.swift` (`requestDelete`, `delete`, `QuickAccessDeletePrompt`)

## Context
Delete from the toolbar button or ⌫ removed the only copy of a capture that was never saved to a file, because History's copy is deleted with it (#147). Separately, deletion has two steps that can each fail (#105), and a save may still be running when the panel is deleted.

## Decision
Delete from the button or ⌫ shows an alert when the capture has no saved file; a saved capture, or ⌘⌫ (`confirmed`), deletes at once. The alert is worded like History's. Delete answers to ⌘⌫, Cancel to Esc, and Return does nothing, so a habitual Return cannot delete. Cancel gives keyboard focus back to the panel. The panel's auto-close timer is paused while the alert shows. Deletion removes the history record, then moves a file saved from this panel to the Trash; both steps run even if the first fails, and the failure message shows in a HUD (the panel is already gone by then). A save still running when Delete is pressed is awaited so the file it writes is trashed too. The logic lives in `QuickAccessDeletion`, free of UI, so the failure path is unit-testable.

## Consequences
Making Return the default button or skipping the confirm for unsaved captures loses images.
