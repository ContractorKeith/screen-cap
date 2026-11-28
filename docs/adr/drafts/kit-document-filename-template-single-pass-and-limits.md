# NNNN. Filename templates render in a single pass within filesystem limits

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Sources/ScreenCapKit/Settings/FilenameTemplate.swift` (`FilenameTemplate.maxLength`, `illegalCharacters`, `render`)

## Context
App and window names are user-controlled text and may look like tokens, e.g. a window titled `{date}`. APFS allows 255 bytes per name, and sync targets such as SMB and FAT reject more characters than macOS.

## Decision
- Tokens are substituted in a single pass over the template, so a token-like app or window name is never expanded again. Unknown tokens are left as typed.
- The stem is at most `maxLength` (200) UTF-8 bytes, excluding the extension, cut on whole characters (grapheme clusters).
- `illegalCharacters` covers `/ \ : * ? " < > |` plus control characters and newlines, the set macOS or common sync targets reject.

## Consequences
Re-expanding tokens lets a window title inject another token. A longer limit risks hitting 255 bytes with the suffix and extension.
