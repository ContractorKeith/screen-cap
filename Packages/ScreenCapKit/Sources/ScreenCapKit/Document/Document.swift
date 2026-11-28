import CoreGraphics
import Foundation

public struct Document: Sendable, Equatable, Codable {
    public static let currentSchemaVersion = 1

    public var schemaVersion: Int
    public var baseImage: BaseImage
    public var canvasSize: CGSize
    public var background: Background?
    public var annotations: [Annotation]

    public init(
        baseImage: BaseImage,
        canvasSize: CGSize? = nil,
        background: Background? = nil,
        annotations: [Annotation] = []
    ) {
        self.schemaVersion = Self.currentSchemaVersion
        self.baseImage = baseImage
        self.canvasSize = canvasSize ?? baseImage.pixelSize
        self.background = background
        self.annotations = annotations
    }

    public var drawOrder: [Annotation] {
        annotations.enumerated()
            .sorted { ($0.element.zIndex, $0.offset) < ($1.element.zIndex, $1.offset) }
            .map(\.element)
    }

    private enum CodingKeys: String, CodingKey {
        case schemaVersion, baseImage, canvasSize, background, annotations
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let version = try container.decode(Int.self, forKey: .schemaVersion)
        guard (1...Self.currentSchemaVersion).contains(version) else {
            throw ProjectFileError.unsupportedSchemaVersion(found: version, supported: Self.currentSchemaVersion)
        }
        schemaVersion = version
        baseImage = try Self.decodeGeometry(BaseImage.self, from: container, key: .baseImage,
                                            field: "base image size or scale")
        canvasSize = try Self.decodeGeometry(CGSize.self, from: container, key: .canvasSize, field: "canvas size")
        background = container.contains(.background)
            ? try Self.decodeGeometry(Background?.self, from: container, key: .background,
                                      field: "background geometry") : nil
        annotations = try Self.decodeGeometry([Annotation].self, from: container, key: .annotations,
                                              field: "annotation geometry")
        try validateGeometry()
    }

    private static func decodeGeometry<T: Decodable>(
        _ type: T.Type, from container: KeyedDecodingContainer<CodingKeys>, key: CodingKeys, field: String
    ) throws -> T {
        do {
            return try container.decode(T.self, forKey: key)
        } catch {
            throw ProjectFileError.invalidGeometry(field)
        }
    }
}

extension Document {
    public struct BaseImage: Sendable, Equatable, Codable {
        public var pixelWidth: Int
        public var pixelHeight: Int
        public var scale: Double

        public init(pixelWidth: Int, pixelHeight: Int, scale: Double) {
            self.pixelWidth = pixelWidth
            self.pixelHeight = pixelHeight
            self.scale = scale
        }

        public var pixelSize: CGSize { CGSize(width: pixelWidth, height: pixelHeight) }
    }

    public struct Shadow: Sendable, Equatable, Codable {
        public var color: RGBAColor
        public var radius: Double
        public var offset: CGSize

        public init(color: RGBAColor = RGBAColor(red: 0, green: 0, blue: 0, alpha: 0.4),
                    radius: Double = 8, offset: CGSize = CGSize(width: 0, height: 4)) {
            self.color = color
            self.radius = radius
            self.offset = offset
        }
    }

    public struct Background: Sendable, Equatable, Codable {
        public var fill: BackgroundFill
        public var padding: Double
        public var cornerRadius: Double
        public var shadow: Shadow?
        public var alignment: Alignment
        public var edgePadding: EffectsInsets?

        public init(fill: BackgroundFill, padding: Double = 64, cornerRadius: Double = 12,
                    shadow: Shadow? = Shadow(), alignment: Alignment = .center, edgePadding: EffectsInsets? = nil) {
            self.fill = fill
            self.padding = padding
            self.cornerRadius = cornerRadius
            self.shadow = shadow
            self.alignment = alignment
            self.edgePadding = edgePadding
        }

        public var resolvedPadding: EffectsInsets {
            edgePadding ?? EffectsInsets(all: padding)
        }
    }

    public enum BackgroundFill: Sendable, Equatable, Codable {
        case solid(color: RGBAColor)
        case linearGradient(stops: [GradientStop], angle: Double)
        case bundled(name: String)
        case customImage(layerName: String)
    }

    public struct GradientStop: Sendable, Equatable, Codable {
        public var color: RGBAColor
        public var location: Double

        public init(color: RGBAColor, location: Double) {
            self.color = color
            self.location = location
        }
    }

    public enum Alignment: String, Sendable, Equatable, Codable, CaseIterable {
        case center, top, bottom, left, right, topLeft, topRight, bottomLeft, bottomRight
    }

    public var referencedLayerNames: Set<String> {
        var names = Set<String>()
        for annotation in annotations {
            if case let .imageLayer(layerName, _) = annotation.kind { names.insert(layerName) }
        }
        if case let .customImage(layerName) = background?.fill { names.insert(layerName) }
        return names
    }
}

extension EffectsInsets: Codable {
    private enum CodingKeys: String, CodingKey { case top, left, bottom, right }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(top: try container.decode(CGFloat.self, forKey: .top),
                  left: try container.decode(CGFloat.self, forKey: .left),
                  bottom: try container.decode(CGFloat.self, forKey: .bottom),
                  right: try container.decode(CGFloat.self, forKey: .right))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(top, forKey: .top)
        try container.encode(left, forKey: .left)
        try container.encode(bottom, forKey: .bottom)
        try container.encode(right, forKey: .right)
    }
}
