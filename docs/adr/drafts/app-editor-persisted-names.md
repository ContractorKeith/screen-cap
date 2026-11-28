# NNNN. Persisted editor identifiers are never renamed

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Editor/BundledBackgrounds.swift` (`BundledBackgrounds`), `App/Editor/EditorTool.swift` (`EditorTool`)

## Context
The 20 built-in Background images are generated procedurally (no asset files) and cached by name. Their names are stored in documents as `BackgroundFill.bundled(name:)`. `EditorTool` raw values are stored in Annotate settings.

## Decision
Bundled background names and `EditorTool` raw values are a file and settings format. They are never renamed or reused for a different image or tool.

## Consequences
Renaming one makes existing `.screencap` projects lose their background or users lose their saved default tool.
