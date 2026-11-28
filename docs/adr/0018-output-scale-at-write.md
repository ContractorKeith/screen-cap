# 0018. Output scale applies only when a file or the clipboard is written

- Status: Accepted
- Date: 2026-11-28
- Code: `App/Capture/CaptureOutput.swift` (`CaptureOutput`, `save`, `OutputScaler.scaled`), `App/Capture/CaptureCoordinator.swift` (`deliver`)

## Context
Users choose Retina 2x or 1x output, but History, the editor, Quick Access and pins should keep every pixel.

## Decision
Captures stay full resolution everywhere; `CaptureOutput` scales on save and copy. Scaling never upsamples and throws rather than silently keeping the full-size image. Saves are serialized; the filename is claimed with an exclusive create before encoding, so two saves in the same second get two files.

## Consequences
Scaling earlier degrades History and the editor.
