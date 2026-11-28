# 0039. The editor routes shortcuts through its own key menu

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Editor/EditorWindowController.swift` (`EditorWindow`, `EditorKeyMenu`), `App/Editor/CanvasView+Commands.swift`

## Context
ScreenCap is a menu-bar app with no main menu, so standard shortcuts have no menu to land in.

## Decision
The editor window handles key equivalents through a private key menu. Actions go to the first responder: the canvas, or the text view while editing text, then the window controller.

## Consequences
Removing the key menu breaks every editor shortcut (undo, copy, tools).
