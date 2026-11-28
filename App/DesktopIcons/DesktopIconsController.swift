import AppKit
import QuartzCore

@MainActor
final class DesktopIconsController {
    enum Change: Equatable, Sendable {
        case hide, show, toggle
    }

    static let coverLevel = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)

    static let coverVisibilityTimeout = Duration.milliseconds(300)

    private(set) var isHidden = false
    private var isTemporary = false
    private var covers: [NSWindow] = []
    private var observers: [NSObjectProtocol] = []

    var coverWindowIDs: Set<CGWindowID> {
        Set(covers.map { CGWindowID($0.windowNumber) })
    }

    func apply(_ change: Change) {
        switch change {
        case .hide: hide()
        case .show: show()
        case .toggle:
            if isHidden && !isTemporary { show() } else { hide() }
        }
    }

    func hide() {
        isTemporary = false
        guard !isHidden else { return }
        isHidden = true
        rebuildCovers()
        observeChanges()
        appLog.notice("Desktop icons hidden on \(self.covers.count) screen(s)")
    }

    func show() {
        isTemporary = false
        guard isHidden else { return }
        isHidden = false
        covers.forEach { $0.orderOut(nil) }
        covers.removeAll()
        observers.forEach { NotificationCenter.default.removeObserver($0) }
        observers.forEach { NSWorkspace.shared.notificationCenter.removeObserver($0) }
        observers.removeAll()
        appLog.notice("Desktop icons shown")
    }

    func waitUntilCoversVisible() async {
        CATransaction.flush()
        for cover in covers {
            let visible = await ReadinessWait().wait(
                until: { [weak cover] in cover?.occlusionState.contains(.visible) == true },
                on: NSWindow.didChangeOcclusionStateNotification, object: cover,
                timeout: Self.coverVisibilityTimeout
            )
            if !visible { appLog.notice("A desktop cover never became visible; capturing anyway") }
        }
    }

    func beginTemporaryHide() -> Bool {
        guard !isHidden else { return false }
        hide()
        isTemporary = true
        return true
    }

    func endTemporaryHide() {
        if isTemporary { show() }
    }

    private func rebuildCovers() {
        covers.forEach { $0.orderOut(nil) }
        covers = NSScreen.screens.map(Self.makeCover)
        covers.forEach { $0.orderFront(nil) }
    }

    private static func makeCover(for screen: NSScreen) -> NSWindow {
        let window = NSWindow(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.setFrame(screen.frame, display: false)
        window.level = coverLevel
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenNone]
        window.isReleasedWhenClosed = false
        window.hasShadow = false
        window.ignoresMouseEvents = true
        window.animationBehavior = .none
        window.title = "Desktop Cover"
        let view = NSView(frame: CGRect(origin: .zero, size: screen.frame.size))
        view.wantsLayer = true
        Self.drawWallpaper(of: screen, into: view)
        window.contentView = view
        return window
    }

    private static func drawWallpaper(of screen: NSScreen, into view: NSView) {
        let workspace = NSWorkspace.shared
        let options = workspace.desktopImageOptions(for: screen) ?? [:]
        let fill = options[.fillColor] as? NSColor ?? .black
        view.layer?.backgroundColor = fill.cgColor
        guard let url = workspace.desktopImageURL(for: screen), let image = NSImage(contentsOf: url) else { return }
        view.layer?.contents = image.cgImage(forProposedRect: nil, context: nil, hints: nil)
        let scaling = (options[.imageScaling] as? NSNumber).flatMap { NSImageScaling(rawValue: $0.uintValue) }
        let clips = (options[.allowClipping] as? NSNumber)?.boolValue ?? true
        view.layer?.contentsGravity = switch scaling {
        case .scaleAxesIndependently: .resize
        case .scaleNone: .center
        case .scaleProportionallyDown: .resizeAspect
        default: clips ? .resizeAspectFill : .resizeAspect
        }
    }

    private func observeChanges() {
        let rebuild: @Sendable (Notification) -> Void = { [weak self] _ in
            MainActor.assumeIsolated { if self?.isHidden == true { self?.rebuildCovers() } }
        }
        observers = [
            NotificationCenter.default.addObserver(
                forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main, using: rebuild
            ),
            NSWorkspace.shared.notificationCenter.addObserver(
                forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main, using: rebuild
            )
        ]
    }
}
