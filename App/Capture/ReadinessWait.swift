import Foundation

@MainActor
final class ReadinessWait {
    private let center: NotificationCenter
    private var continuation: CheckedContinuation<Bool, Never>?
    private var observer: NSObjectProtocol?
    private var timeoutTask: Task<Void, Never>?

    init(center: NotificationCenter = .default) {
        self.center = center
    }

    func wait(until isReady: @escaping @MainActor () -> Bool, on name: Notification.Name,
              object: AnyObject? = nil, timeout: Duration) async -> Bool {
        if isReady() { return true }
        return await withCheckedContinuation { continuation in
            self.continuation = continuation
            observer = center.addObserver(forName: name, object: object, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { if isReady() { self?.finish(true) } }
            }
            timeoutTask = Task { [weak self] in
                try? await Task.sleep(for: timeout)
                self?.finish(false)
            }
        }
    }

    private func finish(_ ready: Bool) {
        guard let continuation else { return }
        self.continuation = nil
        if let observer { center.removeObserver(observer) }
        observer = nil
        timeoutTask?.cancel()
        timeoutTask = nil
        continuation.resume(returning: ready)
    }
}
