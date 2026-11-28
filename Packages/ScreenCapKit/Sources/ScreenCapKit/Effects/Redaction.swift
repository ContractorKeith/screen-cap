import CoreGraphics
import CoreImage
import Foundation

public enum Redaction {
    public enum BlurMode: Sendable {
        case smooth
        case secure
    }

    static let softwareRendererVariable = "SCREENCAP_SOFTWARE_RENDERER"
    static let colorJitter = 32
    static let secureBlockFraction = 0.4
    static let minimumSecureBlock = 8

    public static func secureBlockSize(requested: Int, rect: CGRect, imageSize: CGSize) -> Int {
        let clipped = rect.integral.intersection(CGRect(origin: .zero, size: imageSize))
        guard !clipped.isNull, !clipped.isEmpty else { return max(requested, minimumSecureBlock) }
        let shortSide = Double(min(clipped.width, clipped.height))
        let relative = Int((shortSide * secureBlockFraction).rounded(.up))
        return max(requested, minimumSecureBlock, relative)
    }

    public static func pixelate(
        _ image: CGImage,
        rect: CGRect,
        blockSize: Int,
        randomize: Bool,
        seed: UInt64 = UInt64.random(in: 0...UInt64.max)
    ) throws -> CGImage {
        let bitmap = try EffectsBitmap(image: image)
        guard let region = clip(rect, to: bitmap) else { return image }
        var rng = EffectsRandom(seed: seed)
        guard randomize else {
            pixelatePass(region, block: max(1, blockSize), randomize: false, in: bitmap, rng: &rng)
            return try bitmap.makeImage()
        }
        let size = CGSize(width: bitmap.width, height: bitmap.height)
        let block = secureBlockSize(requested: blockSize, rect: rect, imageSize: size)
        pixelatePass(region, block: block, randomize: true, in: bitmap, rng: &rng)
        pixelatePass(region, block: block, randomize: true, in: bitmap, rng: &rng)
        return try bitmap.makeImage()
    }

    private static func pixelatePass(
        _ region: PixelRect, block: Int, randomize: Bool, in bitmap: EffectsBitmap, rng: inout EffectsRandom
    ) {
        let phaseX = randomize ? rng.int(in: 0...(block - 1)) : 0
        let phaseY = randomize ? rng.int(in: 0...(block - 1)) : 0

        var blockY = region.minY - phaseY
        while blockY < region.maxY {
            var blockX = region.minX - phaseX
            while blockX < region.maxX {
                let cell = PixelRect(minX: blockX, minY: blockY, maxX: blockX + block, maxY: blockY + block)
                    .intersection(region)
                var sample = cell
                if randomize {
                    let shifted = cell.offsetBy(
                        dx: rng.int(in: -block / 2...block / 2), dy: rng.int(in: -block / 2...block / 2)
                    ).intersection(region)
                    if !shifted.isEmpty { sample = shifted }
                }
                var color = average(of: sample, in: bitmap)
                if randomize { color = jitter(color, using: &rng) }
                fill(cell, with: color, in: bitmap)
                blockX += block
            }
            blockY += block
        }
    }

    public static func blur(
        _ image: CGImage,
        rect: CGRect,
        radius: CGFloat,
        mode: BlurMode,
        seed: UInt64 = UInt64.random(in: 0...UInt64.max)
    ) throws -> CGImage {
        guard mode == .secure else { return try gaussianBlur(image, rect: rect, radius: radius) }
        let size = CGSize(width: image.width, height: image.height)
        let block = secureBlockSize(requested: Int(radius.rounded()), rect: rect, imageSize: size)
        let pixelated = try pixelate(image, rect: rect, blockSize: block, randomize: true, seed: seed)
        return try gaussianBlur(pixelated, rect: rect, radius: max(radius, CGFloat(block) / 4))
    }

    private static func gaussianBlur(_ image: CGImage, rect: CGRect, radius: CGFloat) throws -> CGImage {
        let bounds = CGRect(x: 0, y: 0, width: image.width, height: image.height)
        let clipped = rect.integral.intersection(bounds)
        guard !clipped.isEmpty, radius > 0 else { return image }
        let region = CGRect(
            x: clipped.minX, y: bounds.height - clipped.maxY, width: clipped.width, height: clipped.height
        )
        let input = CIImage(cgImage: image)
        let blurred = input.cropped(to: region)
            .clampedToExtent()
            .applyingGaussianBlur(sigma: Double(radius))
            .cropped(to: region)
        let context = CIContext(options: blurContextOptions())
        guard let rendered = context.createCGImage(blurred, from: region) else {
            throw EffectsError.imageCreationFailed
        }
        let bitmap = try EffectsBitmap(image: image)
        bitmap.context.setBlendMode(.copy)
        bitmap.context.draw(rendered, in: bitmap.cgRect(clipped))
        return try bitmap.makeImage()
    }

    static func blurContextOptions(
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) -> [CIContextOption: Any] {
        var options: [CIContextOption: Any] = [.workingColorSpace: EffectsBitmap.colorSpace]
        if environment[softwareRendererVariable] == "1" || environment["CI"] != nil {
            options[.useSoftwareRenderer] = true
        }
        return options
    }

    private static func clip(_ rect: CGRect, to bitmap: EffectsBitmap) -> PixelRect? {
        let bounds = CGRect(x: 0, y: 0, width: bitmap.width, height: bitmap.height)
        let clipped = rect.integral.intersection(bounds)
        guard !clipped.isNull, !clipped.isEmpty else { return nil }
        return PixelRect(
            minX: Int(clipped.minX), minY: Int(clipped.minY), maxX: Int(clipped.maxX), maxY: Int(clipped.maxY)
        )
    }

    private static func average(of rect: PixelRect, in bitmap: EffectsBitmap) -> [Int] {
        var sums = [0, 0, 0, 0]
        let pixels = bitmap.pixels
        for row in rect.minY..<rect.maxY {
            for column in rect.minX..<rect.maxX {
                let index = bitmap.offset(x: column, y: row)
                for channel in 0..<4 { sums[channel] += Int(pixels[index + channel]) }
            }
        }
        let count = max(1, rect.area)
        return sums.map { ($0 + count / 2) / count }
    }

    private static func jitter(_ color: [Int], using rng: inout EffectsRandom) -> [Int] {
        let alpha = color[3]
        return (0..<3).map { channel in
            min(alpha, max(0, color[channel] + rng.int(in: -colorJitter...colorJitter)))
        } + [alpha]
    }

    private static func fill(_ rect: PixelRect, with color: [Int], in bitmap: EffectsBitmap) {
        let pixels = bitmap.pixels
        for row in rect.minY..<rect.maxY {
            for column in rect.minX..<rect.maxX {
                let index = bitmap.offset(x: column, y: row)
                for channel in 0..<4 { pixels[index + channel] = UInt8(color[channel]) }
            }
        }
    }
}

struct PixelRect: Equatable {
    var minX: Int
    var minY: Int
    var maxX: Int
    var maxY: Int

    var isEmpty: Bool { maxX <= minX || maxY <= minY }
    var area: Int { isEmpty ? 0 : (maxX - minX) * (maxY - minY) }

    func intersection(_ other: PixelRect) -> PixelRect {
        PixelRect(
            minX: max(minX, other.minX), minY: max(minY, other.minY),
            maxX: min(maxX, other.maxX), maxY: min(maxY, other.maxY)
        )
    }

    func offsetBy(dx: Int, dy: Int) -> PixelRect {
        PixelRect(minX: minX + dx, minY: minY + dy, maxX: maxX + dx, maxY: maxY + dy)
    }
}
