# 0086. Suites that run Vision and Core Image requests are serialized

- Status: Accepted
- Date: 2026-11-28
- Code: `Packages/ScreenCapKit/Tests/ScreenCapKitTests/Effects/RedactionTests.swift` (`Redaction` suite), `Packages/ScreenCapKit/Tests/ScreenCapKitTests/Document/ProjectFileTests.swift` (`ProjectFile`), `Packages/ScreenCapKit/Tests/ScreenCapKitTests/Document/NearOpaqueRedactionTests.swift`, `Packages/ScreenCapKit/Tests/ScreenCapKitTests/Document/OpaqueRedactionTests.swift`, `Packages/ScreenCapKit/Tests/ScreenCapKitTests/Render/RedactionOCRMatrixTests.swift`, `Packages/ScreenCapKit/Tests/ScreenCapKitTests/Render/RendererRedactionTests.swift`, `Packages/ScreenCapKit/Tests/ScreenCapKitTests/Vision/VisionRecognitionTests.swift`, `Tests/ScreenCapTests/EditorPrivacyTests.swift` (`EditorPrivacyTests`), `Tests/ScreenCapTests/RedactionSaveTests.swift`

## Context
Concurrent Vision and Core Image requests deadlock on GitHub's paravirtualized macOS runners. The redaction suites run OCR (Vision) over images that Core Image has just blurred or pixelated, so two such suites running in parallel hang CI.

## Decision
Every suite that issues Vision or Core Image requests is marked `.serialized`. A suite split across files (RedactionSaveTests extends `EditorPrivacyTests`) lives in the same serialized type so it shares the serialization.

## Consequences
Removing `.serialized` or moving a Vision test into an unserialized suite works locally and hangs on CI runners. New Vision-using tests go into an existing serialized suite or get the trait.
