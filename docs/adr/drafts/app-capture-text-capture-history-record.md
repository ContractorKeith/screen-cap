# NNNN. The coordinator writes the .text History record for OCR

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Capture/CaptureCoordinator.swift` (`textHandler`), `App/Capture/CaptureCoordinator+Flows.swift` (`recognizeText`)

## Context
Every OCR path (shortcut, menu, All-In-One, URL region) must produce a searchable History record (#53, #72). Handlers can't be trusted to remember.

## Decision
OCR is awaited, so `--quit` waits for it. The coordinator writes the `.text` History record itself so no handler can skip it. Without a handler it posts `.captureTextRequested` with the rect. The Bool is a Keep Line Breaks override (URL `linebreaks=`); nil uses the setting.

## Consequences
Moving the write into the handler loses OCR text from History search.
