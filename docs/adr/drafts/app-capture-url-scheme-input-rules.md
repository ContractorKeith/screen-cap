# NNNN. URL-scheme input rules: files skip the parser, regions must fit, errors use a HUD

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Automation/URLSchemeRouter.swift` (`classify`), `App/Automation/RegionMapper.swift` (`globalRect`), `App/Automation/AutomationHUD.swift` (`AutomationHUD`)

## Context
Finder and `open -a` hand file URLs to the same entry point as `screencap://` commands (#91). A region partly off its display would be clipped silently. A script must never block on a modal alert.

## Decision
File URLs (a `.screencap` project or an image) go to the editor and never the parser. `RegionMapper` returns nil unless the display exists and the region lies fully inside it; display 1 is the primary display (the one with the menu bar) in `NSScreen.screens` order. Parse errors show in a small non-activating HUD that fades out by itself.

## Consequences
Sending file URLs to the parser errors on every double-click. A modal alert hangs automation.
