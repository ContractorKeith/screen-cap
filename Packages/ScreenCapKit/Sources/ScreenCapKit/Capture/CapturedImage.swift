import CoreGraphics
import Foundation

public struct CapturedImage: @unchecked Sendable {
    public let cgImage: CGImage
    public let pixelSize: CGSize
    public let scale: CGFloat
    public let pointRect: CGRect
    public let displayID: CGDirectDisplayID?

    public init(cgImage: CGImage, scale: CGFloat, pointRect: CGRect, displayID: CGDirectDisplayID?) {
        self.cgImage = cgImage
        self.pixelSize = CGSize(width: cgImage.width, height: cgImage.height)
        self.scale = scale
        self.pointRect = pointRect
        self.displayID = displayID
    }

    public func cropped(toGlobalPoints rect: CGRect) -> CapturedImage? {
        let clipped = pointRect.intersection(rect.standardized)
        guard !clipped.isNull, clipped.width > 0, clipped.height > 0 else { return nil }
        let local = DisplayInfo(id: displayID ?? 0, frame: pointRect, backingScale: scale)
        let pixelRect = local.pixelRect(forGlobalPoints: clipped)
        guard let image = ImageCropper.crop(cgImage, pixelRect: pixelRect) else { return nil }
        return CapturedImage(cgImage: image, scale: scale, pointRect: clipped, displayID: displayID)
    }
}

public struct ShareableWindow: Sendable, Hashable, Identifiable {
    public let id: CGWindowID
    public let frame: CGRect
    public let title: String?
    public let appName: String?
    public let bundleIdentifier: String?
    public let processID: pid_t
    public let layer: Int

    public init(
        id: CGWindowID,
        frame: CGRect,
        title: String?,
        appName: String?,
        bundleIdentifier: String?,
        processID: pid_t,
        layer: Int
    ) {
        self.id = id
        self.frame = frame
        self.title = title
        self.appName = appName
        self.bundleIdentifier = bundleIdentifier
        self.processID = processID
        self.layer = layer
    }

    public static func orderedFrontToBack(_ windows: [ShareableWindow], zOrder: [CGWindowID]) -> [ShareableWindow] {
        let rank = Dictionary(zOrder.enumerated().map { ($1, $0) }, uniquingKeysWith: { first, _ in first })
        return windows.enumerated()
            .sorted { lhs, rhs in
                let left = rank[lhs.element.id] ?? Int.max
                let right = rank[rhs.element.id] ?? Int.max
                return left != right ? left < right : lhs.offset < rhs.offset
            }
            .map(\.element)
    }

    public static func topmost(at point: CGPoint, in windows: [ShareableWindow]) -> ShareableWindow? {
        windows.first { $0.frame.contains(point) }
    }
}

public enum CaptureError: Error, Equatable {
    case displayNotFound(CGDirectDisplayID)
    case windowNotFound(CGWindowID)
    case areaOffScreen(CGRect)
}

extension CaptureError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .displayNotFound: "That display is no longer available."
        case .windowNotFound: "That window is no longer on screen."
        case .areaOffScreen: "The selected area isn't on any display."
        }
    }
}
