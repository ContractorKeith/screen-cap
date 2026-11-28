import Foundation

extension Notification.Name {
    static let openAnnotateRequested = Notification.Name("ScreenCapOpenAnnotateRequested")
    static let pinRequested = Notification.Name("ScreenCapPinRequested")
    static let addQuickAccessOverlayRequested = Notification.Name("ScreenCapAddQuickAccessOverlayRequested")
    static let restoreRecentlyClosedRequested = Notification.Name("ScreenCapRestoreRecentlyClosedRequested")
}

enum AutomationKey {
    static let url = "url"
    static let rect = "rect"
    static let lineBreaks = "lineBreaks"
    static let start = "start"
    static let autoscroll = "autoscroll"
    static let recordID = "recordID"
}
