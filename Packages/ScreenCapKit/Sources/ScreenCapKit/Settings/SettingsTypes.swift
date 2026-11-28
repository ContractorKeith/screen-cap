import CoreGraphics
import Foundation

public enum ImageFormat: String, Codable, CaseIterable, Sendable {
    case png, jpeg, heic, tiff

    public var fileExtension: String {
        switch self {
        case .png: "png"
        case .jpeg: "jpg"
        case .heic: "heic"
        case .tiff: "tiff"
        }
    }
}

public enum RetinaScale: Int, Codable, CaseIterable, Sendable {
    case standard = 1
    case retina = 2

    public var factor: CGFloat { CGFloat(rawValue) }
}

public enum CopyMode: String, Codable, CaseIterable, Sendable {
    case file, image
}

public enum AfterCaptureAction: String, Codable, CaseIterable, Sendable {
    case overlay, copy, save, annotate, pin
}

public enum CaptureShortcut: String, Codable, CaseIterable, Sendable {
    case area, previousArea, window, fullscreen, scrolling, selfTimer
}

public enum ScreenCorner: String, Codable, CaseIterable, Sendable {
    case bottomLeft, bottomRight, topLeft, topRight
}

public enum QuickAccessSize: String, Codable, CaseIterable, Sendable {
    case small, medium, large
}

public enum QuickAccessDisplay: String, Codable, CaseIterable, Sendable {
    case withCursor, main
}

public struct QuickAccessOptions: Codable, Equatable, Sendable {
    public var position: ScreenCorner
    public var size: QuickAccessSize
    public var autoCloseSeconds: Int?
    public var display: QuickAccessDisplay

    public init(
        position: ScreenCorner = .bottomLeft,
        size: QuickAccessSize = .medium,
        autoCloseSeconds: Int? = nil,
        display: QuickAccessDisplay = .withCursor
    ) {
        self.position = position
        self.size = size
        self.autoCloseSeconds = autoCloseSeconds
        self.display = display
    }
}
