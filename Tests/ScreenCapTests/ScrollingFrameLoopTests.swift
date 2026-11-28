import CoreGraphics
import CoreText
import Foundation
@testable import ScreenCap
import ScreenCapKit
import ScreenCapTestSupport
import Testing

@MainActor
private final class FakePage: ScrollEventPosting, ScrollingFrameSource {
    enum Event: Equatable {
        case frame(top: Int)
        case scroll(Int)
    }

    let image: CGImage
    let viewport: Int
    private(set) var top = 0
    private(set) var log: [Event] = []
    var staleCaptures = 0
    var moveFactor = 1
    var blinks = false
    private var shown = 0
    private var captures = 0

    init(image: CGImage, viewport: Int) {
        self.image = image
        self.viewport = viewport
    }

    nonisolated var isTrusted: Bool { true }

    func postScroll(at point: CGPoint, axis: ScrollAxis, delta: Int) {
        log.append(.scroll(delta))
        top = min(max(0, top + delta * moveFactor), image.height - viewport)
    }

    nonisolated func captureArea(pointRect: CGRect) async throws -> CapturedImage {
        try await shoot(pointRect)
    }

    private func shoot(_ rect: CGRect) throws -> CapturedImage {
        if staleCaptures > 0 {
            staleCaptures -= 1
        } else {
            shown = top
        }
        log.append(.frame(top: shown))
        captures += 1
        var crop = try FixtureImages.cropped(image, to: CGRect(x: 0, y: shown, width: image.width, height: viewport))
        if blinks, shown == image.height - viewport, captures.isMultiple(of: 2) {
            let context = try FixtureImages.context(width: crop.width, height: crop.height)
            context.draw(crop, in: CGRect(x: 0, y: 0, width: crop.width, height: crop.height))
            context.setFillColor(CGColor(gray: 0, alpha: 1))
            context.fill(CGRect(x: 40, y: 4, width: 12, height: 22))
            crop = try FixtureImages.image(from: context)
        }
        return CapturedImage(cgImage: crop, scale: 1, pointRect: rect, displayID: nil)
    }

    var scrolls: [Int] {
        log.compactMap { if case let .scroll(delta) = $0 { delta } else { nil } }
    }
}

private enum TerminalFixture {
    private static let pageImage = Result { try page(rows: 100) }
    private static let fullPageImage = Result { try page(rows: 200) }

    static var page: CGImage { get throws { try pageImage.get() } }
    static var fullPage: CGImage { get throws { try fullPageImage.get() } }

    static var end: Int { get throws { try page.height - 600 } }

    static func page(rows: Int) throws -> CGImage {
        try render(
            ["Last login: Sat Oct 31 14:58:02 on ttys004", "~ screen-cap  main", "> for i in $(seq 1 300); do",
             ">   if (( i % 25 == 0 )); then echo \"== build $i ==\"", ">   else echo \"$ make test\"; fi", "> done"]
                + (6..<rows - 2).map { $0 % 25 == 0 ? "== build \($0) ==" : "$ make test" }
                + ["~ screen-cap  main", "> "]
        )
    }

    private static func render(_ lines: [String]) throws -> CGImage {
        let width = 600
        let rowHeight = 30
        let height = lines.count * rowHeight
        let context = try FixtureImages.context(width: width, height: height)
        context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        let font = CTFontCreateWithName("Menlo" as CFString, 22, nil)
        for (index, text) in lines.enumerated() {
            let attributes = [NSAttributedString.Key(kCTFontAttributeName as String): font]
            let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: attributes))
            context.textPosition = CGPoint(x: 10, y: CGFloat(height - (index + 1) * rowHeight) + 9)
            CTLineDraw(line, context)
        }
        return try FixtureImages.image(from: context)
    }
}

@MainActor
@Suite("Scrolling frame loop")
struct ScrollingFrameLoopTests {
    fileprivate struct Run {
        let session: ScrollingSession
        let end: ScrollingCaptureEnd?
        let frames: [ScrollingFrameLoop.Frame]
    }

    fileprivate static func autoScroll(_ page: FakePage, step: Int = 100, limit: Int = 500,
                                       beforeFrame: (Int) -> Void = { _ in }) async -> Run {
        var session = ScrollingSession(autoScroll: true)
        session.beginSelection()
        session.start()
        let collector = ScrollingFrameCollector(source: page, region: CGRect(x: 0, y: 0, width: 600, height: 600),
                                                axis: .vertical, maxLength: 50_000)
        let scroller = AutoScroller(step: step, poster: page)
        let loop = ScrollingFrameLoop(collector: collector, scroller: scroller, settle: .zero)
        var frames: [ScrollingFrameLoop.Frame] = []
        while session.isCapturing, frames.count < limit {
            scroller.start(at: .zero)
            beforeFrame(frames.count)
            guard let frame = await loop.next(record: { frame in
                session.record(frame.outcome, frameChanged: frame.changed)
                return session.isCapturing
            }) else { break }
            frames.append(frame)
        }
        return Run(session: session, end: await collector.finish(), frames: frames)
    }

    fileprivate static func pixels(_ image: CGImage) -> Data? {
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: nil, width: image.width, height: image.height, bitsPerComponent: 8,
                                      bytesPerRow: image.width * 4, space: space,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        return context.makeImage()?.dataProvider?.data as Data?
    }

    @Test func firstFrameIsCapturedBeforeTheFirstScroll() async throws {
        let page = try FakePage(image: TerminalFixture.page, viewport: 600)
        _ = await Self.autoScroll(page, limit: 3)
        #expect(Array(page.log.prefix(3)) == [.frame(top: 0), .scroll(100), .frame(top: 100)])
        #expect(Array(page.scrolls.prefix(2)) == [100, 100])
    }

    private static var plainRun: (page: FakePage, run: Run)?
    private static func sharedPlainRun() async throws -> (page: FakePage, run: Run) {
        if let plainRun { return plainRun }
        let page = try FakePage(image: TerminalFixture.page, viewport: 600)
        let result = (page, await autoScroll(page))
        plainRun = result
        return result
    }

    @Test func repetitiveTerminalStitchesTheWholePage() async throws {
        let (page, run) = try await Self.sharedPlainRun()
        let (terminal, end) = (try TerminalFixture.page, try TerminalFixture.end)
        #expect(run.session.stopReason == .endReached)
        #expect(page.top == end)
        guard case let .image(image, problem, gapMarked) = run.end else {
            Issue.record("expected an image")
            return
        }
        #expect(problem == nil)
        #expect(!gapMarked)
        #expect(image.cgImage.height == terminal.height)
        #expect(try #require(Self.pixels(image.cgImage)) == Self.pixels(terminal))
    }

    @Test func lateRedrawIsNotTheEnd() async throws {
        let page = try FakePage(image: TerminalFixture.page, viewport: 600)
        let run = await Self.autoScroll(page) { index in
            if index == 4 { page.staleCaptures = ScrollingFrameLoop.settleTries + 2 }
        }
        let (terminal, end) = (try TerminalFixture.page, try TerminalFixture.end)
        #expect(run.session.stopReason == .endReached)
        #expect(page.top == end)
        #expect(page.scrolls.prefix(7).contains(-100))
        guard case let .image(image, _, gapMarked) = run.end else {
            Issue.record("expected an image")
            return
        }
        #expect(!gapMarked)
        #expect(try #require(Self.pixels(image.cgImage)) == Self.pixels(terminal))
    }

    @Test func blinkingCursorStillEnds() async throws {
        let page = try FakePage(image: TerminalFixture.page, viewport: 600)
        page.blinks = true
        let run = await Self.autoScroll(page)
        let (terminal, end) = (try TerminalFixture.page, try TerminalFixture.end)
        #expect(run.session.stopReason == .endReached)
        #expect(page.top == end)
        #expect(run.frames.count < 35, "\(run.frames.prefix(80).map { "\($0.outcome) \($0.changed)" })")
        guard case let .image(image, _, _) = run.end else {
            Issue.record("expected an image")
            return
        }
        #expect(image.cgImage.height == terminal.height)
    }

    @Test func endIsConfirmedByAProbe() async throws {
        let (page, run) = try await Self.sharedPlainRun()
        let end = try TerminalFixture.end
        #expect(run.session.stopReason == .endReached)
        #expect(page.scrolls.suffix(2) == [-100, 100])
        #expect(page.top == end)
        #expect(run.frames.suffix(2).allSatisfy { !$0.changed })
    }

    @Test func blankStartIsNotTheEnd() async throws {
        let blankTop = try TerminalFixture.blankTopPage
        let page = FakePage(image: blankTop, viewport: 600)
        let run = await Self.autoScroll(page)
        #expect(run.session.stopReason == .endReached)
        #expect(page.top == blankTop.height - 600)
    }

    @Test func pageThatNeverMovesEnds() async throws {
        let page = try FakePage(image: TerminalFixture.prefixPage, viewport: 600)
        let run = await Self.autoScroll(page)
        #expect(run.session.stopReason == .endReached)
        #expect(run.frames.count == 3)
        guard case let .image(image, _, _) = run.end else {
            Issue.record("expected an image")
            return
        }
        #expect(image.cgImage.height == 600)
    }
}

extension TerminalFixture {
    private static let prefixImage = Result {
        try FixtureImages.cropped(page, to: CGRect(x: 0, y: 0, width: 600, height: 600))
    }

    private static let blankTopImage = Result {
        let blank = 900
        let source = try page
        let context = try FixtureImages.context(width: source.width, height: source.height + blank)
        context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: source.width, height: source.height + blank))
        context.draw(source, in: CGRect(x: 0, y: 0, width: source.width, height: source.height))
        return try FixtureImages.image(from: context)
    }

    fileprivate static var prefixPage: CGImage { get throws { try prefixImage.get() } }

    fileprivate static var blankTopPage: CGImage { get throws { try blankTopImage.get() } }
}

@MainActor
@Suite("Scrolling frame loop, full page", .tags(.slow))
struct ScrollingFrameLoopSlowTests {
    @Test func repetitiveTerminalStitchesTheWholePage() async throws {
        let fullPage = try TerminalFixture.fullPage
        let page = FakePage(image: fullPage, viewport: 600)
        let run = await ScrollingFrameLoopTests.autoScroll(page)
        #expect(run.session.stopReason == .endReached)
        #expect(page.top == 5400)
        #expect(page.scrolls.suffix(2) == [-100, 100])
        guard case let .image(image, problem, gapMarked) = run.end else {
            Issue.record("expected an image")
            return
        }
        #expect(problem == nil)
        #expect(!gapMarked)
        #expect(image.cgImage.height == 6000)
        #expect(try #require(ScrollingFrameLoopTests.pixels(image.cgImage))
            == ScrollingFrameLoopTests.pixels(fullPage))
    }

    @Test func blinkingCursorStillEnds() async throws {
        let page = try FakePage(image: TerminalFixture.fullPage, viewport: 600)
        page.blinks = true
        let run = await ScrollingFrameLoopTests.autoScroll(page)
        #expect(run.session.stopReason == .endReached)
        #expect(page.top == 5400)
        #expect(run.frames.count < 70)
    }
}
