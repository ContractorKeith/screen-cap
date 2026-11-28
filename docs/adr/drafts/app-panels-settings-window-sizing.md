# NNNN. Settings is a sidebar window sized by the window, kept on screen

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Settings/SettingsWindow.swift` (`SettingsView`, `SettingsWindowController.show`), `App/Settings/WindowPlacement.swift` (`WindowPlacement`)

## Context
Ten tabs do not fit a tab row without truncating titles (#104). Small screens, display changes and the Dock can put a window off screen (#115). A SwiftUI list selection can become nil when the empty sidebar area is clicked.

## Decision
Panes are a sidebar list beside the selected pane. A new pane needs an `AutomationCommand.SettingsTab` case (its URL spelling for `screencap://open-settings?tab=`), a `title`/`symbol` and a `pane` case. The window, not SwiftUI, owns the size: fixed width, height between a minimum and full; below full height the panes scroll. The sidebar selection is optional and ignores nil so clicking empty space does not clear the tab. `WindowPlacement` (pure math, applied by `place`) opens at full size when it fits, always inside the screen's visible frame at the remembered position, and on every show pulls the window back inside the visible frame. It serves Settings and Welcome.

## Consequences
Letting SwiftUI size the window, or skipping the clamp, puts windows off screen on small displays.
