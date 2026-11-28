import CoreGraphics
import Foundation
import ScreenCapKit

struct DetectedText {
    let image: CGImage
    let lines: [CGRect]
}

extension EditorDocumentModel {
    var textLines: [CGRect] {
        guard let detectedText, detectedText.image === baseImage else { return [] }
        return detectedText.lines
    }

    @discardableResult
    func detectedTextLines() async -> [CGRect] {
        let image = baseImage
        if let detectedText, detectedText.image === image { return detectedText.lines }
        let task = textDetection ?? Task.detached(priority: .userInitiated) {
            (try? await TextLineDetector().lines(in: image)) ?? []
        }
        textDetection = task
        let lines = await task.value
        textDetection = nil
        guard image === baseImage else { return await detectedTextLines() }
        detectedText = DetectedText(image: image, lines: lines)
        touch()
        return lines
    }

    func isRedaction(_ annotation: Annotation) -> Bool {
        annotation.resolvedRedaction(textLines: textLines)
    }

    var documentForSave: Document {
        document.resolvingRedactions(textLines: textLines)
    }

    var unmarkedOpaqueCovers: [Annotation] {
        document.unmarkedOpaqueCovers(textLines: textLines)
    }

    func setRedaction(_ isOn: Bool, for ids: Set<UUID>) {
        guard !ids.isEmpty else { return }
        edit { document in
            for index in document.annotations.indices where ids.contains(document.annotations[index].id) {
                document.annotations[index].redaction = isOn
            }
        }
    }
}

extension Annotation {
    var displayName: String {
        switch kind {
        case .rectangle: "Rectangle"
        case .ellipse: "Ellipse"
        case .highlight: "Highlight"
        case .text: "Text label"
        default: "Shape"
        }
    }
}
