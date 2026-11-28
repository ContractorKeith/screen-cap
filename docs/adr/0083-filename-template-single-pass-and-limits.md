# 0083. Filename templates render in a single pass and truncate by UTF-8 bytes at grapheme boundaries

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Settings/FilenameTemplate.swift` (`FilenameTemplate.maxLength`, `illegalCharacters`, `render`), `Packages/ScreenCapKit/Tests/ScreenCapKitTests/Settings/FilenameTemplateTests.swift`

## Context
App and window names are user-controlled text and may look like tokens, e.g. a window titled `{date}`. APFS allows 255 bytes per name, and sync targets such as SMB and FAT reject more characters than macOS.

APFS limits a file name to 255 bytes, not characters: 200 CJK characters are 600 UTF-8 bytes (#58).

## Decision
- Tokens are substituted in a single pass over the template, so a token-like app or window name is never expanded again. Unknown tokens are left as typed.
- The stem is at most `maxLength` (200) UTF-8 bytes, excluding the extension, cut on whole characters (grapheme clusters).
- `illegalCharacters` covers `/ \ : * ? " < > |` plus control characters and newlines, the set macOS or common sync targets reject.
- Truncate to fit the byte limit, never splitting a grapheme: a skin-toned emoji (8 bytes, two scalars) and a family-emoji ZWJ sequence (25 bytes) are kept whole or dropped whole.

## Consequences
Re-expanding tokens lets a window title inject another token. A longer limit risks hitting 255 bytes with the suffix and extension. Counting characters instead of bytes produces names the filesystem rejects.
