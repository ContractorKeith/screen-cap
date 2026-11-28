# 0042. A closed editor window releases its content and caches (#111)

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Editor/EditorWindowController.swift` (`tearDown`), `App/Editor/CanvasView.swift` (`releaseResources`)

## Context
The hosting view's `EditorView` holds the window controller strongly and the controller owns the window, which is a retain cycle. A closed editor kept the document bitmaps and render caches alive (#111).

## Decision
When the window closes the content view is removed to break the cycle, and the model's callback, the canvas caches (`releaseResources`) and pending text detection are dropped.

## Consequences
Skipping teardown leaks every closed editor and its full-size bitmaps.
