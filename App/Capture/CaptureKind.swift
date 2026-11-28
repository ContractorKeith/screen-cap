import Foundation
import ScreenCapKit

enum CaptureKind: String, CaseIterable, Sendable {
    case area, window, fullscreen, previousArea, selfTimer, allInOne, scrolling, text

    var shortcut: CaptureShortcut {
        switch self {
        case .area, .allInOne, .text: .area
        case .window: .window
        case .fullscreen: .fullscreen
        case .previousArea: .previousArea
        case .selfTimer: .selfTimer
        case .scrolling: .scrolling
        }
    }

    var remembersArea: Bool {
        switch self {
        case .text, .scrolling: false
        case .area, .window, .fullscreen, .previousArea, .selfTimer, .allInOne: true
        }
    }

    var filenameKind: FilenameTemplate.Kind {
        switch self {
        case .window: .window
        case .fullscreen: .fullscreen
        case .scrolling: .scrolling
        case .area, .previousArea, .selfTimer, .allInOne, .text: .area
        }
    }
}

extension Notification.Name {
    static let scrollingCaptureRequested = Notification.Name("ScreenCapScrollingCaptureRequested")
    static let captureTextRequested = Notification.Name("ScreenCapCaptureTextRequested")
    static let openHistoryRequested = Notification.Name("ScreenCapOpenHistoryRequested")
    static let toggleOverlaysRequested = Notification.Name("ScreenCapToggleOverlaysRequested")
}
