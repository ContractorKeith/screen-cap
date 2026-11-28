import Foundation

extension Notification.Name {
    static let historyRecordsChanged = Notification.Name("ScreenCapHistoryRecordsChanged")
    static let focusQuickAccessRequested = Notification.Name("ScreenCapFocusQuickAccessRequested")
}

enum QuickAccessUserInfo {
    static let result = "result"
    static let fileURL = "fileURL"
    static let image = "image"
    static let recordID = "recordID"
}

enum QuickAccessPreferences {
    static let showAfterCaptureKey = "quickAccessShowAfterCapture"

    static var showAfterCapture: Bool {
        UserDefaults.standard.object(forKey: showAfterCaptureKey) as? Bool ?? true
    }
}

@MainActor
enum QuickAccessVisibility {
    static var isHidden = false
}
