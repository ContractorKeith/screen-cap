import CoreGraphics

public actor Stitcher {
    public enum AppendOutcome: Equatable, Sendable {
        case started
        case appended(lines: Int)
        case noMovement
        case unrelated
        case ambiguous
        case gapDetected(lines: Int)
        case maxLengthReached
    }

    public let axis: ScrollAxis
    public let scale: CGFloat
    public let maxLength: Int
    private let aligner: FrameAligner
    public private(set) var expectedStep: Int?
    public private(set) var stepUnit: Int?
    private var gauge = StepGauge()
    private var autoScrolled = false

    private struct Accepted {
        let image: CGImage
        let frame: PixelFrame
        let hashes: [LineHash]
        let profiles: LineProfiles
        let position: Int

        func moved(to position: Int) -> Accepted {
            Accepted(image: image, frame: frame, hashes: hashes, profiles: profiles, position: position)
        }
    }

    private var first: Accepted?
    private var last: Accepted?
    private enum Hold { case unrelated, ambiguous }
    private struct Held {
        let frame: Accepted
        let reason: Hold
        let posted: Int?
    }
    private var pending: Held?
    private var edges = FixedEdges.none
    private var edgesKnown = false
    private var canvas: GrowingCanvas?
    private var canvasEnd = 0
    private var isFull = false

    public init(axis: ScrollAxis = .vertical, scale: CGFloat = 1, maxLength: Int = 50_000,
                aligner: FrameAligner = FrameAligner()) {
        self.axis = axis
        self.scale = scale
        self.maxLength = max(1, maxLength)
        self.aligner = aligner
    }

    public var fixedEdges: FixedEdges { edges }

    public func setExpectedStep(_ step: Int?, unit: Int? = nil) {
        expectedStep = step
        stepUnit = unit
        if step != nil { autoScrolled = true }
    }

    public var measuredScale: Double? { gauge.scale }

    var scrollBarMargin: Int { Int((16 * scale).rounded()) }

    var seamThickness: Int { max(2, Int((2 * scale).rounded())) }

    @discardableResult
    public func append(frame image: CGImage) -> AppendOutcome {
        guard let first, let last else {
            guard let frame = PixelFrame(image: image) else { return .unrelated }
            let seed = Accepted(image: image, frame: frame, hashes: frame.lineHashes(along: axis),
                                profiles: frame.lineProfiles(along: axis, trailingMargin: scrollBarMargin), position: 0)
            self.first = seed
            self.last = seed
            return .started
        }
        guard !isFull else { return .maxLengthReached }
        guard image.width == first.frame.width, image.height == first.frame.height,
              let frame = PixelFrame(image: image, colorSpace: first.frame.context.colorSpace) else {
            return .unrelated
        }
        let next = Accepted(image: image, frame: frame, hashes: frame.lineHashes(along: axis),
                            profiles: frame.lineProfiles(along: axis, trailingMargin: scrollBarMargin), position: 0)
        let posted = expectedStep

        let (alignment, evidence) = align(next, to: last, posted: posted)
        switch alignment {
        case .noMovement:
            pending = nil
            return .noMovement
        case .offset(let offset):
            pending = nil
            if evidence == .unique || evidence == .anchors {
                gauge.measure(offset: offset, posted: posted, unit: stepUnit)
            }
            return appendStrip(of: next, offset: offset, after: last)
        case .unrelated, .ambiguous:
            let reason: Hold = alignment == .ambiguous ? .ambiguous : .unrelated
            guard let held = pending else {
                pending = Held(frame: next, reason: reason, posted: posted)
                return reason == .ambiguous ? .ambiguous : .unrelated
            }
            let sinceHeld = Self.distance(from: held.posted, to: posted)
            if held.reason == .ambiguous,
               [.ambiguous, .noMovement].contains(align(next, to: held.frame, posted: sinceHeld).alignment) {
                pending = Held(frame: next, reason: .ambiguous, posted: posted)
                return .ambiguous
            }
            pending = nil
            return appendJump(held: held.frame, posted: held.posted, then: next, posted: posted)
        }
    }

    private static func distance(from earlier: Int?, to later: Int?) -> Int? {
        guard let earlier, let later, later > earlier else { return nil }
        return later - earlier
    }

    private func appendJump(held gap: Accepted, posted heldPosted: Int?, then next: Accepted,
                            posted: Int?) -> AppendOutcome {
        let anchor = appendGap(gap, posted: heldPosted)
        var lines = anchor.lines
        if isFull { return .maxLengthReached }
        let sinceHeld = Self.distance(from: heldPosted, to: posted)
        switch align(next, to: anchor.accepted, posted: sinceHeld).alignment {
        case .offset(let offset):
            let outcome = appendStrip(of: next, offset: offset, after: anchor.accepted)
            guard case .appended(let added) = outcome else { return outcome }
            lines += added
        case .noMovement:
            break
        case .unrelated:
            pending = Held(frame: next, reason: .unrelated, posted: posted)
        case .ambiguous:
            pending = Held(frame: next, reason: .ambiguous, posted: posted)
        }
        return .gapDetected(lines: lines)
    }

    private func comparable(_ next: Accepted, _ previous: Accepted) -> (previous: [LineHash], next: [LineHash]) {
        let length = next.hashes.count
        var band = edgesKnown ? edges : FixedEdgeDetector.detect(lineHashes: [previous.hashes, next.hashes])
        band.leading = min(band.leading, length / 3)
        band.trailing = min(band.trailing, length / 3)
        let range = band.leading..<(length - band.trailing)
        guard autoScrolled else { return (Array(previous.hashes[range]), Array(next.hashes[range])) }
        let (old, new) = LineProfiles.classify(previous.profiles, next.profiles)
        return (Array(old[range]), Array(new[range]))
    }

    private func align(_ next: Accepted, to previous: Accepted,
                       posted: Int?) -> (alignment: FrameAligner.Alignment, evidence: FrameAligner.Evidence?) {
        let lines = comparable(next, previous)
        let usesVision = aligner.usesVision && measuredScale == nil
        let axis = axis
        let hint = {
            usesVision ? FrameAligner.visionOffset(previous: previous.image, next: next.image, axis: axis) : nil
        }
        let prior = FrameAligner.Prior(expectedStep: posted,
                                       measuredOffsets: gauge.predictedOffsets(posted: posted, unit: stepUnit))
        return aligner.decide(previous: lines.previous, next: lines.next, hint: hint, prior: prior)
    }

    private func appendStrip(of next: Accepted, offset: Int, after previous: Accepted) -> AppendOutcome {
        guard let first else { return .unrelated }
        let accepted = next.moved(to: previous.position + offset)
        narrowEdges(with: next.hashes, first: first.hashes, isSecond: !edgesKnown)
        edgesKnown = true
        let canvas = self.canvas ?? seedCanvas(with: first.frame)
        self.last = accepted

        let length = next.frame.length(along: axis)
        let start = max(canvasEnd - accepted.position, edges.leading)
        let end = length - edges.trailing
        let room = maxLength - edges.trailing - canvas.length
        let count = max(0, min(end - start, room))
        if count > 0 {
            canvas.append(lines: start..<start + count, of: next.frame)
            canvasEnd = accepted.position + start + count
        }
        if canvas.length >= maxLength - edges.trailing {
            isFull = true
            return .maxLengthReached
        }
        return .appended(lines: count)
    }

    @discardableResult
    private func appendGap(_ gap: Accepted, posted: Int?) -> (accepted: Accepted, lines: Int) {
        guard let first, let previous = last else { return (gap, 0) }
        if !edgesKnown { edges = Self.solidEdges(previous.hashes, gap.hashes) }
        let canvas = self.canvas ?? seedCanvas(with: first.frame)
        let length = gap.frame.length(along: axis)
        let position: Int
        let start: Int
        let overlaps: Bool
        if let offset = overlap(of: gap, after: previous, posted: posted) {
            position = previous.position + offset
            start = max(canvasEnd - position, edges.leading)
            overlaps = true
        } else {
            position = canvasEnd + length
            start = edges.leading
            overlaps = false
        }
        let anchor = gap.moved(to: position)
        last = anchor
        var room = maxLength - edges.trailing - canvas.length
        let count = max(0, min(length - edges.trailing - start, room - min(seamThickness, room)))
        if overlaps, count == 0 { return (anchor, 0) }
        let seam = min(seamThickness, room)
        canvas.appendSeam(lines: seam)
        room -= seam
        canvas.append(lines: start..<start + count, of: gap.frame)
        canvasEnd = position + start + count
        if canvas.length >= maxLength - edges.trailing { isFull = true }
        return (anchor, seam + count)
    }

    public func currentImage() -> CGImage? { compose() }

    public var hasHeldFrame: Bool { pending != nil }

    public func finish() -> CGImage? {
        if let held = pending, !isFull {
            pending = nil
            appendGap(held.frame, posted: held.posted)
        }
        return compose()
    }

    public func reset() {
        first = nil
        last = nil
        pending = nil
        gauge = StepGauge()
        autoScrolled = false
        expectedStep = nil
        stepUnit = nil
        edges = .none
        edgesKnown = false
        canvas = nil
        canvasEnd = 0
        isFull = false
    }

    private func narrowEdges(with hashes: [LineHash], first: [LineHash], isSecond: Bool) {
        let pair = FixedEdgeDetector.detect(lineHashes: [first, hashes])
        edges = isSecond ? pair : FixedEdges(
            leading: min(edges.leading, pair.leading), trailing: min(edges.trailing, pair.trailing)
        )
    }

    private func seedCanvas(with frame: PixelFrame) -> GrowingCanvas {
        let canvas = GrowingCanvas(axis: axis, breadth: frame.breadth(along: axis),
                                   colorSpace: frame.context.colorSpace, maxLength: maxLength)
        let count = min(frame.length(along: axis) - edges.trailing, maxLength - edges.trailing)
        canvas.append(lines: 0..<max(0, count), of: frame)
        canvasEnd = canvas.length
        self.canvas = canvas
        return canvas
    }

    private func compose() -> CGImage? {
        guard let canvas, let last else { return first?.image }
        let length = last.frame.length(along: axis)
        return canvas.makeImage(appending: (length - edges.trailing)..<length, of: last.frame)
    }
}

extension Stitcher {
    public func preview(fitting box: CGSize) -> StitchPreview? {
        guard let canvas, let last else {
            return first.map { StitchPreview(image: $0.image, pixelSize: CGSize(width: $0.image.width,
                                                                              height: $0.image.height)) }
        }
        let length = last.frame.length(along: axis)
        return canvas.makePreview(appending: (length - edges.trailing)..<length, of: last.frame, fitting: box)
    }

    private func overlap(of gap: Accepted, after previous: Accepted, posted: Int?) -> Int? {
        guard posted != nil else { return nil }
        let lines = comparable(gap, previous)
        let minimumOverlap = max(FrameAligner.minimumOverlapLines,
                                 Int(Double(lines.next.count) * aligner.minimumOverlapFraction))
        let last = lines.next.count - minimumOverlap
        guard last >= 1 else { return nil }
        return aligner.firstMatch(previous: lines.previous, next: lines.next,
                                  among: gauge.predictedOffsets(posted: posted, unit: stepUnit) + Array(1...last))
    }

    static func solidEdges(_ one: [LineHash], _ other: [LineHash]) -> FixedEdges {
        let pair = FixedEdgeDetector.detect(lineHashes: [one, other])
        let count = one.count
        let leading = (0..<pair.leading).last { one[$0].isInformative }.map { $0 + 1 } ?? 0
        let trailing = ((count - pair.trailing)..<count).first { one[$0].isInformative }.map { count - $0 } ?? 0
        return FixedEdges(leading: leading, trailing: trailing)
    }
}
