import Foundation
import ObjectiveC

nonisolated(unsafe) private var probeKey: UInt8 = 0

private final class ReleaseProbe {
    let continuation: AsyncStream<Void>.Continuation

    init(continuation: AsyncStream<Void>.Continuation) {
        self.continuation = continuation
    }

    deinit { continuation.yield() }
}

final class ReleaseWatch {
    private let releases: AsyncStream<Void>
    private let continuation: AsyncStream<Void>.Continuation
    private var watched = 0

    init() {
        (releases, continuation) = AsyncStream.makeStream(of: Void.self)
    }

    func watch(_ object: AnyObject) {
        watched += 1
        objc_setAssociatedObject(object, &probeKey, ReleaseProbe(continuation: continuation),
                                 .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
    }

    func allReleased() async {
        var remaining = watched
        guard remaining > 0 else { return }
        for await _ in releases {
            remaining -= 1
            if remaining == 0 { return }
        }
    }
}
