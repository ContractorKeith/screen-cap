import CoreGraphics
import ScreenCapKit

enum SwipeAction: Equatable {
    case dismiss
    case save
}

enum SwipeClassifier {
    static let threshold: CGFloat = 60

    static func fingerDelta(_ scrollingDelta: CGFloat, invertedFromDevice: Bool) -> CGFloat {
        invertedFromDevice ? scrollingDelta : -scrollingDelta
    }

    static func action(fingerDX: CGFloat, fingerDY: CGFloat, corner: ScreenCorner,
                       threshold: CGFloat = threshold) -> SwipeAction? {
        guard abs(fingerDX) >= threshold, abs(fingerDX) > abs(fingerDY) else { return nil }
        let towardEdge = corner.isLeft ? fingerDX < 0 : fingerDX > 0
        return towardEdge ? .save : .dismiss
    }
}

struct SwipeTracker: Equatable {
    private(set) var dx: CGFloat = 0
    private(set) var dy: CGFloat = 0

    mutating func add(dx: CGFloat, dy: CGFloat) {
        self.dx += dx
        self.dy += dy
    }

    func action(for corner: ScreenCorner) -> SwipeAction? {
        SwipeClassifier.action(fingerDX: dx, fingerDY: dy, corner: corner)
    }
}

struct SwipeGesture {
    struct Phase: OptionSet {
        let rawValue: Int
        static let began = Phase(rawValue: 1 << 0)
        static let changed = Phase(rawValue: 1 << 1)
        static let ended = Phase(rawValue: 1 << 2)
        static let cancelled = Phase(rawValue: 1 << 3)
        static let mayBegin = Phase(rawValue: 1 << 4)
    }

    enum Step: Equatable {
        case moved(CGFloat)
        case ended(SwipeTracker)
        case cancelled
    }

    private var tracker: SwipeTracker?

    mutating func handle(phase: Phase, isMomentum: Bool, dx: CGFloat, dy: CGFloat) -> [Step] {
        guard !isMomentum, !phase.isEmpty else { return [] }
        var steps: [Step] = []
        if phase.contains(.began) || tracker == nil { tracker = SwipeTracker() }
        if phase.contains(.changed) {
            tracker?.add(dx: dx, dy: dy)
            steps.append(.moved(tracker?.dx ?? 0))
        }
        if phase.contains(.cancelled) {
            tracker = nil
            steps.append(.cancelled)
        } else if phase.contains(.ended), let finished = tracker {
            tracker = nil
            steps.append(.ended(finished))
        }
        return steps
    }
}
