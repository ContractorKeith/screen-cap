import AppKit

public actor CaptureService {
    public typealias GeometryProvider = @Sendable () async -> DisplayGeometry
    public typealias WindowIDProvider = @Sendable () async -> Set<CGWindowID>

    private let backend: any ScreenCaptureBackend
    private let excludedBundleIdentifier: String?
    private let showsCursor: Bool
    private let geometryProvider: GeometryProvider
    private let includedOwnWindows: WindowIDProvider

    public init(
        excludedBundleIdentifier: String? = Bundle.main.bundleIdentifier ?? ScreenCapKit.bundleIdentifier,
        showsCursor: Bool = false,
        geometryProvider: @escaping GeometryProvider = { @MainActor in DisplayGeometry.fromCurrentScreens() },
        includedOwnWindows: @escaping WindowIDProvider = { [] }
    ) {
        self.init(
            backend: ScreenCaptureKitBackend(),
            excludedBundleIdentifier: excludedBundleIdentifier,
            showsCursor: showsCursor,
            geometryProvider: geometryProvider,
            includedOwnWindows: includedOwnWindows
        )
    }

    init(
        backend: any ScreenCaptureBackend,
        excludedBundleIdentifier: String?,
        showsCursor: Bool = false,
        geometryProvider: @escaping GeometryProvider,
        includedOwnWindows: @escaping WindowIDProvider = { [] }
    ) {
        self.backend = backend
        self.excludedBundleIdentifier = excludedBundleIdentifier
        self.showsCursor = showsCursor
        self.geometryProvider = geometryProvider
        self.includedOwnWindows = includedOwnWindows
    }

    public func captureDisplay(_ id: CGDirectDisplayID) async throws -> CapturedImage {
        let geometry = await geometryProvider()
        let content = try await backend.content()
        guard let info = geometry.display(id: id), content.displayIDs.contains(id) else {
            throw CaptureError.displayNotFound(id)
        }
        let excepted = await includedOwnWindows()
        let shot = DisplayShot(
            info: info, showsCursor: showsCursor, excludedBundleIdentifier: excludedBundleIdentifier,
            exceptedWindowIDs: excepted
        )
        return try await Self.capture(shot, in: content, using: backend)
    }

    public func captureAllDisplays() async throws -> [CapturedImage] {
        let geometry = await geometryProvider()
        let content = try await backend.content()
        let excepted = await includedOwnWindows()
        let shots = geometry.displays.filter { content.displayIDs.contains($0.id) }.map {
            DisplayShot(
                info: $0, showsCursor: showsCursor, excludedBundleIdentifier: excludedBundleIdentifier,
                exceptedWindowIDs: excepted
            )
        }
        let backend = backend
        return try await withThrowingTaskGroup(of: (Int, CapturedImage).self) { group in
            for (index, shot) in shots.enumerated() {
                group.addTask { (index, try await Self.capture(shot, in: content, using: backend)) }
            }
            var results: [(Int, CapturedImage)] = []
            for try await result in group { results.append(result) }
            return results.sorted { $0.0 < $1.0 }.map(\.1)
        }
    }

    public func captureArea(pointRect: CGRect) async throws -> CapturedImage {
        let geometry = await geometryProvider()
        let slices = geometry.slices(forGlobalPoints: pointRect)
        guard !slices.isEmpty else { throw CaptureError.areaOffScreen(pointRect) }
        var stills: [CapturedImage] = []
        for slice in slices {
            stills.append(try await captureDisplay(slice.display.id))
        }
        guard let image = AreaCompositor.image(of: pointRect, geometry: geometry, stills: stills) else {
            throw CaptureError.areaOffScreen(pointRect)
        }
        return image
    }

    public func captureWindow(id: CGWindowID, includeShadow: Bool) async throws -> CapturedImage {
        let geometry = await geometryProvider()
        let content = try await backend.content()
        guard let window = content.windows.first(where: { $0.id == id }) else {
            throw CaptureError.windowNotFound(id)
        }
        let frame = geometry.appKitRect(fromQuartz: window.frame)
        let displayID = geometry.display(bestFor: frame)?.id
        let metrics = try await backend.windowMetrics(id: id, in: content)
        let scale = metrics.scale
        let bodyPixels = CGSize(
            width: (metrics.pointSize.width * scale).rounded(), height: (metrics.pointSize.height * scale).rounded()
        )
        var image = try await backend.windowImage(
            WindowShot(
                id: id, pixelWidth: Int(bodyPixels.width), pixelHeight: Int(bodyPixels.height),
                includeShadow: includeShadow
            ),
            in: content
        ).cgImage
        if includeShadow, let body = WindowShadow.opaqueBounds(of: image),
           let size = WindowShadow.fullSize(
               canvas: CGSize(width: image.width, height: image.height), body: body, bodyPixels: bodyPixels
           ) {
            image = try await backend.windowImage(
                WindowShot(id: id, pixelWidth: Int(size.width), pixelHeight: Int(size.height), includeShadow: true),
                in: content
            ).cgImage
        }
        if includeShadow, let trimmed = WindowShadow.trimmed(image) { image = trimmed }
        return CapturedImage(cgImage: image, scale: scale, pointRect: frame, displayID: displayID)
    }

    public func shareableWindows() async throws -> [ShareableWindow] {
        let geometry = await geometryProvider()
        let content = try await backend.content()
        let windows = content.windows.compactMap { window -> ShareableWindow? in
            guard window.isOnScreen, window.frame.width >= 1, window.frame.height >= 1 else { return nil }
            if let excludedBundleIdentifier, window.bundleIdentifier == excludedBundleIdentifier { return nil }
            return ShareableWindow(
                id: window.id,
                frame: geometry.appKitRect(fromQuartz: window.frame),
                title: window.title,
                appName: window.appName,
                bundleIdentifier: window.bundleIdentifier,
                processID: window.processID,
                layer: window.layer
            )
        }
        return ShareableWindow.orderedFrontToBack(windows, zOrder: backend.windowZOrder())
    }

    private static func capture(
        _ shot: DisplayShot, in content: ScreenContent, using backend: any ScreenCaptureBackend
    ) async throws -> CapturedImage {
        let still = try await backend.displayImage(shot, in: content)
        return CapturedImage(
            cgImage: still.cgImage,
            scale: shot.info.backingScale,
            pointRect: shot.info.frame,
            displayID: shot.info.id
        )
    }
}
