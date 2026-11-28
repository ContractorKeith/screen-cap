import Foundation

public struct SaveOptions: Equatable, Sendable {
    public var format: ImageFormat
    public var scale: RetinaScale
    public var jpegQuality: Double
    public var folder: URL
    public var filenameTemplate: String

    public init(
        format: ImageFormat,
        scale: RetinaScale,
        jpegQuality: Double,
        folder: URL,
        filenameTemplate: String
    ) {
        self.format = format
        self.scale = scale
        self.jpegQuality = min(max(jpegQuality, 0), 1)
        self.folder = folder
        self.filenameTemplate = filenameTemplate
    }

    public func template(
        clock: @escaping @Sendable () -> Date = Date.init,
        timeZone: TimeZone = .current
    ) -> FilenameTemplate {
        FilenameTemplate(filenameTemplate, format: format, clock: clock, timeZone: timeZone)
    }
}
