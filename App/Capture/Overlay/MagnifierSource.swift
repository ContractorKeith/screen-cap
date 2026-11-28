import AppKit
import ScreenCapKit
import ScreenCaptureKit

enum MagnifierSource: Equatable {
    case off
    case frozenStill
    case live
}

struct OverlaySources: Equatable {
    let freezes: Bool
    let magnifier: MagnifierSource

    init(kind: CaptureMode, freezeScreen: Bool, showMagnifier: Bool) {
        freezes = freezeScreen && kind != .selfTimer
        magnifier = showMagnifier ? (freezes ? .frozenStill : .live) : .off
    }
}

struct LiveSampleThrottle {
    var interval: TimeInterval = 1.0 / 20
    private(set) var inFlight = false
    private(set) var lastStart: TimeInterval = -.infinity

    mutating func begin(now: TimeInterval) -> Bool {
        guard !inFlight, now - lastStart >= interval else { return false }
        inFlight = true
        lastStart = now
        return true
    }

    mutating func end() { inFlight = false }
}

enum LiveSample {
    static let movementSlack: CGFloat = 9
    static let side = sideCovering(radius: Magnifier.radius)

    static func sideCovering(radius: Int) -> CGFloat {
        CGFloat(radius * 2 + 1) + movementSlack
    }

    static func rect(around point: CGPoint, in display: CGRect, side: CGFloat = side) -> CGRect? {
        guard point.x.isFinite, point.y.isFinite else { return nil }
        let half = (side / 2).rounded(.down)
        let square = CGRect(x: point.x.rounded(.down) - half, y: point.y.rounded(.down) - half,
                            width: side, height: side)
        let clipped = square.intersection(display)
        return clipped.isNull || clipped.width < 1 || clipped.height < 1 ? nil : clipped
    }
}

protocol PixelSampler: Sendable {
    func sample(pointRect: CGRect, display: DisplayInfo) async -> CapturedImage?
}

actor ScreenPixelSampler: PixelSampler {
    private let excludedBundleIdentifier: String?
    private var content: UncheckedSendable<SCShareableContent>?

    init(excludedBundleIdentifier: String? = Bundle.main.bundleIdentifier ?? ScreenCapKit.bundleIdentifier) {
        self.excludedBundleIdentifier = excludedBundleIdentifier
    }

    func sample(pointRect: CGRect, display: DisplayInfo) async -> CapturedImage? {
        do {
            let content = try await shareableContent()
            return try await Self.capture(
                content: content, excludedBundleIdentifier: excludedBundleIdentifier,
                pointRect: pointRect, display: display
            )
        } catch {
            return nil
        }
    }

    private func shareableContent() async throws -> UncheckedSendable<SCShareableContent> {
        if let content { return content }
        let fresh = try await Self.fetchShareableContent()
        content = fresh
        return fresh
    }

    private nonisolated static func fetchShareableContent() async throws -> UncheckedSendable<SCShareableContent> {
        UncheckedSendable(try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true))
    }

    private nonisolated static func capture(
        content: UncheckedSendable<SCShareableContent>, excludedBundleIdentifier: String?,
        pointRect: CGRect, display: DisplayInfo
    ) async throws -> CapturedImage? {
        let content = content.value
        guard let screen = content.displays.first(where: { $0.displayID == display.id }) else { return nil }
        let own = content.applications.filter { $0.bundleIdentifier == excludedBundleIdentifier }
        let filter = SCContentFilter(display: screen, excludingApplications: own, exceptingWindows: [])
        let config = SCStreamConfiguration()
        config.sourceRect = CGRect(x: pointRect.minX - display.frame.minX, y: display.frame.maxY - pointRect.maxY,
                                   width: pointRect.width, height: pointRect.height)
        config.width = max(Int((pointRect.width * display.backingScale).rounded()), 1)
        config.height = max(Int((pointRect.height * display.backingScale).rounded()), 1)
        config.captureResolution = .best
        config.showsCursor = false
        let image = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
        return CapturedImage(cgImage: image, scale: display.backingScale, pointRect: pointRect,
                             displayID: display.id)
    }
}

private struct UncheckedSendable<Value>: @unchecked Sendable {
    let value: Value
    init(_ value: Value) { self.value = value }
}
