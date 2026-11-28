# NNNN. Filename templates truncate by UTF-8 bytes at grapheme boundaries

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit` `FilenameTemplate`, tests in `Settings/FilenameTemplateTests.swift`

## Context
APFS limits a file name to 255 bytes, not characters: 200 CJK characters are 600 UTF-8 bytes (#58).

## Decision
Truncate to fit the byte limit, never splitting a grapheme: a skin-toned emoji (8 bytes, two scalars) and a family-emoji ZWJ sequence (25 bytes) are kept whole or dropped whole.

## Consequences
Counting characters instead of bytes produces names the filesystem rejects.
