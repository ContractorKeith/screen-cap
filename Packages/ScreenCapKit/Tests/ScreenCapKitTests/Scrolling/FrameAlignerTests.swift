import CoreGraphics
@testable import ScreenCapKit
import Testing

@Suite("FrameAligner and FixedEdgeDetector")
struct FrameAlignerTests {
    private let page = ScrollFixtures.page(length: 1200, breadth: 400, seed: 11)

    private func frame(at start: Int, length: Int = 600, axis: ScrollAxis = .vertical) throws -> CGImage {
        try ScrollFixtures.image(lines: Array(page[start..<start + length]), axis: axis)
    }

    @Test func identicalFramesHaveNoMovement() throws {
        let previous = try frame(at: 100)
        let next = try frame(at: 100)
        #expect(FrameAligner().align(previous: previous, next: next, axis: .vertical) == .noMovement)
    }

    @Test(arguments: [true, false])
    func findsScrollOffset(usesVision: Bool) throws {
        let aligner = FrameAligner(usesVision: usesVision)
        let (start, farther) = (try frame(at: 0), try frame(at: 180))
        #expect(aligner.align(previous: start, next: farther, axis: .vertical) == .offset(180))
        let (middle, nudged) = (try frame(at: 300), try frame(at: 307))
        #expect(aligner.align(previous: middle, next: nudged, axis: .vertical) == .offset(7))
    }

    @Test func findsHorizontalOffset() throws {
        let previous = try frame(at: 0, axis: .horizontal)
        let next = try frame(at: 250, axis: .horizontal)
        #expect(FrameAligner().align(previous: previous, next: next, axis: .horizontal) == .offset(250))
    }

    @Test func unrelatedFramesAreUnrelated() throws {
        let other = try ScrollFixtures.image(
            lines: ScrollFixtures.page(length: 600, breadth: 400, seed: 12), axis: .vertical
        )
        let first = try frame(at: 0)
        #expect(FrameAligner().align(previous: first, next: other, axis: .vertical) == .unrelated)
        let short = try frame(at: 0, length: 500)
        #expect(FrameAligner().align(previous: first, next: short, axis: .vertical) == .unrelated)
    }

    @Test func detectsHeaderAndFooter() throws {
        let header = ScrollFixtures.bar(length: 40, breadth: 400, seed: 1)
        let footer = ScrollFixtures.bar(length: 30, breadth: 400, seed: 2)
        for axis in ScrollAxis.allCases {
            let frames = try ScrollFixtures.frames(page: page, viewport: 600, header: header, footer: footer, step: 180)
                .map { try ScrollFixtures.image(lines: $0, axis: axis) }
            #expect(FixedEdgeDetector.detect(frames: frames, axis: axis) == FixedEdges(leading: 40, trailing: 30))
        }
    }

    @Test func noEdgesWithoutEvidence() throws {
        let first = try frame(at: 0)
        #expect(FixedEdgeDetector.detect(frames: [first], axis: .vertical) == .none)
        #expect(FixedEdgeDetector.detect(frames: [first, first], axis: .vertical) == .none)
        let scrolled = try frame(at: 90)
        #expect(FixedEdgeDetector.detect(frames: [first, scrolled], axis: .vertical) == .none)
    }
}
