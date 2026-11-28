import CoreGraphics
import Foundation
import ImageIO
import ScreenCapKit

struct EditorSnapshot: @unchecked Sendable {
    var document: Document
    var baseImage: CGImage
    var layers: [String: CGImage]
    var backgroundAspect: Double?

    init(document: Document, baseImage: CGImage, layers: [String: CGImage] = [:], backgroundAspect: Double? = nil) {
        self.document = document
        self.baseImage = baseImage
        self.layers = layers
        self.backgroundAspect = backgroundAspect
    }

    init(image: CGImage, scale: Double) {
        let base = Document.BaseImage(pixelWidth: image.width, pixelHeight: image.height, scale: scale)
        self.init(document: Document(baseImage: base), baseImage: image)
    }

    var imageSize: CGSize { CGSize(width: baseImage.width, height: baseImage.height) }

    var referencedLayers: [String: CGImage] {
        layers.filter { document.referencedLayerNames.contains($0.key) }
    }

    mutating func replaceBase(with image: CGImage, scale: Double = 1, mapping transform: (CGPoint) -> CGPoint) {
        baseImage = image
        document.baseImage.pixelWidth = image.width
        document.baseImage.pixelHeight = image.height
        document.baseImage.scale = max(1, document.baseImage.scale * scale)
        for index in document.annotations.indices {
            document.annotations[index] = Self.scaled(document.annotations[index], by: scale, mapping: transform)
        }
        refitCanvas()
    }

    private static func scaled(_ annotation: Annotation, by scale: Double,
                               mapping transform: (CGPoint) -> CGPoint) -> Annotation {
        var annotation = annotation
        annotation.kind = annotation.kind.mapped(scale: scale, transform)
        guard scale != 1 else { return annotation }
        annotation.style.strokeWidth *= scale
        switch annotation.kind {
        case let .text(string, preset, fontSize, rect):
            annotation.kind = .text(string: string, preset: preset, fontSize: fontSize * scale, rect: rect)
        case let .blur(rect, mode, radius):
            annotation.kind = .blur(rect: rect, mode: mode, radius: radius * scale)
        case let .pixelate(rect, blockSize, randomize):
            let size = max(1, Int((Double(blockSize) * scale).rounded()))
            annotation.kind = .pixelate(rect: rect, blockSize: size, randomize: randomize)
        default:
            break
        }
        return annotation
    }

    mutating func refitCanvas() {
        document.canvasSize = BackgroundMath.canvasSize(
            imageSize: imageSize, background: document.background, aspect: backgroundAspect
        )
    }
}

enum BackgroundMath {
    static func canvasSize(imageSize: CGSize, background: Document.Background?, aspect: Double?) -> CGSize {
        guard let background else { return imageSize }
        return BackgroundCompositor.layout(
            imageSize: imageSize, background: background, padding: background.resolvedPadding,
            aspectRatio: aspect.map { CGFloat($0) }
        ).canvas
    }

    static func imageFrame(for document: Document) -> CGRect {
        let size = document.baseImage.pixelSize
        guard let background = document.background else { return CGRect(origin: .zero, size: size) }
        let inner = CGRect(origin: .zero, size: document.canvasSize)
            .insetBy(dx: background.padding, dy: background.padding)
        let x: Double = switch background.alignment {
        case .left, .topLeft, .bottomLeft: inner.minX
        case .right, .topRight, .bottomRight: inner.maxX - size.width
        case .center, .top, .bottom: inner.midX - size.width / 2
        }
        let y: Double = switch background.alignment {
        case .top, .topLeft, .topRight: inner.minY
        case .bottom, .bottomLeft, .bottomRight: inner.maxY - size.height
        case .center, .left, .right: inner.midY - size.height / 2
        }
        return CGRect(origin: CGPoint(x: x, y: y), size: size)
    }

    static func balanced(_ insets: EffectsInsets) -> Balanced {
        let horizontal = side(insets.left, insets.right)
        let vertical = side(insets.top, insets.bottom)
        let padding: Double = if vertical != 0 {
            Double(min(insets.top, insets.bottom))
        } else if horizontal != 0 {
            Double(min(insets.left, insets.right))
        } else {
            Double((insets.top + insets.bottom + insets.left + insets.right) / 4)
        }
        let grid: [[Document.Alignment]] = [[.topLeft, .top, .topRight], [.left, .center, .right],
                                            [.bottomLeft, .bottom, .bottomRight]]
        let uniform = padding.rounded()
        let edges = EffectsInsets(top: max(insets.top, uniform).rounded(), left: max(insets.left, uniform).rounded(),
                                  bottom: max(insets.bottom, uniform).rounded(),
                                  right: max(insets.right, uniform).rounded())
        return Balanced(padding: uniform, alignment: grid[vertical + 1][horizontal + 1], edges: edges)
    }

    struct Balanced {
        var padding: Double
        var alignment: Document.Alignment
        var edges: EffectsInsets
    }

    private static func side(_ leading: CGFloat, _ trailing: CGFloat) -> Int {
        abs(leading - trailing) <= 1 ? 0 : (leading < trailing ? -1 : 1)
    }
}

enum ImageOps {
    struct Result {
        var image: CGImage
        var scale: Double = 1
        var map: (CGPoint) -> CGPoint
    }

    static func crop(_ image: CGImage, to rect: CGRect) -> Result? {
        let pixels = CropMath.pixelRect(rect, imageSize: CGSize(width: image.width, height: image.height))
        guard pixels.width >= 1, pixels.height >= 1, let cropped = image.cropping(to: pixels),
              let copy = draw(cropped, size: pixels.size, transform: .identity) else { return nil }
        return Result(image: copy) { CGPoint(x: $0.x - pixels.minX, y: $0.y - pixels.minY) }
    }

    static func rotate(_ image: CGImage, clockwise: Bool) -> Result? {
        let width = Double(image.width), height = Double(image.height)
        let transform = clockwise
            ? CGAffineTransform(a: 0, b: -1, c: 1, d: 0, tx: 0, ty: width)
            : CGAffineTransform(a: 0, b: 1, c: -1, d: 0, tx: height, ty: 0)
        guard let rotated = draw(image, size: CGSize(width: height, height: width), transform: transform) else {
            return nil
        }
        return Result(image: rotated) { point in
            clockwise ? CGPoint(x: height - point.y, y: point.x) : CGPoint(x: point.y, y: width - point.x)
        }
    }

    static func flip(_ image: CGImage, horizontal: Bool) -> Result? {
        let width = Double(image.width), height = Double(image.height)
        let transform = horizontal
            ? CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: width, ty: 0)
            : CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: height)
        guard let flipped = draw(image, size: CGSize(width: width, height: height), transform: transform) else {
            return nil
        }
        return Result(image: flipped) { point in
            horizontal ? CGPoint(x: width - point.x, y: point.y) : CGPoint(x: point.x, y: height - point.y)
        }
    }

    static func resize(_ image: CGImage, to size: CGSize) -> Result? {
        guard ResizeLimits.validate(size).size != nil else { return nil }
        let width = max(1, size.width.rounded()), height = max(1, size.height.rounded())
        let scaleX = width / Double(image.width), scaleY = height / Double(image.height)
        guard let resized = draw(image, size: CGSize(width: width, height: height),
                                 transform: CGAffineTransform(scaleX: scaleX, y: scaleY)) else { return nil }
        return Result(image: resized, scale: min(scaleX, scaleY)) { CGPoint(x: $0.x * scaleX, y: $0.y * scaleY) }
    }

    static func draw(_ image: CGImage, size: CGSize, transform: CGAffineTransform) -> CGImage? {
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: nil, width: Int(size.width), height: Int(size.height),
                                      bitsPerComponent: 8, bytesPerRow: 0, space: space,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        context.interpolationQuality = .high
        context.concatenate(transform)
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        return context.makeImage()
    }

    static func load(_ url: URL) -> (image: CGImage, scale: Double)? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }
        let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        let dpi = (properties?[kCGImagePropertyDPIWidth] as? Double) ?? 72
        return (image, max(1, (dpi / 72).rounded()))
    }
}
