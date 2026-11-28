# NNNN. A scanned code wins over OCR text when copying

- Status: Accepted
- Date: 2026-11-28
- Code: `App/TextRecognition/TextCaptureOutcome.swift` (`TextCaptureOutcome.make`)

## Context
An area can contain both a QR code or barcode and text.

## Decision
When the Copy Barcode Payload setting is on (default), the code's payload is what is copied and shown, since that is what the user meant to grab.

## Consequences
Reordering makes QR grabs copy the surrounding text.
