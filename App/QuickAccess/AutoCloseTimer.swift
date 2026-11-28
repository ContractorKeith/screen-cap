import Foundation

struct AutoCloseTimer: Equatable {
    let duration: TimeInterval?
    private var banked: TimeInterval?
    private var runningSince: Date?

    init(seconds: Int?, now: Date) {
        duration = seconds.map { TimeInterval(max($0, 1)) }
        banked = duration
        runningSince = now
    }

    var isPaused: Bool { runningSince == nil }

    func remaining(at now: Date) -> TimeInterval? {
        guard let banked else { return nil }
        guard let runningSince else { return banked }
        return max(0, banked - now.timeIntervalSince(runningSince))
    }

    func isExpired(at now: Date) -> Bool {
        remaining(at: now).map { $0 <= 0 } ?? false
    }

    mutating func pause(at now: Date) {
        guard !isPaused else { return }
        banked = remaining(at: now)
        runningSince = nil
    }

    mutating func resume(at now: Date) {
        guard isPaused else { return }
        runningSince = now
    }

    mutating func restart(at now: Date) {
        banked = duration
        runningSince = now
    }
}
