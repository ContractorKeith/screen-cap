import CoreGraphics
@testable import ScreenCapKit
import Testing

@Suite("Stitcher preview")
struct StitcherPreviewTests {
    private func stitcher(axis: ScrollAxis, length: Int, breadth: Int = 120) async throws -> Stitcher {
        let page = ScrollFixtures.page(length: length, breadth: breadth, seed: 21)
        let frames = ScrollFixtures.frames(page: page, viewport: 300, header: [], footer: [], step: 200)
        let stitcher = Stitcher(axis: axis)
        for frame in frames { try await stitcher.append(frame: ScrollFixtures.image(lines: frame, axis: axis)) }
        return stitcher
    }

    @Test(arguments: [ScrollAxis.vertical, .horizontal])
    func previewThatFitsTheBoxIsThePixelExactCapture(axis: ScrollAxis) async throws {
        let stitcher = try await stitcher(axis: axis, length: 1500)
        let full = try #require(await stitcher.currentImage())
        let preview = try #require(await stitcher.preview(fitting: CGSize(width: 4000, height: 4000)))
        #expect(preview.pixelSize == CGSize(width: full.width, height: full.height))
        #expect(ScrollFixtures.lines(of: preview.image, axis: axis) == ScrollFixtures.lines(of: full, axis: axis))
    }

    @Test(arguments: [ScrollAxis.vertical, .horizontal])
    func previewSizeIsBoundedByTheBoxWhateverTheLength(axis: ScrollAxis) async throws {
        let box = CGSize(width: 60, height: 90)
        for length in [600, 6000] {
            let stitcher = try await stitcher(axis: axis, length: length)
            let full = try #require(await stitcher.currentImage())
            let preview = try #require(await stitcher.preview(fitting: box))
            #expect(preview.pixelSize == CGSize(width: full.width, height: full.height))
            #expect(preview.image.width <= 60)
            #expect(preview.image.height <= 90)
            #expect(preview.image.width * preview.image.height > 0)
        }
    }

    @Test func downscaledPreviewKeepsTheCanvasContentInOrder() async throws {
        let stitcher = Stitcher()
        let page = ScrollFixtures.page(length: 800, breadth: 80, seed: 5).enumerated().map { entry in
            entry.element.map { entry.offset < 400 ? $0 & 0xff | 0xff00_0000 : ($0 & 0xff) << 16 | 0xff00_0000 }
        }
        let frames = ScrollFixtures.frames(page: page, viewport: 300, header: [], footer: [], step: 100)
        for frame in frames { try await stitcher.append(frame: ScrollFixtures.image(lines: frame, axis: .vertical)) }

        let preview = try #require(await stitcher.preview(fitting: CGSize(width: 40, height: 80)))
        let lines = ScrollFixtures.lines(of: preview.image, axis: .vertical)
        let top = try #require(lines.first?.first)
        let bottom = try #require(lines.last?.first)
        #expect(top & 0x00ff_0000 == 0 && top & 0xff > 0)
        #expect(bottom & 0xff == 0 && bottom & 0x00ff_0000 > 0)
    }

    @Test func singleFramePreviewIsTheFrame() async throws {
        let stitcher = Stitcher()
        #expect(await stitcher.preview(fitting: CGSize(width: 50, height: 50)) == nil)
        let lines = ScrollFixtures.page(length: 100, breadth: 40, seed: 2)
        let frame = try ScrollFixtures.image(lines: lines, axis: .vertical)
        await stitcher.append(frame: frame)
        let preview = try #require(await stitcher.preview(fitting: CGSize(width: 50, height: 50)))
        #expect(preview.pixelSize == CGSize(width: 40, height: 100))
    }
}
