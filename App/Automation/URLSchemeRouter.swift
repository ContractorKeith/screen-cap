import AppKit
import Foundation
import ScreenCapKit

@MainActor
protocol AutomationHandling: AnyObject {
    func capture(_ kind: CaptureMode, rect: CGRect?, action: AfterCaptureAction?)
    func captureText(rect: CGRect, lineBreaks: Bool)
    func scrollingCapture(rect: CGRect, start: Bool, autoscroll: Bool)
    func post(_ name: Notification.Name, userInfo: [String: Any])
    func openFromClipboard()
    func openSettings(tab: AutomationCommand.SettingsTab?)
    func desktopIcons(_ change: DesktopIconsController.Change)
    func showError(_ message: String)
}

@MainActor
final class URLSchemeRouter {
    private let handler: AutomationHandling
    private let parser: URLSchemeParser
    private let displayFrames: @MainActor () -> [CGRect]

    init(
        handler: AutomationHandling,
        parser: URLSchemeParser = URLSchemeParser(),
        displayFrames: @escaping @MainActor () -> [CGRect]
    ) {
        self.handler = handler
        self.parser = parser
        self.displayFrames = displayFrames
    }

    enum Incoming: Equatable {
        case document(URL)
        case automation(URL)
    }

    static func classify(_ url: URL) -> Incoming {
        url.isFileURL ? .document(url) : .automation(url)
    }

    func open(_ url: URL) {
        if case let .document(file) = Self.classify(url) {
            handler.post(.openAnnotateRequested, userInfo: [AutomationKey.url: file])
            return
        }
        do {
            route(try parser.parse(url))
        } catch {
            let message = (error as? LocalizedError)?.errorDescription ?? String(describing: error)
            handler.showError("\(url.absoluteString)\n\(message)")
        }
    }

    // swiftlint:disable:next cyclomatic_complexity
    func route(_ command: AutomationCommand) {
        switch command {
        case let .allInOne(region):
            capture(.allInOne, region: region, action: nil)
        case let .captureArea(region, action):
            capture(.area, region: region, action: action)
        case let .capturePreviousArea(action):
            handler.capture(.previousArea, rect: nil, action: action)
        case let .captureFullscreen(action):
            handler.capture(.fullscreen, rect: nil, action: action)
        case let .captureWindow(action):
            handler.capture(.window, rect: nil, action: action)
        case let .selfTimer(action):
            handler.capture(.selfTimer, rect: nil, action: action)
        case let .scrollingCapture(region, start, autoscroll):
            scrolling(region: region, start: start, autoscroll: autoscroll)
        case let .captureText(source, lineBreaks):
            captureText(source, lineBreaks: lineBreaks)
        case let .openAnnotate(file):
            handler.post(.openAnnotateRequested, userInfo: Self.fileInfo(file))
        case let .pin(file):
            handler.post(.pinRequested, userInfo: Self.fileInfo(file))
        case let .addQuickAccessOverlay(file):
            handler.post(.addQuickAccessOverlayRequested, userInfo: [AutomationKey.url: file])
        case .openFromClipboard:
            handler.openFromClipboard()
        case .openHistory:
            handler.post(.openHistoryRequested, userInfo: [:])
        case .restoreRecentlyClosed:
            handler.post(.restoreRecentlyClosedRequested, userInfo: [:])
        case .toggleDesktopIcons:
            handler.desktopIcons(.toggle)
        case .hideDesktopIcons:
            handler.desktopIcons(.hide)
        case .showDesktopIcons:
            handler.desktopIcons(.show)
        case let .openSettings(tab):
            handler.openSettings(tab: tab)
        }
    }

    private func capture(_ kind: CaptureMode, region: Region?, action: AfterCaptureAction?) {
        guard let region else {
            handler.capture(kind, rect: nil, action: action)
            return
        }
        guard let rect = globalRect(region) else { return }
        handler.capture(kind, rect: rect, action: action)
    }

    private func scrolling(region: Region?, start: Bool, autoscroll: Bool) {
        guard let region else {
            handler.capture(.scrolling, rect: nil, action: nil)
            return
        }
        guard let rect = globalRect(region) else { return }
        handler.scrollingCapture(rect: rect, start: start, autoscroll: autoscroll)
    }

    private func captureText(_ source: AutomationCommand.TextSource?, lineBreaks: Bool) {
        switch source {
        case nil:
            handler.capture(.text, rect: nil, action: nil)
        case let .file(url):
            handler.post(.captureTextRequested, userInfo: [
                AutomationKey.url: url, AutomationKey.lineBreaks: lineBreaks
            ])
        case let .region(region):
            guard let rect = globalRect(region) else { return }
            handler.captureText(rect: rect, lineBreaks: lineBreaks)
        }
    }

    private func globalRect(_ region: Region) -> CGRect? {
        let frames = displayFrames()
        if let rect = RegionMapper.globalRect(for: region, displayFrames: frames) { return rect }
        if frames.indices.contains(region.display - 1) {
            handler.showError(Self.outsideDisplayMessage(region, frame: frames[region.display - 1]))
        } else {
            handler.showError("Display \(region.display) not found (\(frames.count) connected).")
        }
        return nil
    }

    static func outsideDisplayMessage(_ region: Region, frame: CGRect) -> String {
        func num(_ value: Double) -> String { value.formatted(.number.grouping(.never)) }
        return "The region \(num(region.x)),\(num(region.y)) \(num(region.width))×\(num(region.height)) "
            + "doesn't fit inside display \(region.display) "
            + "(\(num(frame.width))×\(num(frame.height)) points)."
    }

    private static func fileInfo(_ file: URL?) -> [String: Any] {
        file.map { [AutomationKey.url: $0] } ?? [:]
    }
}
