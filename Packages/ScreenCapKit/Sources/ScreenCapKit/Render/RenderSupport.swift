import CoreGraphics
import Foundation

public struct RenderOptions: Sendable, Equatable {
    public var scale: Double
    public var includeBackground: Bool

    public init(scale: Double = 1, includeBackground: Bool = true) {
        self.scale = scale
        self.includeBackground = includeBackground
    }
}

public enum RenderError: Error, Equatable {
    case invalidScale(Double)
    case contextCreationFailed
}

public protocol RedactionRenderer: Sendable {
    func apply(_ kind: Annotation.Kind, to canvas: CGImage, scale: Double) -> CGImage?
}

public struct NoOpRedactionRenderer: RedactionRenderer {
    public init() {}

    public func apply(_ kind: Annotation.Kind, to canvas: CGImage, scale: Double) -> CGImage? { nil }
}

extension RGBAColor {
    var cgColor: CGColor { CGColor(srgbRed: red, green: green, blue: blue, alpha: alpha) }

    var contrasting: RGBAColor {
        let luminance = 0.2126 * red + 0.7152 * green + 0.0722 * blue
        return luminance > 0.6 ? .black : .white
    }
}

extension CGContext {
    func drawUpright(_ image: CGImage, in rect: CGRect) {
        saveGState()
        translateBy(x: 0, y: rect.minY + rect.maxY)
        scaleBy(x: 1, y: -1)
        draw(image, in: rect)
        restoreGState()
    }
}
