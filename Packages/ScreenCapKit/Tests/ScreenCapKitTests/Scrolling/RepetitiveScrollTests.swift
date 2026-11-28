import CoreGraphics
@testable import ScreenCapKit
import Testing

@Suite("Stitcher on repetitive text")
struct RepetitiveScrollTests {
    typealias Line = ScrollFixtures.Line

    struct Run {
        let outcomes: [Stitcher.AppendOutcome]
        let height: Int
        let segments: [[Line]]
        let seam: Int
    }

    private func run(_ page: CGImage, tops: [Int], posted: (Int, Int) -> Int? = { _, _ in nil },
                     usesVision: Bool) async throws -> Run {
        let stitcher = Stitcher(axis: .vertical, scale: 2, aligner: FrameAligner(usesVision: usesVision))
        var outcomes: [Stitcher.AppendOutcome] = []
        var previousTop = 0
        for top in tops {
            await stitcher.setExpectedStep(posted(previousTop, top))
            outcomes.append(try await stitcher.append(frame: TextScrollFixtures.frame(page, at: top)))
            previousTop = top
        }
        let image = try #require(await stitcher.finish())
        let lines = ScrollFixtures.lines(of: image, axis: .vertical)
        let seamRed = ScrollFixtures.pixel(230, 40, 40)
        var segments: [[Line]] = [[]]
        for line in lines {
            if line[0] == seamRed {
                if !(segments.last ?? []).isEmpty { segments.append([]) }
            } else {
                segments[segments.count - 1].append(line)
            }
        }
        return Run(outcomes: outcomes, height: image.height, segments: segments, seam: await stitcher.seamThickness)
    }

    private func starts(of segment: [Line], in page: [Line]) -> [Int] {
        guard let first = segment.first, segment.count <= page.count else { return [] }
        return (0...(page.count - segment.count)).filter { start in
            page[start] == first && Array(page[start..<start + segment.count]) == segment
        }
    }

    private func expectFaithful(_ run: Run, page image: CGImage, end: Int, complete: Bool,
                                sourceLocation: SourceLocation = #_sourceLocation) {
        let page = ScrollFixtures.lines(of: image, axis: .vertical)
        for (index, segment) in run.segments.enumerated() {
            let found = starts(of: segment, in: page)
            #expect(!found.isEmpty, "segment \(index) is not on the page: rows duplicated or dropped",
                    sourceLocation: sourceLocation)
            if index == 0 { #expect(found.contains(0), sourceLocation: sourceLocation) }
            if index == run.segments.count - 1 {
                #expect(found.contains(end - segment.count), "last segment doesn't end at \(end)",
                        sourceLocation: sourceLocation)
            }
        }
        if complete {
            #expect(run.segments.count == 1 && run.height == end, sourceLocation: sourceLocation)
        }
    }

    private static let even = TextScrollFixtures.positions(Array(repeating: 100, count: 30))

    @Test(arguments: [true, false])
    func uniqueRowsHandScroll(usesVision: Bool) async throws {
        let tops = TextScrollFixtures.handScroll
        let result = try await run(TextScrollFixtures.unique, tops: tops, usesVision: usesVision)
        try expectFaithful(result, page: TextScrollFixtures.unique, end: 2219, complete: true)
    }

    @Test(arguments: [true, false])
    func terminalManualEvenSteps(usesVision: Bool) async throws {
        let result = try await run(TextScrollFixtures.terminal, tops: Self.even, usesVision: usesVision)
        #expect(result.height == 5016, "\(result.outcomes)")
        #expect(result.segments.count == 5)
        #expect(result.outcomes.contains(.ambiguous))
        try expectFaithful(result, page: TextScrollFixtures.terminal, end: 3600, complete: false)
    }

    @Test(arguments: [true, false])
    func terminalHandScroll(usesVision: Bool) async throws {
        let result = try await run(TextScrollFixtures.terminal, tops: TextScrollFixtures.handScroll,
                                   usesVision: usesVision)
        #expect(result.height == 3354, "\(result.outcomes)")
        try expectFaithful(result, page: TextScrollFixtures.terminal, end: 2219, complete: false)
    }

    @Test(arguments: [true, false])
    func tableHandScroll(usesVision: Bool) async throws {
        let result = try await run(TextScrollFixtures.table, tops: TextScrollFixtures.handScroll,
                                   usesVision: usesVision)
        #expect(result.outcomes.dropFirst().allSatisfy { $0 == .ambiguous }, "\(result.outcomes)")
        #expect(result.height == 600 + result.seam + 600)
        try expectFaithful(result, page: TextScrollFixtures.table, end: 2219, complete: false)
    }

    @Test func tableManualEvenStepsGuessesNothing() async throws {
        let result = try await run(TextScrollFixtures.table, tops: Self.even, usesVision: true)
        #expect(!result.outcomes.contains { if case .appended = $0 { true } else { false } })
        #expect(result.height == 600)
    }

    @Test(arguments: [true, false])
    func autoScrollUsesThePostedDistance(usesVision: Bool) async throws {
        for page in try [TextScrollFixtures.terminal, TextScrollFixtures.table] {
            let result = try await run(page, tops: Self.even, posted: { $1 - $0 }, usesVision: usesVision)
            expectFaithful(result, page: page, end: 3600, complete: true)
        }
    }

    @Test(arguments: [true, false])
    func autoScrollDistanceThatDoesNotMatchIsIgnored(usesVision: Bool) async throws {
        let tops = TextScrollFixtures.positions([60, 140, 60, 140, 60, 140, 60, 140, 60, 140])
        let result = try await run(TextScrollFixtures.terminal, tops: tops, posted: { _, _ in 100 },
                                   usesVision: usesVision)
        #expect(result.height == 1098, "\(result.outcomes)")
        #expect(result.segments.reduce(0) { $0 + $1.count } <= 1600, "rows repeated after a seam")
        try expectFaithful(result, page: TextScrollFixtures.terminal, end: 1600, complete: false)
    }

    @Test(arguments: [true, false])
    func lowOverlapStitchesAtTheFoundOffset(usesVision: Bool) async throws {
        let tops = TextScrollFixtures.positions([560, 560, 560, 560])
        let result = try await run(TextScrollFixtures.unique, tops: tops, usesVision: usesVision)
        #expect(result.outcomes == [.started] + Array(repeating: .appended(lines: 560), count: 4))
        try expectFaithful(result, page: TextScrollFixtures.unique, end: 2840, complete: true)
    }

    @Test(arguments: [true, false])
    func lowOverlapOnRepeatingRowsIsMarked(usesVision: Bool) async throws {
        let tops = TextScrollFixtures.positions([560, 560, 560, 560])
        let result = try await run(TextScrollFixtures.terminal, tops: tops, usesVision: usesVision)
        #expect(result.height == 1764, "\(result.outcomes)")
        try expectFaithful(result, page: TextScrollFixtures.terminal, end: 2840, complete: false)
    }

    @Test(arguments: [true, false])
    func stopRightAfterAFlickKeepsTheLastScreen(usesVision: Bool) async throws {
        let tops = TextScrollFixtures.positions([100, 700])
        let result = try await run(TextScrollFixtures.unique, tops: tops, usesVision: usesVision)
        #expect(result.outcomes == [.started, .appended(lines: 100), .unrelated])
        #expect(result.height == 700 + result.seam + 600)
        #expect(result.segments.count == 2)
        try expectFaithful(result, page: TextScrollFixtures.unique, end: 1400, complete: false)
    }

    @Test(arguments: [true, false])
    func flicksKeepEveryScreen(usesVision: Bool) async throws {
        let tops = TextScrollFixtures.positions([700, 100, 100, 700, 100])
        let result = try await run(TextScrollFixtures.unique, tops: tops, usesVision: usesVision)
        #expect(result.height == 600 + 2 * result.seam + 800 + 700)
        try expectFaithful(result, page: TextScrollFixtures.unique, end: 2300, complete: false)
    }
}
