import CoreGraphics
import ScreenCapKit

@MainActor
final class ScrollingFrameLoop {
    struct Frame: Equatable {
        let outcome: Stitcher.AppendOutcome
        let changed: Bool
    }

    let collector: ScrollingFrameCollector
    let scroller: AutoScroller
    let settle: Duration
    private var stillFrames = 0
    private var blankFrames = 0
    static let blankFramesToEnd = 8
    private var unplacedDistance = 0

    init(collector: ScrollingFrameCollector, scroller: AutoScroller, settle: Duration) {
        self.collector = collector
        self.scroller = scroller
        self.settle = settle
    }

    func next(record: (Frame) -> Bool) async -> Frame? {
        guard let frame = await capture() else { return nil }
        if record(frame) { scroller.advance() }
        return frame
    }

    private func capture() async -> Frame? {
        let scrolling = scroller.state == .scrolling
        let posted = scrolling ? scroller.takePostedDistance() : 0
        unplacedDistance = scrolling ? unplacedDistance + posted : 0
        if posted > 0, await !collector.settle(tries: Self.settleTries) { return nil }
        guard let outcome = await grab() else { return nil }
        var frame = Frame(outcome: outcome, changed: moved(outcome))
        if scrolling, !frame.changed, collector.lastFrameIsBlank, blankFrames < Self.blankFramesToEnd {
            blankFrames += 1
            frame = Frame(outcome: outcome, changed: true)
        } else if frame.changed || !collector.lastFrameIsBlank {
            blankFrames = 0
        }
        stillFrames = frame.changed ? 0 : stillFrames + 1
        if scrolling, stillFrames >= ScrollingSession.stillFramesToEnd, outcome != .maxLengthReached {
            switch await probe() {
            case nil: return nil
            case .end?: break
            case let .moved(later)?:
                frame = later
                stillFrames = 0
            }
        }
        return frame
    }

    private enum Probe {
        case end
        case moved(Frame)
    }

    private func probe() async -> Probe? {
        scroller.nudge(by: -scroller.step)
        try? await Task.sleep(for: settle)
        guard let wentBack = await collector.peekChanged() else { return nil }
        scroller.nudge(by: scroller.step)
        try? await Task.sleep(for: settle)
        guard wentBack else { return .end }
        guard await collector.settle(tries: Self.settleTries), let outcome = await grab() else { return nil }
        return moved(outcome) ? .moved(Frame(outcome: outcome, changed: true)) : .end
    }

    static let settleTries = 4

    private func moved(_ outcome: Stitcher.AppendOutcome) -> Bool {
        collector.lastFrameChangedBeyondNoise && outcome != .noMovement
    }

    private func grab() async -> Stitcher.AppendOutcome? {
        let distance = unplacedDistance
        let step = scroller.step
        let outcome = await collector.grab { scale in
            guard distance > 0 else { return nil }
            return (Int((CGFloat(distance) * scale).rounded()), Int((CGFloat(step) * scale).rounded()))
        }
        switch outcome {
        case .started, .appended, .gapDetected: unplacedDistance = 0
        default: break
        }
        return outcome
    }
}
