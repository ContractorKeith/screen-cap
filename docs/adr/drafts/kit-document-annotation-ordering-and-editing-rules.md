# NNNN. Array order is creation order; zIndex is drawing order

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Document/Annotation.swift` (`Annotation`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Document/Document.swift` (`annotations`, `drawOrder`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Document/DocumentEditing.swift` (`remove`, `resize`, `renumberCounters`)

## Context
Counters are numbered by when they were made, but the user can reorder what draws on top.

## Decision
- The `Document.annotations` array order is creation order and numbers counters. `zIndex` is drawing order (higher draws on top), and `drawOrder` sorts by `zIndex` with ties broken by creation order.
- Removing annotations renumbers the remaining counters 1...n in creation order so the sequence stays gap-free. Reordering rewrites `zIndex` as 0..<n so it stays dense.
- Resizing to new bounds: a zero-width or zero-height bound (a horizontal line) keeps that axis's scale at 1. Kinds with a uniform size (a counter's radius) take the scale of the axis that changed, so a side handle grows them, and the smaller scale when both axes change.

## Consequences
Sorting the array by draw order would renumber counters when a shape is raised.
