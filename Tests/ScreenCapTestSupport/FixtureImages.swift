import CoreGraphics
import Foundation

public enum FixtureImages {
    public struct Unavailable: Error {
        public let what: String
    }

    public static func colorSpace() throws -> CGColorSpace {
        guard let space = CGColorSpace(name: CGColorSpace.sRGB) else { throw Unavailable(what: "sRGB color space") }
        return space
    }

    public static func context(width: Int, height: Int) throws -> CGContext {
        guard let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: try colorSpace(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { throw Unavailable(what: "\(width)x\(height) bitmap context") }
        return context
    }

    public static func image(from context: CGContext) throws -> CGImage {
        guard let image = context.makeImage() else { throw Unavailable(what: "image from bitmap context") }
        return image
    }

    public static func image(width: Int, height: Int, pixels: [UInt32]) throws -> CGImage {
        let data = pixels.withUnsafeBytes { Data($0) }
        guard let provider = CGDataProvider(data: data as CFData),
              let image = CGImage(
                width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4,
                space: try colorSpace(),
                bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent
              )
        else { throw Unavailable(what: "\(width)x\(height) pixel image") }
        return image
    }

    public static func cropped(_ image: CGImage, to rect: CGRect) throws -> CGImage {
        guard let crop = image.cropping(to: rect) else { throw Unavailable(what: "crop \(rect)") }
        return crop
    }
}
