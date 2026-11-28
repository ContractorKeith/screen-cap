import CoreGraphics
import ScreenCapKit

enum SelectionMode: Equatable {
    case area, window
}

enum AllInOneChoice: String, CaseIterable {
    case area, window, fullscreen, scrolling, text, timer

    var title: String {
        switch self {
        case .area: "Area"
        case .window: "Window"
        case .fullscreen: "Fullscreen"
        case .scrolling: "Scrolling"
        case .text: "Text"
        case .timer: "Timer"
        }
    }

    var remembersArea: Bool {
        switch self {
        case .area, .window, .fullscreen, .timer: true
        case .scrolling, .text: false
        }
    }

    var symbolName: String {
        switch self {
        case .area: "rectangle.dashed"
        case .window: "macwindow"
        case .fullscreen: "display"
        case .scrolling: "arrow.up.and.down.text.horizontal"
        case .text: "text.viewfinder"
        case .timer: "timer"
        }
    }
}

enum SelectionOutcome: Equatable {
    case area(CGRect)
    case window(ShareableWindow)
    case allInOne(AllInOneChoice, CGRect)
    case cancelled
}

struct SelectionOptions {
    var showsStill = true
    var showsCrosshair = true
    var magnifier: MagnifierSource = .frozenStill
    var showsMagnifier: Bool { magnifier != .off }
    var allInOne = false
    var startMode: SelectionMode = .area
    var previousRect: CGRect?
}

@MainActor
final class SelectionState {
    var mode: SelectionMode
    var rect: CGRect?
    var previousRect: CGRect?
    var mouse: CGPoint = .zero
    var dragStart: CGPoint?
    var lastSelection: CGRect?
    var lockedAspect: CGFloat?
    var fixedSize: CGSize?
    var hoveredWindow: ShareableWindow?
    var toolbarVisible = false

    init(mode: SelectionMode, previousRect: CGRect?) {
        self.mode = mode
        self.previousRect = previousRect
        self.lastSelection = previousRect
    }

    var isDragging: Bool { dragStart != nil }
}
