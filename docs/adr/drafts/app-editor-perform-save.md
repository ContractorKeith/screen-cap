# NNNN. performSave is named apart from the saveDocument action (#97)

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Editor/EditorWindowController+Files.swift` (`performSave(completion:)`, `saveDocument(_:)`)

## Context
`saveDocument(_:)` is the `@objc` menu action whose parameter is `sender`. A call like `saveDocument { ... }` would bind the closure to `sender` and never call it (#97).

## Decision
Code that needs to know when a save finishes calls `performSave(completion:)`; the action stays `saveDocument(_:)`.

## Consequences
Merging the two names brings back a save-then-continue flow that silently never continues.
