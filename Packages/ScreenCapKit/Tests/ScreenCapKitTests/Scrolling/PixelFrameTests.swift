import CoreGraphics
@testable import ScreenCapKit
import Testing

@Suite("PixelFrame")
struct PixelFrameTests {
    private let space = CGColorSpaceCreateDeviceRGB()

    @Test func pixelsPointAtTheContextBuffer() throws {
        let frame = try #require(PixelFrame(width: 4, height: 2, colorSpace: space))
        let buffer = try #require(frame.context.data)
        #expect(UnsafeMutableRawPointer(frame.pixels) == buffer)
        frame.pixels[frame.bytesPerRow / 4 + 3] = 0xFF00_00FF
        let hashes = frame.lineHashes(along: .vertical)
        #expect(hashes.map(\.isInformative) == [false, true])
    }

    @Test(arguments: [(0, 4), (4, 0), (-2, 4)])
    func emptySizesAreRejected(width: Int, height: Int) {
        #expect(PixelFrame(width: width, height: height, colorSpace: space) == nil)
    }
}
