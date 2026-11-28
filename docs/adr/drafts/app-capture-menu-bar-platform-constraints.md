# NNNN. Menu bar and activation platform constraints

- Status: Accepted
- Date: 2026-11-28
- Code: `App/MenuBar/MenuBarController.swift` (`MenuBarController`, `LaunchAtLogin`), `App/MenuBar/MenuModel.swift` (`MenuActionHandler`), `App/AppDelegate.swift` (`setActivationPolicy`)

## Context
Global shortcuts use a Carbon handler that misbehaves while a menu is tracking. `NSMenuItem.target` is weak. `SMAppService` only works from an .app bundle. `LSUIElement` hides the Dock icon only for the bundle.

## Decision
`KeyboardShortcuts.isMenuOpen` is set while a menu is tracking so shortcuts switch handler. Each `MenuActionHandler` is kept alive as the item's `representedObject`. Launch at Login goes through `SMAppService` and does nothing outside an .app. The activation policy is set to `.accessory` in code to cover `swift run`, since `LSUIElement` covers only the bundle.

## Consequences
Dropping the retention makes menu items silently do nothing.
