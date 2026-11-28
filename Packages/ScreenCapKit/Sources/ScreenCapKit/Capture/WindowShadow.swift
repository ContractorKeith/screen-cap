import CoreGraphics

public enum WindowShadow {
    public static func opaqueBounds(of image: CGImage) -> CGRect? {
        AlphaMap(image)?.bounds { $0 == 255 }
    }

    public static func shadowBounds(of image: CGImage) -> CGRect? {
        AlphaMap(image)?.bounds { $0 > 0 }
    }

    public static func fullSize(canvas: CGSize, body: CGRect, bodyPixels: CGSize) -> CGSize? {
        guard body.width > 0, body.height > 0 else { return nil }
        let scaleX = bodyPixels.width / body.width
        let scaleY = bodyPixels.height / body.height
        guard scaleX > 1.002 || scaleY > 1.002 else { return nil }
        func even(_ value: CGFloat) -> CGFloat { (value / 2).rounded(.up) * 2 }
        return CGSize(width: even(canvas.width * scaleX), height: even(canvas.height * scaleY))
    }

    public static func symmetricFrame(body: CGRect, shadow: CGRect) -> CGRect {
        let dx = max(body.minX - shadow.minX, shadow.maxX - body.maxX, 0)
        let dy = max(body.minY - shadow.minY, shadow.maxY - body.maxY, 0)
        return body.insetBy(dx: -dx, dy: -dy)
    }

    public static func trimmed(_ image: CGImage) -> CGImage? {
        guard let map = AlphaMap(image), let body = map.bounds({ $0 == 255 }),
              let shadow = map.bounds({ $0 > 0 }) else { return nil }
        let frame = symmetricFrame(body: body, shadow: shadow)
        guard frame != CGRect(x: 0, y: 0, width: image.width, height: image.height) else { return nil }
        let width = Int(frame.width), height = Int(frame.height)
        let space = image.colorSpace.flatMap { $0.model == .rgb ? $0 : nil } ?? CGColorSpace(name: CGColorSpace.sRGB)
        guard let space,
              let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        let origin = CGPoint(x: -frame.minX, y: frame.height + frame.minY - CGFloat(image.height))
        context.draw(image, in: CGRect(origin: origin, size: CGSize(width: image.width, height: image.height)))
        return context.makeImage()
    }
}

private struct AlphaMap {
    let width: Int
    let height: Int
    let alpha: [UInt8]

    init?(_ image: CGImage) {
        width = image.width
        height = image.height
        guard width > 0, height > 0,
              let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                                      bytesPerRow: width * 4, space: space,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
              let data = context.data else { return nil }
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        let bytes = data.assumingMemoryBound(to: UInt8.self)
        alpha = (0..<(width * height)).map { bytes[$0 * 4 + 3] }
    }

    func bounds(_ test: (UInt8) -> Bool) -> CGRect? {
        var minX = width, minY = height, maxX = -1, maxY = -1
        for row in 0..<height {
            for column in 0..<width where test(alpha[row * width + column]) {
                minX = min(minX, column)
                maxX = max(maxX, column)
                minY = min(minY, row)
                maxY = max(maxY, row)
            }
        }
        guard maxX >= 0 else { return nil }
        return CGRect(x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1)
    }
}
