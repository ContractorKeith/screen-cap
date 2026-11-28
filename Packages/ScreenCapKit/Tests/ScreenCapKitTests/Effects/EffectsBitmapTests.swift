import CoreGraphics
@testable import ScreenCapKit
import Testing

@Suite("EffectsBitmap")
struct EffectsBitmapTests {
    @Test func pixelsPointAtTheContextBuffer() throws {
        let bitmap = try EffectsBitmap(width: 3, height: 2)
        let buffer = try #require(bitmap.context.data)
        #expect(UnsafeMutableRawPointer(bitmap.pixels) == buffer)
        let index = bitmap.offset(x: 2, y: 1)
        for channel in 0..<4 { bitmap.pixels[index + channel] = UInt8(10 + channel) }
        #expect(try EffectsFixtures.pixel(bitmap.makeImage(), x: 2, y: 1) == [10, 11, 12, 13])
    }

    @Test(arguments: [(0, 4), (4, 0), (-1, 4)])
    func emptySizesFailToCreate(width: Int, height: Int) {
        #expect(throws: EffectsError.contextCreationFailed) {
            try EffectsBitmap(width: width, height: height)
        }
    }
}
