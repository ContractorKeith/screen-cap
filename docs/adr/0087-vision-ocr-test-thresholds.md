# 0087. OCR test thresholds allow for per-OS Vision differences

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Tests/ScreenCapKitTests/Vision/VisionRecognitionTests.swift`

## Context
Vision's model differs per macOS release: the Menlo code case scores 99% on macOS 26 and 94% on the macOS 15 CI runner. Code is not prose: dictionary correction rewrites identifiers and punctuation.

## Decision
The code-recognition case uses `minimumAccuracy: 0.92` and `usesLanguageCorrection: false`.

## Consequences
Raising the threshold above the CI runner's score makes CI fail on a Vision change we do not control.
