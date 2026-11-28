import CoreGraphics

struct ContentWindow: Sendable {
    let id: CGWindowID
    let frame: CGRect
    let title: String?
    let appName: String?
    let bundleIdentifier: String?
    let processID: pid_t
    let layer: Int
    let isOnScreen: Bool
}

struct ScreenContent: Sendable {
    let displayIDs: [CGDirectDisplayID]
    let windows: [ContentWindow]
    let handle: any Sendable
}

struct DisplayShot: Sendable {
    let info: DisplayInfo
    let showsCursor: Bool
    let excludedBundleIdentifier: String?
    let exceptedWindowIDs: Set<CGWindowID>
}

struct WindowShot: Sendable {
    let id: CGWindowID
    let pixelWidth: Int
    let pixelHeight: Int
    let includeShadow: Bool
}

struct WindowMetrics: Sendable {
    let scale: CGFloat
    let pointSize: CGSize
}

struct StillImage: @unchecked Sendable {
    let cgImage: CGImage
}

protocol ScreenCaptureBackend: Sendable {
    func content() async throws -> ScreenContent
    func displayImage(_ shot: DisplayShot, in content: ScreenContent) async throws -> StillImage
    func windowMetrics(id: CGWindowID, in content: ScreenContent) async throws -> WindowMetrics
    func windowImage(_ shot: WindowShot, in content: ScreenContent) async throws -> StillImage
    func windowZOrder() -> [CGWindowID]
}
