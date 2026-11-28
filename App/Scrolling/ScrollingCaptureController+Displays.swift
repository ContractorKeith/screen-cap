import AppKit

extension ScrollingCaptureController {
    func watchDisplays() {
        guard displayObserver == nil else { return }
        displayObserver = notificationCenter.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.displaysChanged() }
        }
    }

    func unwatchDisplays() {
        displayObserver.map(notificationCenter.removeObserver)
        displayObserver = nil
    }
}

extension ScrollingCaptureController {
    static let displayChangedTitle = "Display changed, capture stopped"
    static let displayChangedProblem = "The display configuration changed during the scrolling capture."
}
