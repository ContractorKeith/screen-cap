import AppKit
import ScreenCaptureKit

struct ScreenCaptureKitBackend: ScreenCaptureBackend {
    func content() async throws -> ScreenContent {
        let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
        let windows = content.windows.map { window in
            let app = window.owningApplication
            return ContentWindow(
                id: window.windowID,
                frame: window.frame,
                title: window.title,
                appName: app?.applicationName,
                bundleIdentifier: app?.bundleIdentifier,
                processID: app?.processID ?? 0,
                layer: window.windowLayer,
                isOnScreen: window.isOnScreen
            )
        }
        return ScreenContent(
            displayIDs: content.displays.map(\.displayID), windows: windows, handle: Unchecked(content)
        )
    }

    func displayImage(_ shot: DisplayShot, in content: ScreenContent) async throws -> StillImage {
        let shareable = try await resolve(content)
        guard let display = shareable.displays.first(where: { $0.displayID == shot.info.id }) else {
            throw CaptureError.displayNotFound(shot.info.id)
        }
        let excludedApps = shareable.applications.filter {
            shot.excludedBundleIdentifier != nil && $0.bundleIdentifier == shot.excludedBundleIdentifier
        }
        let exceptedWindows = shareable.windows.filter { shot.exceptedWindowIDs.contains($0.windowID) }
        let filter = SCContentFilter(
            display: display, excludingApplications: excludedApps, exceptingWindows: exceptedWindows
        )
        let config = SCStreamConfiguration()
        let pixelSize = shot.info.pixelSize
        config.width = Int(pixelSize.width)
        config.height = Int(pixelSize.height)
        config.captureResolution = .best
        config.showsCursor = shot.showsCursor
        let image = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
        return StillImage(cgImage: image)
    }

    func windowMetrics(id: CGWindowID, in content: ScreenContent) async throws -> WindowMetrics {
        let filter = SCContentFilter(desktopIndependentWindow: try await window(id, in: content))
        return WindowMetrics(scale: CGFloat(filter.pointPixelScale), pointSize: filter.contentRect.size)
    }

    func windowImage(_ shot: WindowShot, in content: ScreenContent) async throws -> StillImage {
        let filter = SCContentFilter(desktopIndependentWindow: try await window(shot.id, in: content))
        let config = SCStreamConfiguration()
        config.width = shot.pixelWidth
        config.height = shot.pixelHeight
        config.captureResolution = .best
        config.ignoreShadowsSingleWindow = !shot.includeShadow
        config.showsCursor = false
        let image = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
        return StillImage(cgImage: image)
    }

    func windowZOrder() -> [CGWindowID] {
        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        let list = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] ?? []
        return list.compactMap { ($0[kCGWindowNumber as String] as? NSNumber)?.uint32Value }
    }

    private func resolve(_ content: ScreenContent) async throws -> SCShareableContent {
        if let held = content.handle as? Unchecked<SCShareableContent> { return held.value }
        return try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
    }

    private func window(_ id: CGWindowID, in content: ScreenContent) async throws -> SCWindow {
        guard let window = try await resolve(content).windows.first(where: { $0.windowID == id }) else {
            throw CaptureError.windowNotFound(id)
        }
        return window
    }
}

private struct Unchecked<Value>: @unchecked Sendable {
    let value: Value
    init(_ value: Value) { self.value = value }
}
