import AppKit

@MainActor
final class ScrollingDisplayWatcher {
    private let center: NotificationCenter
    private var observer: NSObjectProtocol?

    init(center: NotificationCenter) {
        self.center = center
    }

    func start(onChange: @escaping @MainActor () -> Void) {
        guard observer == nil else { return }
        observer = center.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { _ in
            MainActor.assumeIsolated { onChange() }
        }
    }

    func stop() {
        observer.map(center.removeObserver)
        observer = nil
    }
}
