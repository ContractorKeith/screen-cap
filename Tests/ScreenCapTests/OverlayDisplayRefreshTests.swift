import CoreGraphics
@testable import ScreenCap
import ScreenCapKit
import Testing

@Suite("Overlay display refresh")
struct OverlayDisplayRefreshTests {
    static let air = DisplayGeometry(displays: [
        DisplayInfo(id: 1, frame: CGRect(x: 0, y: 0, width: 1470, height: 956), backingScale: 2)
    ])
    static let airScaled = DisplayGeometry(displays: [
        DisplayInfo(id: 1, frame: CGRect(x: 0, y: 0, width: 1280, height: 832), backingScale: 2)
    ])
    static let withExternal = DisplayGeometry(displays: air.displays + [
        DisplayInfo(id: 2, frame: CGRect(x: -1920, y: 0, width: 1920, height: 1080), backingScale: 1)
    ])

    static func stills(of geometry: DisplayGeometry) throws -> [CapturedImage] {
        try geometry.displays.map { display in
            let image = try #require(CaptureLogicTests.solidImage(width: Int(display.pixelSize.width),
                                                                  height: Int(display.pixelSize.height)))
            return CapturedImage(cgImage: image, scale: display.backingScale, pointRect: display.frame,
                                 displayID: display.id)
        }
    }

    @Test func unchangedLayoutKeepsEverything() throws {
        let stills = try Self.stills(of: Self.air)
        let rect = CGRect(x: 1200, y: 700, width: 200, height: 200)
        let refresh = OverlayDisplayRefresh.make(stills: stills, rect: rect, previousRect: rect, geometry: Self.air)
        #expect(refresh.stills.count == 1)
        #expect(refresh.rect == rect)
        #expect(refresh.previousRect == rect)
    }

    @Test func resolutionChangeEndsFrozenModeAndDropsOffScreenSelections() throws {
        let stills = try Self.stills(of: Self.air)
        #expect(OverlayDisplayRefresh.stillsMatch(stills, Self.air))
        let offScreen = CGRect(x: 1200, y: 700, width: 200, height: 200)
        let onScreen = CGRect(x: 100, y: 100, width: 300, height: 200)
        let refresh = OverlayDisplayRefresh.make(stills: stills, rect: offScreen, previousRect: onScreen,
                                                 geometry: Self.airScaled)
        #expect(refresh.geometry == Self.airScaled)
        #expect(refresh.stills.isEmpty)
        #expect(refresh.rect == nil)
        #expect(refresh.previousRect == onScreen)
    }

    @Test func addedDisplayEndsFrozenModeButKeepsASpanningSelection() throws {
        let stills = try Self.stills(of: Self.air)
        let spanning = CGRect(x: -100, y: 100, width: 300, height: 200)
        let refresh = OverlayDisplayRefresh.make(stills: stills, rect: nil, previousRect: spanning,
                                                 geometry: Self.withExternal)
        #expect(refresh.stills.isEmpty)
        #expect(refresh.previousRect == spanning)
        #expect(refresh.geometry.displays.count == 2)
    }

    @Test func removedDisplayKeepsMatchingStills() throws {
        let stills = try Self.stills(of: Self.withExternal)
        let onExternal = CGRect(x: -1000, y: 100, width: 300, height: 200)
        let refresh = OverlayDisplayRefresh.make(stills: stills, rect: onExternal, previousRect: nil,
                                                 geometry: Self.air)
        #expect(refresh.stills.count == 2)
        #expect(OverlayDisplayRefresh.stillsMatch(refresh.stills, Self.air))
        #expect(refresh.rect == nil)
    }

    @Test func movedDisplayDropsItsStill() throws {
        let stills = try Self.stills(of: Self.withExternal)
        let moved = DisplayGeometry(displays: Self.air.displays + [
            DisplayInfo(id: 2, frame: CGRect(x: 1470, y: 0, width: 1920, height: 1080), backingScale: 1)
        ])
        #expect(!OverlayDisplayRefresh.stillsMatch(stills, moved))
    }

    @Test func liveModeStaysLive() {
        let refresh = OverlayDisplayRefresh.make(stills: [], rect: nil, previousRect: nil, geometry: Self.airScaled)
        #expect(refresh.stills.isEmpty)
        #expect(refresh.geometry == Self.airScaled)
    }
}
