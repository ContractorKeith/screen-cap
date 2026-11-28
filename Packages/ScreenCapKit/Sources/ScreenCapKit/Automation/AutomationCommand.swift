import Foundation

public enum AutomationCommand: Equatable, Sendable {
    case allInOne(region: Region?)
    case captureArea(region: Region?, action: AfterCaptureAction?)
    case capturePreviousArea(action: AfterCaptureAction?)
    case captureFullscreen(action: AfterCaptureAction?)
    case captureWindow(action: AfterCaptureAction?)
    case selfTimer(action: AfterCaptureAction?)
    case scrollingCapture(region: Region?, start: Bool, autoscroll: Bool)
    case captureText(source: TextSource?, lineBreaks: Bool)
    case openAnnotate(file: URL?)
    case pin(file: URL?)
    case openFromClipboard
    case openHistory
    case restoreRecentlyClosed
    case addQuickAccessOverlay(file: URL)
    case toggleDesktopIcons
    case hideDesktopIcons
    case showDesktopIcons
    case openSettings(tab: SettingsTab?)

    public enum TextSource: Equatable, Sendable {
        case file(URL)
        case region(Region)
    }

    public enum SettingsTab: String, CaseIterable, Sendable {
        case general, shortcuts
        case quickAccess = "quickaccess"
        case screenshots, scrolling, text, annotate, wallpaper, advanced, about
    }

    public var name: String {
        switch self {
        case .allInOne: "all-in-one"
        case .captureArea: "capture-area"
        case .capturePreviousArea: "capture-previous-area"
        case .captureFullscreen: "capture-fullscreen"
        case .captureWindow: "capture-window"
        case .selfTimer: "self-timer"
        case .scrollingCapture: "scrolling-capture"
        case .captureText: "capture-text"
        case .openAnnotate: "open-annotate"
        case .pin: "pin"
        case .openFromClipboard: "open-from-clipboard"
        case .openHistory: "open-history"
        case .restoreRecentlyClosed: "restore-recently-closed"
        case .addQuickAccessOverlay: "add-quick-access-overlay"
        case .toggleDesktopIcons: "toggle-desktop-icons"
        case .hideDesktopIcons: "hide-desktop-icons"
        case .showDesktopIcons: "show-desktop-icons"
        case .openSettings: "open-settings"
        }
    }
}

public struct Region: Equatable, Sendable {
    public var x: Double
    public var y: Double
    public var width: Double
    public var height: Double
    public var display: Int

    public init(x: Double, y: Double, width: Double, height: Double, display: Int = 1) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
        self.display = display
    }
}
