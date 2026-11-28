# NNNN. The Quick Access panel takes keyboard focus only when asked, without activating the app

- Status: Accepted
- Date: 2026-11-28
- Code: `App/QuickAccess/QuickAccessPanel.swift` (`QuickAccessPanel`, `focusForKeyboard`, `performKeyEquivalent`), `App/QuickAccess/QuickAccessToolbar.swift` (`QuickAccessButton`), `App/QuickAccess/QuickAccessKeys.swift` (`commandLetters`)

## Context
Panels float over every Space and over full-screen apps while the user works in another app. A panel that took key on a click or on a new capture would steal focus from that app (#129). A non-activating panel that never becomes key also swallows the first click on a button, and ⌘ shortcuts reach a panel as key equivalents rather than key downs.

## Decision
A panel becomes key only through the Focus Quick Access shortcut (`focusForKeyboard`), and does so without activating the app or bringing its other windows forward. Buttons accept the first mouse click. `performKeyEquivalent` routes ⌘ shortcuts and key downs through the same `onKey` handler. ⌘ + letter commands are matched on the layout's characters (`charactersIgnoringModifiers`), not key codes, so they follow the user's keyboard layout.

## Consequences
Letting clicks or new captures make the panel key moves keyboard focus away from the user's app.
