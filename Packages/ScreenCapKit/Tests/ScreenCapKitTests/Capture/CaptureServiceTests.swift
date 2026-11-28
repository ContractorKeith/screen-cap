import CoreGraphics
import Foundation
@testable import ScreenCapKit
import Testing

private final class StubBackend: ScreenCaptureBackend, @unchecked Sendable {
    private let lock = NSLock()
    private var recordedDisplays: [DisplayShot] = []
    private var recordedWindows: [WindowShot] = []
    private var queuedWindowImages: [CGImage]
    let snapshot: ScreenContent
    let displayImages: [CGDirectDisplayID: CGImage]
    let metrics: WindowMetrics
    let zOrder: [CGWindowID]

    init(
        displays: [CGDirectDisplayID: CGImage] = [:],
        windows: [ContentWindow] = [],
        windowImages: [CGImage] = [],
        metrics: WindowMetrics = WindowMetrics(scale: 2, pointSize: CGSize(width: 100, height: 80)),
        zOrder: [CGWindowID] = []
    ) {
        snapshot = ScreenContent(displayIDs: displays.keys.sorted(), windows: windows, handle: ())
        displayImages = displays
        queuedWindowImages = windowImages
        self.metrics = metrics
        self.zOrder = zOrder
    }

    var displayShots: [DisplayShot] { lock.withLock { recordedDisplays } }
    var windowShots: [WindowShot] { lock.withLock { recordedWindows } }

    func content() async throws -> ScreenContent { snapshot }

    func displayImage(_ shot: DisplayShot, in content: ScreenContent) async throws -> StillImage {
        lock.withLock { recordedDisplays.append(shot) }
        guard let image = displayImages[shot.info.id] else { throw CaptureError.displayNotFound(shot.info.id) }
        return StillImage(cgImage: image)
    }

    func windowMetrics(id: CGWindowID, in content: ScreenContent) async throws -> WindowMetrics { metrics }

    func windowImage(_ shot: WindowShot, in content: ScreenContent) async throws -> StillImage {
        let image = lock.withLock { () -> CGImage in
            recordedWindows.append(shot)
            return queuedWindowImages.count > 1 ? queuedWindowImages.removeFirst() : queuedWindowImages[0]
        }
        return StillImage(cgImage: image)
    }

    func windowZOrder() -> [CGWindowID] { zOrder }
}

private func contentWindow(
    _ id: CGWindowID, frame: CGRect = CGRect(x: 0, y: 0, width: 50, height: 40), bundle: String = "com.example.app",
    onScreen: Bool = true
) -> ContentWindow {
    ContentWindow(
        id: id, frame: frame, title: "W\(id)", appName: "App", bundleIdentifier: bundle, processID: 42, layer: 0,
        isOnScreen: onScreen
    )
}

private func makeService(
    _ backend: StubBackend, geometry: DisplayGeometry, showsCursor: Bool = false,
    excepted: Set<CGWindowID> = []
) -> CaptureService {
    CaptureService(
        backend: backend, excludedBundleIdentifier: "com.example.self", showsCursor: showsCursor,
        geometryProvider: { geometry }, includedOwnWindows: { excepted }
    )
}

@Suite("CaptureService")
struct CaptureServiceTests {
    private let single = DisplayInfo(id: 1, frame: CGRect(x: 0, y: 0, width: 100, height: 100), backingScale: 2)

    @Test func captureDisplayAsksForTheDisplaysPixelsAndKeepsItsGeometry() async throws {
        let backend = StubBackend(displays: [1: try AreaCompositorTests.solid(width: 200, height: 200, [9, 9, 9])])
        let service = makeService(
            backend, geometry: DisplayGeometry(displays: [single]), showsCursor: true, excepted: [7]
        )

        let captured = try await service.captureDisplay(1)

        #expect(captured.displayID == 1)
        #expect(captured.scale == 2)
        #expect(captured.pointRect == single.frame)
        #expect(captured.pixelSize == CGSize(width: 200, height: 200))
        let shot = try #require(backend.displayShots.first)
        #expect(backend.displayShots.count == 1)
        #expect(shot.info == single)
        #expect(shot.showsCursor)
        #expect(shot.excludedBundleIdentifier == "com.example.self")
        #expect(shot.exceptedWindowIDs == [7])
    }

    @Test func captureDisplayThrowsWhenTheDisplayIsMissingFromContentOrGeometry() async throws {
        let missingFromContent = makeService(StubBackend(), geometry: DisplayGeometry(displays: [single]))
        await #expect(throws: CaptureError.displayNotFound(1)) { try await missingFromContent.captureDisplay(1) }

        let image = try AreaCompositorTests.solid(width: 200, height: 200, [0, 0, 0])
        let missingFromGeometry = makeService(
            StubBackend(displays: [1: image]), geometry: DisplayGeometry(displays: [])
        )
        await #expect(throws: CaptureError.displayNotFound(1)) { try await missingFromGeometry.captureDisplay(1) }
    }

    @Test func captureAllDisplaysKeepsGeometryOrderAndSkipsDisplaysTheContentLacks() async throws {
        let (geometry, stills) = try AreaCompositorTests.sideBySide()
        let third = DisplayInfo(id: 3, frame: CGRect(x: 200, y: 0, width: 100, height: 100), backingScale: 1)
        let backend = StubBackend(displays: [1: stills[0].cgImage, 2: stills[1].cgImage])
        let service = makeService(backend, geometry: DisplayGeometry(displays: geometry.displays + [third]))

        let captured = try await service.captureAllDisplays()

        #expect(captured.map(\.displayID) == [1, 2])
        #expect(Set(backend.displayShots.map(\.info.id)) == [1, 2])
    }

    @Test func captureAreaCropsOneDisplayToTheSelection() async throws {
        let backend = StubBackend(displays: [1: try AreaCompositorTests.solid(width: 200, height: 200, [255, 0, 0])])
        let service = makeService(backend, geometry: DisplayGeometry(displays: [single]))
        let rect = CGRect(x: 10, y: 10, width: 20, height: 30)

        let captured = try await service.captureArea(pointRect: rect)

        #expect(captured.pointRect == rect)
        #expect(captured.pixelSize == CGSize(width: 40, height: 60))
        #expect(captured.displayID == 1)
        #expect(backend.displayShots.map(\.info.id) == [1])
    }

    @Test func captureAreaSpanningDisplaysCompositesBothStills() async throws {
        let (geometry, stills) = try AreaCompositorTests.sideBySide()
        let backend = StubBackend(displays: [1: stills[0].cgImage, 2: stills[1].cgImage])
        let service = makeService(backend, geometry: geometry)
        let rect = CGRect(x: 50, y: 20, width: 100, height: 40)

        let captured = try await service.captureArea(pointRect: rect)

        #expect(captured.pointRect == rect)
        #expect(captured.pixelSize == CGSize(width: 200, height: 80))
        #expect(Set(backend.displayShots.map(\.info.id)) == [1, 2])
    }

    @Test func captureAreaOffEveryDisplayThrowsWithoutCapturing() async throws {
        let backend = StubBackend(displays: [1: try AreaCompositorTests.solid(width: 200, height: 200, [0, 0, 0])])
        let service = makeService(backend, geometry: DisplayGeometry(displays: [single]))
        let rect = CGRect(x: 500, y: 500, width: 10, height: 10)

        await #expect(throws: CaptureError.areaOffScreen(rect)) { try await service.captureArea(pointRect: rect) }
        #expect(backend.displayShots.isEmpty)
    }

    @Test func captureWindowWithoutShadowIsOneCaptureAtTheWindowsPixelSize() async throws {
        let frame = CGRect(x: 10, y: 20, width: 100, height: 80)
        let backend = StubBackend(
            windows: [contentWindow(5, frame: frame)],
            windowImages: [try #require(WindowShadowTests.shadowedImage())]
        )
        let geometry = DisplayGeometry(displays: [single])
        let service = makeService(backend, geometry: geometry)

        let captured = try await service.captureWindow(id: 5, includeShadow: false)

        #expect(backend.windowShots.count == 1)
        let shot = try #require(backend.windowShots.first)
        #expect(shot.id == 5 && !shot.includeShadow)
        #expect(shot.pixelWidth == 200 && shot.pixelHeight == 160)
        #expect(captured.scale == 2)
        #expect(captured.pointRect == geometry.appKitRect(fromQuartz: frame))
        #expect(captured.displayID == 1)
        #expect(captured.pixelSize == CGSize(width: 100, height: 80))
    }

    @Test func captureWindowWithShadowRecapturesAtFullSizeAndTrimsSymmetric() async throws {
        let backend = StubBackend(
            windows: [contentWindow(5)],
            windowImages: [
                try #require(WindowShadowTests.shadowedImage()), try #require(WindowShadowTests.lopsidedImage())
            ],
            metrics: WindowMetrics(scale: 2, pointSize: CGSize(width: 70, height: 60))
        )
        let service = makeService(backend, geometry: DisplayGeometry(displays: [single]))

        let captured = try await service.captureWindow(id: 5, includeShadow: true)

        #expect(backend.windowShots.map(\.pixelWidth) == [140, 200])
        #expect(backend.windowShots.map(\.pixelHeight) == [120, 160])
        #expect(backend.windowShots.allSatisfy { $0.includeShadow })
        #expect(captured.pixelSize == CGSize(width: 140, height: 136))
    }

    @Test func captureWindowThrowsWhenTheWindowIsGone() async throws {
        let backend = StubBackend(windows: [contentWindow(5)])
        let service = makeService(backend, geometry: DisplayGeometry(displays: [single]))

        await #expect(throws: CaptureError.windowNotFound(6)) {
            try await service.captureWindow(id: 6, includeShadow: false)
        }
        #expect(backend.windowShots.isEmpty)
    }

    @Test func shareableWindowsSkipHiddenTinyAndOwnWindowsAndFollowZOrder() async throws {
        let backend = StubBackend(
            windows: [
                contentWindow(1), contentWindow(2), contentWindow(3, onScreen: false),
                contentWindow(4, frame: CGRect(x: 0, y: 0, width: 0.5, height: 40)),
                contentWindow(5, bundle: "com.example.self")
            ],
            zOrder: [2, 1]
        )
        let service = makeService(backend, geometry: DisplayGeometry(displays: [single]))

        let windows = try await service.shareableWindows()

        #expect(windows.map(\.id) == [2, 1])
        #expect(windows.first?.appName == "App")
        #expect(windows.first?.processID == 42)
    }
}
