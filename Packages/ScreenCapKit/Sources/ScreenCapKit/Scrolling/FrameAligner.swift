import CoreGraphics
import Vision

public struct FrameAligner: Sendable {
    public enum Alignment: Equatable, Sendable {
        case noMovement
        case offset(Int)
        case ambiguous
        case unrelated
    }

    public struct Prior: Equatable, Sendable {
        public var expectedStep: Int?
        public var measuredOffsets: [Int]

        public init(expectedStep: Int? = nil, measuredOffsets: [Int] = []) {
            self.expectedStep = expectedStep
            self.measuredOffsets = measuredOffsets
        }
    }

    enum Evidence: Equatable {
        case unique
        case anchors
        case measured
        case tieBreak
    }

    public var minimumConfidence: Double
    public var minimumOverlapFraction: Double
    public var usesVision: Bool

    static let windowSize = 4
    static let tieTolerance = 0.02
    static let minimumOverlapLines = 16
    static let minimumAnchors = 3
    static let stepTolerance = 3
    static let confirmMargin = 0.005
    static let measuredConfidence = 0.97

    public init(minimumConfidence: Double = 0.6, minimumOverlapFraction: Double = 0.05, usesVision: Bool = true) {
        self.minimumConfidence = minimumConfidence
        self.minimumOverlapFraction = minimumOverlapFraction
        self.usesVision = usesVision
    }

    public func align(previous: CGImage, next: CGImage, axis: ScrollAxis, prior: Prior = Prior()) -> Alignment {
        guard previous.width == next.width, previous.height == next.height else { return .unrelated }
        let space = PixelFrame.workingSpace(for: previous)
        guard let previousFrame = PixelFrame(image: previous, colorSpace: space),
              let nextFrame = PixelFrame(image: next, colorSpace: space) else { return .unrelated }
        return align(
            previous: previousFrame.lineHashes(along: axis), next: nextFrame.lineHashes(along: axis),
            hint: { usesVision ? Self.visionOffset(previous: previous, next: next, axis: axis) : nil },
            prior: prior
        )
    }

    func align(previous: [LineHash], next: [LineHash], hint: () -> Int?, prior: Prior = Prior()) -> Alignment {
        decide(previous: previous, next: next, hint: hint, prior: prior).alignment
    }

    func decide(previous: [LineHash], next: [LineHash], hint: () -> Int?,
                prior: Prior = Prior()) -> (alignment: Alignment, evidence: Evidence?) {
        let count = next.count
        guard count > 0, previous.count == count else { return (.unrelated, nil) }
        if previous == next { return (.noMovement, .unique) }
        let minimumOverlap = max(Self.minimumOverlapLines, Int(Double(count) * minimumOverlapFraction))
        let maxOffset = count - minimumOverlap
        guard maxOffset >= 0, count >= Self.windowSize else { return (.unrelated, nil) }

        let previousWindows = Self.windows(previous)
        let nextWindows = Self.windows(next)
        let scores = (0...maxOffset).map { Self.score(offset: $0, previous: previousWindows, next: nextWindows) }
        guard let best = scores.max(), best >= minimumConfidence else { return (.unrelated, nil) }
        let candidates = scores.indices.filter { scores[$0] >= max(minimumConfidence, best - Self.tieTolerance) }
        let clusters = Self.clusters(candidates)
        let decision: (offset: Int, evidence: Evidence)?
        if clusters.count == 1 {
            decision = (Self.best(in: clusters[0], scores: scores), .unique)
        } else {
            let votes = Self.anchorVotes(previous: previousWindows, next: nextWindows)
            decision = Self.choose(clusters, scores: scores, votes: votes, hint: hint, prior: prior)
        }
        guard let decision else { return (.ambiguous, nil) }
        return (decision.offset == 0 ? .noMovement : .offset(decision.offset), decision.evidence)
    }

    func firstMatch(previous: [LineHash], next: [LineHash], among offsets: [Int]) -> Int? {
        guard previous.count == next.count else { return nil }
        let previousWindows = Self.windows(previous)
        let nextWindows = Self.windows(next)
        return offsets.first { offset in
            offset >= 0 && offset < next.count
                && Self.score(offset: offset, previous: previousWindows, next: nextWindows) >= minimumConfidence
        }
    }

    static func clusters(_ candidates: [Int]) -> [[Int]] {
        candidates.reduce(into: [[Int]]()) { result, offset in
            if let last = result.last?.last, offset - last <= 2 {
                result[result.count - 1].append(offset)
            } else {
                result.append([offset])
            }
        }
    }

    static func best(in cluster: [Int], scores: [Double]) -> Int {
        cluster.max { scores[$0] < scores[$1] } ?? cluster[0]
    }

    static func choose(_ clusters: [[Int]], scores: [Double], votes: [Int: Int], hint: () -> Int?,
                       prior: Prior) -> (offset: Int, evidence: Evidence)? {
        let top = clusters.map { scores[best(in: $0, scores: scores)] }.max() ?? 0
        for expected in prior.measuredOffsets {
            let near = { (offset: Int) in abs(offset - expected) <= stepTolerance }
            if let cluster = clusters.first(where: { $0.contains(where: near) }) {
                let score = scores[best(in: cluster.filter(near), scores: scores)]
                guard score >= measuredConfidence else { break }
                guard score + confirmMargin >= top else { return nil }
                let offset = cluster.filter(near).min { abs($0 - expected) < abs($1 - expected) } ?? expected
                return (offset, .measured)
            }
        }
        let support = clusters.map { cluster in cluster.reduce(0) { $0 + votes[$1, default: 0] } }
        if let top = support.max(), top >= minimumAnchors {
            let backed = clusters.indices.filter { support[$0] * 4 > top }
            if backed.count == 1 { return (best(in: clusters[backed[0]], scores: scores), .anchors) }
            if let hint = hint(),
               let match = backed.first(where: { clusters[$0].contains { abs($0 - hint) <= 3 } }) {
                return (best(in: clusters[match], scores: scores), .tieBreak)
            }
            return nil
        }
        if prior.measuredOffsets.isEmpty, let step = prior.expectedStep, step > 0 {
            let near = clusters.filter { $0.contains { abs($0 - step) <= stepTolerance } }
            if near.count == 1 { return (near[0].min { abs($0 - step) < abs($1 - step) } ?? step, .tieBreak) }
        }
        return nil
    }

    static func anchorVotes(previous: [LineHash], next: [LineHash]) -> [Int: Int] {
        func uniqueIndices(_ windows: [LineHash]) -> [UInt64: Int] {
            var seen: [UInt64: Int] = [:]
            var repeated = Set<UInt64>()
            for (index, window) in windows.enumerated() where window.isInformative {
                if seen.updateValue(index, forKey: window.value) != nil { repeated.insert(window.value) }
            }
            return seen.filter { !repeated.contains($0.key) }
        }
        let inPrevious = uniqueIndices(previous)
        var votes: [Int: Int] = [:]
        for (value, nextIndex) in uniqueIndices(next) {
            guard let previousIndex = inPrevious[value], previousIndex >= nextIndex else { continue }
            votes[previousIndex - nextIndex, default: 0] += 1
        }
        return votes
    }

    static func windows(_ lines: [LineHash]) -> [LineHash] {
        guard lines.count >= windowSize else { return [] }
        return (0...(lines.count - windowSize)).map { start in
            var hash: UInt64 = 0xcbf2_9ce4_8422_2325
            var informative = false
            for line in lines[start..<start + windowSize] {
                hash = (hash ^ line.value) &* 0x0000_0100_0000_01b3
                informative = informative || line.isInformative
            }
            return LineHash(value: hash, isInformative: informative)
        }
    }

    static func score(offset: Int, previous: [LineHash], next: [LineHash]) -> Double {
        var informative = 0
        var matched = 0
        for index in 0..<max(0, next.count - offset) where next[index].isInformative {
            informative += 1
            if next[index] == previous[index + offset] { matched += 1 }
        }
        guard informative >= 8 else { return 0 }
        return Double(matched) / Double(informative)
    }

    static func visionOffset(previous: CGImage, next: CGImage, axis: ScrollAxis) -> Int? {
        let request = VNTranslationalImageRegistrationRequest(targetedCGImage: next, options: [:])
        let handler = VNImageRequestHandler(cgImage: previous, options: [:])
        do { try handler.perform([request]) } catch { return nil }
        guard let observation = request.results?.first else { return nil }
        let transform = observation.alignmentTransform
        let shift = axis == .vertical ? transform.ty : transform.tx
        guard shift.isFinite else { return nil }
        return Int(abs(shift).rounded())
    }
}
