# 0038. The open panel names the .screencap type explicitly

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Editor/EditorCoordinator.swift` (`openImagePanel`)

## Context
Info.plist exports the `.screencap` package type. Under `swift run` the bundle is not registered, so the type is unknown to the system.

## Decision
The open panel adds `EditorWindowController.projectType` to its allowed content types so projects stay openable both from the app bundle and from `swift run`.

## Consequences
Dropping it hides `.screencap` projects in the panel for unregistered runs.
