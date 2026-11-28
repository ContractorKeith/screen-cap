import CoreGraphics
import Foundation

public struct TextLineDetector: Sendable {
    public init() {}

    public func lines(in image: CGImage) async throws -> [CGRect] {
        let text = try await TextRecognizer.recognize(
            in: image, languages: nil, level: .fast, usesLanguageCorrection: false
        )
        return text.lines.map(\.boundingBox).sorted { lhs, rhs in
            abs(lhs.midY - rhs.midY) < min(lhs.height, rhs.height) / 2 ? lhs.minX < rhs.minX : lhs.minY < rhs.minY
        }
    }

    public static func snapHeight(for strokeRect: CGRect, lines: [CGRect]) -> CGRect? {
        func verticalOverlap(_ line: CGRect) -> CGFloat {
            min(strokeRect.maxY, line.maxY) - max(strokeRect.minY, line.minY)
        }
        func distance(_ line: CGRect) -> CGFloat { abs(line.midY - strokeRect.midY) }

        let candidates = lines.filter { line in
            let horizontal = min(strokeRect.maxX, line.maxX) - max(strokeRect.minX, line.minX)
            return horizontal > 0 && verticalOverlap(line) >= 0 && line.height > 0
        }
        return candidates.min { lhs, rhs in
            let (left, right) = (verticalOverlap(lhs), verticalOverlap(rhs))
            return left != right ? left > right : distance(lhs) < distance(rhs)
        }
    }
}
