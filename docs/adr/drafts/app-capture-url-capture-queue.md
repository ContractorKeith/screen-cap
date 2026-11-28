# NNNN. URL-scheme captures queue behind a running capture and name the right app

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Automation/AppAutomationHandler.swift` (`capture`, `scrollingCapture`), `App/Automation/URLSchemeRouter.swift` (`AutomationHandling`), `App/Capture/CaptureCoordinator.swift` (`frontContext`), `App/Capture/FrontAppTracker.swift` (`FrontAppTracker`)

## Context
Scripts fire captures back to back (#79). A `screencap://` URL activates ScreenCap before the router runs, so reading the frontmost app then would name ScreenCap itself. The scrolling feature starts its own capture from `.scrollingCaptureRequested` (#102).

## Decision
Captures, OCR and scrolling regions from URLs queue behind a running capture instead of being refused (up to `queueLimit`; more get the busy HUD). The scrolling request waits for the queue too. `FrontAppTracker` remembers the last app other than ScreenCap, and the app is taken when the request arrives so queued captures name the right app in `{app}` and `{window}`. Observers on the main queue run synchronously.

## Consequences
Reading the frontmost app at capture time names ScreenCap. Refusing during a run drops script captures.
