# 0013. Desktop icons are hidden with cover windows, not Finder defaults

- Status: Accepted
- Date: 2026-11-28
- Code: `App/DesktopIcons/DesktopIconsController.swift` (`DesktopIconsController`, `coverLevel`, `observeChanges`)

## Context
Hiding icons by changing Finder's defaults and restarting Finder leaves them hidden if the app quits or crashes. Each Space can have its own wallpaper.

## Decision
Each screen gets a borderless window drawing the current wallpaper, just above Finder's icon layer (`desktopIconWindow` level + 1) and below every app window. Finder's own defaults are never touched, so quitting or crashing brings the icons back. The covers rebuild on display changes and Space switches.

A capture that hides icons waits for each cover to report `occlusionState.visible` (`DesktopIconsController.waitUntilCoversVisible`) instead of sleeping a guessed delay. The wait is bounded by `coverVisibilityTimeout`, because a cover under a full-screen app never turns visible and nothing needs it drawn there.

## Consequences
Switching to Finder defaults risks leaving icons hidden after a crash. The covers must keep the wallpaper scaling options and rebuild per Space.
