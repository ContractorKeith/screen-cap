import CoreGraphics
import Foundation
import ScreenCapKit

protocol ScrollingFrameSource: Sendable {
    func captureArea(pointRect: CGRect) async throws -> CapturedImage
}

extension CaptureService: ScrollingFrameSource {}

enum ScrollingCaptureEnd {
    case image(CapturedImage, problem: String?, gapMarked: Bool)
    case failed(String)

    static let buildFailed = "The stitched image couldn't be built. Try a shorter capture."
}

@MainActor
final class ScrollingFrameCollector {
    private let source: any ScrollingFrameSource
    let region: CGRect
    let axis: ScrollAxis
    let maxLength: Int
    private(set) var stitcher: Stitcher?
    private(set) var lastFrame: CapturedImage?
    private(set) var failure: (any Error)?
    private(set) var lastFrameChanged = true
    private(set) var lastFrameChangedBeyondNoise = true
    private(set) var lastFrameIsBlank = false
    private(set) var hasGap = false
    private var lastPixels: Data?

    init(source: any ScrollingFrameSource, region: CGRect, axis: ScrollAxis, maxLength: Int) {
        self.source = source
        self.region = region
        self.axis = axis
        self.maxLength = maxLength
    }

    func grab(expectedStep: (CGFloat) -> (posted: Int, unit: Int)?) async -> Stitcher.AppendOutcome? {
        guard failure == nil else { return nil }
        let frame: CapturedImage
        do {
            frame = try await source.captureArea(pointRect: region)
        } catch {
            failure = error
            return nil
        }
        let active = stitcher ?? Stitcher(axis: axis, scale: frame.scale,
                                           maxLength: Int(CGFloat(maxLength) * frame.scale))
        stitcher = active
        lastFrame = frame
        let pixels = Self.pixels(of: frame)
        lastFrameChanged = pixels == nil || pixels != lastPixels
        lastFrameChangedBeyondNoise = Self.differ(pixels, lastPixels)
        lastFrameIsBlank = Self.isBlank(pixels)
        lastPixels = pixels
        let motion = expectedStep(frame.scale)
        await active.setExpectedStep(motion?.posted, unit: motion?.unit)
        let outcome = await active.append(frame: frame.cgImage)
        if case .gapDetected = outcome { hasGap = true }
        return outcome
    }

    func settle(tries: Int) async -> Bool {
        guard failure == nil else { return false }
        var previous: Data?
        for _ in 0..<tries {
            do {
                let pixels = Self.pixels(of: try await source.captureArea(pointRect: region))
                if let previous, let pixels, !Self.differ(previous, pixels) { return true }
                previous = pixels
            } catch {
                failure = error
                return false
            }
        }
        return true
    }

    func peekChanged() async -> Bool? {
        guard failure == nil else { return nil }
        do {
            let frame = try await source.captureArea(pointRect: region)
            return Self.differ(Self.pixels(of: frame), lastPixels)
        } catch {
            failure = error
            return nil
        }
    }

    static let noiseLevel: UInt8 = 8

    static func isBlank(_ pixels: Data?) -> Bool {
        guard let pixels, pixels.count >= 4 else { return false }
        return pixels.withUnsafeBytes { (bytes: UnsafeRawBufferPointer) -> Bool in
            for index in 4..<bytes.count {
                let (value, first) = (bytes[index], bytes[index % 4])
                if (value > first ? value - first : first - value) > noiseLevel { return false }
            }
            return true
        }
    }

    static func differ(_ one: Data?, _ other: Data?) -> Bool {
        guard let one, let other, one.count == other.count else { return true }
        return one.withUnsafeBytes { (first: UnsafeRawBufferPointer) -> Bool in
            other.withUnsafeBytes { (second: UnsafeRawBufferPointer) -> Bool in
                for index in 0..<first.count {
                    let (left, right) = (first[index], second[index])
                    if (left > right ? left - right : right - left) > noiseLevel { return true }
                }
                return false
            }
        }
    }

    private static func pixels(of frame: CapturedImage) -> Data? {
        frame.cgImage.dataProvider?.data as Data?
    }

    func finish() async -> ScrollingCaptureEnd? {
        let problem = failure.map { Self.describe($0) }
        guard let stitcher, let lastFrame else { return problem.map { .failed($0) } }
        let gapMarked = await stitcher.hasHeldFrame || hasGap
        guard let image = await stitcher.finish() else {
            return .failed(problem ?? ScrollingCaptureEnd.buildFailed)
        }
        let scale = lastFrame.scale
        let size = CGSize(width: CGFloat(image.width) / scale, height: CGFloat(image.height) / scale)
        let origin = CGPoint(x: region.minX, y: region.maxY - size.height)
        let captured = CapturedImage(cgImage: image, scale: scale, pointRect: CGRect(origin: origin, size: size),
                                     displayID: lastFrame.displayID)
        return .image(captured, problem: problem, gapMarked: gapMarked)
    }

    static func describe(_ error: any Error) -> String {
        (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
    }
}
