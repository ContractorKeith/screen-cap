import CoreGraphics
@testable import ScreenCapKit
import Testing

@Suite("Auto-scroll on period-10 output")
struct PeriodTenStitchTests {
    typealias Line = ScrollFixtures.Line

    static let viewport = 660

    static let liveNoise: UInt32 = 0x0003_0303

    @Test(arguments: [(240, 360), (200, 300), (330, 330)])
    func stitchesExactly(posted: Int, moved: Int) async throws {
        let page = try TerminalPage.periodTenShort
        let run = try await AutoScrollStitchTests.autoScroll(page, viewport: Self.viewport, posted: posted,
                                                             moved: moved, noise: Self.liveNoise)
        AutoScrollStitchTests.expectExact(run, page: page)
        Self.expectEachMarkerOnce(run, page: page)
    }

    @Test func scrollKnobAtTheEdgeIsIgnored() async throws {
        let page = try TerminalPage.periodTenShort
        let run = try await AutoScrollStitchTests.autoScroll(page, viewport: Self.viewport, posted: 240, moved: 360,
                                                             noise: Self.liveNoise, knob: true)
        #expect(run.seams == 0, "\(run.outcomes)")
        #expect(run.lines.count == page.count)
        let text = { (lines: [Line]) in lines.map { Array($0.prefix(900)) } }
        let trimmed = AutoScrollStitchTests.Run(outcomes: run.outcomes, lines: text(run.lines), seams: run.seams,
                                                measuredScale: run.measuredScale)
        Self.expectEachMarkerOnce(trimmed, page: text(page))
    }

    @Test(arguments: [[300, 360, 420, 360]])
    func unevenMovesNeverDropOrRepeatSilently(pattern: [Int]) async throws {
        let page = try TerminalPage.periodTenShort
        let run = try await AutoScrollStitchTests.autoScroll(page, viewport: Self.viewport, posted: 240, moved: 360,
                                                             pattern: pattern, noise: Self.liveNoise)
        try Self.expectFaithful(run, page: page)
    }

    @Test(arguments: [9])
    func periodJumpIsSeamedNotDropped(frame: Int) async throws {
        let page = try TerminalPage.periodTenShort
        let run = try await AutoScrollStitchTests.autoScroll(page, viewport: Self.viewport, posted: 120, moved: 180,
                                                             jumps: [frame: 480], noise: Self.liveNoise)
        try Self.expectFaithful(run, page: page)
    }

    static func expectFaithful(_ run: AutoScrollStitchTests.Run, page: [Line],
                               sourceLocation: SourceLocation = #_sourceLocation) throws {
        let source = page.map(AutoScrollStitchTests.rowHash)
        let seamRed = ScrollFixtures.pixel(230, 40, 40)
        let parts = run.lines.split { $0[0] == seamRed }.map { $0.map(AutoScrollStitchTests.rowHash) }
        if run.seams == 0 {
            #expect(parts.flatMap { $0 } == source, "no seam, so every row must be there exactly",
                    sourceLocation: sourceLocation)
            return
        }
        var cursor = 0
        for part in parts {
            let start = try #require((cursor...max(cursor, source.count - part.count)).first { start in
                start + part.count <= source.count && source[start..<start + part.count].elementsEqual(part)
            }, "a part after a seam isn't a later run of the page", sourceLocation: sourceLocation)
            cursor = start + part.count
        }
        #expect(cursor == source.count, "reaches the end of the page", sourceLocation: sourceLocation)
    }

    static func expectEachMarkerOnce(_ run: AutoScrollStitchTests.Run, page: [Line],
                                     sourceLocation: SourceLocation = #_sourceLocation) {
        let stitched = run.lines.map(AutoScrollStitchTests.rowHash)
        let rows = TerminalPage.rowHeight
        let markers = TerminalPage.periodTenMarkerRows(count: (page.count / rows) - TerminalPage.periodTenFooter
            - TerminalPage.periodTenHeader.count)
        #expect(!markers.isEmpty, sourceLocation: sourceLocation)
        for row in markers {
            let block = page[row * rows..<(row + 1) * rows].map(AutoScrollStitchTests.rowHash)
            let found = stitched.indices.filter { start in
                stitched[start] == block[0] && start + rows <= stitched.count
                    && stitched[start..<start + rows].elementsEqual(block)
            }
            #expect(found.count == 1, "marker at row \(row) found \(found.count) times", sourceLocation: sourceLocation)
        }
    }
}

@Suite("Auto-scroll on period-10 output, full page", .tags(.slow))
struct PeriodTenStitchSlowTests {
    typealias Line = ScrollFixtures.Line

    @Test(arguments: [(240, 360), (120, 180), (200, 300), (240, 240), (330, 330), (160, 240), (100, 150)])
    func stitchesExactly(posted: Int, moved: Int) async throws {
        let page = try TerminalPage.periodTen
        let run = try await AutoScrollStitchTests.autoScroll(page, viewport: PeriodTenStitchTests.viewport,
                                                             posted: posted, moved: moved,
                                                             noise: PeriodTenStitchTests.liveNoise)
        AutoScrollStitchTests.expectExact(run, page: page)
        PeriodTenStitchTests.expectEachMarkerOnce(run, page: page)
    }

    @Test(arguments: [9, 14, 20])
    func periodJumpIsSeamedNotDropped(frame: Int) async throws {
        let page = try TerminalPage.periodTen
        let run = try await AutoScrollStitchTests.autoScroll(page, viewport: PeriodTenStitchTests.viewport,
                                                             posted: 120, moved: 180, jumps: [frame: 480],
                                                             noise: PeriodTenStitchTests.liveNoise)
        try PeriodTenStitchTests.expectFaithful(run, page: page)
    }

    @Test(arguments: [[360, 480], [360, 330, 390], [300, 360, 420, 360]])
    func unevenMovesNeverDropOrRepeatSilently(pattern: [Int]) async throws {
        let page = try TerminalPage.periodTen
        let run = try await AutoScrollStitchTests.autoScroll(page, viewport: PeriodTenStitchTests.viewport,
                                                             posted: 240, moved: 360, pattern: pattern,
                                                             noise: PeriodTenStitchTests.liveNoise)
        try PeriodTenStitchTests.expectFaithful(run, page: page)
    }

    @Test func scrollKnobAtTheEdgeIsIgnored() async throws {
        let page = try TerminalPage.periodTen
        let run = try await AutoScrollStitchTests.autoScroll(page, viewport: PeriodTenStitchTests.viewport,
                                                             posted: 240, moved: 360,
                                                             noise: PeriodTenStitchTests.liveNoise, knob: true)
        #expect(run.seams == 0, "\(run.outcomes)")
        #expect(run.lines.count == page.count)
        let text = { (lines: [Line]) in lines.map { Array($0.prefix(900)) } }
        let trimmed = AutoScrollStitchTests.Run(outcomes: run.outcomes, lines: text(run.lines), seams: run.seams,
                                                measuredScale: run.measuredScale)
        PeriodTenStitchTests.expectEachMarkerOnce(trimmed, page: text(page))
    }
}

extension TerminalPage {
    static let periodTenHeader = Array(repeating: "", count: 18)
        + ["~  v3.11.8",
           "> clear; for i in $(seq 1 400); do if (( i % 10 == 0 )); then echo \"-- step $i --\"; ",
           "else echo \"ok\"; fi; done"]

    static let periodTenFooter = 3

    static func periodTen(lines: Int) throws -> [Line] {
        try render(periodTenHeader + (1...lines).map { $0 % 10 == 0 ? "-- step \($0) --" : "ok" }
                   + ["", "~  v3.11.8", "> "],
               width: 1000)
    }

    private static let periodTenLines = Result { try periodTen(lines: 400) }

    private static let periodTenShortLines = Result { try periodTen(lines: 100) }

    static var periodTen: [Line] { get throws { try periodTenLines.get() } }

    static var periodTenShort: [Line] { get throws { try periodTenShortLines.get() } }

    static func periodTenMarkerRows(count: Int) -> [Int] {
        (1...count).filter { $0 % 10 == 0 }.map { periodTenHeader.count + $0 - 1 }
    }
}
