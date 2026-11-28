# 0022. Capture HUDs with buttons stay; plain ones are replaced

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Capture/CaptureHUD.swift` (`CaptureHUDStack`)

## Context
A HUD with buttons may be the only way to recover a capture (Copy to Clipboard) (#78).

## Decision
A new HUD stacks below visible HUDs that offer an action, and replaces plain messages. At most `maxVisible` stay; past that the oldest goes. HUDs with actions fade out more slowly.

## Consequences
Always replacing would drop the only recovery path.
