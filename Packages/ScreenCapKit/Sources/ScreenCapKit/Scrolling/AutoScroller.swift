import ApplicationServices
import CoreGraphics

@MainActor
public protocol ScrollEventPosting {
    var isTrusted: Bool { get }
    func postScroll(at point: CGPoint, axis: ScrollAxis, delta: Int)
}

public struct SystemScrollEventPoster: ScrollEventPosting {
    public init() {}

    public var isTrusted: Bool { AXIsProcessTrusted() }

    public func postScroll(at point: CGPoint, axis: ScrollAxis, delta: Int) {
        let amount = Int32(clamping: -delta)
        guard let event = CGEvent(
            scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 2,
            wheel1: axis == .vertical ? amount : 0, wheel2: axis == .horizontal ? amount : 0, wheel3: 0
        ) else { return }
        event.location = point
        event.post(tap: .cghidEventTap)
    }
}

public struct AutoScrollStopRule: Equatable, Sendable {
    public var noMovementLimit: Int
    private var stillFrames = 0

    public init(noMovementLimit: Int = 2) {
        self.noMovementLimit = noMovementLimit
    }

    public mutating func record(_ outcome: Stitcher.AppendOutcome,
                                frameChanged: Bool? = nil) -> AutoScroller.StopReason? {
        if outcome == .maxLengthReached { return .maxLengthReached }
        if let frameChanged {
            guard !frameChanged, outcome != .started else {
                stillFrames = 0
                return nil
            }
            stillFrames += 1
            return stillFrames >= noMovementLimit ? .endReached : nil
        }
        switch outcome {
        case .noMovement:
            stillFrames += 1
            return stillFrames >= noMovementLimit ? .endReached : nil
        case .started, .appended, .gapDetected, .maxLengthReached:
            stillFrames = 0
            return nil
        case .unrelated, .ambiguous:
            return nil
        }
    }
}

@MainActor
public final class AutoScroller {
    public enum StopReason: Equatable, Sendable {
        case endReached
        case maxLengthReached
        case cancelled
    }

    public enum State: Equatable, Sendable {
        case idle
        case scrolling
        case needsAccessibility
        case stopped(StopReason)
    }

    public private(set) var state: State = .idle
    public let axis: ScrollAxis
    public let step: Int
    private let poster: any ScrollEventPosting
    private var rule = AutoScrollStopRule()
    private var point = CGPoint.zero
    private var posted = 0

    public init(axis: ScrollAxis = .vertical, step: Int = 120,
                poster: any ScrollEventPosting = SystemScrollEventPoster()) {
        self.axis = axis
        self.step = step
        self.poster = poster
    }

    @discardableResult
    public func start(at point: CGPoint) -> State {
        guard state != .scrolling else { return state }
        guard poster.isTrusted else {
            state = .needsAccessibility
            return state
        }
        rule = AutoScrollStopRule()
        posted = 0
        self.point = point
        state = .scrolling
        return state
    }

    public func advance() {
        guard state == .scrolling else { return }
        poster.postScroll(at: point, axis: axis, delta: step)
        posted += step
    }

    public func nudge(by delta: Int) {
        guard state == .scrolling else { return }
        poster.postScroll(at: point, axis: axis, delta: delta)
    }

    public func takePostedDistance() -> Int {
        defer { posted = 0 }
        return posted
    }

    public func record(_ outcome: Stitcher.AppendOutcome, frameChanged: Bool? = nil) {
        guard state == .scrolling, let reason = rule.record(outcome, frameChanged: frameChanged) else { return }
        state = .stopped(reason)
    }

    public func cancel() {
        guard state == .scrolling else { return }
        state = .stopped(.cancelled)
    }
}
