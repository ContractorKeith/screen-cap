# NNNN. `.captureTextRequested` carries one of rect, image or url

- Status: Accepted
- Date: 2026-11-28
- Code: `App/TextRecognition/TextCaptureController.swift` (`TextCaptureController`, `request`, `cgImage`), `App/QuickAccess/QuickAccessNotifications.swift` (`QuickAccessUserInfo`)

## Context
Capture Text is triggered from the coordinator, a URL, Quick Access and the editor, each with different inputs. CF type casts always "succeed" in Swift, so a userInfo value must be checked by type ID.

## Decision
userInfo holds one of: `rect` (NSValue, global points; from the coordinator after the selection overlay, or a URL region), `image` (CGImage; Quick Access, editor) or `url` (image file URL; `screencap://capture-text?filepath=`). Optional `recordID` (UUID), or `result` (CaptureResult, sent by Quick Access and the editor), names the history record the OCR text is stored on; optional `lineBreaks` (Bool) overrides the Keep Line Breaks setting. A fresh `rect` grab becomes a new `.text` history record (#53). A CGImage value is accepted only when `CFGetTypeID` matches `CGImage.typeID`.

## Consequences
Changing the payload keys breaks the Quick Access, editor and URL callers.
