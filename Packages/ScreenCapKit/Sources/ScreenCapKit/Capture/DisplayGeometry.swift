import CoreGraphics

public struct DisplayInfo: Sendable, Hashable, Identifiable {
    public let id: CGDirectDisplayID
    public let frame: CGRect
    public let backingScale: CGFloat

    public init(id: CGDirectDisplayID, frame: CGRect, backingScale: CGFloat) {
        self.id = id
        self.frame = frame
        self.backingScale = backingScale
    }

    public var pixelSize: CGSize {
        CGSize(
            width: (frame.width * backingScale).rounded(),
            height: (frame.height * backingScale).rounded()
        )
    }

    public func pixelRect(forGlobalPoints rect: CGRect) -> CGRect {
        let rect = rect.standardized
        let minX = ((rect.minX - frame.minX) * backingScale).rounded()
        let maxX = ((rect.maxX - frame.minX) * backingScale).rounded()
        let minY = ((frame.maxY - rect.maxY) * backingScale).rounded()
        let maxY = ((frame.maxY - rect.minY) * backingScale).rounded()
        return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }

    public func globalPointRect(forPixelRect rect: CGRect) -> CGRect {
        let rect = rect.standardized
        let width = rect.width / backingScale
        let height = rect.height / backingScale
        let minX = frame.minX + rect.minX / backingScale
        let minY = frame.maxY - rect.minY / backingScale - height
        return CGRect(x: minX, y: minY, width: width, height: height)
    }

    public func pixelPoint(forGlobalPoint point: CGPoint) -> CGPoint {
        CGPoint(
            x: (point.x - frame.minX) * backingScale,
            y: (frame.maxY - point.y) * backingScale
        )
    }
}

public struct DisplaySlice: Sendable, Hashable {
    public let display: DisplayInfo
    public let pointRect: CGRect
    public let pixelRect: CGRect
}

public struct DisplayGeometry: Sendable, Hashable {
    public let displays: [DisplayInfo]

    public init(displays: [DisplayInfo]) {
        self.displays = displays
    }

    public var primaryDisplay: DisplayInfo? {
        displays.first { $0.frame.origin == .zero } ?? displays.first
    }

    public var unionFrame: CGRect {
        displays.reduce(CGRect.null) { $0.union($1.frame) }
    }

    public func display(id: CGDirectDisplayID) -> DisplayInfo? {
        displays.first { $0.id == id }
    }

    public func display(containing point: CGPoint) -> DisplayInfo? {
        displays.first { $0.frame.contains(point) }
    }

    public func display(bestFor rect: CGRect) -> DisplayInfo? {
        slices(forGlobalPoints: rect).max { $0.area < $1.area }?.display
    }

    public func slices(forGlobalPoints rect: CGRect) -> [DisplaySlice] {
        displays.compactMap { display in
            let clipped = display.frame.intersection(rect.standardized)
            guard !clipped.isNull, clipped.width > 0, clipped.height > 0 else { return nil }
            return DisplaySlice(
                display: display,
                pointRect: clipped,
                pixelRect: display.pixelRect(forGlobalPoints: clipped)
            )
        }
    }

    public func appKitRect(fromQuartz rect: CGRect) -> CGRect {
        let primaryHeight = primaryDisplay?.frame.height ?? 0
        return CGRect(x: rect.minX, y: primaryHeight - rect.maxY, width: rect.width, height: rect.height)
    }

    public func quartzRect(fromAppKit rect: CGRect) -> CGRect {
        appKitRect(fromQuartz: rect)
    }
}

private extension DisplaySlice {
    var area: CGFloat { pointRect.width * pointRect.height }
}
