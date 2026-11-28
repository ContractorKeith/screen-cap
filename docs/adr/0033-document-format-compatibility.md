# 0033. Check schemaVersion first and keep new fields optional

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Document/Document.swift` (`Document.init(from:)`, `currentSchemaVersion`, `Background.edgePadding`), `Packages/ScreenCapKit/Sources/ScreenCapKit/Document/ProjectFile.swift` (`ProjectFile.decodeDocument`)

## Context
Older builds must refuse a newer `document.json` with a clear message instead of crashing on an annotation kind they have never seen, and a newer build must still open older files.

## Decision
- `Document.currentSchemaVersion` is the newest schema this build can read and the one it writes. Decoding checks `schemaVersion` before anything else, so a newer file fails with `ProjectFileError.unsupportedSchemaVersion` rather than tripping over an unknown kind. `ProjectFile.decodeDocument` rejects versions newer than `currentSchemaVersion`.
- New fields are optional so older files decode unchanged. `Background.edgePadding` (per-edge padding from Auto Balance) is nil by default, meaning `padding` on every edge, and is cleared when the user sets `padding`.

## Consequences
Moving the version check after the kind decoding turns a clear "newer file" error into a decode failure. Adding a required field breaks every existing project.
