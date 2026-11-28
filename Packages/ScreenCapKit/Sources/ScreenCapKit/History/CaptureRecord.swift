import Foundation

public struct CaptureKind: RawRepresentable, Hashable, Codable, Sendable, CustomStringConvertible {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }

    public static let area = CaptureKind(rawValue: "area")
    public static let window = CaptureKind(rawValue: "window")
    public static let fullscreen = CaptureKind(rawValue: "fullscreen")
    public static let scrolling = CaptureKind(rawValue: "scrolling")
    public static let text = CaptureKind(rawValue: "text")
    public static let pinnedImport = CaptureKind(rawValue: "pinned-import")
    public static let unknown = CaptureKind(rawValue: "unknown")

    public var description: String { rawValue }

    public init(from decoder: Decoder) throws {
        rawValue = try decoder.singleValueContainer().decode(String.self)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}

public struct CaptureMetadata: Sendable, Equatable {
    public var scale: Double
    public var ocrText: String?
    public var appName: String?
    public var windowTitle: String?

    public init(scale: Double = 1, ocrText: String? = nil, appName: String? = nil, windowTitle: String? = nil) {
        self.scale = scale
        self.ocrText = ocrText
        self.appName = appName
        self.windowTitle = windowTitle
    }
}

public struct CaptureRecord: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var kind: CaptureKind
    public var createdAt: Date
    public var pixelWidth: Int
    public var pixelHeight: Int
    public var scale: Double
    public var fileURL: URL
    public var thumbnailURL: URL
    public var ocrText: String?
    public var appName: String?
    public var windowTitle: String?
    public var closedAt: Date?
    public var isDeleted: Bool

    public init(
        id: UUID = UUID(),
        kind: CaptureKind,
        createdAt: Date,
        pixelWidth: Int,
        pixelHeight: Int,
        scale: Double = 1,
        fileURL: URL,
        thumbnailURL: URL,
        ocrText: String? = nil,
        appName: String? = nil,
        windowTitle: String? = nil,
        closedAt: Date? = nil,
        isDeleted: Bool = false
    ) {
        self.id = id
        self.kind = kind
        self.createdAt = createdAt
        self.pixelWidth = pixelWidth
        self.pixelHeight = pixelHeight
        self.scale = scale
        self.fileURL = fileURL
        self.thumbnailURL = thumbnailURL
        self.ocrText = ocrText
        self.appName = appName
        self.windowTitle = windowTitle
        self.closedAt = closedAt
        self.isDeleted = isDeleted
    }

    func matches(query: String) -> Bool {
        [ocrText, appName, windowTitle].contains { field in
            guard let field else { return false }
            return field.range(of: query, options: [.caseInsensitive, .diacriticInsensitive]) != nil
        }
    }
}
