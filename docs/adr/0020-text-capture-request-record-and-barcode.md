# 0020. Text capture: one request payload, a coordinator-written History record, and barcodes win over OCR text

- Status: Accepted
- Date: 2026-11-28
- Code: `App/TextRecognition/TextCaptureController.swift` (`TextCaptureController`, `request`, `cgImage`), `App/QuickAccess/QuickAccessNotifications.swift` (`QuickAccessUserInfo`), `App/Capture/CaptureCoordinator.swift` (`textHandler`), `App/Capture/CaptureCoordinator+Flows.swift` (`recognizeText`), `App/TextRecognition/TextCaptureOutcome.swift` (`TextCaptureOutcome.make`)

## Context
Capture Text is triggered from the coordinator, a URL, Quick Access and the editor, each with different inputs. CF type casts always "succeed" in Swift, so a userInfo value must be checked by type ID.

Every OCR path (shortcut, menu, All-In-One, URL region) must produce a searchable History record (#53, #72). Handlers can't be trusted to remember.

An area can contain both a QR code or barcode and text.

## Decision
userInfo holds one of: `rect` (NSValue, global points; from the coordinator after the selection overlay, or a URL region), `image` (CGImage; Quick Access, editor) or `url` (image file URL; `screencap://capture-text?filepath=`). Optional `recordID` (UUID), or `result` (CaptureResult, sent by Quick Access and the editor), names the history record the OCR text is stored on; optional `lineBreaks` (Bool) overrides the Keep Line Breaks setting. A fresh `rect` grab becomes a new `.text` history record (#53). A CGImage value is accepted only when `CFGetTypeID` matches `CGImage.typeID`.

OCR is awaited, so `--quit` waits for it. The coordinator writes the `.text` History record itself so no handler can skip it. Without a handler it posts `.captureTextRequested` with the rect. The Bool is a Keep Line Breaks override (URL `linebreaks=`); nil uses the setting.

When the Copy Barcode Payload setting is on (default), the code's payload is what is copied and shown, since that is what the user meant to grab.

## Consequences
Changing the payload keys breaks the Quick Access, editor and URL callers. Moving the write into the handler loses OCR text from History search. Reordering makes QR grabs copy the surrounding text.
