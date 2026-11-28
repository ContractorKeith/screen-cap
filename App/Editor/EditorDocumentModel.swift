import AppKit
import Foundation
import Observation
import ScreenCapKit
import UniformTypeIdentifiers

enum EditorError: LocalizedError {
    case unreadableImage(URL)
    case noImageOnClipboard
    case renderFailed

    var errorDescription: String? {
        switch self {
        case let .unreadableImage(url): "“\(url.lastPathComponent)” isn’t an image ScreenCap can open."
        case .noImageOnClipboard: "There’s no image on the clipboard."
        case .renderFailed: "The image couldn’t be rendered."
        }
    }
}

@MainActor
@Observable
final class EditorDocumentModel {
    private(set) var history: UndoStack<EditorSnapshot>
    var selection: Set<UUID> = []
    var tool: EditorTool = .arrow {
        didSet { if tool != .crop { cropRect = nil } }
    }
    var options = ToolOptions()
    var fileURL: URL?
    private(set) var isDirty = false
    private(set) var revision = 0
    var editingTextID: UUID?

    var cropRect: CGRect?
    var cropAspect: CropAspect = .free
    var customAspect = CGSize(width: 3, height: 2)
    var cropEdges = CropEdges()

    var filenameContext = FilenameTemplate.Context()
    var detectedText: DetectedText?
    @ObservationIgnored var textDetection: Task<[CGRect], Never>?
    @ObservationIgnored let renderer = Renderer()
    @ObservationIgnored var onChange: (() -> Void)?

    init(snapshot: EditorSnapshot, fileURL: URL? = nil) {
        history = UndoStack(snapshot)
        self.fileURL = fileURL
    }

    var snapshot: EditorSnapshot { history.current }
    var document: Document { history.current.document }
    var baseImage: CGImage { history.current.baseImage }
    var canUndo: Bool { history.canUndo }
    var canRedo: Bool { history.canRedo }

    var selectedAnnotations: [Annotation] {
        document.annotations.filter { selection.contains($0.id) }
    }

    func selectionContains(_ matches: (Annotation.Kind) -> Bool) -> Bool {
        selectedAnnotations.contains { matches($0.kind) }
    }

    var singleSelection: Annotation? {
        selection.count == 1 ? selection.first.flatMap(document.annotation(withID:)) : nil
    }

    static func open(_ url: URL) throws -> EditorDocumentModel {
        if url.pathExtension.lowercased() == ProjectFile.fileExtension {
            let contents = try ProjectFile.read(from: url)
            var snapshot = EditorSnapshot(document: contents.document, baseImage: contents.baseImage,
                                          layers: contents.layers)
            snapshot.backgroundAspect = inferredAspect(contents.document)
            return EditorDocumentModel(snapshot: snapshot, fileURL: url)
        }
        guard let loaded = ImageOps.load(url) else { throw EditorError.unreadableImage(url) }
        let model = EditorDocumentModel(snapshot: EditorSnapshot(image: loaded.image, scale: loaded.scale))
        model.filenameContext = FilenameTemplate.Context(window: url.deletingPathExtension().lastPathComponent)
        return model
    }

    static func inferredAspect(_ document: Document) -> Double? {
        guard let background = document.background else { return nil }
        let padded = BackgroundMath.canvasSize(imageSize: document.baseImage.pixelSize, background: background,
                                               aspect: nil)
        let canvas = document.canvasSize
        guard canvas.height > 0, abs(canvas.width - padded.width) > 1 || abs(canvas.height - padded.height) > 1
        else { return nil }
        return canvas.width / canvas.height
    }

    func perform(groupKey: String? = nil, _ change: (inout EditorSnapshot) -> Void) {
        var next = history.current
        change(&next)
        history.record(next, groupKey: groupKey)
        history.limitDistinct(Self.maxUndoBitmaps) { ObjectIdentifier($0.baseImage) }
        didChange()
    }

    static let maxUndoBitmaps = 4

    func edit(groupKey: String? = nil, _ change: (inout Document) -> Void) {
        perform(groupKey: groupKey) { change(&$0.document) }
    }

    func endGrouping() {
        history.endGrouping()
    }

    func undo() {
        guard history.undo() != nil else { return }
        didChange()
    }

    func redo() {
        guard history.redo() != nil else { return }
        didChange()
    }

    func markSaved(to url: URL) {
        fileURL = url
        isDirty = false
    }

    private func didChange() {
        let ids = Set(document.annotations.map(\.id))
        if !selection.isSubset(of: ids) { selection.formIntersection(ids) }
        if let editing = editingTextID, !ids.contains(editing) { editingTextID = nil }
        isDirty = true
        revision &+= 1
        onChange?()
    }

    func touch() {
        revision &+= 1
        onChange?()
    }

    var renderLayers: [String: CGImage] {
        var layers = snapshot.layers
        if case let .bundled(name) = document.background?.fill, let image = BundledBackgrounds.image(named: name) {
            layers[name] = image
        }
        return layers
    }

    func renderedImage(scale: Double = 1, hiding hidden: UUID? = nil) throws -> CGImage {
        var document = documentForSave
        if let hidden { document.annotations.removeAll { $0.id == hidden } }
        return try renderer.image(for: document, baseImage: baseImage, layers: renderLayers,
                                  options: RenderOptions(scale: scale))
    }

    nonisolated static let redactionBakeConfirmedKey = "EditorRedactionBakeConfirmed"

    func needsRedactionBakeConfirmation(defaults: UserDefaults = .standard) -> Bool {
        ProjectFile.containsRedactions(documentForSave) && !defaults.bool(forKey: Self.redactionBakeConfirmedKey)
    }

    func saveProject(to url: URL) throws {
        let canvas = document.canvasSize
        let previewScale = min(1, Double(ProjectFile.previewMaxPixels) / max(canvas.width, canvas.height, 1))
        let preview = try? renderedImage(scale: previewScale)
        try ProjectFile.write(documentForSave, baseImage: baseImage, layers: snapshot.referencedLayers,
                              preview: preview, to: url)
        markSaved(to: url)
    }

    func exportData(format: ExportFormat, scale: Double = 1) throws -> Data {
        let image = try renderedImage(scale: scale)
        let pointScale = document.baseImage.scale * scale
        return try Exporter(image: image, format: format, scale: max(pointScale, 0.01)).data()
    }
}
